#!/usr/bin/env python3
"""Draws assets/sprites/wall_grain.png, the grain of what is built (assets/shaders/still.gdshaderinc). Seven
pictures one under another, imported as the layers of one texture; each repeats both ways and lies round a middle
grey, so that far off, where it blurs away, a wall keeps its own colour. LowPoly says which face wears which.

    0 plaster   1 hewn stone   2 courses of blocks   3 wood   4 boards   5 shingles and tiles   6 brick

Along x is along the wall (or the wood's grain), y is up. Light falls from above, painted: a course catches it on its
upper edge and is dark under it."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

SIDE = 512
rng = np.random.default_rng(4242)
Y, X = np.mgrid[0:SIDE, 0:SIDE].astype(float)


def noise(cx: int, cy: int, octaves: int = 4, fade: float = 0.5) -> np.ndarray:
    """Soft noise that repeats, about 0 with a spread of 1; `cx` and `cy` cells across and down."""
    out = np.zeros((SIDE, SIDE))
    size = 1.0
    for _ in range(octaves):
        grid = rng.random((cy, cx))
        out += map_coordinates(grid, [Y / SIDE * cy, X / SIDE * cx], order=3, mode="grid-wrap") * size
        size *= fade
        cx, cy = min(cx * 2, SIDE), min(cy * 2, SIDE)
    return (out - out.mean()) / out.std()


def soft(a: np.ndarray, by: float) -> np.ndarray:
    return gaussian_filter(a, by, mode="wrap")


def even(a: np.ndarray) -> np.ndarray:
    """Round a middle grey, the wide drifts taken out of it so that no repeat shows."""
    a = a - soft(a, SIDE / 5) * 0.7
    return np.clip(a - a.mean() + 0.5, 0, 1)


def relief(height: np.ndarray, strength: float) -> np.ndarray:
    """Lit from above and a little from the left."""
    down = np.roll(height, -1, 0) - np.roll(height, 1, 0)
    side = np.roll(height, -1, 1) - np.roll(height, 1, 1)
    return (down * -0.8 + side * -0.3) * -strength


def cracks(many: int, long: int, wide: float) -> np.ndarray:
    """Thin wandering lines, forking now and then."""
    out = np.zeros((SIDE, SIDE))
    todo = [(rng.random() * SIDE, rng.random() * SIDE, rng.random() * 6.28, long) for _ in range(many)]
    while todo:
        x, y, turn, left = todo.pop()
        while left > 0:
            out[int(y) % SIDE, int(x) % SIDE] = 1
            turn += rng.normal(0, 0.22)
            x += np.cos(turn)
            y += np.sin(turn)
            left -= 1
            if rng.random() < 0.012 and left > 20:
                todo.append((x, y, turn + rng.choice([-1, 1]) * 0.9, left * 0.5))
    out = soft(out, wide)
    return out / out.max()


def plaster() -> np.ndarray:
    lump = noise(5, 5, 5, 0.62)
    trowel = noise(3, 22, 3, 0.5) * 0.5 + noise(20, 4, 3, 0.5) * 0.35
    fallen = noise(4, 4, 4, 0.6)
    patch = np.clip((fallen - 1.6) * 5, 0, 1) * 0.3 # where a skin of it has come away
    out = lump * 0.055 + trowel * 0.03 + relief(soft(lump, 1.2), 0.12)
    out = out * (1 - patch) + (noise(40, 40, 2) * 0.035 - 0.07) * patch + relief(soft(1 - patch, 1.5), 0.22)
    out -= cracks(3, 170, 0.8) * 0.09
    return even(out)


def hewn() -> np.ndarray:
    """Flats struck off by the chisel, each leaning its own way, and pits between them."""
    many = 90
    px, py = rng.random(many) * SIDE, rng.random(many) * SIDE
    lean = rng.normal(0, 1, (many, 2))
    tone = rng.normal(0, 1, many)
    wx, wy = X + noise(12, 12, 3) * 5, Y + noise(12, 12, 3) * 5
    best = np.full((SIDE, SIDE), 1e9)
    next_best = np.full((SIDE, SIDE), 1e9)
    face = np.zeros((SIDE, SIDE))
    for k in range(many):
        dx = (wx - px[k] + SIDE / 2) % SIDE - SIDE / 2
        dy = (wy - py[k] + SIDE / 2) % SIDE - SIDE / 2
        d = np.hypot(dx * 0.8, dy * 1.25)
        near = d < best
        next_best = np.where(near, best, np.minimum(next_best, d))
        face = np.where(near, tone[k] * 0.035 + (dx * lean[k, 0] + dy * lean[k, 1]) * 0.0011, face)
        best = np.where(near, d, best)
    ridge = np.exp(-((next_best - best) / 3.0) ** 2)
    lump = noise(9, 9, 5, 0.7)
    pits = np.clip(noise(48, 48, 2, 0.5) - 1.6, 0, 1)
    out = soft(face, 1.0) + ridge * 0.03 + lump * 0.03 + relief(soft(lump, 1.0), 0.1) - pits * 0.12
    out -= cracks(3, 130, 0.8) * 0.1
    return even(out)


def laid(rows: list, lengths: tuple, joint: float, tones: float, worn: float, offsets=None):
    """Blocks in courses: [how far each spot is from its own joint in pixels, each block's tone, its number]."""
    edges = np.cumsum([0] + rows) / sum(rows) * SIDE
    bend = noise(9, 9, 3) * worn
    away = np.zeros((SIDE, SIDE))
    tone = np.zeros((SIDE, SIDE))
    up = np.zeros((SIDE, SIDE)) # 0 at the block's top, 1 at its foot
    yy = (Y + bend) % SIDE
    for r in range(len(rows)):
        inside = (yy >= edges[r]) & (yy < edges[r + 1])
        cuts = [0.0]
        while cuts[-1] < 1.0:
            cuts.append(cuts[-1] + rng.uniform(*lengths))
        cuts = np.array(cuts) / cuts[-1] * SIDE
        shift = offsets[r] * SIDE if offsets else rng.random() * SIDE
        xx = (X + shift + np.roll(bend, 57, 1)) % SIDE
        which = np.searchsorted(cuts, xx, side="right") - 1
        own = rng.normal(0, tones, len(cuts))
        left = cuts[which]
        right = cuts[np.minimum(which + 1, len(cuts) - 1)]
        side = np.minimum(xx - left, right - xx)
        high = np.minimum(yy - edges[r], edges[r + 1] - yy)
        away = np.where(inside, np.minimum(side, high), away)
        tone = np.where(inside, own[which], tone)
        up = np.where(inside, (yy - edges[r]) / (edges[r + 1] - edges[r]), up)
    return away, tone, up


def blocks() -> np.ndarray:
    away, tone, _ = laid([52, 40, 60, 46, 38, 56, 44, 62, 42, 50], (0.13, 0.3), 3, 0.055, 1.7)
    chip = noise(22, 22, 3, 0.6) * 1.0
    solid = np.clip((away + chip - 1.1) / 2.4, 0, 1)
    height = np.clip(away / 8.0, 0, 1) ** 0.6
    grain = noise(26, 26, 4, 0.7) * 0.034 + noise(7, 7, 3) * 0.022
    out = (tone + grain + relief(soft(height, 0.9), 0.34)) * solid - 0.24 * (1 - solid)
    return even(out)


def brick() -> np.ndarray:
    rows = [1] * 24
    away, tone, _ = laid(rows, (0.119, 0.131), 2, 0.075, 0.7, [0.0625 * (r % 2) + 0.004 * (r % 5) for r in range(24)])
    solid = np.clip((away + noise(40, 40, 2) * 0.5 - 1.1) / 1.3, 0, 1)
    height = np.clip(away / 4.0, 0, 1)
    out = (tone + noise(30, 30, 3, 0.6) * 0.03 + relief(soft(height, 0.7), 0.2)) * solid + 0.09 * (1 - solid)
    return even(out)


def grain_of(rows: int, seed_shift: int = 0) -> np.ndarray:
    """Long fibres, bent round a knot here and there."""
    bend = noise(2, 4, 2) * 4.5
    pull = np.zeros((SIDE, SIDE))
    rings = np.zeros((SIDE, SIDE))
    for _ in range(4):
        kx, ky = rng.random(2) * SIDE
        dx = (X - kx + SIDE / 2) % SIDE - SIDE / 2
        dy = (Y - ky + SIDE / 2) % SIDE - SIDE / 2
        near = np.exp(-(dx / 34) ** 2 - (dy / 15) ** 2)
        pull += near * np.sign(dy) * -11 * (1 - np.exp(-(dy / 5) ** 2))
        d = np.hypot(dx / 2.0, dy)
        rings -= np.exp(-(d / 4.2) ** 2) * 2.6
    fibre = noise(2, rows, 4, 0.75)
    fine = noise(5, SIDE // 4, 2, 0.6)
    at = [(Y + bend + pull) % SIDE, X]
    return map_coordinates(fibre, at, order=1, mode="grid-wrap") * 0.075 + map_coordinates(fine, at, order=1, mode="grid-wrap") * 0.035 + rings * 0.07


def wood() -> np.ndarray:
    out = grain_of(26)
    split = np.clip(noise(3, 60, 2, 0.5) - 1.9, 0, 1)
    return even(out - split * 0.22)


def boards() -> np.ndarray:
    away, tone, up = laid([8, 9, 7, 8, 9, 8, 7, 8], (0.45, 0.8), 2, 0.07, 0.25)
    base = grain_of(34)
    # Each board is its own piece: the fibres do not run on across a seam.
    shift = (tone * 9000).astype(int)
    own = base[Y.astype(int), (X.astype(int) + shift) % SIDE]
    solid = np.clip((away - 0.9) / 1.4, 0, 1)
    height = np.clip(away / 5.0, 0, 1)
    out = (tone + own * 0.85 + relief(soft(height, 0.7), 0.22)) * solid - 0.3 * (1 - solid)
    return even(out)


def shingles() -> np.ndarray:
    rows = [1] * 11
    away, tone, up = laid(rows, (0.055, 0.105), 2, 0.07, 1.4)
    grain = noise(60, 6, 3, 0.6) * 0.03
    # Each course lies over the one below: light at its lower lip, and its shadow under that.
    lip = np.clip((up - 0.78) / 0.16, 0, 1) * 0.1
    under = np.exp(-(up / 0.13) ** 2) * 0.27
    gap = np.clip(1 - away / 1.8, 0, 1) * 0.16
    return even(tone + grain + lip - under - gap)


def main() -> None:
    layers = [plaster(), hewn(), blocks(), wood(), boards(), shingles(), brick()]
    stack = (np.vstack(layers) * 255 + 0.5).astype(np.uint8)
    out = Path(__file__).resolve().parent.parent / "assets/sprites/wall_grain.png"
    Image.fromarray(stack, "L").save(out)
    print(out, out.stat().st_size // 1024, "kB", [round(float(l.std()), 3) for l in layers])


if __name__ == "__main__":
    main()
