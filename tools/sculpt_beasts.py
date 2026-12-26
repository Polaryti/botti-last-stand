#!/usr/bin/env python3
"""The Ferrals' bodies (tools/beasts/*.py): sculpted, coloured and tied to their bones here, then made the game's meshes.
  python3 tools/sculpt_beasts.py --godot <godot> [<id> ...]      -> assets/beasts/<id>.res
Needs numpy, scikit-image and fast-simplification. What it makes is committed: only whoever changes a body runs it."""
import argparse, importlib, os, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "beasts"))
ALL = {"hyena_grenadier": "hyena", "boar_bulwark": "boar", "ox_breacher": "ox", "hare_marksman": "hare", "badger_engineer": "badger", "weasel_sapper": "weasel", "wolf_reaver": "wolf", "quartermistress": "bear", "marshal_karrag": "rhino", "land_crawler": "crawler", "iron_rook": "rook"}
if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--godot", default="godot"); a.add_argument("ids", nargs="*"); a = a.parse_args()
    out = os.path.join(tempfile.gettempdir(), "beasts"); os.makedirs(out, exist_ok=True)
    for i in a.ids or ALL: importlib.import_module(ALL[i]).make().bake(out)
    r = subprocess.run([a.godot, "--headless", "--path", os.path.dirname(HERE), "--script", "res://tools/beasts/bake_beasts.gd", "--", out] + (a.ids or list(ALL)), capture_output=True, text=True)
    bad = [l for l in (r.stdout + r.stderr).splitlines() if "ERROR" in l or "BEAST" in l]; print("\n".join(bad)); sys.exit(r.returncode)
