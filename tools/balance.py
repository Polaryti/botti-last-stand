#!/usr/bin/env python3
"""Measure every class and profession with tests/trial.gd, and set them side by side.

  python3 tools/balance.py run --godot godot --out nights.jsonl [--part early|late] [--seeds 4] [--jobs 2] [--only ranger,monk:2]
  python3 tools/balance.py show nights.jsonl [before.jsonl]

early: from the first minute, level 1, four minutes: what the class itself is worth.
late:  from the sixth minute, level 10, a little over three: what each profession is worth.
A row says how many times it fell and how many it brought down in ten minutes, and its worth: kills per ten
minutes over 100, less half a point a fall, against the mean of all (100)."""
import argparse, json, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SPECS = {"ascendant": 4}
PARTS = {"early": (0, 1, 240), "late": (360, 10, 200)}


def classes():
    text = (ROOT / "scripts/class_defs.gd").read_text()
    out = []
    for name, body in re.findall(r'^\t"(\w+)": (\{.*?)(?=^\t"\w+": \{|^\})', text, re.S | re.M):
        if '"no_bots": true' in body or '"disabled": true' in body:
            continue
        out.append(name)
    return out


def one(godot, cls, spec, seed, part, extra):
    start, level, secs = PARTS[part]
    home = f"/tmp/xdg_trial_{cls}_{spec}_{seed}_{part}"
    # Each hosts a match: apart from one another, or the second finds the port taken and has no bot.
    apart = ["unshare", "-n"] if shutil.which("unshare") else []
    cmd = apart + [godot, "--headless", "--path", str(ROOT), "--fixed-fps", "60", "res://tests/trial.tscn", "--",
           f"class={cls}", f"spec={spec}", f"seed={seed}", f"from={start}", f"level={level}", f"secs={secs}", *extra]
    try:
        done = subprocess.run(cmd, capture_output=True, text=True, timeout=1500, stdin=subprocess.DEVNULL, env={"XDG_DATA_HOME": home, "PATH": "/usr/local/bin:/usr/bin:/bin", "HOME": home})
    except subprocess.TimeoutExpired:
        return []
    finally:
        subprocess.run(["rm", "-rf", home])
    found = []
    for line in done.stdout.splitlines():
        if line.startswith("TRIAL "):
            row = json.loads(line[6:])
            row.update(part=part, secs=secs, slot=spec)
            found.append(row)
        elif "SCRIPT ERROR" in line:
            print(cls, spec, seed, line, file=sys.stderr)
    if not found:
        print("nothing from", cls, spec, seed, part, file=sys.stderr)
    return found


def run(a):
    jobs, have = [], set()
    if Path(a.out).exists(): # go on where it was left
        have = {(r["class"], r["slot"], r["seed"], r["part"]) for r in map(json.loads, open(a.out))}
    for part in ([a.part] if a.part else list(PARTS)):
        for seed in range(a.first, a.first + a.seeds):
            for cls in classes():
                for spec in ([0] if part == "early" or cls == "magitechian" else range(SPECS.get(cls, 3))):
                    if a.only and cls not in a.only.split(",") and f"{cls}:{spec}" not in a.only.split(","):
                        continue
                    if (cls, spec, seed, part) not in have:
                        jobs.append((cls, spec, seed, part))
    with ThreadPoolExecutor(a.jobs) as pool, open(a.out, "a") as out:
        for rows in pool.map(lambda j: one(a.godot, *j, a.extra or []), jobs):
            for row in rows:
                out.write(json.dumps(row) + "\n")
            out.flush()


def table(path):
    by = {}
    for line in open(path):
        r = json.loads(line)
        by.setdefault((r["part"], r["class"], r["spec"] if r["part"] == "late" else ""), []).append(r)
    out = {}
    for key, rows in by.items():
        t = sum(r["secs"] for r in rows) / 600.0
        kills, falls = sum(r["kills"] for r in rows) / t, sum(r["falls"] for r in rows) / t
        out[key] = dict(n=len(rows), kills=kills, falls=falls, taken=sum(r["taken"] for r in rows) / t, healed=sum(r["healed"] for r in rows) / t, raw=kills - 12.0 * falls)
    for part in PARTS:
        keys = [k for k in out if k[0] == part]
        if keys:
            mean = sum(out[k]["raw"] for k in keys) / len(keys)
            for k in keys:
                out[k]["worth"] = 100.0 * out[k]["raw"] / mean if mean > 0 else 0.0
    return out


def show(a):
    now, was = table(a.now), table(a.was) if a.was else {}
    for part in PARTS:
        keys = sorted((k for k in now if k[0] == part), key=lambda k: now[k]["worth"])
        if not keys:
            continue
        print(f"\n{part}: worth | kills and falls in ten minutes | damage taken, healed | nights")
        for k in keys:
            d = now[k]
            line = f"{k[1]:13} {k[2]:17} {d['worth']:5.0f} | {d['kills']:5.0f} {d['falls']:5.1f} | {d['taken']:6.0f} {d['healed']:6.0f} | {d['n']}"
            if k in was:
                line += f"   was {was[k]['worth']:4.0f} | {was[k]['kills']:5.0f} {was[k]['falls']:5.1f}"
            print(line)


p = argparse.ArgumentParser()
sub = p.add_subparsers(dest="do", required=True)
r = sub.add_parser("run")
r.add_argument("--godot", default="godot"); r.add_argument("--out", required=True); r.add_argument("--part", choices=list(PARTS)); r.add_argument("--seeds", type=int, default=4)
r.add_argument("--first", type=int, default=1); r.add_argument("--jobs", type=int, default=2); r.add_argument("--only"); r.add_argument("extra", nargs="*")
s = sub.add_parser("show"); s.add_argument("now"); s.add_argument("was", nargs="?")
a = p.parse_args()
(run if a.do == "run" else show)(a)
