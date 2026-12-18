#!/usr/bin/env python3
"""Run Func Probe tests on a game computer and print what they recorded.

Writes Control.lua into the synced !FuncProbe folder with a new run id and watch mode on. The
player reloads once to start the run; after the run length the game shows a Reload button, and
clicking it saves the run. The client ignores ReloadUI() from addon timers but allows it from a
click. Syncthing brings the SavedVariables back, and this script waits for the run with its id.

With --plan, the run is an addon bisection: each family in the plan file gets a number from 1, and
step j enables the families whose number has bit j set. If one family causes the slow frames, the
steps that stutter spell out its number. The probe switches each step's addons on at the end of
the step before, so every step costs one click, and restores all families at the end. Each step's
result is kept in the game's saved data until the plan ends.
"""

import argparse
import json
import os
import re
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

if __package__:
    from .sv_to_json import Parser
else:
    from sv_to_json import Parser

# The synced folder holding the game's WTF directory.
SRV = Path(os.environ["FOREVER_DATA_DIR"]) if os.environ.get("FOREVER_DATA_DIR") else None
_NAME = re.compile(r"[A-Za-z0-9_.:@!/>-]+")
# A plan step with at least this many unbilled long frames after login counts as stuttering.
STUTTER_FRAMES = 10


def addon_dir() -> Path:
    """The probe addon in the main checkout, which Syncthing serves, even when run from a worktree."""
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            cwd=Path(__file__).parent, capture_output=True, text=True, check=True).stdout
    return Path(common.strip()).parent / "Interface/AddOns/!FuncProbe"


def saved_path() -> Path:
    """The account's !FuncProbe SavedVariables; the WTF folder holds one account."""
    if SRV is None:
        raise SystemExit("Set FOREVER_DATA_DIR to the folder that holds WTF/")
    accounts = sorted(p for p in (SRV / "WTF/Account").iterdir() if (p / "SavedVariables").is_dir())
    if len(accounts) != 1:
        raise SystemExit(f"Expected one account under {SRV / 'WTF/Account'}, found {len(accounts)}")
    return accounts[0] / "SavedVariables/!FuncProbe.lua"


def lua_list(names: list[str]) -> str:
    for name in names:
        if not _NAME.fullmatch(name):
            raise SystemExit(f"Unsupported character in name: {name!r}")
    return "{ " + ", ".join(f'"{name}"' for name in names) + " }"


def write_control(run_id: str | None = None, watch: bool = False, seconds: int = 40, targets=(), focus=(),
                  stub=(), census: bool = False, sets=(), restore=(), apitest=(), census_ms: float | None = None,
                  window: tuple[float, float] | None = None, step_globals: dict | None = None) -> None:
    fields = [f"watch = {'true' if watch else 'false'}", f"reloadAfter = {seconds}"]
    if run_id:
        fields.append(f'id = "{run_id}"')
    for key, names in (("targets", targets), ("focus", focus), ("stub", stub), ("restore", restore),
                       ("apitest", apitest)):
        if names:
            fields.append(f"{key} = {lua_list(list(names))}")
    if sets:
        fields.append("sets = { " + ", ".join(lua_list(s) for s in sets) + " }")
    if census:
        fields.append("census = true")
    if census_ms:
        fields.append(f"censusMs = {census_ms}")
    if window:
        fields.append(f"window = {{ {window[0]}, {window[1]} }}")
    if step_globals:
        steps = []
        for step, values in step_globals.items():
            pairs = []
            for key, value in values.items():
                if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]*", key) or not isinstance(value, (int, float)):
                    raise SystemExit(f"stepGlobals supports numeric globals only: {key!r}")
                pairs.append(f"{key} = {value}")
            steps.append(f"[{int(step)}] = {{ {', '.join(pairs)} }}")
        fields.append("stepGlobals = { " + ", ".join(steps) + " }")
    text = "-- Written by tools/probe_run.py on the Pi.\nFuncProbeControl = { " + ", ".join(fields) + " }\n"
    (addon_dir() / "Control.lua").write_text(text)


def read_db() -> dict | None:
    try:
        return Parser(saved_path().read_bytes()).file().get("FuncProbeDB")
    except (OSError, ValueError, IndexError, KeyError):
        # Syncthing can be halfway through replacing the file.
        return None


