#!/usr/bin/env python3
"""Paints the picture of each place (assets/places/<place>.webp) from the map itself: tests/place_shots.tscn takes
its colours and its depths from a chosen spot, and this makes a painting of them. The loading screen, the game room and
every card a map is chosen by show it, so it has to look like the place.

  python3 tools/place_pictures.py --godot <godot> [place ...]    takes the views and paints them (all, if none is named)
  python3 tools/place_pictures.py --paint <folder> [place ...]   paints views taken before

What it does, in order: a sky of its own behind the far things, the air thicker with distance, light that spills from
what glows and falls in shafts from the moon, and then brushes: an anisotropic Kuwahara filter, which lays flat strokes
along the shapes as a gouache does, larger in the distance than close by, over a drawn line where one thing ends and
another begins, on paper with a grain."""
import argparse, os, subprocess, sys, tempfile
from pathlib import Path
import cv2
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "places"
SIZE = (1600, 720)

# top and low of the sky, the light in it and where (0..1, and how large), how thick the air is and its colour, how
# clouded, and what the whole leans to: [contrast, saturation]. "sky": False keeps the map's own.
DEFAULT = {"top": (10, 16, 40), "low": (62, 84, 130), "sun": (246, 236, 206), "at": (0.76, 0.2), "size": 0.05, "air": 0.55, "air_far": 190.0,
           "cloud": 0.55, "grade": (1.12, 1.12), "sky": True, "shafts": 0.2, "tint": 0.3, "gain": 1.0, "seed": 1}
LOOKS = {
    "village": {"seed": 3},
    "fort": {"top": (26, 16, 40), "low": (190, 92, 58), "sun": (255, 196, 120), "at": (0.2, 0.42), "size": 0.0, "cloud": 0.75, "seed": 5, "shafts": 0.3},
    "mists": {"top": (12, 8, 40), "low": (84, 60, 150), "sun": (190, 150, 255), "at": (0.62, 0.24), "size": 0.0, "cloud": 0.9, "air": 0.72, "air_far": 120.0, "seed": 8, "shafts": 0.3},
    "mesenlla": {"top": (58, 34, 96), "low": (246, 146, 96), "sun": (255, 214, 150), "at": (0.3, 0.3), "size": 0.0, "cloud": 0.7, "air_far": 210.0, "seed": 12, "shafts": 0.35, "grade": (1.12, 1.06)},
    "bastion": {"top": (34, 26, 84), "low": (212, 134, 150), "sun": (180, 240, 255), "at": (0.5, 0.22), "size": 0.0, "cloud": 0.7, "seed": 15},
    "vael": {"top": (6, 20, 34), "low": (74, 124, 128), "sun": (226, 240, 214), "at": (0.3, 0.17), "size": 0.034, "cloud": 0.75, "air": 0.72, "air_far": 150.0, "seed": 17},
    "fontanova": {"top": (18, 14, 50), "low": (196, 112, 118), "sun": (255, 222, 146), "at": (0.66, 0.26), "size": 0.085, "cloud": 0.5, "seed": 21, "shafts": 0.3},
    "thalys": {"top": (20, 30, 78), "low": (246, 176, 104), "sun": (255, 226, 160), "at": (0.24, 0.24), "size": 0.0, "cloud": 0.6, "seed": 24, "shafts": 0.4, "grade": (1.1, 1.0)},
    "selvaria": {"top": (6, 20, 24), "low": (70, 128, 104), "sun": (236, 250, 214), "at": (0.76, 0.18), "size": 0.045, "cloud": 0.4, "air": 0.7, "air_far": 90.0, "seed": 27, "shafts": 0.22},
    "campanara": {"top": (18, 12, 30), "low": (190, 96, 50), "sun": (255, 190, 110), "at": (0.24, 0.4), "size": 0.0, "cloud": 0.85, "seed": 30, "shafts": 0.3},
    "astravale": {"top": (36, 96, 176), "low": (214, 226, 232), "sun": (255, 244, 212), "at": (0.5, 0.16), "size": 0.0, "cloud": 0.8, "air": 0.5, "air_far": 260.0, "seed": 33, "shafts": 0.3, "tint": 0.12},
    "gelmar": {"sky": False, "low": (74, 128, 168), "sun": (150, 255, 220), "at": (0.5, 0.1), "size": 0.0, "air": 0.5, "seed": 36, "shafts": 0.0},
    "alhora": {"top": (22, 20, 66), "low": (232, 140, 86), "sun": (255, 224, 160), "at": (0.24, 0.22), "size": 0.05, "cloud": 0.4, "air": 0.45, "seed": 39, "shafts": 0.3},
    "rodamon": {"top": (18, 24, 66), "low": (226, 138, 104), "sun": (255, 222, 170), "at": (0.62, 0.3), "size": 0.07, "cloud": 0.6, "air": 0.6, "air_far": 170.0, "seed": 42, "shafts": 0.35, "tint": 0.2},
    "endins": {"sky": False, "low": (150, 150, 110), "sun": (255, 232, 160), "at": (0.5, 0.1), "size": 0.0, "air": 0.3, "air_far": 260.0, "seed": 45, "shafts": 0.45, "tint": 0.1},
    "tornada": {"sky": False, "low": (150, 78, 60), "sun": (255, 190, 110), "at": (0.49, 0.32), "size": 0.0, "air": 0.42, "air_far": 260.0, "seed": 51, "shafts": 0.25, "tint": 0.2},
    "titella": {"top": (10, 6, 26), "low": (92, 40, 66), "sun": (255, 214, 150), "at": (0.62, 0.12), "size": 0.045, "cloud": 0.6, "air": 0.4, "air_far": 90.0, "seed": 48, "shafts": 0.5},
}


