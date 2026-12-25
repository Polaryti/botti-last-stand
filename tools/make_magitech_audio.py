#!/usr/bin/env python3
"""Sounds for the Magitechian (DEC-036): its weapons, its machines and its bench. Made from synthesis with
the helpers of tools/make_beyond_audio.py, and original. Run from the project root:
    python3 tools/make_magitech_audio.py          (all of them)
    ONLY=spark_shot python3 tools/make_magitech_audio.py
Each sound here is listed in Sfx.NAMES."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, env, noise, band, lowp, highp, glide, reverb, save, thud

rng = np.random.default_rng(3636)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def crackle(m, rate, lo=1800, hi=9000, fall=5.0):
    """A run of tiny electric snaps, thinning out as it goes."""
    out = np.zeros(m)
    for _ in range(int(rate * m / SR)):
        at = int(m * rng.random() ** 1.7)
        k = min(n(0.004 + rng.random() * 0.01), m - at)
        if k > 40:
            out[at:at + k] += band(noise(k), lo, hi) * np.exp(-np.linspace(0, 7, k)) * (0.4 + rng.random())
    return out * np.exp(-np.linspace(0, fall, m))


def arc(m, f0, f1, buzz=90):
    """A discharge: a falling whistle torn up by a mains-like buzz."""
    t = t_(m)
    tear = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * buzz * t + 2.0 * np.sin(2 * np.pi * 13 * t)))
    return (glide(f0, f1, m) * 0.6 + glide(f0 * 1.51, f1 * 1.49, m) * 0.3) * tear


def lay(m, *parts):
    out = np.zeros(m)
    for x, at in parts:
        s = n(at)
        e = min(m, s + len(x))
        if e > s:
            out[s:e] += x[:e - s]
    return out


@sound
def spark_shot():
    """A spark jumping off its prongs: a snap, and a short falling zip."""
    m = n(0.2)
    return arc(m, 2100, 520) * env(m, 0.01, 4) + crackle(m, 120) * 0.8 + lay(m, (highp(noise(n(0.012)), 3000) * 1.6, 0))


@sound
def gauntlet():
    """A punch with a storm in it."""
    m = n(0.34)
    return thud(m, 0.0, 1.0, 95) + lowp(noise(m), 900) * env(m, 0.02, 5) * 1.2 + arc(m, 900, 160, 70) * env(m, 0.02, 3) * 0.9 + crackle(m, 110) * 0.9


@sound
def coil_lance():
    """Two rails and everything the coils held: a crack, and the air closing behind the bolt."""
    m = n(0.75)
    crack = lay(m, (highp(noise(n(0.02)), 1500) * 2.6, 0.0))
    body = arc(m, 3400, 120, 120) * env(m, 0.004, 5)
    tail = band(noise(m), 300, 2200) * env(m, 0.03, 4) * 0.7
    return reverb(crack + body + tail + thud(m, 0.0, 0.9, 70) + crackle(m, 60) * 0.6, 0.6, 0.22, 4000)


@sound
def scatter_horn():
    """Six sparks out of a brass horn: a bark with the horn's own note in it."""
    m = n(0.42)
    t = t_(m)
    horn = sum(np.sin(2 * np.pi * 174 * k * t) / k for k in (1, 2, 3, 4)) * env(m, 0.01, 5) * 0.5
    return horn + lowp(noise(m), 1600) * env(m, 0.005, 6) * 2.0 + crackle(m, 220) + thud(m, 0.0, 0.9, 85)


@sound
def disc():
    """A toothed disc let go: a spring, and the blade singing as it spins away."""
    m = n(0.5)
    t = t_(m)
    ring = (np.sin(2 * np.pi * 1320 * t) * 0.5 + np.sin(2 * np.pi * 2210 * t) * 0.3) * (0.6 + 0.4 * np.sin(2 * np.pi * 34 * t)) * env(m, 0.03, 2.6)
    return ring * 0.8 + lay(m, (band(noise(n(0.05)), 900, 5000) * env(n(0.05), 0.02, 3) * 2.0, 0)) + band(noise(m), 700, 3000) * env(m, 0.1, 3) * 0.5


@sound
def lens():
    """One pulse of a burning beam."""
    m = n(0.13)
    return arc(m, 1500, 1050, 160) * env(m, 0.05, 2.5) + crackle(m, 90) * 0.4


@sound
def star_mortar():
    """A heavy star leaving a wide bell: a deep cough, and a bright ring that climbs after it."""
    m = n(0.7)
    t = t_(m)
    ring = sum(np.sin(2 * np.pi * f * (1 + 0.12 * t) * t) / (k + 1) for k, f in enumerate((660, 990, 1480))) * env(m, 0.06, 3.0) * 0.5
    return reverb(thud(m, 0.0, 1.4, 58) + lowp(noise(m), 700) * env(m, 0.01, 5) * 1.6 + ring, 0.5, 0.2, 4000)


@sound
def mist_pipe():
    """Three bubbles blown, one after another: a breath, and each one's round little pop."""
    m = n(0.5)
    t = t_(m)
    breath = band(noise(m), 500, 1800) * env(m, 0.08, 3.5) * 0.35
    out = breath
    for at, f in ((0.02, 420), (0.12, 520), (0.22, 640)):
        k = n(0.16)
        tk = t_(k)
        out = out + lay(m, (np.sin(2 * np.pi * (f + 900 * tk) * tk) * env(k, 0.02, 4) * 0.9, at))
    return out