def wait_for(run_id: str, timeout: int, step: int | None = None) -> dict:
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        db = read_db()
        run = (db or {}).get("run") or {}
        if run.get("id") == run_id and run.get("complete") and (step is None or run.get("step") == step):
            return db
        time.sleep(5)
    label = run_id if step is None else f"{run_id} step {step}"
    raise SystemExit(f"No completed run {label} after {timeout} s. Is the game open and watching?")


def as_list(value) -> list:
    # sv_to_json turns an empty Lua table into {}.
    return value if isinstance(value, list) else []


def summary(db: dict, top: int) -> str:
    lines = [f"Run {db['run'].get('id')} started {db.get('started')}"]
    stubbed = as_list(db["run"].get("stubbed"))
    if stubbed:
        lines.append(f"Stubbed out: {', '.join(stubbed)}")
    for addon, libs in (db.get("libs") or {}).items():
        lines.append(f"{addon} supplies: {', '.join(as_list(libs)) or 'no libraries'}")
    for addon, stats in (db.get("stats") or {}).items():
        lines.append(f"\n{addon}, top {top} by total ms (calls, over 5 ms, worst, total):")
        rows = sorted(stats.items(), key=lambda kv: -kv[1]["total"])[:top]
        for name, s in rows:
            lines.append(f"  {name}: {s['n']}, {s['slow']}, {s['max']:.1f}, {s['total']:.1f}")
    records = as_list(db.get("records"))
    lines.append(f"\n{len(records)} saved frames (reason: time, frame ms, profiler ms, timed ms, calls):")
    for record in records:
        for frame in as_list(record.get("frames")):
            calls = "; ".join(as_list(frame.get("calls"))[:3])
            lines.append(f"  {record['reason']}: {frame.get('at')}, {frame.get('frameMs')}, "
                         f"{round(frame.get('addonMs') or 0, 1)}, {frame.get('timedMs')}, {calls}")
    return "\n".join(lines)


def bisect_sets(families: list[list[str]]) -> list[list[str]]:
    bits = len(families).bit_length()
    return [[name for code, family in enumerate(families, 1) if code >> bit & 1 for name in family]
            for bit in range(bits)]


def run_plan(args, run_id: str) -> None:
    plan_file = json.loads(args.plan.read_text())
    # Either a list of families, or {"families": [...], "others": [...], "sets": [...]}: others stay
    # off during the steps and are switched back on with the families at the end. Explicit sets
    # (lists of addon names) replace the bit-coded steps, and the result is not decoded.
    if isinstance(plan_file, list):
        plan_file = {"families": plan_file}
    families, others = plan_file["families"], plan_file.get("others", [])
    explicit = "sets" in plan_file
    sets = plan_file["sets"] if explicit else bisect_sets(families)
    restore = [name for family in families + others for name in family]
    write_control(run_id, True, args.seconds, args.targets, census=True, sets=sets, restore=restore,
                  census_ms=args.census_ms, window=args.window, step_globals=plan_file.get("stepGlobals"))
    print(f"Plan {run_id}: {len(families)} families, {len(sets)} steps. "
          "/reload to set up step 1, then click Reload after each step.", flush=True)

    # The game keeps every step's result until the plan ends, so only the final save matters:
    # Syncthing can skip intermediate saves when reloads come faster than it syncs.
    deadline = time.monotonic() + args.timeout * (len(sets) + 1)
    while time.monotonic() < deadline:
        plan = (read_db() or {}).get("plan") or {}
        if plan.get("id") == run_id and plan.get("done"):
            break
        time.sleep(5)
    else:
        raise SystemExit(f"Plan {run_id} did not finish in time.")
    write_control()
    if args.json:
        args.json.write_text(json.dumps(plan, ensure_ascii=False, indent=1))

    results = as_list(plan.get("results"))
    stutter = []
    for step, (wanted, result) in enumerate(zip(sets, results), 1):
        loaded = set(as_list(result.get("loaded")))
        extra, missing = sorted(loaded - set(wanted)), sorted(set(wanted) - loaded)
        count = result.get("stutter", 0)
        stutter.append(count >= STUTTER_FRAMES)
        print(f"Step {step}: {result.get('slow', '?')} long frames, last at +{result.get('lastSlow', '?')} s, "
              f"{count} unbilled ({'stutter' if stutter[-1] else 'clean'}); {len(loaded)} of {len(wanted)} addons loaded")
        if extra:
            print(f"  INVALID: loaded though switched off: {', '.join(extra)}")
        if missing:
            # Load-on-demand modules are expected here; a whole family missing is not.
            print(f"  not loaded: {', '.join(missing)}")
        for error in as_list(result.get("setErrors")):
            print(f"  switch error: {error}")

    if explicit:
        return
    code = sum(1 << bit for bit, hit in enumerate(stutter) if hit)
    print("\nFamilies (number, steps enabled):")
    for number, family in enumerate(families, 1):
        steps = [str(bit + 1) for bit in range(len(sets)) if number >> bit & 1]
        print(f"  {number:2d} {'+'.join(family)}: steps {','.join(steps)}{'  <-' if number == code else ''}")
    if code == 0:
        print("No step stuttered: the slow frames need addons from more than one family, or did not happen.")
    elif code > len(families):
        print(f"Pattern {code} matches no family: more than one family is involved.")
    else:
        print(f"Pattern {code}: {'+'.join(families[code - 1])}. Confirm with a run of that family alone.")


