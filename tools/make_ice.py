#!/usr/bin/env python3
"""The sea ice of Gelmar, seen into (assets/sprites/under_ice.png): red, how much of someone frozen under it
is there (soldiers of four armies, their horses, spears and shields, drawn from above and on their sides);
green, the white cracks through it; blue, the drift of snow over it. A tile, 24 m a side. Needs cairocffi."""
import math
import random
from pathlib import Path

import cairocffi as cairo
import numpy as np
from PIL import Image, ImageFilter

SIDE = 1024
M = SIDE / 24.0  # pixels a metre
OUT = Path(__file__).resolve().parents[1] / "assets/sprites/under_ice.png"
R = random.Random(41)


def surface():
    s = cairo.ImageSurface(cairo.FORMAT_A8, SIDE, SIDE)
    return s, cairo.Context(s)


def array(s):
    s.flush()
    return np.frombuffer(bytes(s.get_data()), np.uint8).reshape(SIDE, s.get_stride())[:, :SIDE].astype(np.float32) / 255.0


def tiled(c, x, y, draw):
    for ox in (-SIDE, 0, SIDE):
        for oy in (-SIDE, 0, SIDE):
            if -3 * M < x + ox < SIDE + 3 * M and -3 * M < y + oy < SIDE + 3 * M:
                c.save(); c.translate(x + ox, y + oy); draw(c); c.restore()


def limb(c, x0, y0, x1, y1, w0, w1):
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    for i in range(8):
        t = i / 7
        c.set_line_width(2 * (w0 + (w1 - w0) * t))
        c.move_to(x0 + (x1 - x0) * t * 0.9, y0 + (y1 - y0) * t * 0.9)
        c.line_to(x0 + (x1 - x0) * min(1, t + 0.15), y0 + (y1 - y0) * min(1, t + 0.15))
        c.stroke()


def soldier(turn, kind, pose):
    def draw(c):
        c.rotate(turn); c.scale(M, M)
        c.arc(0, -0.72, 0.16, 0, 7); c.fill()
        limb(c, 0, -0.5, 0, 0.12, 0.25, 0.17)
        for s in (-1, 1):
            a = pose[0 if s < 0 else 1]
            ex, ey = s * (0.24 + 0.3 * math.cos(a)), -0.44 + 0.34 * math.sin(a)
            limb(c, s * 0.2, -0.46, ex, ey, 0.085, 0.07)
            limb(c, ex, ey, ex + s * 0.26 * math.cos(a * 1.7), ey + 0.28 * math.sin(a * 1.7), 0.07, 0.05)
            k = pose[2 if s < 0 else 3]
            kx, ky = s * (0.1 + 0.16 * k), 0.52
            limb(c, s * 0.1, 0.1, kx, ky, 0.11, 0.085)
            limb(c, kx, ky, kx - s * 0.1 * k, 0.95, 0.08, 0.055)
        if kind == "legion":
            c.rectangle(-0.72, -0.4, 0.5, 0.86); c.fill()
            c.set_line_width(0.09); c.move_to(0, -0.9); c.curve_to(0.2, -1.08, 0.3, -0.9, 0.3, -0.66); c.stroke()
            limb(c, 0.55, -1.3, 0.55, 1.0, 0.03, 0.03)
        elif kind == "north":
            c.arc(-0.5, 0.0, 0.42, 0, 7); c.fill()
            for s in (-1, 1):
                limb(c, s * 0.13, -0.8, s * 0.3, -1.02, 0.05, 0.015)
        elif kind == "steppe":
            limb(c, 0.6, -0.9, 0.78, 0.0, 0.03, 0.03); limb(c, 0.78, 0.0, 0.6, 0.9, 0.03, 0.03)
    return draw


def horse(turn):
    def draw(c):
        c.rotate(turn); c.scale(M, M)
        c.save(); c.scale(1.0, 0.46); c.arc(0, 0, 0.85, 0, 7); c.fill(); c.restore()
        limb(c, 0.6, -0.12, 1.15, -0.72, 0.26, 0.15); limb(c, 1.12, -0.72, 1.5, -0.55, 0.15, 0.09)
        for x, k in ((-0.62, -0.3), (-0.42, 0.2), (0.5, -0.1), (0.66, 0.4)):
            limb(c, x, 0.25, x + k * 0.6, 0.72, 0.1, 0.06); limb(c, x + k * 0.6, 0.72, x + k * 0.2, 1.15, 0.055, 0.045)
        limb(c, -0.82, -0.1, -1.2, 0.5, 0.08, 0.02)
    return draw


