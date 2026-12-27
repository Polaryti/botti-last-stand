#!/usr/bin/env python3
"""How each night ends: one short piece for each map, of that place, as its last enemies fall (World.ENDINGS, DEC-073).
Campanara has its Great Peal and the conquests theirs already. Synthesis with the helpers of tools/make_beyond_audio.py and
tools/make_conquest_audio.py, and original. From the root:
    python3 tools/make_ending_audio.py           (all of them)
    ONLY=won_vael python3 tools/make_ending_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS; then tools/pack_sounds.py."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, metal, save  # noqa: E402
from make_conquest_audio import lay, swell, boom, tick, bell, horn  # noqa: E402

rng = np.random.default_rng(2712)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def hz(note):
    """A note's frequency from its MIDI number."""
    return 440.0 * 2 ** ((note - 69) / 12)


def pluck(f, sec=2.2, bright=0.55, decay=0.996):
    """A gut or metal string let go (Karplus and Strong)."""
    m = n(sec); p = max(2, int(SR / f)); out = np.zeros(m)
    line = lowp(rng.uniform(-1, 1, p * 3), 1500 + 9000 * bright)[p:2 * p]; line = line / (np.abs(line).max() + 1e-9)
    for a in range(0, m, p):
        k = min(p, m - a); out[a:a + k] = line[:k]
        line = decay * (0.5 * line + 0.5 * np.roll(line, 1)) if bright < 0.9 else decay * (0.75 * line + 0.25 * np.roll(line, 1))
    return out * np.minimum(1, np.linspace(0, m / (0.003 * SR), m))


def pipe(f, sec, breath=0.18, vib=5.0, up=0.06, reed=0.0):
    """A wooden flute; with reed, a shawm."""
    m = n(sec); t = t_(m); w = 1 + 0.007 * np.sin(2 * np.pi * vib * t) * np.clip(t / 0.35, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * w) / SR
    tone = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + reed * (0.7 * np.sin(3 * ph) + 0.6 * np.sin(4 * ph) + 0.4 * np.sin(5 * ph) + 0.3 * np.sin(7 * ph))
    e = np.clip(t / up, 0, 1) * np.clip((sec - t) / min(0.25, sec * 0.4), 0, 1)
    return (tone + breath * band(noise(m), f * 1.4, min(f * 7, 11000))) * e


def choir(f, sec, up=0.8):
    m = n(sec); t = t_(m); out = np.zeros(m)
    for d in (-0.006, -0.002, 0.003, 0.007):
        ph = np.cumsum(f * (1 + d) * (1 + 0.004 * np.sin(2 * np.pi * (4.6 + d * 90) * t + d * 999))) / SR
        out += 2 * (ph % 1.0) - 1
    mouth = band(out, 480, 900) + 0.5 * band(out, 1000, 1500) + 0.2 * band(out, 2400, 3200) + lowp(out, 400) * 0.35
    return mouth * np.clip(t / up, 0, 1) * np.clip((sec - t) / 1.0, 0, 1)


def bird(sec, low, high, many, trill=0.0):
    """Small birds waking: short glides, never the same twice."""
    parts = []; at = rng.uniform(0, 0.2)
    for _ in range(many):
        d = rng.uniform(0.05, 0.13); a, b = rng.uniform(low, high, 2); m = n(d)
        f = np.linspace(a, b, m) + trill * np.sin(2 * np.pi * 55 * t_(m))
        parts.append((np.sin(2 * np.pi * np.cumsum(f) / SR) * np.hanning(m), at, rng.uniform(0.3, 0.9))); at += d + rng.uniform(0.03, 0.34)
        if at > sec - 0.2: at = rng.uniform(0.2, sec * 0.7)
    return lay(sec, *parts)


def drum(f=80, sec=0.6, skin=0.5):
    return boom(sec, f * 1.6, f * 0.8, 9) + band(noise(n(sec)), 300, 3500) * np.exp(-t_(n(sec)) * 38) * skin


def sea(sec):
    m = n(sec); t = t_(m)
    return band(noise(m), 250, 2600) * (0.35 + 0.65 * np.sin(np.pi * np.clip((t % 3.1) / 3.1, 0, 1)) ** 2) * np.clip(t / 0.5, 0, 1) * np.clip((sec - t) / 1.2, 0, 1)


def tune(notes, make, vol=1.0):
    """[(MIDI note, when, how long)] played by one instrument."""
    return [(make(hz(k), d), at, vol) for k, at, d in notes]


