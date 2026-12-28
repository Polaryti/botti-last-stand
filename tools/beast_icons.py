#!/usr/bin/env python3
"""The Ferrals' icons: their own sculpted faces (tests/beast_portraits), cut out and ringed with the house's dark line.
  python3 tools/beast_icons.py --godot <godot>       -> assets/icons/<id>.png
Run it after a body changes (tools/sculpt_beasts.py). Needs xvfb-run, numpy and opencv."""
import argparse, glob, os, subprocess, tempfile
import cv2
import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INK = np.array([28, 20, 18], np.float32)  # b, g, r: the outline of every icon of the house


def icon(path, out):
    im = cv2.imread(path, cv2.IMREAD_UNCHANGED).astype(np.float32); a = im[..., 3] / 255.0; c = im[..., :3] / np.maximum(a, .02)[..., None]
    n = im.shape[0]; yy, xx = np.mgrid[0:n, 0:n]; far = np.hypot(xx - n / 2 + .5, yy - n / 2 + .5) / (n / 2)
    a = a * np.clip((0.97 - far) / 0.02, 0, 1)  # what runs past the disc ends with it
    grey = c.mean(2, keepdims=True); c = np.clip(grey + (c - grey) * 1.22, 0, 255); c = np.clip(255 * (c / 255) ** .86 * 1.05, 0, 255)
    fat = cv2.dilate((a > .5).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (27, 27))).astype(np.float32); fat = cv2.GaussianBlur(fat, (0, 0), 1.6)
    whole = np.maximum(fat, a); rgb = INK * (1 - a[..., None]) + c * a[..., None]
    big = np.dstack([rgb * whole[..., None], whole * 255]); small = cv2.resize(big, (160, 160), interpolation=cv2.INTER_AREA); al = small[..., 3:] / 255
    small[..., :3] = small[..., :3] / np.maximum(al, .004); cv2.imwrite(out, np.clip(small, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    p = argparse.ArgumentParser(); p.add_argument("--godot", default="godot"); a = p.parse_args()
    out = tempfile.mkdtemp(); env = dict(os.environ, OUT=out, LIBGL_ALWAYS_SOFTWARE="1")
    subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", a.godot, "--path", HERE, "--rendering-driver", "opengl3", "res://tests/beast_portraits.tscn"], env=env, check=True, timeout=300, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for f in sorted(glob.glob(out + "/*.png")): icon(f, os.path.join(HERE, "assets", "icons", os.path.basename(f))); print(os.path.basename(f))
