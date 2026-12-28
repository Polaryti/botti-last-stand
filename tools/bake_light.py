#!/usr/bin/env python3
"""Bake the light of the maps: the moon's shadows and the dark of corners (scripts/light_bake.gd).

    python3 tools/bake_light.py --godot <godot> [map ...]

Run it after moving anything on a map; the features suite says which maps need it. It needs gcc and takes
a minute or two for each map. No map named: all of them.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MAPS = ["village", "fort", "mists", "mesenlla", "bastion", "vael", "lantern_road", "fontanova", "thalys", "selvaria", "campanara", "astravale", "gelmar", "alhora", "alhora_then", "rodamon", "endins", "titella", "tornada"]


def godot(binary: str, folder: str, step: str, name: str) -> None:
    env = dict(os.environ, XDG_DATA_HOME=folder)
    run = subprocess.run([binary, "--headless", "--path", str(ROOT), "res://tools/light/dump_map.tscn", "--", step, f"res://maps/{name}.tscn", folder],
                         capture_output=True, text=True, env=env, timeout=900)
    lines = [l for l in run.stdout.splitlines() if l.startswith(("DUMPED", "KEPT"))]
    if not lines:
        sys.exit(f"{name}: {step} failed\n{run.stdout[-2000:]}\n{run.stderr[-2000:]}")
    print(lines[0], flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("maps", nargs="*", default=MAPS)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        baker = f"{folder}/bake"
        subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", str(ROOT / "tools/light/bake.c"), "-o", baker, "-lm"], check=True)
        for name in [n for m in args.maps for n in (["alhora", "alhora_then"] if m == "alhora" and args.maps is not MAPS else [m])]:
            godot(args.godot, folder, "dump", name)
            subprocess.run([baker, f"{folder}/in.bin", f"{folder}/out.bin"], check=True)
            godot(args.godot, folder, "keep", name)


if __name__ == "__main__":
    main()