def look(place):
    d = dict(DEFAULT)
    d.update(LOOKS.get(place, {}))
    return d


def rgb(c):
    return np.array(c[::-1], np.float32) / 255.0  # (OpenCV keeps blue first)


def noise(w, h, scale, seed, octaves=5):
    r = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for k in range(octaves):
        n = max(2, int(scale * 2 ** k))
        grid = r.random((max(2, int(n * h / w * 2.2)) + 1, n + 1)).astype(np.float32)
        out += cv2.resize(grid, (w, h), interpolation=cv2.INTER_CUBIC) * amp
        total += amp
        amp *= 0.52
    return out / total


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def sky(w, h, d):
    """A painted sky: from its high colour to its low one, a light in it, and clouds the light catches."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    v = np.clip(y / (h * 0.68), 0, 1)
    top, low, sun = rgb(d["top"]), rgb(d["low"]), rgb(d["sun"])
    out = top + (low - top) * (v ** 1.25)[..., None]
    sx, sy = d["at"][0] * w, d["at"][1] * h
    away = np.sqrt((x - sx) ** 2 + (y - sy) ** 2) / h
    out += sun * (0.42 * np.exp(-away * 3.4) + 0.3 * np.exp(-away * 11.0))[..., None]
    if d["size"] > 0:
        disc = smooth(d["size"], d["size"] * 0.93, away)
        face = 0.9 + 0.1 * noise(w, h, 40, d["seed"] + 9, 3)
        out = out * (1 - disc[..., None]) + (np.minimum(sun * 1.12, 1.0) * face[..., None]) * disc[..., None]
    if d["cloud"] > 0:
        n = noise(w, h, 5, d["seed"], 6)
        m = noise(w, h, 9, d["seed"] + 3, 5)
        stretch = cv2.resize(n[: h // 2], (w, h), interpolation=cv2.INTER_CUBIC)
        c = smooth(0.5, 0.74, stretch * 0.7 + m * 0.3 + 0.06 * v) * d["cloud"]
        lit = np.clip(stretch - np.roll(np.roll(stretch, 9, 0), int(np.sign(sx - w / 2) * -9), 1), -0.1, 0.1) * 5 + 0.5
        body = low * 0.72 + (sun * 0.75 + low * 0.35 - low * 0.72) * (lit * np.exp(-away * 1.3) + 0.18 * lit)[..., None]
        out = out * (1 - c[..., None]) + body * c[..., None]
    r = np.random.default_rng(d["seed"] + 5)
    stars = np.zeros((h, w), np.float32)
    dark = 1.0 - float(low.mean())
    for _ in range(int(240 * max(0.0, dark - 0.35))):
        px, py = int(r.random() * w), int((r.random() ** 1.6) * h * 0.55)
        stars[py, px] = r.random() * 1.4
    stars = cv2.GaussianBlur(stars, (0, 0), 1.1) * 7
    out += (stars * (1 - np.clip(v * 1.4, 0, 1)))[..., None]
    return np.clip(out, 0, 1)


def kuwahara(img, radius, sectors=8, sharp=9.0):
    """Anisotropic: the strokes lie along the shapes."""
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    gx, gy = cv2.Sobel(g, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(g, cv2.CV_32F, 0, 1, ksize=3)
    s = 3.2
    e, f, k = (cv2.GaussianBlur(a, (0, 0), s) for a in (gx * gx, gy * gy, gx * gy))
    angle = 0.5 * np.arctan2(2 * k, e - f) + np.pi / 2  # along the shape
    root = np.sqrt((e - f) ** 2 + 4 * k * k)
    aniso = np.where(e + f > 1e-6, root / (e + f + 1e-6), 0.0)
    h, w = g.shape
    turns = 8
    best = np.zeros_like(img)
    done = np.zeros((h, w), np.float32)
    size = int(radius * 1.8) * 2 + 1
    yy, xx = np.mgrid[-(size // 2):size // 2 + 1, -(size // 2):size // 2 + 1].astype(np.float32)
    sq = img * img
    for t in range(turns):  # each way a stroke may lie, blended by how near the shape's own way is to it
        a = np.pi * t / turns
        diff = np.abs((angle - a + np.pi / 2) % np.pi - np.pi / 2)
        weight = np.clip(1.0 - diff / (np.pi / turns), 0, 1)
        if weight.max() <= 0:
            continue
        u = (xx * np.cos(a) + yy * np.sin(a)) / 1.7
        v = (-xx * np.sin(a) + yy * np.cos(a)) * 1.25
        rad = np.sqrt(u * u + v * v)
        phi = np.arctan2(v, u)
        tops = np.zeros_like(img)
        sums = np.zeros((h, w), np.float32)
        for i in range(sectors):
            c = 2 * np.pi * i / sectors
            d = np.abs((phi - c + np.pi) % (2 * np.pi) - np.pi)
            kern = np.exp(-(rad / (radius * 0.55)) ** 2 * 0.5) * (rad <= radius) * np.exp(-(d / (np.pi / sectors)) ** 2 * 1.3)
            kern = (kern / kern.sum()).astype(np.float32)
            mean = cv2.filter2D(img, -1, kern, borderType=cv2.BORDER_REFLECT)
            var = np.maximum(cv2.filter2D(sq, -1, kern, borderType=cv2.BORDER_REFLECT) - mean * mean, 0).sum(2)
            wt = 1.0 / (1.0 + (255.0 * np.sqrt(var)) ** (sharp * 0.5) * 0.02)
            tops += mean * wt[..., None]
            sums += wt
        best += tops / sums[..., None] * weight[..., None]
        done += weight
    out = best / np.maximum(done, 1e-3)[..., None]
    calm = np.clip(1 - aniso, 0, 1)[..., None] * 0.15
    return (out * (1 - calm) + cv2.GaussianBlur(out, (0, 0), 1.2) * calm).astype(np.float32)


def paint(place, folder):
    d = look(place)
    col = cv2.imread(str(Path(folder) / f"{place}_colour.png")).astype(np.float32) / 255.0
    dep = cv2.imread(str(Path(folder) / f"{place}_depth.png")).astype(np.float32)
    k = np.round(dep[..., 2]) + dep[..., 1] / 255.0
    metres = (k / 255.0) ** 2 * 420.0
    far = metres > 415.0
    h, w = far.shape
    gap = cv2.GaussianBlur(far.astype(np.float32), (0, 0), 0.9)[..., None]
    img = np.clip(col * d["gain"], 0, 1)
    back = sky(w, h, d)
    if d["sky"]:
        img = img * (1 - gap) + back * gap
    # The dark that gathers in corners and under eaves, and behind whatever stands before something further off.
    s = np.sqrt(np.minimum(metres, 420.0) / 420.0).astype(np.float32)
    shade = np.zeros((h, w), np.float32)
    for r, k in ((6, 0.5), (22, 0.7), (60, 0.6)):
        behind = np.clip((s - cv2.GaussianBlur(s, (0, 0), r)) / (0.02 + s * 0.22), 0, 1)
        shade += behind * k
    img = img * (1 - np.clip(shade * 0.62, 0, 0.72) * (1 - far))[..., None]
    # The air: what is far goes to the colour of the sky behind it.
    low = rgb(d["low"])
    thick = (1 - np.exp(-metres / d["air_far"])) * d["air"]
    if d["sky"]:
        thick = np.where(far, 0, thick)
    bank = noise(w, h, 4, d["seed"] + 21, 5)
    thick = np.clip(thick * (0.75 + 0.6 * bank), 0, 0.92)
    toward = np.exp(-np.abs(np.mgrid[0:h, 0:w][1] / w - d["at"][0]) * 2.0)[..., None]
    haze = low * 1.02 + rgb(d["sun"]) * 0.22 * toward
    img = img * (1 - thick[..., None]) + haze * thick[..., None]
    # One light for all of it: colours lean to the night they stand in, the darker the more; and no wall is one flat tone.
    lum = cv2.cvtColor(np.clip(img, 0, 1).astype(np.float32), cv2.COLOR_BGR2GRAY)
    warm = smooth(0.05, 0.3, img[..., 2] - img[..., 0]) * smooth(0.35, 0.8, img.max(2))
    lean = (d["tint"] * (1 - 0.45 * smooth(0.1, 0.8, lum)) * (1 - warm) * (1 - gap[..., 0]))[..., None]
    hue = low / max(1e-3, float(low.mean()))
    img = img * (1 - lean) + (lum[..., None] * hue) * lean
    patches = noise(w, h, 7, d["seed"] + 31, 4) - 0.5
    img = img * (1 + patches[..., None] * np.array([0.10, 0.26, 0.34], np.float32) * (1 - gap))
    # Light spills from what glows.
    lum = img.max(2)
    glow = img * smooth(0.72, 0.98, lum)[..., None] * (1 - gap * 0.8)
    small = cv2.resize(glow, (w // 4, h // 4), interpolation=cv2.INTER_AREA)
    spill = sum(cv2.GaussianBlur(small, (0, 0), s) * a for s, a in ((3, 0.5), (9, 0.45), (26, 0.4)))
    img = 1 - (1 - np.clip(img, 0, 1)) * (1 - np.clip(cv2.resize(spill, (w, h)), 0, 1) * 0.75)
    # Shafts, from the light in the sky.
    if d["shafts"] > 0:
        y, x = np.mgrid[0:h, 0:w].astype(np.float32)
        sx, sy = d["at"][0] * w, d["at"][1] * h
        a = np.arctan2(y - sy, x - sx)
        r = np.random.default_rng(d["seed"] + 40)
        beams = cv2.GaussianBlur(np.tile(r.random((1, 220)).astype(np.float32), (9, 1)), (0, 0), 3.4)[4]
        beams = (beams - beams.min()) / (np.ptp(beams) + 1e-6)
        at = ((a + np.pi) / (2 * np.pi) * 219).astype(int)
        ray = smooth(0.35, 0.95, beams[np.clip(at, 0, 219)])
        reach = np.sqrt((x - sx) ** 2 + (y - sy) ** 2) / h
        ray = cv2.GaussianBlur((ray * np.exp(-reach * 1.25) * smooth(0.02, 0.2, reach)).astype(np.float32), (0, 0), 7)
        img = 1 - (1 - img) * (1 - rgb(d["sun"]) * (ray * d["shafts"])[..., None])
    img = np.clip(img, 0, 1).astype(np.float32)
    # A hand is not a ruler.
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wob = [(noise(w, h, 26, d["seed"] + 70 + i, 3) - 0.5) * 5.0 for i in (0, 1)]
    img = cv2.remap(img, xx + wob[0], yy + wob[1], cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    metres = cv2.remap(metres.astype(np.float32), xx + wob[0], yy + wob[1], cv2.INTER_NEAREST, borderMode=cv2.BORDER_REFLECT)
    far = metres > 415.0
    # The brushes: broad behind, fine in front.
    fine, broad = kuwahara(img, 6), kuwahara(cv2.GaussianBlur(img, (0, 0), 1.4), 12)
    mix = np.clip(smooth(30.0, 150.0, metres) * 0.75 + 0.12, 0, 1)[..., None]
    mix = np.where(far[..., None], 0.9, mix)
    out = fine * (1 - mix) + broad * mix
    # A line, where one thing ends and another begins: soft, and darker than what it borders.
    s = np.sqrt(metres / 420.0).astype(np.float32)
    lap = np.abs(cv2.Laplacian(cv2.GaussianBlur(s, (0, 0), 0.8), cv2.CV_32F, ksize=3)) / (0.012 + s * 0.05)
    g = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    edge = np.abs(cv2.GaussianBlur(g, (0, 0), 1.0) - cv2.GaussianBlur(g, (0, 0), 2.2)) * 5.0
    line = np.clip(smooth(0.25, 1.1, lap) * 0.7 + smooth(0.16, 0.5, edge) * 0.35, 0, 1) * np.exp(-metres / 170.0)
    line = cv2.GaussianBlur(line.astype(np.float32), (0, 0), 0.7)
    out *= 1 - 0.46 * line[..., None]
    # Dry strokes: colour that is not quite even.
    bristle = noise(w, h, 150, d["seed"] + 60, 3)
    slant = cv2.filter2D(bristle, -1, np.diag(np.ones(25, np.float32)) / 25.0)
    level = cv2.blur(bristle, (41, 3))
    ground = smooth(0.0, 0.6, cv2.GaussianBlur(np.gradient(np.sqrt(metres), axis=0).astype(np.float32), (0, 0), 9) * -40)
    strokes = (slant * (1 - ground) + level * ground - 0.5)
    out *= 1 + (0.34 * (1 - 0.6 * far.astype(np.float32)) * strokes)[..., None]
    # The whole.
    contrast, vivid = d["grade"]
    grey = cv2.cvtColor(np.clip(out, 0, 1).astype(np.float32), cv2.COLOR_BGR2GRAY)[..., None]
    out = grey + (out - grey) * vivid
    out = np.clip(out, 0, 1)
    out = out + (contrast - 1) * (out - out * out) * (2 * out - 0.85)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    rim = np.sqrt(((x / w - 0.5) * 1.05) ** 2 + ((y / h - 0.52) * 1.1) ** 2)
    out *= (1 - 0.42 * smooth(0.36, 0.78, rim))[..., None]
    out = cv2.resize(np.clip(out, 0, 1).astype(np.float32), SIZE, interpolation=cv2.INTER_AREA)
    paper = noise(SIZE[0], SIZE[1], 420, 77, 2) - 0.5
    out = np.clip(out * (1 + 0.07 * paper[..., None]), 0, 1)
    OUT.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(OUT / f"{place}.webp"), (out * 255 + 0.5).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 84])
    print(f"{place}: {(OUT / f'{place}.webp').stat().st_size // 1024} KB")


def places():
    import re
    text = (ROOT / "scripts" / "places.gd").read_text()
    return re.findall(r'"([a-z_]+)"', re.search(r"const ORDER := \[(.*?)\]", text).group(1))


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--godot")
    a.add_argument("--paint")
    a.add_argument("places", nargs="*")
    o = a.parse_args()
    which = o.places or places()
    folder = o.paint or tempfile.mkdtemp()
    if not o.paint:
        if not o.godot:
            sys.exit("give --godot, or --paint a folder of views")
        env = dict(os.environ, LIBGL_ALWAYS_SOFTWARE="1")
        for p in which:  # (a run each: a map lets go of everything only at the end)
            subprocess.run(["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24", o.godot, "--path", str(ROOT), "--rendering-driver", "opengl3",
                            "--resolution", "1920x864", "res://tests/place_shots.tscn", "--", folder, p], check=True, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for p in which:
        paint(p, folder)


if __name__ == "__main__":
    main()
