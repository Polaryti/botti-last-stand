#!/usr/bin/env python3
"""Sounds for Endins (docs/ENDINS.md): clay that wakes, walks and breaks, the eyelid that turns, the Lidkeeper.
Synthesis with the helpers of tools/make_beyond_audio.py and tools/make_conquest_audio.py, and original. From the root:
    python3 tools/make_endins_audio.py           (all of them)
    ONLY=clay_break python3 tools/make_endins_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS; then tools/pack_sounds.py."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, metal, save  # noqa: E402
from make_conquest_audio import lay, swell, boom, tick, throat, grains, bell  # noqa: E402

rng = np.random.default_rng(7272)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def pot(f, sec=0.35, d=16.0, bright=1.0):
    """Fired clay struck: a short dull ring with partials that are nobody's scale."""
    m = n(sec); t = t_(m)
    x = sum(a * np.sin(2 * np.pi * f * r * t + p) * np.exp(-t * d * r ** 0.6) for r, a, p in ((1, 1, 0), (1.58, 0.6, 1), (2.24, 0.5, 2), (2.92, 0.35 * bright, 0), (4.1, 0.2 * bright, 1)))
    return x + band(noise(m), f * 1.5, min(f * 9, 9000)) * np.exp(-t * d * 4) * 0.7 * bright


def sherds(sec, count, lo, hi, g=1.0, early=2.0):
    """What is left of a pot, coming down."""
    parts = [(pot(rng.uniform(lo, hi), 0.22, rng.uniform(20, 40)), rng.random() ** early * (sec - 0.25), g * rng.uniform(0.25, 1.0)) for _ in range(count)]
    return lay(sec, *parts)


def grind(sec, lo, hi, rate, up=0.3):
    """Stone turning on stone."""
    m = n(sec); t = t_(m)
    beat = 0.55 + 0.45 * np.sin(2 * np.pi * rate * t + 0.6 * np.sin(2 * np.pi * rate * 0.31 * t)) ** 2
    return (band(noise(m), lo, hi) * beat + lowp(noise(m), lo * 1.3) * 0.7) * swell(m, up)


def jar_voice(f0, f1, sec, rough=0.6, size=1.0):
    """A breath over the mouth of a jar, with a voice somewhere in it."""
    m = n(sec); t = t_(m)
    f = np.linspace(f0, f1, m) * (1 + 0.012 * np.sin(2 * np.pi * 4.3 * t))
    blow = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.25 * np.sin(4 * np.pi * np.cumsum(f) / SR)
    air = band(noise(m), f0 * 1.5, f0 * 7) * 0.5
    speech = throat(f0 * 0.5, f1 * 0.5, sec, rough, ((300 / size, 1.0), (720 / size, 0.6), (1500 / size, 0.2)), 0.03, 5) * 0.8
    return (blow * 0.8 + air + speech) * swell(m, 0.3)


# --- Clay --------------------------------------------------------------------------------------------------------

@sound
def clay_tick():
    return pot(rng.uniform(700, 900), 0.2, 30)


@sound
def clay_hurt():
    return reverb(lay(0.5, (pot(330, 0.4, 14), 0, 1.0), (pot(520, 0.3, 20), 0.03, 0.5), (sherds(0.4, 5, 900, 2200), 0.05, 0.4)), 0.4, 0.16, 5200)


@sound
def clay_break():
    return reverb(lay(1.6, (boom(0.5, 120, 48, 9), 0, 0.9), (pot(240, 0.6, 9), 0, 1.0), (pot(410, 0.4, 14), 0.02, 0.8), (sherds(1.5, 26, 500, 2600), 0.04, 0.8), (highp(noise(n(0.12)), 2600) * np.exp(-t_(n(0.12)) * 40), 0, 0.7)), 0.8, 0.24, 5600)


@sound
def sleeper_voice():
    return reverb(jar_voice(104, 88, 1.0), 1.1, 0.34, 2600)


