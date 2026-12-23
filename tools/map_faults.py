#!/usr/bin/env python3
"""Find what looks wrong on a map: faces that flicker through one another, and things that hang in the air.

    python3 tools/map_faults.py --godot <godot> [--all] [map ...]

Every face of the map as it is played is written out (tools/faults/dump_faces.gd) and looked at by
tools/faults/faults.cpp. It takes seconds a map and needs g++. --all lists each fault with its place; without it,
the count against what the map is known to have (tools/faults/known.txt), and more than that fails.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KNOWN = ROOT / "tools/faults/known.txt"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--keep", help="a folder to keep the lists in")
    parser.add_argument("maps", nargs="*")
    args = parser.parse_args()
    known = {l.split()[0]: tuple(map(int, l.split()[1:3])) for l in KNOWN.read_text().splitlines() if l.strip() and l[0] != "#"} if KNOWN.exists() else {}
    bad = False
    with tempfile.TemporaryDirectory() as folder:
        finder = f"{folder}/faults"
        subprocess.run(["g++", "-O3", str(ROOT / "tools/faults/faults.cpp"), "-o", finder], check=True)
        for name in args.maps or list(known):
            env = dict(os.environ, XDG_DATA_HOME=folder)
            run = subprocess.run([args.godot, "--headless", "--path", str(ROOT), "res://tools/faults/dump_faces.tscn", "--", f"res://maps/{name}.tscn", f"{folder}/faces"],
                                 capture_output=True, text=True, env=env, timeout=600)
            if "DUMPED" not in run.stdout:
                sys.exit(f"{name}: nothing written\n{run.stdout[-2000:]}\n{run.stderr[-2000:]}")
            told = subprocess.run([finder, f"{folder}/faces"], capture_output=True, text=True, check=True).stdout
            if args.keep:
                os.makedirs(args.keep, exist_ok=True)
                Path(args.keep, f"{name}.faults").write_text(told)
            shimmer, floats = (int(next(l for l in told.splitlines() if l.startswith(w)).split()[1]) for w in ("SHIMMER", "FLOATS"))
            most = known.get(name, (0, 0))
            worse = shimmer > most[0] or floats > most[1]
            bad |= worse
            print(f"{name}: {shimmer} places shimmer (known {most[0]}), {floats} things hang in the air (known {most[1]}){'  WORSE' if worse else ''}", flush=True)
            if args.all or worse and not args.keep:
                print("\n".join(l for l in told.splitlines() if l.startswith(("  shimmer", "  floats"))))
    sys.exit(bad)


if __name__ == "__main__":
    main()
