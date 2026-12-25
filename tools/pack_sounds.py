#!/usr/bin/env python3
"""Make assets/sounds/effects.res, the effects the phone plays, from the .ogg originals beside it.

    python3 tools/pack_sounds.py --godot <godot>

Run it after making or changing any sound in assets/sounds (scripts/sound_pack.gd says why). It needs ffmpeg.
The features suite says when it was forgotten. Loops and music (assets/music) are not in it.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOUNDS = ROOT / "assets/sounds"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        for ogg in sorted(SOUNDS.glob("*.ogg")):
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(ogg), "-c:a", "pcm_s16le", f"{folder}/{ogg.stem}.wav"], check=True)
        run = subprocess.run([args.godot, "--headless", "--path", str(ROOT), "res://tools/sounds/pack.tscn", "--", folder],
                             capture_output=True, text=True, env=dict(os.environ, XDG_DATA_HOME=folder), timeout=600)
    lines = [line for line in (run.stdout + run.stderr).splitlines() if line.startswith("PACK")]
    print("\n".join(lines) or run.stdout[-2000:] + run.stderr[-2000:])
    if run.returncode or not lines or "NOT SAVED" in lines[-1]:
        sys.exit(1)


if __name__ == "__main__":
    main()
