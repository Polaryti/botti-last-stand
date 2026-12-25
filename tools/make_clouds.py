#!/usr/bin/env python3
"""Draws assets/sprites/clouds.png, which the sky is clouded with (assets/shaders/clouds.gdshaderinc).
It repeats in both directions. red: heaped banks; green: high streaks; blue: small points and dust."""
from pathlib import Path

import numpy as np
from PIL import Image

SIDE = 256
rng = np.random.default_rng(77)


def gradient(cx: int, cy: int) -> np.ndarray:
    """Perlin noise that repeats, about -0.7 to 0.7."""
    turn = rng.random((cy, cx)) * 2 * np.pi
    gx, gy = np.cos(turn), np.sin(turn)
    y, x = np.mgrid[0:SIDE, 0:SIDE] / SIDE
    x, y = x * cx, y * cy
    i, j = x.astype(int), y.astype(int)
    u, v = x - i, y - j
    fade = lambda t: t * t * t * (t * (t * 6 - 15) + 10)

    def corner(di: int, dj: int) -> np.ndarray:
        a, b = (j + dj) % cy, (i + di) % cx
        return gx[a, b] * (u - di) + gy[a, b] * (v - dj)

    a, b = fade(u), fade(v)
    return (corner(0, 0) * (1 - a) + corner(1, 0) * a) * (1 - b) + (corner(0, 1) * (1 - a) + corner(1, 1) * a) * b


def even(a: np.ndarray) -> np.ndarray:
    """Spread so that every tone is as common as every other: a threshold then covers a known share."""
    order = a.ravel().argsort().argsort()
    return (order / (a.size - 1)).reshape(a.shape)


def main() -> None:
    heaps = sum(np.abs(gradient(4 * 2**k, 4 * 2**k)) * 0.55**k for k in range(5))
    heaps = even(gradient(3, 3) * 1.1 - heaps * 0.9)
    streaks = even(sum(gradient(2 * 2**k, 7 * 2**k) * 0.6**k for k in range(5)))
    dust = even(sum(gradient(8 * 2**k, 8 * 2**k) * 0.75**k for k in range(4)))
    stack = (np.dstack([heaps, streaks, dust]) * 255 + 0.5).astype(np.uint8)
    out = Path(__file__).resolve().parent.parent / "assets/sprites/clouds.png"
    Image.fromarray(stack, "RGB").save(out)
    print(out, out.stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
