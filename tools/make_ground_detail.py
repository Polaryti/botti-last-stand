#!/usr/bin/env python3
"""Draws assets/sprites/ground_detail.png, the grain of the land (assets/shaders/ground.gdshader). It
repeats in both directions. Four pictures in one, each around a middle grey:
  red    short strokes of grass        green  soil, with small stones pressed into it
  blue   wide soft blotches            alpha  bare rock: ledges and cracks
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SIDE = 512
rng = np.random.default_rng(1337)


def noise(cells: int, octaves: int = 4, fade: float = 0.5) -> np.ndarray:
    """Soft noise that repeats, 0 to 1."""
    out = np.zeros((SIDE, SIDE))
    size = 1.0
    for _ in range(octaves):
        grid = rng.random((cells, cells))
        t = np.arange(SIDE) / SIDE * cells
        i = t.astype(int)
        f = t - i
        f = f * f * (3 - 2 * f)
        a, b = i % cells, (i + 1) % cells
        top = grid[np.ix_(a, a)] * (1 - f)[None, :] + grid[np.ix_(a, b)] * f[None, :]
        low = grid[np.ix_(b, a)] * (1 - f)[None, :] + grid[np.ix_(b, b)] * f[None, :]
        out += (top * (1 - f)[:, None] + low * f[:, None]) * size
        size *= fade
        cells *= 2
    return (out - out.min()) / (out.max() - out.min())


def level(a: np.ndarray, spread: float) -> np.ndarray:
    return np.clip(0.5 + (a - a.mean()) / a.std() * spread, 0, 1)


def strokes() -> np.ndarray:
    """Blades seen from above: short tapering strokes, light over dark, wrapped at the edges."""
    k = 2
    im = Image.new("L", (SIDE * k, SIDE * k), 110)
    d = ImageDraw.Draw(im)
    lean = noise(4, 2)
    for n in range(7000):
        x, y = rng.random(2) * SIDE
        turn = lean[int(y), int(x)] * 5.0 + rng.normal(0, 0.55)
        long = rng.uniform(9, 24)
        wide = rng.uniform(1.0, 2.6)
        tone = int(np.clip(rng.normal(75 + 105 * n / 7000, 26), 30, 235))
        dx, dy = np.cos(turn), np.sin(turn)
        for ox in (-SIDE, 0, SIDE):
            for oy in (-SIDE, 0, SIDE):
                if -30 < x + ox < SIDE + 30 and -30 < y + oy < SIDE + 30:
                    a, b = (x + ox) * k, (y + oy) * k
                    d.polygon([(a - dy * wide * k, b + dx * wide * k), (a + dy * wide * k, b - dx * wide * k), (a + dx * long * k, b + dy * long * k)], fill=tone)
    return np.asarray(im.resize((SIDE, SIDE), Image.LANCZOS)) / 255.0


def soil() -> np.ndarray:
    base = level(noise(8, 5, 0.6), 0.09)
    k = 2
    im = Image.new("L", (SIDE * k, SIDE * k), 0)
    hue = Image.new("L", (SIDE * k, SIDE * k), 0)
    d, h = ImageDraw.Draw(im), ImageDraw.Draw(hue)
    for _ in range(420):
        x, y = rng.random(2) * SIDE
        r = rng.gamma(2.2, 1.7) + 1.2
        n = rng.integers(5, 8)
        turns = np.sort(rng.random(n)) * 2 * np.pi
        tone = int(rng.uniform(130, 215))
        for ox in (-SIDE, 0, SIDE):
            for oy in (-SIDE, 0, SIDE):
                if -20 < x + ox < SIDE + 20 and -20 < y + oy < SIDE + 20:
                    points = [((x + ox + np.cos(t) * r) * k, (y + oy + np.sin(t) * r * 0.8) * k) for t in turns]
                    d.polygon(points, fill=255)
                    h.polygon(points, fill=tone)
    stones = np.asarray(im.resize((SIDE, SIDE), Image.LANCZOS)) / 255.0
    tones = np.asarray(hue.resize((SIDE, SIDE), Image.LANCZOS)) / 255.0
    shade = np.roll(stones, (2, 2), (0, 1)) * (1 - stones)
    return np.clip(base * (1 - stones) + tones * stones - shade * 0.22, 0, 1)


def rock() -> np.ndarray:
    """Ledges: long flat runs of one tone broken at slants, and thin dark cracks between them."""
    y, x = np.mgrid[0:SIDE, 0:SIDE]
    bend = noise(3, 3) * 46 + noise(8, 2) * 14
    run = (y + bend) / SIDE * 9
    step = np.floor(run) % 9
    tones = rng.uniform(0.3, 0.7, 9)
    face = tones[step.astype(int)]
    joint = np.minimum(run % 1, 1 - run % 1)
    chips = np.floor((x + step * 97 + noise(6, 2) * 40) / SIDE * 7) % 7
    face = face + (rng.uniform(-0.05, 0.05, (9, 7)))[step.astype(int), chips.astype(int)]
    out = face + (noise(16, 4, 0.6) - 0.5) * 0.24
    out -= np.clip(1 - joint * 11, 0, 1) * 0.12
    return np.clip(out, 0, 1)


def main() -> None:
    grass = level(strokes(), 0.16)
    dirt = soil()
    dirt = np.clip(dirt - dirt.mean() + 0.5, 0, 1)
    wide = level(noise(3, 3, 0.5), 0.19)
    ledge = rock()
    ledge = np.clip(ledge - ledge.mean() + 0.5, 0, 1)
    stack = (np.dstack([grass, dirt, wide, ledge]) * 255 + 0.5).astype(np.uint8)
    out = Path(__file__).resolve().parent.parent / "assets/sprites/ground_detail.png"
    Image.fromarray(stack, "RGBA").save(out)
    print(out, out.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