def run_apitest(args, run_id: str) -> None:
    write_control(run_id, True, apitest=args.apitest)
    print(f"API test {run_id}: /reload, then click Reload three times.", flush=True)
    deadline = time.monotonic() + args.timeout
    while time.monotonic() < deadline:
        test = (read_db() or {}).get("apitest") or {}
        if test.get("id") == run_id and test.get("afterOn"):
            break
        time.sleep(5)
    else:
        raise SystemExit(f"No finished API test {run_id} after {args.timeout} s.")
    write_control()
    forms = ["name", "guid", "none"]
    print("Form, canary: loaded before / after off / after on")
    for form, canary in zip(forms, args.apitest):
        row = [str((test.get(phase) or {}).get(form)) for phase in ("before", "afterOff", "afterOn")]
        works = row == ["True", "False", "True"]
        print(f"  {form}, {canary}: {' / '.join(row)}{'  <- works' if works else ''}")
    for call in as_list(test.get("calls")):
        print(f"  {call}")


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    cli.add_argument("--targets", nargs="+", default=[], help="addons to watch (default: as saved in game)")
    cli.add_argument("--focus", nargs="+", default=[], help="function names to time inside")
    cli.add_argument("--stub", nargs="+", default=[], help='target methods to replace with no-ops, e.g. "AccWideUIAceAddon:OnEnable"')
    cli.add_argument("--census", action="store_true", help="on long frames, record every addon the profiler billed")
    cli.add_argument("--plan", type=Path, help="JSON list of addon families (lists of addon names) to bisect")
    cli.add_argument("--apitest", nargs=3, metavar="ADDON", help="find which character form switches addons, one canary per form (name, GUID, none)")
    cli.add_argument("--census-ms", type=float, help="shortest frame the census records (default 28)")
    cli.add_argument("--window", type=float, nargs=2, metavar=("FROM", "TO"),
                     help="seconds after login in which a plan counts long frames (default 5 25)")
    cli.add_argument("--seconds", type=int, default=40, help="length of the run before the game asks for /reload")
    cli.add_argument("--timeout", type=int, default=600, help="seconds to wait for each result")
    cli.add_argument("--keep-watching", action="store_true", help="leave watch mode on afterwards")
    cli.add_argument("--json", type=Path, help="also write the whole FuncProbeDB to this file")
    cli.add_argument("--top", type=int, default=25, help="stats rows to print per addon")
    cli.add_argument("--stop", action="store_true", help="only turn watch mode off")
    args = cli.parse_args()

    if args.stop:
        write_control()
        print("Watch mode off.")
        return

    run_id = datetime.now().strftime("%Y%m%d-%H%M%S")
    if args.plan:
        run_plan(args, run_id)
        return
    if args.apitest:
        run_apitest(args, run_id)
        return

    write_control(run_id, True, args.seconds, args.targets, args.focus, args.stub, args.census)
    print(f"Run {run_id} requested: /reload to start it, and click Reload when the game shows it.")
    db = wait_for(run_id, args.timeout)
    if not args.keep_watching:
        write_control()
    if args.json:
        args.json.write_text(json.dumps(db, ensure_ascii=False, indent=1))
    print(summary(db, args.top))


if __name__ == "__main__":
    sys.exit(main())