@sound
def won_village():
    """The cock, the church bell let go at last, and the hedges waking."""
    parts = [(bell(294, 3.6, 1.1), 0.0, 0.8), (bell(370, 3.2, 1.1), 0.75, 0.7), (bell(440, 3.2, 1.1), 1.5, 0.7), (bell(294, 3.4, 1.2), 2.25, 0.9), (bird(4.6, 2600, 5200, 26, 300), 0.8, 0.22)]
    parts += tune([(62, 0.0, 1.4), (69, 1.5, 1.3), (74, 3.0, 2.2)], lambda f, d: pipe(f, d, 0.2), 0.3)
    return reverb(lay(5.6, *parts), 1.6, 0.3, 6000)


@sound
def won_fort():
    """Horns from wall to wall, and the drums stop."""
    parts = [(horn(((hz(50), 0.0, 0.5), (hz(57), 0.45, 0.5), (hz(62), 0.9, 1.9)), 3.2, 1.0), 0.0, 0.8), (horn(((hz(57), 0.0, 0.5), (hz(62), 0.45, 0.5), (hz(66), 0.9, 2.2)), 3.6, 1.0), 1.3, 0.7), (horn(((hz(38), 0.0, 2.4),), 3.0, 0.9), 1.6, 0.6)]
    parts += [(drum(74), a, 0.9) for a in (0.0, 0.45, 0.9, 1.3, 1.75, 2.2)] + [(drum(60, 1.0), 2.5, 1.2)]
    return reverb(lay(5.4, *parts), 1.8, 0.32, 5000)


@sound
def won_mists():
    """Glass and breath: the portals all open at once, and the mist lets go."""
    parts = tune([(k, 0.13 * i, 2.6) for i, k in enumerate((62, 69, 74, 76, 81, 86, 88, 93))], lambda f, d: metal(f, 1.6, d, ((1, 1), (2.76, 0.35), (5.4, 0.15))), 0.42)
    parts += [(choir(hz(k), 4.6), 0.4, 0.34) for k in (50, 57, 62, 66)] + [(band(noise(n(4.0)), 900, 6000) * swell(n(4.0), 0.35), 0.2, 0.1)]
    return reverb(lay(5.8, *parts), 3.0, 0.5, 7000)


@sound
def won_mesenlla():
    """A long horn of wood from one side of the valley, and the other side answers."""
    call = lambda at, v: tune([(53, at, 0.6), (60, at + 0.55, 0.5), (65, at + 1.0, 0.45), (69, at + 1.4, 1.5)], lambda f, d: pipe(f, d, 0.1, 4.2, 0.09, 0.3), v)
    parts = call(0.0, 0.8) + call(2.0, 0.28) + [(horn(((hz(41), 0.0, 3.2),), 3.8, 0.8), 0.9, 0.4), (bird(3.0, 1700, 3000, 5), 2.6, 0.12)]
    return reverb(lay(6.0, *parts), 3.2, 0.5, 4200)


@sound
def won_bastion():
    """The Great Portal hums whole again, and the Mist Soldiers strike their shields for it."""
    m = n(5.2); t = t_(m)
    hum = sum(np.sin(2 * np.pi * f * t + 0.6 * np.sin(2 * np.pi * 0.4 * t)) for f in (73.4, 110, 146.8, 220)) * swell(m, 0.3)
    parts = [(hum, 0, 0.3)] + [(choir(hz(k), 4.2, 0.5), 0.9, 0.36) for k in (50, 57, 62, 69)]
    for a in (0.0, 0.5, 1.0, 1.25, 1.5, 2.0): parts.append((lay(0.5, (metal(310, 12, 0.4, ((1, 1), (1.5, 0.7), (2.4, 0.5))), 0, 0.7), (drum(90, 0.4), 0, 1.0)), a, 0.6))
    return reverb(lay(5.4, *parts), 2.4, 0.4, 5200)


@sound
def won_vael():
    """The sea goes out, a harbour bell, and somebody's old concertina on the quay."""
    parts = [(sea(6.0), 0, 0.5), (bell(330, 3.0, 1.0), 0.1, 0.6), (bell(330, 3.0, 1.0), 1.1, 0.5)]
    for k, at, d in ((57, 0.9, 0.5), (62, 1.4, 0.5), (66, 1.9, 0.5), (69, 2.4, 0.9), (67, 3.3, 0.4), (66, 3.7, 0.4), (62, 4.1, 1.6)):
        parts.append((pipe(hz(k), d, 0.03, 6.0, 0.04, 0.8) + pipe(hz(k) * 1.006, d, 0.03, 6.0, 0.04, 0.8), at, 0.2)); parts.append((pipe(hz(k - 12), d, 0.03, 6.0, 0.05, 0.6), at, 0.13))
    for a in (0.6, 2.9, 4.4): parts.append((np.sin(2 * np.pi * np.cumsum(np.interp(np.linspace(0, 1, n(0.5)), [0, 0.2, 1], [900, 1500, 1050])) / SR) * swell(n(0.5), 0.3), a, 0.08))
    return reverb(lay(6.2, *parts), 1.8, 0.3, 5200)