@sound
def storm_harp():
    """A string plucked, and the lightning that answers it."""
    m = n(0.55)
    t = t_(m)
    string = sum(np.sin(2 * np.pi * 587 * k * t) * np.exp(-t * 5 * k) / k for k in range(1, 7)) * 0.8
    return reverb(string * env(m, 0.002, 2) + arc(m, 3200, 500, 140) * env(m, 0.004, 7) * 0.8 + crackle(m, 120) * 0.6, 0.4, 0.18, 6000)


@sound
def spark_bounce():
    """A spark glancing off stone."""
    m = n(0.16)
    t = t_(m)
    return np.sin(2 * np.pi * (2600 + 500 * np.exp(-t * 60)) * t) * env(m, 0.004, 6) * 0.7 + crackle(m, 60) * 0.5


@sound
def spark_burst():
    """A small burst of light."""
    m = n(0.3)
    return lowp(noise(m), 1400) * env(m, 0.006, 6) * 1.8 + arc(m, 700, 140, 60) * env(m, 0.01, 4) * 0.6 + crackle(m, 90) * 0.7


@sound
def saw_cut():
    """A saw's teeth across something."""
    m = n(0.22)
    t = t_(m)
    return band(noise(m), 1400, 6500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 95 * t))) * env(m, 0.03, 2.5) * 1.4


@sound
def coil_set():
    """Three legs into the ground, a latch, and the coil winding itself up."""
    m = n(0.95)
    t = t_(m)
    legs = thud(m, 0.02, 0.6, 140) + thud(m, 0.13, 0.5, 160) + thud(m, 0.22, 0.7, 120)
    rise = np.sin(2 * np.pi * np.cumsum(np.linspace(120, 760, m)) / SR) * np.linspace(0, 1, m) ** 1.5 * env(m, 0.5, 0.7) * 0.6
    return legs + rise + lay(m, (band(noise(n(0.03)), 2000, 7000) * 1.6, 0.33), (crackle(n(0.5), 70, fall=1.0) * 0.8, 0.42))


@sound
def discharge():
    """Everything at once, in every direction."""
    m = n(0.9)
    return reverb(thud(m, 0.0, 1.3, 62) + arc(m, 2600, 90, 80) * env(m, 0.01, 4) + lowp(noise(m), 2400) * env(m, 0.01, 6) * 1.8 + crackle(m, 190), 0.8, 0.25, 4000)


@sound
def relay():
    """Here, and then there: a breath in, a snap, and a breath out."""
    m = n(0.5)
    first = band(noise(n(0.14)), 600, 4200) * np.linspace(0, 1, n(0.14)) ** 2
    last = band(noise(n(0.3)), 500, 3000) * env(n(0.3), 0.01, 3)
    return lay(m, (first * 1.2, 0), (last, 0.17), (arc(n(0.1), 3200, 700) * env(n(0.1), 0.02, 2), 0.13)) + crackle(m, 80) * 0.6


@sound
def overload():
    """A governor thrown wide open: the machine's whine climbing until it shakes."""
    m = n(1.1)
    t = t_(m)
    f = np.linspace(180, 980, m) ** 1.02
    whine = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.7 + 0.3 * np.sin(2 * np.pi * np.cumsum(np.linspace(6, 30, m)) / SR))
    return (whine * 0.6 + np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR) * 0.25) * env(m, 0.4, 0.8) + crackle(m, 110, fall=1.0) * 0.8


@sound
def well():
    """A place in the air that everything falls toward."""
    m = n(1.3)
    pull = band(noise(m), 90, 900) * np.linspace(0.2, 1, m) ** 2 * env(m, 0.7, 0.8) * 1.6
    return reverb(pull + glide(320, 48, m) * env(m, 0.05, 1.2) * 0.8 + crackle(m, 40) * 0.4, 0.9, 0.3, 2200)


@sound
def fit():
    """A part seated in brass: a turn of the thread, and the click of it going home."""
    m = n(0.5)
    t = t_(m)
    turns = sum((lay(m, (band(noise(n(0.018)), 1500 + 400 * k, 6000) * 0.9, 0.05 * k)) for k in range(4)), np.zeros(m))
    home = lay(m, (thud(n(0.2), 0.0, 0.8, 190), 0.23), (band(noise(n(0.02)), 1200, 8000) * 1.8, 0.23))
    ring = np.zeros(m)
    s = n(0.24)
    k = m - s
    ring[s:] = (np.sin(2 * np.pi * 1046 * t[:k]) + 0.5 * np.sin(2 * np.pi * 1568 * t[:k])) * np.exp(-t[:k] * 13) * 0.45
    return turns + home + ring


@sound
def synergy():
    """Two parts that turn out to have been made for each other: a chord of brass, lit from below."""
    m = n(1.9)
    t = t_(m)
    out = np.zeros(m)
    for i, f in enumerate((261.6, 392.0, 523.3, 659.3, 784.0)):
        s = n(0.07 * i)
        k = m - s
        tt = t[:k]
        out[s:] += (np.sin(2 * np.pi * f * tt) + 0.4 * np.sin(2 * np.pi * f * 2.0 * tt) + 0.2 * np.sin(2 * np.pi * f * 3.01 * tt)) * np.exp(-tt * 2.6) * np.minimum(1, tt / 0.012)
    return reverb(out * 0.5 + arc(m, 500, 2400, 40) * env(m, 0.25, 6) * 0.25 + crackle(m, 60) * 0.5, 1.2, 0.3, 5000)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only:
            continue
        save(name, fn())
        print("wrote", name)