@sound
def sleeper_wake():
    """The clay lets go of the stone, and there is a breath."""
    return reverb(lay(1.5, (grind(0.7, 260, 1500, 9, 0.4), 0, 0.9), (sherds(0.6, 9, 700, 1800, 0.6, 1.2), 0.1, 0.7), (jar_voice(82, 118, 0.9), 0.5, 1.0)), 1.0, 0.3, 3600)


@sound
def sleeper_stone():
    """And back."""
    return reverb(lay(1.0, (grind(0.5, 300, 1900, 14, 0.15), 0, 0.8), (pot(190, 0.6, 9, 0.4), 0.36, 1.2), (boom(0.4, 90, 50, 12), 0.38, 0.6)), 0.8, 0.26, 3400)


@sound
def lamp_voice():
    m = n(1.4); t = t_(m)
    whisper = band(noise(m), 1400, 5200) * (0.5 + 0.5 * np.sin(2 * np.pi * 6.5 * t) ** 2) * 0.6
    return reverb((jar_voice(196, 148, 1.4, 0.3, 0.8) * 0.8 + whisper) * swell(m, 0.35) + metal(1240, 3, 1.4) * 0.06, 1.5, 0.45, 5200)


@sound
def lamp_dark():
    """The lamp's lid lifted: every other sound goes in."""
    m = n(1.2); t = t_(m)
    draw = band(noise(m), 200, 1400) * np.linspace(0, 1, m) ** 2.2 * np.clip((1 - np.linspace(0, 1, m)) * 14, 0, 1)
    return reverb(draw * 1.2 + glide(520, 70, m) * np.linspace(0, 1, m) ** 1.6 * np.clip((1 - np.linspace(0, 1, m)) * 14, 0, 1) * 0.7 + metal(880, 9, 1.2) * 0.12, 1.0, 0.35, 3800)


@sound
def reaper_voice():
    return reverb(lay(0.9, (jar_voice(232, 300, 0.45, 0.9, 0.7), 0, 0.9), (jar_voice(310, 196, 0.45, 0.9, 0.7), 0.4, 1.0), (grains(0.8, 260, 2600, 7600, lambda k: 1 - k), 0, 0.25)), 0.8, 0.26, 5200)


@sound
def reaper_whirl():
    m = n(1.8); t = t_(m)
    turn = 2 * np.pi * np.cumsum(np.linspace(3.0, 5.4, m)) / SR
    cut = np.clip(np.sin(turn), 0, 1) ** 3 + np.clip(np.sin(turn + np.pi), 0, 1) ** 3
    return reverb((band(noise(m), 900, 4200) * cut * 1.1 + band(noise(m), 260, 900) * 0.3 + metal(2600, 1.2, 1.8) * cut * 0.10) * swell(m, 0.12), 0.7, 0.2, 6200)


@sound
def runner_voice():
    return reverb(lay(0.8, (throat(400, 660, 0.35, 0.8, ((900, 1.0), (1900, 0.8), (3100, 0.4)), 0.05, 9) * swell(n(0.35), 0.3), 0, 0.9), (throat(640, 320, 0.45, 0.9, ((800, 1.0), (1700, 0.8), (2900, 0.4)), 0.06, 11) * swell(n(0.45), 0.15), 0.32, 1.0), (pot(840, 0.2, 26), 0, 0.25)), 0.7, 0.24, 5600)


@sound
def runner_hurt():
    return reverb(lay(0.4, (throat(760, 420, 0.3, 1.1, ((1000, 1.0), (2100, 0.8)), 0.08, 18) * swell(n(0.3), 0.08), 0, 0.9), (pot(620, 0.3, 20), 0, 0.7)), 0.4, 0.18, 5600)


@sound
def heron_call():
    x = [(throat(520, 410, 0.26, 1.5, ((1100, 1.0), (2400, 0.8)), 0.1, 40) * swell(n(0.26), 0.12), at, g) for at, g in ((0, 0.9), (0.3, 1.0))]
    return reverb(lay(0.8, *x, (pot(1200, 0.25, 22), 0, 0.2)), 1.0, 0.32, 5200)