@sound
def won_fontanova():
    """A lyre and a double pipe, as before anybody forgot these gods."""
    parts = tune([(k, 0.16 * i, 2.4) for i, k in enumerate((52, 59, 64, 66, 68, 71, 76))], lambda f, d: pluck(f, d, 0.6), 0.55)
    parts += tune([(64, 1.3, 0.35), (66, 1.6, 0.35), (68, 1.9, 0.7), (71, 2.6, 0.5), (69, 3.1, 0.3), (68, 3.4, 0.3), (64, 3.7, 1.7)], lambda f, d: pipe(f, d, 0.12, 5.4, 0.05, 0.35), 0.34)
    parts += tune([(52, 3.7, 2.0), (59, 3.75, 2.0), (64, 3.8, 2.0)], lambda f, d: pluck(f, d, 0.5), 0.5) + [(sea(5.6), 0, 0.14)]
    return reverb(lay(5.9, *parts), 2.0, 0.34, 6500)


@sound
def won_thalys():
    """The feast begins again: tambourines, a round dance, and cups on the table."""
    parts = []; beat = 0.31
    for i, k in enumerate((62, 64, 66, 69, 66, 64, 62, 69, 71, 69, 66, 64, 62)):
        parts.append((pipe(hz(k + 12), beat * (0.95 if i < 12 else 4.0), 0.12, 6, 0.03, 0.2), i * beat, 0.34)); parts.append((pluck(hz(k), 1.2, 0.7), i * beat, 0.42))
    for i in range(13):
        parts.append((highp(noise(n(0.12)), 5200) * np.exp(-t_(n(0.12)) * 34), i * beat, 0.34 if i % 3 else 0.6))
        if i % 3 == 0: parts.append((drum(92, 0.4), i * beat, 0.7))
    parts += tune([(50, 3.72, 1.9), (57, 3.72, 1.9), (62, 3.72, 1.9), (66, 3.72, 1.9)], lambda f, d: pluck(f, d, 0.6), 0.5) + [(metal(1650, 5, 0.7), 4.0, 0.12), (metal(1980, 5, 0.7), 4.12, 0.1)]
    return reverb(lay(5.7, *parts), 1.2, 0.24, 7000)


@sound
def won_selvaria():
    """The last horn, and it is not hers: the hunt is called off, and the forest sings."""
    parts = [(horn(((hz(55), 0.0, 0.35), (hz(55), 0.4, 0.25), (hz(62), 0.7, 0.5), (hz(67), 1.2, 0.5), (hz(71), 1.7, 1.7)), 3.8, 1.0), 0.0, 0.7), (horn(((hz(50), 0.0, 1.8),), 2.4, 0.9), 1.7, 0.4)]
    parts += [(bird(5.4, 2100, 4300, 30, 420), 0.7, 0.28), (bird(5.0, 3400, 6400, 24, 700), 1.2, 0.16)]
    m = n(5.6); parts.append((band(noise(m), 400, 3000) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.23 * t_(m))) * swell(m, 0.5), 0, 0.09))
    return reverb(lay(6.0, *parts), 2.6, 0.42, 5600)


@sound
def won_gelmar():
    """The ice lets go of the bay from end to end, and the fort's guns salute."""
    parts = [(lay(1.2, (highp(noise(n(0.06)), 2500) * np.exp(-t_(n(0.06)) * 90), 0, 1.0), (glide(1900, 260, n(0.9)) * np.exp(-t_(n(0.9)) * 5), 0, 0.5)), a, v) for a, v in ((0.0, 0.7), (0.35, 0.5), (0.9, 0.35), (1.7, 0.25))]
    parts += [(boom(1.6, 88, 32, 3.2) + band(noise(n(1.6)), 90, 900) * np.exp(-t_(n(1.6)) * 5) * 0.8, a, v) for a, v in ((1.2, 0.9), (2.0, 0.75), (2.8, 0.9))]
    parts += [(horn(((hz(k), 0.0, 2.9),), 3.5, 1.0), 1.4 + i * 0.12, 0.42) for i, k in enumerate((50, 57, 62, 65 + 1))]
    parts += tune([(k, 2.2 + 0.11 * i, 2.0) for i, k in enumerate((86, 90, 93, 98))], lambda f, d: metal(f, 2.0, d, ((1, 1), (2.7, 0.3))), 0.18)
    return reverb(lay(5.8, *parts), 2.6, 0.42, 5600)


