"""Planted source defects: apply each alone, run the checks, and say whether they noticed.

    python tools/plants.py tests/plants/<name>.py            run every plant of a roster
    python tools/plants.py tests/plants/<name>.py check      only verify that every site occurs once
    python tools/plants.py tests/plants/<name>.py 3 7        run the plants with those indices

A roster is a Python file defining

    PASS_MARKS = ("A-LINE-THE-CHECK-PRINTS-ON-SUCCESS", ...)
    PLANTS = [(file, label, old, new), ...]          # or (file, label, old, new, expected)
    TESTS = ("run-some-tests", ...)                  # optional: the tests that guard these plants

Each plant replaces OLD, which must occur exactly once in FILE, by NEW. The verdicts:

    CAUGHT    the planted source compiled and a pass mark is missing: the tests noticed
    MISSED    the planted source compiled and every pass mark is present
    INVALID   the planted source did not compile, so nothing was tested

A plant that does not compile proves nothing, and a runner that counted it as caught would
flatter the tests; that is why INVALID is its own verdict. EXPECTED, by default CAUGHT, is
there so that a roster can hold the runner's own controls. The run fails unless every plant
has its expected verdict and the restored sources pass.

A CAUGHT line names the pass marks that went missing, which is which checks noticed.

A roster with TESTS runs only those tests of the suite for each plant, which is minutes saved a
plant. Its pass marks are then the ones of PASS_MARKS that the unplanted source prints with those
tests alone, found by a run before the first plant, and the line the check prints for a chosen
run. The complete check, at both safety policies, is still owed once on the final tree: a chosen
run never prints CHECK-PASS. The marks of PASS_MARKS that the chosen tests do not print are printed
too, so that a roster whose TESTS no longer reach a mark it means to watch is seen.

TESTS must name the tests of every call that runs a planted line. A plant in a routine that several
calls share is watched only by the tests of all of them.

One process at a time. Sources are restored whatever happens. Logs go under build/plants/.

On a machine shared with other work, set COALTON_GEOMETRY_PLANTS_WAIT to a command that exits
0 when the machine is free. It is asked before every run, every five seconds for up to half an
hour, and the run starts when it says yes.
"""

from __future__ import annotations

import os
import pathlib
import runpy
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[1]
LOGS = ROOT / "build" / "plants"
COMMAND = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(ROOT / "scripts" / "check.ps1"),
           "-Safety", "1", "-DynamicSpaceMb", "1024"]
CHOSEN_MARK = "CHECK-CHOSEN-PASS safety=1"
ENVIRONMENT = dict(os.environ)
ENVIRONMENT.pop("COALTON_GEOMETRY_TESTS", None)
NOT_COMPILED = ("COMPILE-FILE-ERROR", "The compiler warned while building", "Invalid toplevel form",
                "READ error", "end of file on")


def wait_until_free() -> None:
    """Ask the caller's own command, if there is one, until it says the machine is free."""
    command = os.environ.get("COALTON_GEOMETRY_PLANTS_WAIT")
    if not command:
        return
    deadline = time.monotonic() + 1800
    while subprocess.run(command, shell=True, capture_output=True, cwd=ROOT).returncode != 0:
        if time.monotonic() > deadline:
            raise SystemExit("The machine was not free within half an hour; nothing more was run.")
        time.sleep(5)


def run(log_name: str, pass_marks) -> tuple[list[str], bool]:
    """Run the checks. Returns the pass marks seen and whether the sources failed to compile."""
    wait_until_free()
    done = subprocess.run(COMMAND, capture_output=True, text=True, cwd=ROOT, env=ENVIRONMENT)
    text = done.stdout + "\n" + done.stderr
    LOGS.mkdir(parents=True, exist_ok=True)
    (LOGS / log_name).write_text(text, encoding="utf-8", errors="replace")
    return [mark for mark in pass_marks if mark in text], any(sign in text for sign in NOT_COMPILED)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    roster_path = pathlib.Path(sys.argv[1]).resolve()
    roster = runpy.run_path(str(roster_path))
    pass_marks = tuple(roster["PASS_MARKS"])
    plants = [tuple(plant) + ("CAUGHT",) * (5 - len(plant)) for plant in roster["PLANTS"]]
    originals = {}
    for name, label, old, new, expected in plants:
        if name not in originals:
            originals[name] = (ROOT / name).read_bytes().decode("utf-8")
        count = originals[name].count(old)
        if count != 1:
            print(f"The site of '{label}' occurs {count} times in {name}, not once.")
            return 2
        if old == new:
            print(f"'{label}' changes nothing.")
            return 2
    selected = sys.argv[2:]
    if selected == ["check"]:
        print(f"{len(plants)} plants, every site occurs once")
        return 0
    stem = roster_path.stem
    as_expected = True
    tests = tuple(roster.get("TESTS", ()))
    if tests:
        ENVIRONMENT["COALTON_GEOMETRY_TESTS"] = ",".join(tests)
        seen, not_compiled = run(f"{stem}-before.log", pass_marks + (CHOSEN_MARK,))
        if not_compiled or CHOSEN_MARK not in seen or len(seen) < 2:
            print(f"The unplanted source does not pass the chosen tests; marks seen: {seen}")
            return 1
        dropped = [mark for mark in pass_marks if mark not in seen]
        pass_marks = tuple(seen)
        print(f"chosen tests: {', '.join(tests)}; their pass marks: {', '.join(pass_marks)}", flush=True)
        if dropped:
            print(f"pass marks of the roster that the chosen tests do not print, and so do not watch: {', '.join(dropped)}",
                  flush=True)
    try:
        for index, (name, label, old, new, expected) in enumerate(plants):
            if selected and str(index) not in selected:
                continue
            (ROOT / name).write_bytes(originals[name].replace(old, new).encode("utf-8"))
            try:
                seen, not_compiled = run(f"{stem}-{index}.log", pass_marks)
            finally:
                (ROOT / name).write_bytes(originals[name].encode("utf-8"))
            verdict = "INVALID" if not_compiled else ("CAUGHT" if len(seen) < len(pass_marks) else "MISSED")
            as_expected = as_expected and verdict == expected
            note = "" if verdict == expected else f"   <-- expected {expected}"
            missing = [mark for mark in pass_marks if mark not in seen]
            by = f"   [{', '.join(missing)}]" if verdict == "CAUGHT" else ""
            print(f"{index} {verdict}: {label}{by}{note}", flush=True)
    finally:
        for name, original in originals.items():
            (ROOT / name).write_bytes(original.encode("utf-8"))
    seen, not_compiled = run(f"{stem}-restored.log", pass_marks)
    restored = len(seen) == len(pass_marks) and not not_compiled
    print("restored: " + ("all pass" if restored else f"NOT passing; marks seen: {seen}"), flush=True)
    return 0 if as_expected and restored else 1


if __name__ == "__main__":
    sys.exit(main())