def noise(cells, seed):
    g = np.random.default_rng(seed).random((cells, cells)).astype(np.float32)
    at = np.arange(SIDE) / SIDE * cells
    i = at.astype(int); f = at - i; f = f * f * (3 - 2 * f)
    a, b = g[np.ix_(i, i)], g[np.ix_(i, (i + 1) % cells)]
    c, d = g[np.ix_((i + 1) % cells, i)], g[np.ix_((i + 1) % cells, (i + 1) % cells)]
    fx, fy = f[None, :], f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def main():
    s, c = surface()
    c.set_source_rgba(1, 1, 1, 1)
    placed = []
    kinds = ["legion", "north", "steppe", "plain"]
    for n in range(46):
        for _ in range(60):
            x, y = R.random() * SIDE, R.random() * SIDE
            big = n < 6
            room = (2.5 if big else 1.75) * M
            if all(min(abs(x - p), SIDE - abs(x - p)) ** 2 + min(abs(y - q), SIDE - abs(y - q)) ** 2 > ((room + r) / 2) ** 2 for p, q, r in placed):
                placed.append((x, y, room)); break
        else:
            continue
        deep = 0.35 + 0.65 * R.random()
        c.push_group()
        tiled(c, x, y, horse(R.random() * 7) if n < 6 else soldier(R.random() * 7, kinds[n % 4], [R.uniform(-1.4, 1.2) for _ in range(2)] + [R.uniform(-0.3, 1.2) for _ in range(2)]))
        c.pop_group_to_source(); c.paint_with_alpha(deep); c.set_source_rgba(1, 1, 1, 1)
    bodies = Image.fromarray((array(s) * 255).astype(np.uint8))
    wide = Image.new("L", (SIDE * 3, SIDE * 3))
    for i in range(9):
        wide.paste(bodies, (i % 3 * SIDE, i // 3 * SIDE))
    bodies = np.asarray(wide.filter(ImageFilter.GaussianBlur(2.2)).crop((SIDE, SIDE, SIDE * 2, SIDE * 2)), np.float32) / 255

    s, c = surface()
    c.set_source_rgba(1, 1, 1, 1); c.set_line_cap(cairo.LINE_CAP_ROUND)

    def crack(x, y, a, long, w):
        pts = [(x, y)]
        while long > 0:
            step = R.uniform(0.25, 0.8) * M
            a += R.uniform(-0.5, 0.5); x += math.cos(a) * step; y += math.sin(a) * step
            pts.append((x, y)); long -= step
            if w > 0.02 and R.random() < 0.2:
                crack(x, y, a + R.choice((-1, 1)) * R.uniform(0.5, 1.2), R.uniform(0.6, 3.0) * M, w * 0.55)
        for ox in (-SIDE, 0, SIDE):
            for oy in (-SIDE, 0, SIDE):
                for i in range(len(pts) - 1):
                    c.set_line_width(max(1.0, 2 * w * M * (1 - i / len(pts))))
                    c.move_to(pts[i][0] + ox, pts[i][1] + oy); c.line_to(pts[i + 1][0] + ox, pts[i + 1][1] + oy); c.stroke()
    for _ in range(15):
        crack(R.random() * SIDE, R.random() * SIDE, R.random() * 7, R.uniform(5, 13) * M, R.uniform(0.02, 0.05))
    cracks = array(s)
    snow = noise(5, 1) * 0.5 + noise(11, 2) * 0.27 + noise(29, 3) * 0.15 + noise(97, 4) * 0.08
    snow = (snow - snow.min()) / (snow.max() - snow.min())
    Image.fromarray((np.dstack([bodies, cracks, snow]) * 255).astype(np.uint8), "RGB").save(OUT)
    print("wrote", OUT)


if __name__ == "__main__":
    main()