@sound
def won_alhora():
    """An oud over running water; the clock ticks once more, and goes on."""
    m = n(6.0); water = band(noise(m), 900, 5200) * (0.6 + 0.4 * lowp(noise(m), 9) / (np.abs(lowp(noise(m), 9)).max() + 1e-9)) * swell(m, 0.5)
    parts = [(water, 0, 0.12), (tick(900, 0.12, 40), 0.0, 0.8), (tick(700, 0.12, 40), 0.55, 0.8), (tick(900, 0.12, 40), 4.6, 0.5), (tick(700, 0.12, 40), 5.15, 0.4)]
    for k, at in ((50, 0.9), (57, 0.95), (62, 1.0), (63, 1.35), (66, 1.6), (67, 1.85), (69, 2.1), (67, 2.45), (66, 2.65), (63, 2.85), (62, 3.05), (57, 3.5), (50, 3.55), (62, 3.6), (66, 3.65)):
        parts.append((pluck(hz(k), 2.0, 0.42, 0.994), at, 0.55))
    parts += tune([(74, 3.6, 0.5), (75, 4.0, 0.25), (74, 4.2, 1.5)], lambda f, d: pipe(f, d, 0.4, 5.2, 0.12), 0.2)
    return reverb(lay(6.0, *parts), 1.8, 0.32, 6000)


@sound
def won_rodamon():
    """It calls, far down, and for the first time in a hundred years something answers; and the town's drums."""
    def call(f, sec):
        m = n(sec); u = np.linspace(0, 1, m); g = f * np.interp(u, [0, 0.25, 0.7, 1], [0.8, 1.25, 1.12, 0.9]); ph = 2 * np.pi * np.cumsum(g) / SR
        return (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph) + 0.1 * np.sin(5 * ph)) * swell(m, 0.3)
    parts = [(call(86, 2.4), 0.0, 0.9), (call(129, 2.4), 2.0, 0.32), (call(172, 2.0), 2.3, 0.14)]
    parts += [(drum(70, 0.5), a, 0.7) for a in (1.9, 2.3, 2.5, 2.9, 3.3, 3.5, 3.9)] + tune([(62, 1.9, 0.4), (65, 2.3, 0.4), (67, 2.7, 0.4), (69, 3.1, 0.4), (74, 3.5, 1.9)], lambda f, d: pipe(f, d, 0.3, 5.5, 0.05), 0.3)
    parts += [(metal(196, 1.1, 3.0, ((1, 1), (1.52, 0.6), (2.1, 0.4), (2.9, 0.25))), 3.5, 0.4)]
    return reverb(lay(6.0, *parts), 2.4, 0.4, 4600)


@sound
def won_titella():
    """The musical box runs down, the curtain, and the house gets to its feet."""
    parts = tune([(k, at, 1.4) for k, at in ((79, 0.0), (76, 0.22), (72, 0.44), (76, 0.66), (79, 0.9), (84, 1.2), (83, 1.62), (84, 2.1))], lambda f, d: metal(f, 3.4, d, ((1, 1), (3.0, 0.35), (6.1, 0.12))), 0.5)
    hands = np.zeros(n(4.0))
    for _ in range(900):
        a = int(rng.uniform(0, 1) ** 0.8 * (len(hands) - 700)); hands[a:a + 600] += band(noise(600), rng.uniform(800, 1500), rng.uniform(2400, 5200)) * np.exp(-np.arange(600) / 70.0) * rng.uniform(0.3, 1.0)
    parts += [(hands * swell(len(hands), 0.3), 1.9, 0.3)] + [(horn(((hz(k), 0.0, 1.8),), 2.4, 1.0), 2.1, 0.3) for k in (48, 55, 60, 64)] + [(drum(66, 0.9), 2.1, 0.9)]
    return reverb(lay(6.0, *parts), 1.8, 0.34, 6500)


@sound
def won_lantern_road():
    """The lighthouse's horn over still water, and every boat on the Sound answers with its bell."""
    parts = [(sea(6.0), 0, 0.35), (horn(((hz(38), 0.0, 2.4),), 3.0, 1.0), 0.0, 0.8), (horn(((hz(45), 0.0, 2.6),), 3.2, 1.0), 0.6, 0.45)]
    parts += [(bell(f, 2.6, 0.9), a, 0.34) for f, a in ((587, 1.4), (740, 1.9), (880, 2.5), (587, 3.0), (988, 3.5), (1175, 4.0))] + [(choir(hz(k), 3.6), 2.0, 0.24) for k in (50, 57, 66)]
    return reverb(lay(6.2, *parts), 2.8, 0.46, 5400)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, np.asarray(fn(), dtype=np.float64))
    print(", ".join('"%s"' % k for k in SOUNDS))