@sound
def heron_break():
    return reverb(lay(0.9, (pot(760, 0.4, 14), 0, 1.0), (pot(1160, 0.3, 18), 0.02, 0.7), (sherds(0.85, 14, 1300, 4200, 0.8), 0.03, 0.8)), 0.7, 0.24, 7200)


@sound
def millstone_voice():
    return reverb(lay(1.7, (jar_voice(58, 47, 1.6, 1.0, 1.7), 0, 1.3), (pot(120, 0.7, 7, 0.4), 0.05, 0.6)), 1.6, 0.36, 2200)


@sound
def millstone_roll():
    m = n(2.2)
    return reverb(grind(2.2, 90, 900, 5.2, 0.15) * 1.3 + lay(2.2, *[(boom(0.22, 82, 46, 16), 0.1 + k * 0.19, rng.uniform(0.3, 0.7)) for k in range(10)]), 0.8, 0.22, 2800)


# --- Stones, the eyelid and the sun -----------------------------------------------------------------------------

@sound
def sunstone_hum():
    m = n(2.0); t = t_(m)
    return reverb(sum(a * np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 0.7 * t)) for f, a in ((220, 0.6), (277, 0.4), (330, 0.35), (660, 0.12))) * swell(m, 0.4) * 0.6, 1.6, 0.4, 4200)


@sound
def sunstone_hurt():
    return reverb(lay(0.8, (bell(660, 0.8, 5), 0, 0.5), (pot(280, 0.4, 14), 0, 0.9), (sherds(0.4, 4, 1200, 2600), 0.05, 0.4)), 0.8, 0.26, 5600)


@sound
def sunstone_break():
    return reverb(lay(2.6, (boom(0.8, 130, 40, 6), 0, 1.0), (pot(200, 0.7, 8), 0, 1.0), (sherds(1.8, 24, 600, 3000), 0.05, 0.8), *[(bell(f, 1.8, 2.4), 0.12 + 0.09 * k, 0.32) for k, f in enumerate((440, 554, 660, 880))]), 1.6, 0.36, 5600)


@sound
def eyelid_turn():
    """Forty tonnes of iron, a long way up."""
    return reverb(grind(3.4, 60, 420, 1.7, 0.4) * 1.1 + lay(3.4, *[(metal(rng.uniform(150, 260), 5, 0.9) * 0.4, 0.3 + k * 0.62, rng.uniform(0.3, 0.8)) for k in range(5)]), 2.4, 0.5, 1900)


@sound
def eyelid_shut():
    return reverb(lay(3.4, (grind(1.0, 90, 700, 7, 0.8), 0, 1.0), (metal(98, 1.3, 2.6) * 0.9, 0.9, 1.1), (boom(1.8, 88, 22, 2.4), 0.9, 1.7), (metal(231, 2.4, 1.8) * 0.5, 0.92, 0.7)), 2.8, 0.5, 2200)


@sound
def day_beam():
    m = n(2.2); t = t_(m)
    rise = sum(a * np.sin(2 * np.pi * f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)) * t) for f, a in ((440, 0.5), (554.4, 0.45), (659.3, 0.45), (880, 0.3), (1318.5, 0.18)))
    return reverb((rise * np.clip(t / 0.35, 0, 1) * np.exp(-np.maximum(t - 0.5, 0) * 1.6) + highp(noise(m), 4200) * np.clip(t / 0.3, 0, 1) * np.exp(-t * 2.0) * 0.4) * 0.8 + lay(2.2, (boom(0.5, 150, 60, 9), 0.3, 0.8)), 1.8, 0.42, 7600)


