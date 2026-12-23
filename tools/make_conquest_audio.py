#!/usr/bin/env python3
"""Sounds for Gelmar and Alhora (docs/GELMAR.md, docs/ALHORA.md): ice and horns; sand, tile and clockwork.
Synthesis with the helpers of tools/make_beyond_audio.py, and original. From the project root:
    python3 tools/make_conquest_audio.py          (all of them)
    ONLY=ice_break python3 tools/make_conquest_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, metal, save  # noqa: E402

rng = np.random.default_rng(4242)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def lay(sec, *parts):
    m = n(sec); out = np.zeros(m)
    for x, at, g in parts:
        s = n(at); e = min(m, s + len(x))
        if e > s: out[s:e] += x[:e - s] * g
    return out


def swell(m, up):
    t = np.linspace(0, 1, m)
    return np.clip(t / up, 0, 1) ** 1.5 * np.clip((1 - t) / max(1 - up, 0.01), 0, 1) ** 1.2


def boom(sec, f0, f1, d=4.0):
    m = n(sec); t = t_(m)
    return glide(f0, f1, m) * np.exp(-t * d) + lowp(noise(m), 170) * np.exp(-t * d * 1.4) * 0.9


def tick(f, sec=0.09, d=70.0):
    m = n(sec); t = t_(m)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * d) + highp(noise(m), 3500) * np.exp(-t * d * 2) * 0.6


def snap(sec=0.5, f=900.0):
    """Ice giving: a crack that drops as it runs away, as it does over a lake."""
    m = n(sec); t = t_(m)
    run = np.sin(2 * np.pi * np.cumsum(f * np.exp(-t * 9) * 3.2 + 90) / SR) * np.exp(-t * 7)
    return run * 0.8 + highp(noise(m), 1800) * np.exp(-t * 45) * 0.9


def shards(sec, count, lo, hi, spread, g=1.0):
    parts = []
    for _ in range(count):
        f = rng.uniform(lo, hi); m = n(0.4); t = t_(m)
        x = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.41 * t) + 0.3 * np.sin(2 * np.pi * f * 4.1 * t)) * np.exp(-t * rng.uniform(14, 30))
        parts.append((x, rng.random() ** 1.5 * spread, g * rng.uniform(0.2, 1.0)))
    return lay(sec, *parts)


def throat(f0, f1, sec, rough=0.4, forms=((420, 1.0), (1050, 0.6), (2300, 0.25)), wob=0.0, wobf=6.0):
    """A voice of a sort: a buzzing source bent through a mouth."""
    m = n(sec); t = t_(m)
    f = np.linspace(f0, f1, m) * (1 + wob * np.sin(2 * np.pi * wobf * t)) * (1 + rough * 0.06 * lowp(noise(m), 40))
    ph = np.cumsum(f) / SR
    src = 2 * (ph % 1.0) - 1 + rough * 0.6 * noise(m) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * ph)))
    out = sum(band(src, c * 0.8, c * 1.25) * a for c, a in forms) + lowp(src, 300) * 0.4
    return out


def horn(notes, sec, bright=1.0, wide=0.004, fall=0.0):
    """A blown horn: `notes` as (frequency, from, long)."""
    parts = []
    for f, at, long in notes:
        m = n(long); t = t_(m)
        lip = f * (1 - 0.05 * np.exp(-t * 18)) * (1 + wide * np.sin(2 * np.pi * 5.1 * t)) * (1 - fall * np.clip((t / long - 0.7) / 0.3, 0, 1))
        ph = 2 * np.pi * np.cumsum(lip) / SR
        up = np.clip(t / 0.09, 0, 1) * np.clip((long - t) / 0.16, 0, 1)
        x = sum(np.sin(ph * h) * bright ** (h - 1) / h ** 0.75 * np.clip(up * 1.6 - h * 0.06, 0, 1) for h in range(1, 12))
        parts.append((x * up + band(noise(m), 300, 1400) * 0.06 * up, at, 0.5))
    return lay(sec, *parts)


def grains(sec, rate, lo, hi, shape):
    """Sand: a great many very small things, falling at `rate` a second."""
    m = n(sec); out = np.zeros(m); k = n(0.006)
    for _ in range(int(rate * sec)):
        i = rng.integers(0, m - k)
        out[i:i + k] += noise(k) * np.exp(-t_(k) * 900) * rng.uniform(0.2, 1.0)
    return band(out + noise(m) * 0.12, lo, hi) * shape(np.linspace(0, 1, m))


# --- Gelmar ---------------------------------------------------------------------------------------------

@sound
def great_gun():
    m = n(2.4); t = t_(m)
    x = boom(2.4, 120, 26, 2.6) * 1.5 + noise(m) * np.exp(-t * 26) * 1.3 + band(noise(m), 200, 1800) * np.exp(-t * 5) * 0.6
    return reverb(np.tanh(x * 1.5), 1.6, 0.35, 2600)


@sound
def ice_crack():
    parts = [(snap(0.7, rng.uniform(500, 1500)), at, g) for at, g in ((0, 1.0), (0.12, 0.6), (0.31, 0.8), (0.55, 0.5), (0.8, 0.9), (1.02, 0.5), (1.3, 0.75), (1.62, 0.9))]
    return reverb(lay(2.4, *parts) + lay(2.4, (boom(2.2, 60, 30, 1.2), 0, 0.6)), 1.4, 0.35, 5000)


@sound
def ice_break():
    m = n(3.2); t = t_(m)
    roar = lowp(noise(m), 420) * swell(m, 0.12) * 1.5 + band(noise(m), 500, 3800) * swell(m, 0.08) * 0.6
    parts = [(snap(0.5, rng.uniform(350, 1200)), rng.random() ** 1.4 * 1.3, rng.uniform(0.4, 1.0)) for _ in range(12)]
    wash = band(noise(m), 700, 5200) * swell(m, 0.42) * 0.4
    return reverb(np.tanh((roar + lay(3.2, *parts) + shards(3.2, 24, 900, 3400, 1.8, 0.4) + wash + boom(3.2, 70, 24, 1.4)) * 1.1), 1.3, 0.3, 5000)


@sound
def ice_knit():
    m = n(2.6)
    run = lay(2.6, *[(tick(1200 + 260 * k + rng.uniform(-120, 120), 0.12, 45), 0.05 + 2.1 * (k / 30) ** 0.8, 0.25 + 0.02 * k) for k in range(30)])
    return reverb(run + glide(160, 420, m) * swell(m, 0.8) * 0.2 + band(noise(m), 3000, 9000) * swell(m, 0.6) * 0.16, 1.1, 0.35, 7000)


@sound
def ice_splash():
    m = n(1.3); t = t_(m)
    return reverb(boom(1.3, 150, 45, 5) * 0.8 + band(noise(m), 500, 4200) * np.clip(t / 0.03, 0, 1) * np.exp(-t * 4.5) + shards(1.3, 8, 1200, 3600, 0.4, 0.4), 0.6, 0.2, 5000)


@sound
def ice_hit():
    return lay(0.4, (tick(760, 0.2, 26), 0, 1.0), (tick(1880, 0.15, 40), 0.004, 0.5), (snap(0.25, 420), 0, 0.5))


@sound
def ice_shatter():
    m = n(1.2)
    return reverb(shards(1.2, 30, 1100, 5200, 0.45, 0.9) + highp(noise(m), 2400) * np.exp(-t_(m) * 16) * 0.7 + lay(1.2, (snap(0.4, 600), 0, 0.8)), 0.6, 0.22, 8000)


@sound
def frozen_voice():
    return reverb(throat(92, 70, 0.9, 0.9, ((330, 1.0), (820, 0.5), (2900, 0.3))) * swell(n(0.9), 0.3), 0.6, 0.25, 3000)


@sound
def frozen_hurt():
    return lay(0.45, (throat(150, 96, 0.35, 0.9) * swell(n(0.35), 0.12), 0, 0.8), (tick(980, 0.2, 30), 0, 0.7))


@sound
def frozen_death():
    m = n(1.4)
    return reverb(lay(1.4, (throat(140, 46, 1.0, 1.0) * swell(n(1.0), 0.1), 0, 0.9), (shards(1.2, 14, 900, 3200, 0.5), 0.35, 0.7)), 0.7, 0.24, 4000)


@sound
def steppe_voice():
    x = throat(210, 320, 0.35, 0.5, wob=0.02) * swell(n(0.35), 0.3)
    y = throat(330, 240, 0.5, 0.5, wob=0.05, wobf=9) * swell(n(0.5), 0.2)
    return reverb(lay(0.95, (x, 0, 0.8), (y, 0.32, 1.0)), 0.7, 0.25, 3500)


@sound
def draugr_voice():
    return reverb(throat(104, 82, 0.8, 1.0, ((520, 1.0), (980, 0.7), (2400, 0.3)), wob=0.03) * swell(n(0.8), 0.16), 0.7, 0.24, 3000)


@sound
def horn_legion():  # a cornu: three square calls
    return reverb(horn([(146.8, 0, 0.5), (146.8, 0.55, 0.22), (220.0, 0.8, 0.6), (293.7, 1.45, 1.3)], 3.0, 0.86), 1.8, 0.4, 3600)


@sound
def horn_steppe():  # a long reed pipe over hooves
    pipe = horn([(233.1, 0, 0.3), (311.1, 0.3, 0.3), (349.2, 0.6, 0.9), (311.1, 1.5, 0.2), (349.2, 1.7, 1.0)], 3.0, 0.97, 0.014)
    hooves = lay(3.0, *[(boom(0.2, 130, 70, 22), 0.1 + b * 0.36 + k, 0.5 * g) for b in range(8) for k, g in ((0, 1), (0.1, 0.7), (0.2, 0.85))])
    return reverb(pipe * 0.8 + hooves, 1.5, 0.35, 5000)


@sound
def horn_north():  # a great horn, blown once, low, over the ice
    return reverb(horn([(73.4, 0, 2.6), (110.0, 0.05, 2.5)], 3.2, 0.9, 0.003, 0.06), 2.0, 0.45, 2600)


@sound
def horn_winter():  # hardly a horn: wind in a mountain
    m = n(3.6); t = t_(m)
    wind = sum(band(noise(m), f * 0.97, f * 1.03) * a for f, a in ((110, 2.6), (164.8, 1.8), (233, 1.2), (466, 0.7)))
    return reverb((wind * 1.6 + horn([(55.0, 0.2, 3.1), (77.8, 0.7, 2.6)], 3.6, 0.88, 0.002) * 0.9) * swell(m, 0.55) + shards(3.6, 18, 1500, 4200, 3.0, 0.14), 2.2, 0.45, 4000)


@sound
def rope_throw():
    m = n(0.9); t = t_(m)
    return lay(0.9, (band(noise(n(0.5)), 500, 3000) * swell(n(0.5), 0.6), 0, 0.6), (metal(620, 14, 0.4), 0.42, 0.8), (metal(780, 16, 0.4), 0.54, 0.6))


@sound
def rope_cut():
    return lay(0.7, (highp(noise(n(0.1)), 1500) * np.exp(-t_(n(0.1)) * 40), 0, 0.9), (tick(300, 0.2, 24), 0.05, 0.8), (band(noise(n(0.5)), 300, 2200) * swell(n(0.5), 0.2), 0.12, 0.5))


@sound
def blizzard():
    m = n(5.0); t = t_(m)
    gust = 0.6 + 0.4 * np.sin(2 * np.pi * 0.35 * t) * np.sin(2 * np.pi * 0.83 * t + 1)
    return (band(noise(m), 250, 1500) * gust + band(noise(m), 1400, 5200) * gust ** 2 * 0.5 + sum(band(noise(m), f * 0.985, f * 1.015) * 2.0 for f in (520, 780))) * swell(m, 0.3)


@sound
def mammoth_call():
    m = n(2.3); t = t_(m)
    f = 170 + 330 * np.clip(t / 0.35, 0, 1) ** 0.6 - 190 * np.clip((t - 1.3) / 1.0, 0, 1)
    ph = np.cumsum(f * (1 + 0.012 * np.sin(2 * np.pi * 23 * t))) / SR
    src = np.tanh(3 * (2 * (ph % 1.0) - 1)) + 0.35 * noise(m)
    x = band(src, 320, 780) + band(src, 900, 1900) * 0.7 + band(src, 2300, 3600) * 0.35 + lowp(src, 200) * 0.6
    return reverb(x * swell(m, 0.18), 1.5, 0.35, 4000)


@sound
def mammoth_step():
    return reverb(boom(0.8, 74, 34, 7) * 1.2 + lay(0.8, (snap(0.3, 260), 0.03, 0.35)), 0.6, 0.2, 1500)


@sound
def mammoth_hurt():
    return throat(190, 120, 0.7, 0.9, ((380, 1.0), (760, 0.7), (1700, 0.3))) * swell(n(0.7), 0.12)


@sound
def mammoth_death():
    m = n(3.0)
    return reverb(lay(3.0, (throat(230, 48, 2.0, 0.9, ((360, 1.0), (720, 0.7), (1500, 0.3))) * swell(n(2.0), 0.1), 0, 1.0), (boom(1.4, 66, 24, 3), 1.45, 1.5)), 1.3, 0.3, 2600)


@sound
def giant_grunt():
    return reverb(throat(66, 88, 0.9, 1.0, ((300, 1.0), (640, 0.7), (1500, 0.25))) * swell(n(0.9), 0.4), 0.9, 0.28, 2200)


@sound
def giant_hurt():
    return lay(0.7, (throat(96, 60, 0.6, 1.0, ((320, 1.0), (680, 0.7), (1500, 0.3))) * swell(n(0.6), 0.1), 0, 1.0), (snap(0.4, 500), 0, 0.5))


@sound
def giant_death():
    return reverb(lay(2.8, (throat(100, 32, 1.9, 1.0, ((300, 1.0), (600, 0.7), (1400, 0.25))) * swell(n(1.9), 0.1), 0, 1.1), (boom(1.2, 60, 24, 3), 1.6, 1.4), (shards(1.2, 20, 700, 2800, 0.6), 1.62, 0.6)), 1.3, 0.3, 3000)


@sound
def borer_rise():
    m = n(1.4); t = t_(m)
    return reverb(boom(1.4, 90, 40, 2.4) + shards(1.4, 22, 600, 2800, 0.8, 0.6) + band(noise(m), 300, 2200) * swell(m, 0.3) * 0.6, 0.7, 0.22, 4000)


@sound
def borer_drill():
    m = n(0.9); t = t_(m)
    f = np.linspace(60, 190, m); ph = np.cumsum(f) / SR
    return (band(2 * (ph % 1) - 1, 500, 3800) * 0.9 + band(noise(m), 1500, 6000) * (0.5 + 0.5 * np.sin(2 * np.pi * ph)) * 0.6) * swell(m, 0.7)


@sound
def borer_hurt():
    return throat(420, 260, 0.35, 1.0, ((900, 1.0), (2100, 0.8), (3600, 0.4))) * swell(n(0.35), 0.1)


@sound
def borer_death():
    return reverb(lay(1.3, (throat(460, 90, 1.0, 1.0, ((800, 1.0), (1900, 0.8), (3400, 0.4))) * swell(n(1.0), 0.08), 0, 1.0), (shards(1.0, 14, 900, 3000, 0.5), 0.4, 0.6)), 0.6, 0.22, 4000)


@sound
def winter_king_voice():
    m = n(1.3)
    return reverb(throat(58, 52, 1.3, 0.8, ((260, 1.0), (540, 0.8), (1250, 0.3))) * swell(m, 0.3) + shards(1.3, 10, 1600, 4200, 1.0, 0.2), 1.6, 0.4, 2600)


@sound
def winter_king_call():
    m = n(2.6)
    x = np.zeros(m)
    x[:n(2.2)] = throat(62, 98, 2.2, 0.9, ((300, 1.0), (620, 0.8), (1400, 0.35)), wob=0.012) * swell(n(2.2), 0.5)
    return reverb(x + shards(2.6, 26, 1200, 4600, 2.2, 0.25), 2.0, 0.45, 3400)


@sound
def winter_king_hurt():
    return reverb(lay(0.8, (throat(90, 58, 0.6, 0.9, ((280, 1.0), (600, 0.8), (1400, 0.3))) * swell(n(0.6), 0.1), 0, 1.0), (metal(340, 9, 0.6), 0, 0.5)), 0.9, 0.3, 3000)


@sound
def winter_king_death():
    m = n(4.0)
    return reverb(lay(4.0, (throat(96, 28, 2.6, 0.9, ((280, 1.0), (560, 0.8), (1300, 0.3))) * swell(n(2.6), 0.08), 0, 1.0), (ice_break()[:n(2.4)], 1.4, 0.7), (shards(2.4, 40, 900, 5200, 1.4), 1.5, 0.6)), 2.0, 0.4, 4000)


@sound
def dawn_gelmar():
    """The ice feels the sun: far cracks running under a low horn."""
    return reverb(lay(4.5, (horn([(82.4, 0, 3.6), (123.5, 0.5, 3.2)], 4.2, 0.86, 0.002), 0, 0.8), *[(snap(0.7, rng.uniform(400, 1300)), rng.uniform(0.3, 3.6), rng.uniform(0.2, 0.6)) for _ in range(9)]), 2.2, 0.45, 4000)


# --- Alhora ---------------------------------------------------------------------------------------------

D = 293.66


def bell(f, sec, d=2.2, g=1.0):
    m = n(sec); t = t_(m)
    return g * sum(np.sin(2 * np.pi * f * r * t) * a * np.exp(-t * d * k) for r, a, k in ((0.5, 0.4, 0.7), (1, 1, 1), (1.19, 0.5, 1.4), (1.5, 0.4, 1.7), (2, 0.6, 1.9), (2.74, 0.3, 3), (4.1, 0.2, 4.5)))


def gears(sec, rate, f=1500.0):
    return lay(sec, *[(tick(f * (1.0 if k % 2 else 0.8), 0.06, 90), k / rate, 0.5 + 0.3 * (k % 4 == 0)) for k in range(int(sec * rate))])


@sound
def clock_turn():
    """The city turns over into its other time: a great wheel let go, the air drawn in, and struck."""
    m = n(3.4); t = t_(m)
    draw = band(noise(m), 300, 4800) * np.clip(t / 1.1, 0, 1) ** 3 * (t < 1.12)
    hit = lay(3.4, (bell(D * 0.5, 2.3, 1.2), 1.1, 1.0), (boom(2.0, 90, 30, 2.4), 1.1, 1.2), (bell(D * 0.75, 2.0, 1.6), 1.12, 0.4))
    return reverb(gears(3.4, 16) * np.clip(1.15 - t, 0, 1) + draw * 0.8 + hit, 2.0, 0.4, 5000)


@sound
def clock_warning():
    return reverb(lay(1.4, (bell(D, 1.2, 2.6), 0, 0.8), (gears(1.2, 8), 0.1, 0.5)), 0.9, 0.3, 5000)


@sound
def deed_done():
    return reverb(lay(2.6, *[(bell(D * r, 1.8, 2.0), k * 0.15, 0.7) for k, r in enumerate((1, 1.26, 1.5, 2.0, 2.52))]), 1.4, 0.35, 6000)


@sound
def deed_work():
    return lay(0.5, (metal(240, 12, 0.4), 0, 0.5), (tick(700, 0.1, 50), 0.05, 0.6), (tick(560, 0.1, 50), 0.17, 0.5))


@sound
def sluice_open():
    m = n(3.0); t = t_(m)
    wheel = np.zeros(m); wheel[:n(1.0)] = gears(1.0, 14, 500)
    return reverb(wheel * 0.8 + band(noise(m), 250, 3600) * np.clip((t - 0.7) / 0.6, 0, 1) * np.clip((3.0 - t) / 1.0, 0, 1), 1.0, 0.3, 4000)


@sound
def crypt_bar():
    return reverb(lay(1.8, (boom(1.0, 90, 40, 5), 0.0, 1.0), (metal(150, 7, 1.0), 0.04, 0.8), (boom(1.0, 80, 36, 5), 0.6, 1.1), (metal(130, 6, 1.0), 0.63, 0.8)), 1.3, 0.4, 2600)


@sound
def mirror_burn():
    m = n(1.6); t = t_(m)
    return (glide(1400, 2600, m) * 0.3 + band(noise(m), 2000, 9000) * 0.5 + sum(np.sin(2 * np.pi * f * t) for f in (D * 3, D * 4.5)) * 0.14) * swell(m, 0.25)


@sound
def sand_voice():
    return grains(1.1, 900, 500, 3600, lambda q: np.clip(q / 0.3, 0, 1) * (1 - q)) * 1.2 + np.pad(throat(76, 60, 0.9, 1.0, ((400, 1.0), (900, 0.4))) * swell(n(0.9), 0.4), (0, n(1.1) - n(0.9))) * 0.6


@sound
def sand_hurt():
    return grains(0.4, 1500, 700, 5000, lambda q: (1 - q) ** 2) + lay(0.4, (tick(1300, 0.1, 50), 0, 0.5))


@sound
def sand_fall():
    m = n(1.5)
    return grains(1.5, 1600, 350, 4200, lambda q: np.clip(q / 0.05, 0, 1) * (1 - q) ** 1.4) * 1.3 + lay(1.5, *[(tick(rng.uniform(900, 2200), 0.12, 45), rng.uniform(0.05, 0.5), 0.5) for _ in range(7)])


@sound
def sand_rise():
    return grains(1.4, 1500, 300, 3800, lambda q: q ** 1.3 * np.clip((1 - q) / 0.12, 0, 1)) * 1.3


@sound
def scorpion_click():
    return lay(0.7, *[(tick(rng.uniform(1500, 2600), 0.05, 110), k * 0.07 + rng.uniform(0, 0.02), 0.7) for k in range(8)])


@sound
def scorpion_strike():
    return lay(0.6, (band(noise(n(0.2)), 800, 6000) * swell(n(0.2), 0.7), 0, 0.7), (tick(420, 0.2, 28), 0.19, 1.0), (tick(1900, 0.15, 40), 0.2, 0.6))


@sound
def scorpion_hurt():
    return lay(0.4, (tick(1100, 0.2, 30), 0, 1.0), (throat(520, 380, 0.25, 1.0, ((1400, 1.0), (3000, 0.7))) * swell(n(0.25), 0.1), 0.01, 0.5))


@sound
def scorpion_death():
    return reverb(shards(1.4, 26, 800, 3000, 0.6, 0.8) + grains(1.4, 900, 500, 4000, lambda q: (1 - q) ** 1.5) * 0.8, 0.6, 0.22, 5000)


@sound
def mirage_voice():
    m = n(1.2); t = t_(m)
    x = sum(np.sin(2 * np.pi * np.cumsum(D * r * (1 + 0.02 * np.sin(2 * np.pi * (4 + k) * t + k))) / SR) for k, r in enumerate((1.0, 1.06, 1.5)))
    return reverb((x * 0.3 + band(noise(m), 1500, 5000) * 0.3) * swell(m, 0.5), 1.2, 0.45, 5000)


@sound
def mirage_split():
    m = n(0.8)
    return reverb(glide(900, 2100, m) * swell(m, 0.6) * 0.5 + glide(910, 420, m) * swell(m, 0.3) * 0.5 + band(noise(m), 2500, 8000) * swell(m, 0.5) * 0.4, 0.8, 0.35, 7000)


@sound
def mirage_hurt():
    m = n(0.4)
    return glide(1300, 700, m) * swell(m, 0.1) * 0.7 + highp(noise(m), 3000) * np.exp(-t_(m) * 18) * 0.4


@sound
def mirage_death():
    m = n(1.4)
    return reverb(glide(1500, 160, m) * swell(m, 0.06) * 0.7 + grains(1.4, 700, 900, 6000, lambda q: (1 - q)), 1.0, 0.35, 6000)


@sound
def lampguard_voice():
    return reverb(throat(128, 118, 0.7, 0.4, ((480, 1.0), (1150, 0.7), (2500, 0.3))) * swell(n(0.7), 0.25), 0.8, 0.28, 3200)


@sound
def lampguard_alarm():
    return reverb(lay(1.7, *[(bell(D * 2.0, 0.9, 5), k * 0.2, 0.7) for k in range(6)]) + np.pad(throat(170, 230, 0.6, 0.5) * swell(n(0.6), 0.3), (0, n(1.7) - n(0.6))) * 0.8, 1.0, 0.3, 5000)


@sound
def lampguard_hurt():
    return lay(0.5, (throat(190, 130, 0.35, 0.6) * swell(n(0.35), 0.12), 0, 0.8), (metal(700, 16, 0.4), 0, 0.5))


@sound
def lampguard_death():
    return reverb(lay(1.5, (throat(200, 86, 0.9, 0.7) * swell(n(0.9), 0.08), 0, 0.9), (metal(520, 9, 0.8), 0.6, 0.6), (metal(760, 11, 0.6), 0.74, 0.4)), 0.8, 0.26, 4000)


@sound
def astrologer_voice():
    return reverb(throat(150, 176, 1.1, 0.3, ((420, 1.0), (980, 0.8), (2600, 0.4)), wob=0.02, wobf=4) * swell(n(1.1), 0.5), 1.2, 0.4, 4000)


@sound
def astrologer_ring():
    m = n(1.5); t = t_(m)
    return reverb((sum(np.sin(2 * np.pi * D * r * t + np.sin(2 * np.pi * 3 * t) * 2) for r in (1, 1.5, 2.12)) * 0.25 + gears(1.5, 10, 1900) * 0.5) * swell(m, 0.4), 1.0, 0.35, 5000)


@sound
def astrologer_death():
    return reverb(lay(1.8, (throat(230, 70, 1.2, 0.5) * swell(n(1.2), 0.08), 0, 0.9), *[(bell(D * r, 1.0, 4), 0.3 + k * 0.12, 0.4) for k, r in enumerate((2.0, 1.5, 1.06))]), 1.2, 0.35, 4000)


@sound
def hour_eater_voice():
    m = n(1.6)
    return reverb(throat(48, 66, 1.6, 1.0, ((240, 1.0), (520, 0.8), (1300, 0.3)), wob=0.03, wobf=11) * swell(m, 0.4) + gears(1.6, 11, 700) * 0.6, 1.2, 0.35, 3000)


@sound
def hour_eater_bite():
    return reverb(lay(0.9, (metal(180, 8, 0.8), 0.1, 0.8), (tick(260, 0.2, 24), 0.1, 1.0), (gears(0.6, 24, 900), 0.2, 0.7), (band(noise(n(0.14)), 600, 5000) * swell(n(0.14), 0.8), 0, 0.7)), 0.6, 0.2, 4000)


@sound
def hour_eater_hurt():
    return lay(0.6, (metal(300, 10, 0.6), 0, 0.9), (throat(110, 70, 0.4, 1.0) * swell(n(0.4), 0.1), 0, 0.7))


@sound
def hour_eater_death():
    m = n(3.4)
    slow = lay(3.4, *[(tick(900 * (1 - 0.5 * k / 26), 0.1, 50), 2.9 * (k / 26) ** 1.9, 0.7) for k in range(26)])
    return reverb(slow + lay(3.4, (throat(96, 30, 2.0, 1.0) * swell(n(2.0), 0.08), 0, 0.9), (bell(D * 0.5, 1.6, 1.6), 1.7, 0.9), (boom(1.4, 70, 28, 3), 1.7, 1.0)), 1.6, 0.35, 3600)


@sound
def queen_voice():
    m = n(1.4)
    v = throat(247, 262, 1.4, 0.15, ((520, 1.0), (1250, 0.9), (2800, 0.5)), wob=0.018, wobf=5.5)
    return reverb((v + throat(123, 131, 1.4, 0.3, ((420, 1.0), (1000, 0.5))) * 0.6) * swell(m, 0.35), 1.8, 0.45, 5000)


@sound
def queen_hurt():
    return reverb(lay(0.7, (throat(330, 250, 0.45, 0.3, ((620, 1.0), (1400, 0.8), (2900, 0.4))) * swell(n(0.45), 0.1), 0, 0.9), (tick(1500, 0.2, 30), 0, 0.5)), 0.9, 0.3, 5000)


@sound
def queen_dash():
    m = n(0.8)
    return reverb(band(noise(m), 700, 6500) * swell(m, 0.45) + lay(0.8, (metal(980, 9, 0.6), 0.26, 0.6)), 0.6, 0.22, 7000)


@sound
def queen_rise():
    m = n(3.4)
    return reverb(grains(3.4, 1600, 200, 3200, lambda q: np.clip(q / 0.7, 0, 1) ** 1.4 * np.clip((1 - q) / 0.2, 0, 1)) * 1.4 + boom(3.4, 40, 62, 0.6) * swell(m, 0.7) * 1.4 + np.pad(shards(2.0, 24, 700, 2600, 1.4, 0.5), (n(1.2), m))[:m], 1.6, 0.35, 3600)


@sound
def queen_slam():
    m = n(1.6)
    return reverb(boom(1.6, 84, 28, 3) * 1.4 + grains(1.6, 1500, 400, 4500, lambda q: (1 - q) ** 2) + shards(1.6, 16, 800, 2600, 0.4, 0.6), 1.0, 0.28, 4000)


@sound
def queen_break():
    m = n(3.6)
    return reverb(lay(3.6, (bell(D * 0.5, 3.0, 0.9), 0, 1.0), (bell(D * 0.53, 3.0, 0.9), 0.02, 0.9), (gears(2.4, 30, 1300), 0.2, 0.7), (boom(2.6, 80, 24, 1.6), 0, 1.3)) + shards(3.6, 40, 900, 4200, 2.4, 0.6), 2.0, 0.4, 5000)


@sound
def queen_death():
    m = n(4.4)
    v = throat(294, 147, 2.6, 0.15, ((520, 1.0), (1250, 0.9), (2800, 0.5)), wob=0.02, wobf=5)
    return reverb(lay(4.4, (v * swell(n(2.6), 0.12), 0, 1.0), (grains(3.0, 1500, 300, 4200, lambda q: (1 - q) ** 1.2), 1.0, 1.0), (bell(D, 2.6, 1.0), 1.7, 0.8), (bell(D * 1.26, 2.4, 1.1), 1.95, 0.6), (bell(D * 1.5, 2.2, 1.2), 2.2, 0.6)), 2.2, 0.45, 5000)


@sound
def dawn_alhora():
    """The first call of a morning that never came: a voice from a tower, and the birds of a garden."""
    call = lay(4.2, *[(throat(f0, f1, long, 0.12, ((560, 1.0), (1150, 0.9), (2700, 0.4)), wob=0.012, wobf=5) * swell(n(long), 0.3), at, 0.9) for f0, f1, at, long in ((220, 294, 0, 1.0), (294, 311, 0.95, 0.7), (311, 277, 1.6, 0.6), (277, 294, 2.15, 1.8))])
    birds = lay(4.2, *[(glide(rng.uniform(2600, 3600), rng.uniform(3200, 5200), n(0.07)) * swell(n(0.07), 0.4), rng.uniform(1.2, 4.0), 0.14) for _ in range(26)])
    return reverb(call + birds, 2.2, 0.5, 5000)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, np.asarray(fn(), dtype=np.float64))
    if os.environ.get("LIST"):
        print(", ".join('"%s"' % k for k in SOUNDS))
    print("wrote", len(SOUNDS))
