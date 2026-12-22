#!/usr/bin/env python3
"""Sounds for Astravale (docs/ASTRAVALE.md): porcelain, glass and drawn light, never flesh and never iron.
Made from synthesis with the helpers of tools/make_beyond_audio.py and original. From the project root:
    python3 tools/make_astravale_audio.py          (all of them)
    ONLY=ward_break python3 tools/make_astravale_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS. Everything tuned is tuned to E, the key of the land's music."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, save  # noqa: E402

rng = np.random.default_rng(8110)
SOUNDS = {}
E = 329.63


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def glass(f, sec, decay=1.0, hard=1.0):
    """A struck glass or crystal: high partials that do not agree, each gone in its own time."""
    m = n(sec); t = t_(m); out = np.zeros(m)
    for r, a, d in ((1.0, 1.0, 2.2), (2.32, 0.55, 3.6), (4.25, 0.4, 5.2), (6.63, 0.22, 8.0), (9.38, 0.12, 11.0)):
        if f * r > SR / 2 - 600: continue
        out += a * np.sin(2 * np.pi * f * r * t * (1 + rng.uniform(-0.002, 0.002)) + rng.random() * 6) * np.exp(-t * d * decay)
    k = n(0.02)
    out[:k] += highp(noise(k), 3000) * np.exp(-t_(k) * 200) * hard
    return out * 0.5


def clay(f, sec, decay=1.0):
    """Porcelain knocked: a short hollow note and the click of the glaze."""
    m = n(sec); t = t_(m)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 26 * decay) + 0.6 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 38 * decay) + 0.35 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 60 * decay)
    k = n(0.012)
    x[:k] += highp(noise(k), 2500) * np.exp(-t_(k) * 300) * 0.8
    return x


def lay(sec, *parts):
    m = n(sec); out = np.zeros(m)
    for x, at, g in parts:
        s = n(at); e = min(m, s + len(x))
        if e > s: out[s:e] += x[:e - s] * g
    return out


def shards(sec, count, lo, hi, spread, g=1.0):
    return lay(sec, *[(glass(rng.uniform(lo, hi), 0.7, 2.2), (rng.random() ** 1.6) * spread, g * rng.uniform(0.25, 1.0)) for _ in range(count)])


def swell(m, up):
    t = np.linspace(0, 1, m)
    return np.clip(t / up, 0, 1) ** 1.6 * np.clip((1 - t) / max(1 - up, 0.01), 0, 1) ** 1.3


def boom(sec, f0, f1, d=4.0):
    m = n(sec); t = t_(m)
    return glide(f0, f1, m) * np.exp(-t * d) + lowp(noise(m), 160) * np.exp(-t * d * 1.4) * 0.9


def voices(notes, sec, wob=5.0, breath=0.1):
    """A choir with nobody in it: stacked reeds of light on these notes."""
    m = n(sec); t = t_(m); out = np.zeros(m)
    for f in notes:
        for k in range(3):
            v = 1 + 0.004 * np.sin(2 * np.pi * (wob + k * 0.3) * t + k * 2) + (k - 1) * 0.003
            ph = 2 * np.pi * np.cumsum(f * v) / SR
            out += sum(np.sin(ph * h) * a for h, a in ((1, 1.0), (2, 0.45), (3, 0.28), (4, 0.1), (5, 0.08)))
    return out / (3 * len(notes)) + band(noise(m), 1800, 5200) * breath


@sound
def beam_draw():
    m = n(1.1); t = t_(m)
    return (glide(700, 2100, m) * 0.3 + glide(1405, 4180, m) * 0.18) * swell(m, 0.92) + glass(E * 6, 1.1, 2) * 0.2


@sound
def beam_burn():
    m = n(0.7); t = t_(m)
    hiss = band(noise(m), 900, 7000) * np.exp(-t * 7)
    return hiss * 0.9 + np.sign(np.sin(2 * np.pi * 164 * t)) * np.exp(-t * 9) * 0.25 + glide(2600, 300, m) * np.exp(-t * 10) * 0.6


@sound
def astra_bridge():
    m = n(2.4)
    run = lay(2.4, *[(glass(E * r, 1.4, 1.4), 0.1 + k * 0.16, 0.6) for k, r in enumerate((1, 1.125, 1.25, 1.5, 1.667, 2, 2.25, 2.5, 3))])
    return reverb(run + voices([E, E * 1.5], 2.4) * swell(m, 0.5) * 0.4, 1.2, 0.3, 6000)


@sound
def astra_bridge_out():
    m = n(1.6)
    run = lay(1.6, *[(glass(E * r, 1.0, 2.0), k * 0.09, 0.5) for k, r in enumerate((3, 2.5, 2, 1.667, 1.4, 1.06))])
    return reverb(run + glide(420, 90, m) * np.exp(-t_(m) * 2.5) * 0.5, 1.0, 0.3, 5000)


@sound
def porcelain_tick():
    return lay(0.5, (clay(1450, 0.2), 0, 0.8), (clay(1120, 0.2), 0.07, 0.6), (clay(1760, 0.2), 0.13, 0.4))


@sound
def porcelain_hurt():
    return lay(0.45, (clay(620, 0.3), 0, 1.0), (glass(2300, 0.4, 3), 0.005, 0.4), (clay(980, 0.2), 0.05, 0.5))


@sound
def porcelain_break():
    m = n(1.7)
    return reverb(lay(1.7, (clay(380, 0.4, 0.6), 0, 1.2), (shards(1.6, 26, 1500, 5200, 0.7), 0.01, 0.8)) + highp(noise(m), 2200) * np.exp(-t_(m) * 12) * 0.5, 0.5, 0.16, 7000)


@sound
def warden_voice():
    m = n(1.0)
    return reverb(voices([98, 147], 1.0, 3.0, 0.05) * swell(m, 0.25) + lay(1.0, (clay(300, 0.4, 0.6), 0, 0.7)), 0.8, 0.3, 2500)


@sound
def guardian_wake():
    m = n(1.4)
    return reverb(voices([E * 0.5, E * 0.75], 1.4) * swell(m, 0.4) * 0.7 + lay(1.4, (glass(E * 2, 1.2, 1.5), 0.35, 0.8), (glass(E * 3, 1.0, 1.5), 0.45, 0.5)), 0.9, 0.3, 5000)


@sound
def ward_hit():
    return lay(0.6, (glass(E * 2.5, 0.6, 3), 0, 0.8), (glass(E * 3.76, 0.5, 4), 0.006, 0.5))


@sound
def ward_break():
    m = n(2.0)
    return reverb(shards(2.0, 40, 1200, 6500, 0.55, 0.9) + glide(900, 120, m) * np.exp(-t_(m) * 5) * 0.8 + boom(2.0, 130, 50, 5) * 0.7, 0.8, 0.22, 7000)


@sound
def ward_wave():
    m = n(0.6); t = t_(m)
    return boom(0.6, 120, 60, 9) * 0.8 + band(noise(m), 500, 3000) * np.exp(-t * 11) * 0.7 + glass(E * 2, 0.6, 4) * 0.4


@sound
def wardstone_hurt():
    return lay(0.8, (glass(E * 1.5, 0.8, 2), 0, 1.0), (glass(E * 2.13, 0.6, 3), 0.01, 0.5))


@sound
def wardstone_break():
    m = n(3.4)
    return reverb(shards(3.4, 60, 900, 6000, 1.1, 0.9) + boom(3.4, 110, 34, 2.4) * 1.1 + voices([E * 0.5, E * 0.53, E * 0.75], 3.4, 6) * swell(m, 0.08) * 0.5, 1.6, 0.3, 5500)


@sound
def ward_hum():
    m = n(2.6)
    return voices([E * 0.5, E * 0.5 * 1.498], 2.6, 1.2, 0.03) * swell(m, 0.5) * 0.7


@sound
def lumen_voice():
    m = n(1.1)
    return reverb(voices([E * 2, E * 2.5], 1.1, 6, 0.15) * swell(m, 0.3), 1.0, 0.35, 6000)


@sound
def glasswing_call():
    m = n(0.6); t = t_(m)
    chirp = lambda a, b, s: glide(a, b, n(s)) * swell(n(s), 0.2)
    return lay(0.6, (chirp(3600, 5200, 0.09), 0, 0.7), (chirp(4800, 3300, 0.12), 0.1, 0.7), (chirp(4100, 5600, 0.1), 0.25, 0.5), (glass(4200, 0.3, 5), 0.1, 0.2))


@sound
def glasswing_break():
    return shards(0.9, 14, 2600, 7500, 0.22, 0.9)


@sound
def prism_split():
    m = n(1.0)
    return reverb(lay(1.0, (glass(E * 4, 0.9, 2), 0, 0.7), (glass(E * 5, 0.9, 2), 0.05, 0.7), (glass(E * 6, 0.9, 2), 0.1, 0.7)) + band(noise(m), 2500, 9000) * swell(m, 0.12) * 0.4, 0.7, 0.3, 8000)


@sound
def prism_voice():
    return reverb(lay(0.8, *[(glass(E * r, 0.6, 2.4), k * 0.07, 0.6) for k, r in enumerate((4, 3.76, 5.0))]), 0.6, 0.25, 7000)


@sound
def cantor_song():
    m = n(3.2); t = t_(m)
    line = np.zeros(m)
    for k, r in enumerate((1.0, 1.25, 1.5, 1.4)):
        x = voices([E * r, E * r * 1.5], 1.3, 5.5, 0.08) * swell(n(1.3), 0.35)
        s = n(k * 0.62); line[s:s + len(x)] += x[:m - s]
    return reverb(line, 1.8, 0.45, 5500)


@sound
def cantor_voice():
    m = n(1.6)
    return reverb(voices([E, E * 1.5], 1.6, 4.5, 0.06) * swell(m, 0.4), 1.2, 0.4, 4500)


@sound
def colossus_rise():
    m = n(3.4); t = t_(m)
    grind = band(noise(m), 60, 420) * swell(m, 0.6) * 1.6
    knocks = lay(3.4, *[(boom(0.6, rng.uniform(70, 120), 45, 7), 0.2 + k * 0.23, rng.uniform(0.5, 1.0)) for k in range(12)])
    return reverb(grind + knocks + voices([82, 123], 3.4, 2, 0.02) * swell(m, 0.8) * 0.7, 1.2, 0.25, 2200)


@sound
def colossus_groan():
    m = n(2.0)
    return reverb(voices([61, 65, 92], 2.0, 3, 0.03) * swell(m, 0.2) * 1.2 + band(noise(m), 80, 500) * swell(m, 0.3), 1.2, 0.3, 1800)


@sound
def colossus_hurt():
    m = n(0.6)
    return boom(0.6, 170, 80, 9) + band(noise(m), 300, 2200) * np.exp(-t_(m) * 16) * 0.8


@sound
def colossus_break():
    m = n(4.0)
    knocks = lay(4.0, *[(boom(0.9, rng.uniform(70, 150), 40, 5), (rng.random() ** 1.4) * 2.4, rng.uniform(0.4, 1.1)) for _ in range(22)])
    return reverb(knocks + band(noise(m), 100, 900) * swell(m, 0.12) * 1.2 + shards(4.0, 20, 1200, 4000, 1.8, 0.4), 1.4, 0.28, 3000)


@sound
def skyray_call():
    m = n(2.4); t = t_(m)
    f = 210 + 190 * np.sin(np.pi * np.clip(t / 2.0, 0, 1)) ** 2
    ph = 2 * np.pi * np.cumsum(f) / SR
    return reverb((np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3.01 * ph)) * swell(m, 0.3) * 0.6, 1.8, 0.4, 4000)


@sound
def skyray_hurt():
    m = n(0.8)
    return reverb(glide(620, 260, m) * swell(m, 0.1) * 0.7 + glass(1700, 0.8, 3) * 0.6, 0.7, 0.25, 5000)


@sound
def skyray_death():
    m = n(3.0)
    return reverb(glide(520, 70, m) * swell(m, 0.1) + shards(3.0, 34, 1200, 5200, 1.4, 0.7), 1.6, 0.35, 4500)


@sound
def rune_hammer():
    m = n(1.4)
    return reverb(boom(1.4, 150, 42, 4.5) * 1.3 + lay(1.4, (glass(E * 0.75, 1.3, 1.2), 0, 1.0), (glass(E * 1.13, 1.1, 1.6), 0, 0.5)), 0.9, 0.22, 4500)


@sound
def crystal_burst():
    return reverb(lay(2.2, (shards(2.0, 30, 1400, 6200, 0.35), 0, 0.8), *[(glass(E * r, 1.9, 0.9), 0.02 * k, 0.7) for k, r in enumerate((2, 2.5, 3, 3.75))]), 1.3, 0.3, 7000)


@sound
def war_horn():
    m = n(3.0); t = t_(m)
    out = np.zeros(m)
    for f, g in ((82.4, 1.0), (123.6, 0.7), (87.3, 0.4)):
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.012 * np.clip(1 - t * 3, 0, 1))) / SR
        out += g * sum(np.sin(ph * h) / h ** 0.8 for h in range(1, 11))
    return reverb(out * swell(m, 0.2) * 0.3, 1.8, 0.35, 2600)


@sound
def region_taken():
    chord = lay(4.0, *[(glass(E * r, 3.6, 0.6), 0.1 * k, 0.6) for k, r in enumerate((0.5, 1, 1.25, 1.5, 2, 2.5, 3))])
    m = n(4.0)
    return reverb(chord + voices([E * 0.5, E * 0.75, E, E * 1.25], 4.0, 5, 0.04) * swell(m, 0.25) * 0.8 + boom(4.0, 90, 41, 2.0) * 0.7, 2.0, 0.35, 6000)


@sound
def region_lost():
    m = n(3.2)
    return reverb(voices([E * 0.5, E * 0.53, E * 0.71], 3.2, 3, 0.04) * swell(m, 0.15) + glide(330, 82, m) * np.exp(-t_(m) * 1.3) * 0.6 + shards(3.2, 14, 1200, 3500, 0.8, 0.4), 1.8, 0.35, 3500)


@sound
def astra_won():
    m = n(6.0)
    rise = lay(6.0, *[(glass(E * r, 4.0, 0.5), 0.22 * k, 0.55) for k, r in enumerate((0.5, 0.75, 1, 1.25, 1.5, 2, 2.5, 3, 4))])
    return reverb(rise + voices([E * 0.5, E * 0.75, E, E * 1.25, E * 1.5], 6.0, 5, 0.03) * swell(m, 0.45), 2.4, 0.4, 7000)


@sound
def astrarch_voice():
    m = n(2.6); t = t_(m)
    out = np.zeros(m)
    for k, r in enumerate((1.0, 0.94, 1.19, 0.89)):
        x = voices([110 * r, 165 * r, 220 * r, 331 * r], 0.8, 4, 0.12) * swell(n(0.8), 0.2)
        s = n(k * 0.5); out[s:s + len(x)] += x[:m - s]
    return reverb(out * 1.1, 2.2, 0.5, 3800)


@sound
def astrarch_hurt():
    return reverb(lay(0.9, (clay(240, 0.5, 0.5), 0, 1.0), (glass(E * 1.06, 0.8, 1.6), 0.01, 0.7)), 0.8, 0.3, 4500)


@sound
def astrarch_dash():
    m = n(0.9)
    return band(noise(m), 300, 5000) * swell(m, 0.3) + glide(180, 900, m) * swell(m, 0.5) * 0.5


@sound
def astrarch_end():
    m = n(6.5)
    rise = glide(82, 660, m) * swell(m, 0.55) * 0.4
    return reverb(rise + boom(6.5, 80, 28, 0.9) * 1.1 + shards(6.5, 70, 800, 6500, 3.6, 0.7) + voices([E * 0.5, E, E * 1.25, E * 2], 6.5, 5, 0.05) * swell(m, 0.4), 2.6, 0.4, 6000)


@sound
def stars_fall():
    m = n(1.6)
    return reverb(sum(lay(1.6, (glide(f, f * 0.35, n(1.0)) * swell(n(1.0), 0.5), 0.12 * k, 0.4)) for k, f in enumerate((3300, 2900, 3800, 2500))) + band(noise(m), 1500, 7000) * swell(m, 0.6) * 0.3, 1.2, 0.35, 7000)


@sound
def star_strike():
    m = n(1.0)
    return reverb(boom(1.0, 160, 50, 6) + glass(E * 2, 1.0, 2) * 0.8 + band(noise(m), 800, 6000) * np.exp(-t_(m) * 13) * 0.6, 0.6, 0.2, 6000)


@sound
def star_nova():
    m = n(4.5); t = t_(m)
    return reverb(boom(4.5, 95, 26, 1.2) * 1.5 + band(noise(m), 200, 9000) * np.exp(-t * 2.2) * 1.0 + voices([E, E * 1.06, E * 1.5], 4.5, 7, 0.05) * np.exp(-t * 1.1) * 0.7, 2.0, 0.35, 6000)


@sound
def planet_fall():
    m = n(3.0)
    return reverb(band(noise(m), 60, 700) * swell(m, 0.75) + boom(3.0, 60, 30, 0.8) * swell(m, 0.8) * 1.4 + glide(240, 70, m) * swell(m, 0.6) * 0.5, 1.4, 0.3, 2400)


@sound
def sky_lean():
    m = n(3.0)
    return reverb(voices([E * 0.5, E * 0.53, E * 0.75, E * 0.8], 3.0, 1.0, 0.05) * swell(m, 0.5) + glide(70, 150, m) * swell(m, 0.6) * 0.7, 1.6, 0.35, 3000)


@sound
def boss_bells_astrarch():
    """It comes in to six strokes of glass and clay falling through E, each a little nearer."""
    hits = (0.0, 0.9, 1.8, 2.4, 3.0, 3.6)
    notes = (2.0, 1.5, 1.6, 1.0, 1.06, 0.5)
    parts = []
    for at, r in zip(hits, notes):
        parts += [(glass(E * r, 5.0, 0.45), at, 0.9), (glass(E * r * 0.5, 5.0, 0.4), at, 0.7), (boom(2.0, 90, 38, 2.4), at, 0.6)]
    m = n(8.0)
    return reverb(lay(8.0, *parts) + voices([E * 0.25, E * 0.5, E * 0.75], 8.0, 3, 0.03) * swell(m, 0.55) * 0.5, 2.6, 0.4, 5500)


@sound
def glaive_swing():
    m = n(0.42)
    return band(noise(m), 700, 6500) * swell(m, 0.35) * 0.8 + glide(520, 1150, m) * swell(m, 0.4) * 0.3 + glide(1043, 2290, m) * swell(m, 0.4) * 0.14


@sound
def glaive_crescent():
    m = n(1.0)
    return reverb(glide(1900, 640, m) * swell(m, 0.06) * 0.6 + band(noise(m), 1500, 9000) * np.exp(-t_(m) * 9) * 0.6 + glass(E * 3, 1.0, 1.6) * 0.7, 0.6, 0.25, 7000)


@sound
def hoop_shot():
    m = n(0.7)
    return reverb(glass(E * 4, 0.7, 2.4) * 0.7 + glide(3600, 900, m) * np.exp(-t_(m) * 12) * 0.7 + band(noise(m), 2500, 10000) * np.exp(-t_(m) * 22) * 0.5, 0.4, 0.2, 8000)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, fn())
    print("wrote", len(SOUNDS))
