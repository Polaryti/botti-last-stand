#!/usr/bin/env python3
"""Sounds for Titella (docs/TITELLA.md): wood on threads, the Puppeteer, the knots and the great cross, the stage.
Synthesis with the helpers of tools/make_beyond_audio.py and tools/make_conquest_audio.py, and original. From the root:
    python3 tools/make_titella_audio.py           (all of them)
    ONLY=puppet_break python3 tools/make_titella_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS; then tools/pack_sounds.py."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, metal, save  # noqa: E402
from make_conquest_audio import lay, swell, boom, tick, throat, grains, bell  # noqa: E402

rng = np.random.default_rng(5150)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def wood(f, sec=0.18, d=34.0, bright=1.0):
    """A block of dry wood struck: a short note with the partials of a bar, and a knock."""
    m = n(sec); t = t_(m)
    x = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d * r ** 0.5) for r, a in ((1, 1.0), (2.76, 0.55 * bright), (5.4, 0.3 * bright), (1.5, 0.25)))
    return x + band(noise(m), f * 1.2, min(f * 8, 9000)) * np.exp(-t * d * 5) * 0.8 * bright


def rattle(sec, count, lo, hi, early=1.0, g=1.0):
    """Joints: many small blocks, not in time."""
    return lay(sec, *[(wood(rng.uniform(lo, hi), 0.12, rng.uniform(36, 60)), rng.random() ** early * (sec - 0.14), g * rng.uniform(0.3, 1.0)) for _ in range(count)])


def thread(f0, f1, sec, buzz=0.4):
    """A long string drawn tight, and let sing."""
    m = n(sec); t = t_(m)
    f = np.geomspace(f0, f1, m)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * k) / k ** 1.2 for k in range(1, 8))
    return (x * 0.5 + band(noise(m), min(f0, f1) * 2, min(max(f0, f1) * 6, 9000)) * buzz) * swell(m, 0.12)


def creak(sec, f0, f1, rate):
    """Rope or timber under a load: a slip and a stick, over and over."""
    m = n(sec); t = t_(m)
    r = np.linspace(rate, rate * 1.7, m)
    saw = (np.cumsum(r) / SR) % 1.0
    f = np.linspace(f0, f1, m) * (1 + 0.1 * np.sin(2 * np.pi * 2.3 * t))
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 + band(noise(m), f0 * 1.4, f0 * 6) * 0.7) * np.exp(-saw * 7) * swell(m, 0.3)


def box(notes, sec, d=3.2):
    """A music box: [(note in Hz, when)]."""
    out = []
    for f, at in notes:
        m = n(min(1.6, sec - at)); t = t_(m)
        out.append((sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * d * r ** 0.7) for r, a in ((1, 1.0), (2.0, 0.28), (3.93, 0.4), (6.7, 0.16))) + highp(noise(m), 5000) * np.exp(-t * 160) * 0.25, at, 0.7))
    return lay(sec, *out)


# --- The troupe --------------------------------------------------------------------------------------------------

@sound
def puppet_tick():
    return wood(rng.uniform(620, 900), 0.12, 48)


@sound
def puppet_voice():
    """Set on its feet: every joint finds its place."""
    return reverb(rattle(0.7, 11, 320, 1100, 0.7), 0.5, 0.2, 5200)


@sound
def puppet_hurt():
    return reverb(lay(0.42, (wood(260, 0.3, 20), 0, 1.0), (wood(610, 0.2, 32), 0.02, 0.6), (rattle(0.36, 4, 700, 1500), 0.05, 0.5)), 0.4, 0.16, 5200)


@sound
def puppet_break():
    snaps = [(thread(rng.uniform(500, 900), rng.uniform(180, 300), 0.16, 0.8), k * 0.05, 0.6) for k in range(3)]
    return reverb(lay(1.5, *snaps, (boom(0.4, 130, 60, 12), 0.1, 0.7), (wood(190, 0.4, 14), 0.1, 1.0), (rattle(1.35, 24, 260, 1300, 1.8), 0.1, 1.0)), 0.7, 0.24, 5200)


@sound
def nut_crack():
    return reverb(lay(0.6, (creak(0.3, 210, 330, 30), 0, 0.8), (wood(150, 0.3, 16), 0.3, 1.3), (highp(noise(n(0.09)), 1800) * np.exp(-t_(n(0.09)) * 60), 0.3, 1.1), (wood(980, 0.12, 40), 0.33, 0.5)), 0.4, 0.18, 6000)


@sound
def harlequin_bells():
    parts = [(bell(rng.choice([2093, 2349, 2637, 3136]), 0.4, 0.8) * 0.5, k * 0.06 + rng.uniform(0, 0.025), rng.uniform(0.35, 0.9)) for k in range(8)]
    return reverb(lay(0.95, *parts, (rattle(0.5, 6, 600, 1400), 0.05, 0.3)), 0.6, 0.22, 7800)


@sound
def ballerina_key():
    """Somebody winds her up."""
    turns = [(creak(0.16, 480 + 40 * k, 620 + 60 * k, 60), 0.02 + k * 0.17, 0.7) for k in range(4)]
    clicks = [(wood(1500 + 90 * k, 0.06, 80), 0.15 + k * 0.17, 0.7) for k in range(4)]
    return reverb(lay(0.85, *turns, *clicks), 0.4, 0.16, 7000)


@sound
def ballerina_turn():
    m = n(2.1); t = t_(m)
    turn = 2 * np.pi * np.cumsum(np.linspace(2.6, 4.6, m)) / SR
    cut = np.clip(np.sin(turn), 0, 1) ** 3 + np.clip(np.sin(turn + np.pi), 0, 1) ** 3
    tune = box([(f, i * 0.125) for i, f in enumerate([659, 784, 988, 1319, 1175, 988, 880, 784, 740, 880, 988, 1175, 1319, 1568])], 2.1, 5.0)
    return reverb((band(noise(m), 1200, 5200) * cut * 0.8 + metal(3100, 1.2, 2.1) * cut * 0.08) * swell(m, 0.12) + tune[:m] * 0.6, 0.8, 0.24, 7000)


@sound
def troupe_raise():
    lines = [(thread(140 + 40 * k, 420 + 90 * k, 0.6, 0.3), k * 0.07, 0.6) for k in range(4)]
    return reverb(lay(1.5, *lines, (rattle(0.8, 16, 300, 1100, 0.6), 0.6, 0.9), (boom(0.5, 100, 50, 9), 0.72, 0.5)), 0.9, 0.3, 5600)


# --- The threads -------------------------------------------------------------------------------------------------

@sound
def thread_zip():
    m = n(0.7)
    return reverb(thread(180, 900, 0.7, 0.5) * 0.8 + band(noise(m), 700, 4200) * swell(m, 0.4) * 0.6, 0.5, 0.2, 7000)


@sound
def thread_swap():
    return reverb(lay(0.8, (thread(800, 200, 0.35), 0, 0.8), (thread(200, 1000, 0.35), 0.18, 0.8), (rattle(0.4, 7, 400, 1200), 0.3, 0.7)), 0.7, 0.28, 6200)


@sound
def thread_cut():
    return reverb(lay(1.1, (metal(2400, 14, 0.3) * 0.5, 0, 0.9), (tick(2600), 0.02, 0.8), (thread(1100, 90, 0.9, 0.5), 0.03, 1.0)), 0.8, 0.28, 7200)


@sound
def tangle_drop():
    return reverb(lay(1.0, *[(thread(1200 - 160 * k, 300 - 30 * k, 0.7, 0.25), 0.04 * k, 0.5) for k in range(4)], (grains(0.9, 120, 2400, 6800, lambda k: k), 0, 0.3)), 0.7, 0.26, 6600)


@sound
def tangle_pull():
    return reverb(lay(0.9, (thread(130, 520, 0.4, 0.6), 0, 1.1), (creak(0.6, 170, 260, 26), 0.25, 0.9), (boom(0.3, 120, 70, 14), 0, 0.6)), 0.6, 0.22, 4800)


@sound
def needle_throw():
    m = n(0.34); t = t_(m)
    return reverb(band(noise(m), 1800, 7800) * np.exp(-t * 15) + glide(2600, 1100, m) * np.exp(-t * 13) * 0.35 + thread(700, 1300, 0.34, 0.1) * 0.25, 0.3, 0.14, 8200)


# --- The Puppeteer -----------------------------------------------------------------------------------------------

@sound
def puppeteer_laugh():
    """Two voices that do not agree: one high and glad, one low and not."""
    parts = []
    for k in range(7):
        f = 330 - 17 * k
        parts.append((throat(f * 1.18, f * 0.86, 0.17, 0.6, ((760, 1.0), (1500, 0.7), (2700, 0.35)), 0.03, 7) * swell(n(0.17), 0.2), 0.12 + k * 0.2 + 0.012 * k * k * 0.5, 0.95 - 0.06 * k))
        parts.append((throat(f * 0.42, f * 0.33, 0.21, 0.9, ((420, 1.0), (980, 0.6)), 0.03, 5) * swell(n(0.21), 0.25), 0.15 + k * 0.2 + 0.012 * k * k * 0.5, 0.8))
    return reverb(lay(2.6, *parts, (thread(110, 60, 1.4, 0.2), 1.1, 0.35)), 1.9, 0.42, 5200)


@sound
def puppeteer_hurt():
    return reverb(lay(1.6, (throat(420, 250, 0.7, 1.0, ((800, 1.0), (1600, 0.8), (2800, 0.4)), 0.06, 9) * swell(n(0.7), 0.1), 0, 1.0), (throat(150, 90, 0.8, 1.2, ((420, 1.0), (900, 0.6)), 0.05, 7) * swell(n(0.8), 0.12), 0.02, 1.0), (thread(100, 1400, 0.9, 0.5), 0.45, 0.8)), 1.3, 0.36, 5200)


# --- The knots and the cross -------------------------------------------------------------------------------------

@sound
def knot_creak():
    return reverb(creak(1.3, 92, 130, 13) * 1.2 + lowp(noise(n(1.3)), 160) * swell(n(1.3), 0.4) * 0.5, 0.9, 0.3, 3200)


@sound
def knot_hurt():
    return reverb(lay(0.5, (band(noise(n(0.12)), 500, 3800) * np.exp(-t_(n(0.12)) * 34), 0, 1.0), (thread(260, 200, 0.4, 0.6), 0.01, 0.8), (boom(0.3, 110, 70, 14), 0, 0.5)), 0.4, 0.18, 4800)


@sound
def knot_snap():
    whips = [(thread(rng.uniform(900, 1400), 70, 1.2, 0.6), 0.1 + 0.22 * k, 0.9) for k in range(3)]
    cracks = [(highp(noise(n(0.1)), 1400) * np.exp(-t_(n(0.1)) * 46), 0.1 + 0.22 * k, 1.3) for k in range(3)]
    return reverb(lay(3.2, (creak(0.4, 120, 260, 22), 0, 0.8), *whips, *cracks, (boom(1.4, 92, 30, 3.4), 0.56, 1.5), (creak(2.2, 58, 40, 6), 0.9, 1.1)), 2.0, 0.4, 4600)


@sound
def cross_falls():
    m = n(3.6)
    return reverb(lay(3.6, (creak(1.6, 50, 80, 7), 0, 1.4), (band(noise(m), 90, 900) * np.linspace(0, 1, m) ** 1.6, 0, 1.2), (glide(150, 48, m) * np.linspace(0, 1, m) ** 1.4 * 0.6, 0, 1.0), (rattle(3.2, 22, 90, 340, 0.6), 0.2, 0.6)), 1.8, 0.4, 3600)


@sound
def cross_crash():
    timber = [(wood(rng.uniform(60, 220), 0.8, rng.uniform(5, 11)), 0.02 + rng.random() ** 2 * 2.0, rng.uniform(0.5, 1.2)) for _ in range(22)]
    return reverb(lay(4.4, (boom(2.4, 84, 22, 1.9), 0, 2.0), (highp(noise(n(0.5)), 700) * np.exp(-t_(n(0.5)) * 9), 0, 1.0), *timber, (metal(140, 2.0, 2.6) * 0.5, 0.05, 0.9), (rattle(3.6, 40, 180, 900, 1.6), 0.1, 0.8)), 2.6, 0.45, 3800)


# --- The stage ---------------------------------------------------------------------------------------------------

@sound
def limelight():
    """A lever thrown, and the lamp catches."""
    m = n(0.9)
    return reverb(lay(0.9, (metal(420, 16, 0.3), 0, 0.8), (wood(170, 0.2, 24), 0, 1.0), (band(noise(m), 500, 5200) * swell(m, 0.1) * 0.35, 0.05, 1.0), (np.sin(2 * np.pi * 120 * t_(m)) * swell(m, 0.2) * 0.2, 0.05, 1.0)), 0.7, 0.24, 6400)


@sound
def footlight_out():
    m = n(1.1); t = t_(m)
    return reverb(band(noise(m), 300, 3800) * np.exp(-t * 7) * 0.9 + glide(520, 180, m) * np.exp(-t * 4) * 0.5 + box([(523, 0.0), (494, 0.16), (392, 0.34)], 1.1) * 0.6, 1.1, 0.34, 5200)


@sound
def footlight_on():
    m = n(1.2)
    return reverb(box([(392, 0.0), (523, 0.12), (659, 0.24), (1047, 0.38)], 1.2) * 0.9 + band(noise(m), 1400, 6200) * swell(m, 0.1) * 0.12, 1.1, 0.34, 7600)


@sound
def scissors_ring():
    return reverb(lay(1.6, (bell(1568, 1.5, 1.2), 0, 0.7), (bell(2093, 1.3, 1.2), 0.14, 0.7), (metal(3400, 5, 0.9) * 0.3, 0, 0.8)), 1.4, 0.4, 8200)


@sound
def scissors_snip():
    m = n(0.16); t = t_(m)
    slide = highp(noise(m), 3000) * np.linspace(0.2, 1, m) ** 2
    return reverb(lay(0.6, (slide, 0, 0.8), (metal(3000, 22, 0.35) * 0.7, 0.15, 1.0), (tick(3200), 0.15, 0.9)), 0.4, 0.18, 8600)


@sound
def bag_lands():
    return reverb(lay(0.8, (boom(0.6, 90, 34, 8), 0, 1.6), (band(noise(n(0.5)), 200, 2600) * np.exp(-t_(n(0.5)) * 10), 0, 0.9), (grains(0.6, 160, 1800, 5200, lambda k: 1 - k), 0.05, 0.3)), 0.5, 0.2, 3400)


@sound
def scene_dark():
    m = n(2.2); t = t_(m)
    return reverb(lay(2.2, (metal(300, 12, 0.4), 0, 1.0), (glide(300, 36, m) * np.exp(-t * 1.3), 0.03, 1.0), (band(noise(m), 90, 700) * np.exp(-t * 1.8), 0.03, 0.8), (box([(1319, 0), (1245, 0.3), (1175, 0.62), (1109, 1.0)], 2.0, 4.0), 0.2, 0.45)), 1.8, 0.42, 4200)


@sound
def scene_bags():
    return reverb(lay(1.8, (creak(1.0, 130, 90, 11), 0, 1.0), *[(thread(900, 160, 0.4, 0.5), 0.3 + 0.24 * k, 0.8) for k in range(4)], (rattle(1.2, 12, 160, 500), 0.4, 0.7)), 1.2, 0.34, 4400)


@sound
def scene_encore():
    tune = box([(f, i * 0.11) for i, f in enumerate([659, 784, 988, 1319, 988, 1319, 1568, 1976])], 2.4, 3.0)
    m = n(1.5)
    hands = sum(np.pad(band(noise(n(0.03)), 900, 4200) * np.exp(-t_(n(0.03)) * 130), (int(at * SR), 0))[:m] if int(at * SR) + n(0.03) >= m else np.pad(band(noise(n(0.03)), 900, 4200) * np.exp(-t_(n(0.03)) * 130), (int(at * SR), m - int(at * SR) - n(0.03))) for at in np.sort(rng.random(90)) * 1.4)
    return reverb(lay(2.4, (tune, 0, 0.9), (hands, 0.7, 0.5)), 1.4, 0.36, 7200)


@sound
def curtain():
    m = n(2.0)
    return reverb(lay(2.6, (band(noise(m), 160, 1700) * swell(m, 0.5), 0, 1.2), (boom(0.8, 74, 34, 6), 1.55, 1.3), (rattle(0.7, 8, 300, 800), 1.5, 0.4)), 1.4, 0.36, 3400)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, np.asarray(fn(), dtype=np.float64))
    print(", ".join('"%s"' % k for k in SOUNDS))
    print("wrote", len(SOUNDS))