@sound
def endins_won():
    """Morning, everywhere, for good."""
    notes = ((0, 220), (0.0, 330), (0.32, 440), (0.64, 554.4), (0.96, 659.3), (1.28, 880), (1.9, 1108.7), (1.9, 659.3), (1.9, 440))
    parts = [(bell(f, 3.4, 1.3), at, 0.42) for at, f in notes]
    m = n(5.4)
    return reverb(lay(5.4, *parts, (grind(1.6, 60, 420, 2, 0.4), 0, 0.4)) + lowp(noise(m), 300) * swell(m, 0.5) * 0.12, 2.6, 0.45, 6800)


# --- The Lidkeeper ----------------------------------------------------------------------------------------------

@sound
def lidkeeper_voice():
    return reverb(lay(2.6, (jar_voice(55, 44, 2.4, 1.1, 2.0), 0, 1.4), (throat(41, 36, 2.3, 1.2, ((190, 1.0), (460, 0.8), (980, 0.3)), 0.03, 4) * swell(n(2.3), 0.3), 0.05, 1.1), (metal(74, 1.6, 2.4) * 0.35, 0.1, 0.8)), 2.4, 0.46, 2200)


@sound
def boss_bells_lidkeeper():
    """The hour struck over a whole world: four steps down, as its tune goes, and the low one twice."""
    parts = []
    for k, (at, f) in enumerate(((0.0, 440.0), (0.7, 392.0), (1.4, 349.2), (2.1, 329.6), (2.8, 164.8), (3.5, 110.0))):
        long = 4.6 if k > 3 else 3.2
        parts += [(bell(f, long, 1.1 if k > 3 else 1.6), at, 0.85 if k > 3 else 0.6), (metal(f * 0.5, 1.5, long) * 0.25, at, 0.8), (boom(0.8, 74, 38, 5), at, 0.9 if k > 3 else 0.4)]
    return reverb(lay(8.0, *parts, (grind(3.0, 60, 380, 1.6, 0.6), 0.2, 0.35)), 2.8, 0.42, 5200)


@sound
def lidkeeper_hurt():
    return reverb(lay(0.8, (metal(164, 6, 0.8) * 0.6, 0, 0.9), (pot(140, 0.6, 9), 0, 1.0), (jar_voice(72, 56, 0.6, 1.2, 1.8), 0.03, 0.8)), 1.0, 0.3, 3400)


@sound
def lidkeeper_stone():
    return reverb(lay(1.8, (grind(1.1, 130, 1200, 8, 0.2), 0, 1.2), (pot(96, 1.0, 5, 0.3), 0.95, 1.5), (boom(0.8, 70, 30, 5), 0.98, 1.2)), 1.6, 0.4, 2600)


@sound
def lidkeeper_dash():
    m = n(1.0)
    return reverb(band(noise(m), 160, 2600) * swell(m, 0.35) * 1.3 + metal(118, 3, 1.0) * swell(m, 0.3) * 0.4 + lay(1.0, (boom(0.4, 80, 40, 9), 0.55, 1.0)), 1.0, 0.3, 4200)


@sound
def lidkeeper_plates():
    """Plates of iron let go all at once, and gone up into the dark."""
    parts = [(metal(rng.uniform(300, 720), 6, 0.7) * 0.4, k * 0.07, rng.uniform(0.5, 1.0)) for k in range(6)]
    m = n(1.5)
    return reverb(lay(1.5, *parts) + band(noise(m), 700, 3800) * swell(m, 0.5) * 0.5, 1.3, 0.34, 5200)


@sound
def lidkeeper_death():
    return reverb(lay(6.2, (lidkeeper_voice()[:n(2.6)], 0, 1.0), (jar_voice(60, 24, 2.6, 1.2, 2.2), 1.0, 1.2), (boom(1.8, 78, 20, 2.4), 3.1, 1.8), (metal(90, 1.0, 2.8) * 0.7, 3.15, 1.0), (sherds(2.4, 36, 260, 1900), 3.2, 1.0)), 2.6, 0.45, 3200)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, np.asarray(fn(), dtype=np.float64))
    print(", ".join('"%s"' % k for k in SOUNDS))
    print("wrote", len(SOUNDS))
