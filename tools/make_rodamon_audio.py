#!/usr/bin/env python3
"""Sounds for Rodamón (docs/RODAMON.md): the beast, its gong and its horn, the Drovers and what lives along its roads.
Synthesis with the helpers of tools/make_beyond_audio.py and tools/make_conquest_audio.py, and original. From the root:
    python3 tools/make_rodamon_audio.py           (all of them)
    ONLY=beast_call python3 tools/make_rodamon_audio.py
Each is listed in Sfx.NAMES and Net.SOUNDS; then tools/pack_sounds.py."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, noise, band, lowp, highp, glide, reverb, metal, save  # noqa: E402
from make_conquest_audio import lay, swell, boom, tick, snap, throat, horn, grains, bell  # noqa: E402

rng = np.random.default_rng(6060)
SOUNDS = {}


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


def hollow(f, sec, d=6.0):
    """Wood struck: a short note with an odd partial or two."""
    m = n(sec); t = t_(m)
    return (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * d) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * d * 2)) * np.exp(-t * d) + band(noise(m), f, f * 6) * np.exp(-t * d * 5) * 0.5


def creak(sec, f0, f1, rate=26.0):
    """Timber under a load: a stick and slip, bent slowly."""
    m = n(sec); t = t_(m)
    f = np.linspace(f0, f1, m) * (1 + 0.04 * lowp(noise(m), 12) * 6)
    ticks = np.clip(np.sin(2 * np.pi * np.cumsum(rate * (1 + 0.5 * lowp(noise(m), 5) * 6)) / SR), 0, 1) ** 8
    return band(np.sin(2 * np.pi * np.cumsum(f) / SR) * ticks + noise(m) * ticks * 0.3, 160, 2400) * swell(m, 0.4)


def beast(f0, f1, sec, up=0.3, rough=0.5, wob=0.02):
    """Rodamón's voice: three throats an octave and a fifth apart, in a chest the size of a church."""
    m = n(sec)
    deep = throat(f0, f1, sec, rough, ((150, 1.0), (340, 0.9), (760, 0.35)), wob, 3.1)
    mid = throat(f0 * 1.5, f1 * 1.5, sec, rough * 0.6, ((300, 1.0), (620, 0.6), (1300, 0.3)), wob, 2.7)
    sub = glide(f0 * 0.5, f1 * 0.5, m) * 0.7
    return (deep + mid * 0.5 + sub) * swell(m, up)


def hooves(sec, rate, g0, g1, low=90.0):
    parts = []
    at = 0.0
    while at < sec - 0.2:
        k = at / sec
        x = hollow(low * rng.uniform(0.8, 1.3), 0.2, 26) * 0.6 + boom(0.2, low, 40, 16) * 0.9
        parts.append((x, at, (g0 + (g1 - g0) * k) * rng.uniform(0.5, 1.0)))
        at += rng.exponential(1.0 / rate)
    return lay(sec, *parts)


# --- The beast --------------------------------------------------------------------------------------------------

@sound
def beast_step():
    """A foot of forty tonnes, on earth, eight metres below."""
    m = n(1.7); t = t_(m)
    return reverb(np.tanh((boom(1.7, 62, 24, 3.2) * 1.5 + lowp(noise(m), 320) * np.exp(-t * 7) * 0.9 + grains(1.7, 500, 200, 2400, lambda q: np.clip(q / 0.08, 0, 1) * (1 - q) ** 3) * 0.5) * 1.2), 1.3, 0.3, 1800)


@sound
def beast_call():
    return reverb(lay(4.4, (beast(58, 82, 2.0, 0.55), 0, 0.9), (beast(82, 66, 2.6, 0.12, 0.6), 1.5, 1.0)), 2.6, 0.5, 2600)


@sound
def beast_pain():
    return reverb(lay(3.6, (beast(110, 70, 1.7, 0.08, 1.0, 0.05), 0, 1.0), (beast(76, 46, 2.2, 0.15, 0.8, 0.04), 1.1, 0.9), (boom(2.0, 60, 22, 2), 1.0, 1.0)), 2.0, 0.42, 3000)


@sound
def beast_mourn():
    """The same call as always, and nobody to answer it."""
    return reverb(lay(6.4, (beast(73, 87, 2.6, 0.5, 0.25), 0, 0.8), (beast(87, 65, 3.2, 0.2, 0.25, 0.03), 2.2, 0.85), (beast(65, 49, 2.0, 0.3, 0.2), 4.4, 0.55)), 3.4, 0.6, 2200)


@sound
def beast_eats():
    parts = [(band(noise(n(0.22)), 500, 4200) * swell(n(0.22), 0.3) + lowp(noise(n(0.22)), 260) * swell(n(0.22), 0.4) * 0.9, 0.1 + k * 0.42, 0.7) for k in range(4)]
    return reverb(lay(3.0, *parts, (beast(70, 58, 1.2, 0.4, 0.3), 1.7, 0.7)), 1.2, 0.3, 3600)


@sound
def beast_stamp():
    m = n(2.6); t = t_(m)
    return reverb(np.tanh((boom(2.6, 80, 20, 2.1) * 1.8 + lowp(noise(m), 500) * np.exp(-t * 4) * 1.1 + grains(2.6, 1100, 180, 3200, lambda q: np.clip(q / 0.05, 0, 1) * (1 - q) ** 2)) * 1.3), 1.8, 0.35, 2400)


@sound
def beast_horn():
    """The one on the prow, that turns it: two notes, a fifth, and the hills give them back."""
    return reverb(horn([(98, 0, 1.0), (147, 0.9, 2.1), (98.6, 0.9, 2.1)], 3.4, 0.82, 0.003), 2.8, 0.5, 2600)


@sound
def beast_gong():
    m = n(5.0); t = t_(m)
    parts = np.zeros(m)
    for k, (f, d, g) in enumerate(((78, 0.7, 1.0), (117, 0.8, 0.7), (161, 1.0, 0.6), (223, 1.3, 0.5), (311, 1.6, 0.42), (430, 2.1, 0.3), (587, 2.8, 0.22), (842, 3.8, 0.16), (1240, 5.0, 0.1))):
        parts += np.sin(2 * np.pi * f * t * (1 + 0.004 * np.exp(-t * 3)) + k) * np.exp(-t * d) * g * np.clip(t / (0.004 + 0.03 * k), 0, 1) * (1 + 0.16 * np.sin(2 * np.pi * (1.1 + 0.3 * k) * t))
    return reverb(np.tanh((parts * 0.7 + lowp(noise(m), 600) * np.exp(-t * 18) * 0.8) * 1.2), 2.6, 0.4, 4200)


@sound
def bale():
    return reverb(grains(0.6, 900, 900, 6500, lambda q: np.clip(q / 0.1, 0, 1) * (1 - q) ** 1.3) + boom(0.6, 90, 50, 9) * 0.5, 0.4, 0.15, 6000)


# --- What comes alongside ------------------------------------------------------------------------------------------

@sound
def horn_drovers():
    """A cow's horn, cracked, blown by someone who has walked all day behind cows."""
    return reverb(horn([(185, 0, 0.42), (185, 0.5, 0.2), (247, 0.72, 1.3)], 2.2, 0.98, 0.012, 0.12), 1.4, 0.35, 3600)


@sound
def plank_drop():
    return reverb(lay(1.8, (creak(0.6, 420, 260), 0, 0.8), (boom(1.1, 110, 44, 5) * 1.4 + hollow(130, 1.1, 7), 0.55, 1.0), (hollow(172, 0.6, 9), 0.72, 0.6), (metal(420, 12, 0.5), 0.56, 0.4)), 0.9, 0.25, 4500)


@sound
def plank_crash():
    parts = [(hollow(rng.uniform(90, 330), 0.5, 9), rng.random() ** 1.5 * 1.4, rng.uniform(0.4, 1.0)) for _ in range(16)] + [(snap(0.35, rng.uniform(400, 900)), rng.random() * 0.8, 0.5) for _ in range(7)]
    return reverb(np.tanh((lay(3.0, (creak(0.8, 500, 180), 0, 1.0), *parts) + boom(3.0, 84, 24, 1.6) * 1.3) * 1.1), 1.5, 0.32, 3800)


@sound
def herd_run():
    m = n(8.6)
    q = np.linspace(0, 1, m)
    return reverb(np.tanh((hooves(8.6, 34, 0.12, 1.0) + lowp(noise(m), 130) * q ** 1.6 * 1.6 + lay(8.6, *[(throat(rng.uniform(100, 150), rng.uniform(80, 110), 0.7, 0.8, ((330, 1.0), (820, 0.5))) * swell(n(0.7), 0.3), rng.uniform(1.5, 7.4), 0.35) for _ in range(6)])) * 1.1), 1.4, 0.3, 2600)


@sound
def herd_crash():
    return reverb(np.tanh((lay(2.6, (boom(2.4, 90, 22, 2.2), 0, 1.8), (boom(1.6, 70, 26, 3), 0.18, 1.2), (snap(0.6, 700), 0.02, 0.8)) + hooves(2.6, 40, 1.0, 0.05) * 0.7) * 1.2), 1.5, 0.32, 3000)


@sound
def chained_call():
    """One of its kind, under iron: the call begins as Rodamón's does, and is pulled short."""
    links = lay(4.6, *[(metal(rng.uniform(320, 760), 14, 0.35), at, 0.35) for at in (1.4, 1.52, 1.66, 1.75, 1.9, 3.3, 3.42, 3.6)])
    return reverb(lay(4.6, (beast(52, 76, 1.5, 0.6, 1.0, 0.04), 0, 0.95), (beast(70, 40, 2.4, 0.1, 1.2, 0.05), 1.6, 0.9)) + links, 2.4, 0.48, 3400)


@sound
def chain_break():
    parts = [(metal(rng.uniform(260, 1200), 9, 0.6), 0.1 + rng.random() ** 1.4 * 1.6, rng.uniform(0.3, 0.8)) for _ in range(18)]
    return reverb(np.tanh((lay(2.8, (metal(180, 5, 1.8), 0, 1.2), (snap(0.5, 1300), 0, 1.1), (boom(1.8, 100, 26, 3), 0, 1.4), *parts)) * 1.1), 1.8, 0.35, 5000)


@sound
def beasts_free():
    """Two of them, a third apart, and neither pulled short."""
    a = lay(7.0, (beast(65, 98, 2.6, 0.6, 0.25), 0, 0.8), (beast(98, 98, 3.6, 0.15, 0.2, 0.012), 2.3, 0.95))
    b = lay(7.0, (beast(82, 123, 2.2, 0.6, 0.25), 1.2, 0.6), (beast(123, 123, 3.0, 0.15, 0.2, 0.014), 3.1, 0.75))
    return reverb(a + b, 3.4, 0.6, 3000)


@sound
def dawn_rodamon():
    """Morning on its back: a call a long way off, a small bell, and larks over the grass."""
    larks = lay(5.0, *[(glide(rng.uniform(2700, 3900), rng.uniform(3300, 5400), n(0.06)) * swell(n(0.06), 0.4), rng.uniform(0.6, 4.8), 0.12) for _ in range(44)])
    return reverb(lay(5.0, (beast(65, 98, 3.4, 0.5, 0.15), 0.4, 0.5), (bell(784, 2.0, 1.6), 0.0, 0.18), (bell(587, 2.4, 1.4), 0.9, 0.16)) + larks, 2.6, 0.5, 5200)


# --- Those who hunt it ------------------------------------------------------------------------------------------------

MAN = ((480, 1.0), (1080, 0.7), (2400, 0.3))


@sound
def drover_voice():
    return reverb(lay(0.9, (throat(132, 118, 0.26, 0.5, MAN) * swell(n(0.26), 0.3), 0, 0.9), (throat(150, 100, 0.42, 0.55, MAN) * swell(n(0.42), 0.2), 0.32, 1.0), (tick(2100, 0.1, 50), 0.05, 0.12)), 0.5, 0.18, 4200)


@sound
def drover_hurt():
    return reverb(throat(190, 120, 0.32, 0.8, MAN) * swell(n(0.32), 0.1), 0.4, 0.16, 4200)


@sound
def drover_death():
    m = n(1.1)
    return reverb(throat(165, 74, 1.1, 0.9, MAN) * swell(m, 0.08) + lay(1.1, (bell(1320, 0.5, 5), 0.5, 0.2), (bell(1100, 0.5, 5), 0.62, 0.16)), 0.6, 0.2, 4000)


@sound
def raider_whoop():
    m = n(0.95)
    return reverb(throat(330, 700, 0.95, 0.25, ((640, 1.0), (1300, 0.8), (2700, 0.4)), 0.05, 13) * swell(m, 0.5), 1.4, 0.4, 5000)


@sound
def baron_voice():
    m = n(1.3)
    return reverb(lay(1.3, (throat(98, 92, 0.4, 0.35, MAN) * swell(n(0.4), 0.3), 0, 1.0), (throat(104, 82, 0.7, 0.4, MAN) * swell(n(0.7), 0.2), 0.46, 1.0)) + highp(noise(m), 4200) * swell(m, 0.5) * 0.05, 1.0, 0.3, 4000)


@sound
def baron_hurt():
    return reverb(throat(140, 96, 0.42, 0.6, MAN) * swell(n(0.42), 0.1) + shimmer(0.42), 0.6, 0.2, 5000)


def shimmer(sec):
    return lay(sec, *[(tick(rng.uniform(2600, 5200), 0.16, 30), rng.random() * sec * 0.5, 0.16) for _ in range(8)])


@sound
def baron_death():
    m = n(2.2)
    return reverb(lay(2.2, (throat(120, 52, 1.6, 0.7, MAN) * swell(n(1.6), 0.08), 0, 1.0), (boom(1.0, 80, 34, 5), 0.9, 1.0)) + shimmer(2.2) * 1.6 + grains(2.2, 700, 1500, 7000, lambda q: np.clip((q - 0.35) / 0.1, 0, 1) * (1 - q)) * 0.7, 1.0, 0.28, 5000)


@sound
def mistress_voice():
    m = n(1.5)
    v = throat(220, 294, 1.5, 0.2, ((560, 1.0), (1300, 0.9), (2800, 0.4)), 0.02, 5.5)
    return reverb(v * swell(m, 0.5) + lowp(noise(m), 160) * swell(m, 0.7) * 0.8, 1.8, 0.42, 4600)


@sound
def mistress_hurt():
    return reverb(throat(320, 230, 0.4, 0.4, ((620, 1.0), (1400, 0.8), (2900, 0.4))) * swell(n(0.4), 0.1), 0.7, 0.25, 5000)


@sound
def mistress_death():
    m = n(3.0); t = t_(m)
    return reverb(lay(3.0, (throat(300, 130, 1.7, 0.4, ((560, 1.0), (1300, 0.9), (2800, 0.4)), 0.03, 6) * swell(n(1.7), 0.1), 0, 1.0)) + lowp(noise(m), 210) * np.clip((t - 0.9) / 0.1, 0, 1) * np.exp(-np.clip(t - 1.0, 0, None) * 1.6) * 1.8, 2.0, 0.42, 4200)


@sound
def ram_bleat():
    m = n(0.8)
    return reverb(throat(210, 160, 0.8, 0.7, ((540, 1.0), (1150, 0.7), (2300, 0.3)), 0.1, 17) * swell(m, 0.2), 0.8, 0.28, 4200)


@sound
def mram_hurt():
    return reverb(throat(260, 170, 0.36, 0.9, ((540, 1.0), (1150, 0.7)), 0.12, 22) * swell(n(0.36), 0.1), 0.5, 0.2, 4200)


@sound
def mram_death():
    return reverb(lay(1.7, (throat(240, 84, 1.0, 0.9, ((500, 1.0), (1050, 0.6)), 0.12, 15) * swell(n(1.0), 0.08), 0, 1.0), (boom(0.8, 84, 38, 6), 0.75, 1.1)), 0.8, 0.24, 3600)


@sound
def ram_charge():
    return reverb(hooves(1.4, 15, 0.5, 1.0, 110) + throat(150, 210, 1.4, 1.0, ((460, 1.0), (1000, 0.5))) * swell(n(1.4), 0.3) * 0.5, 0.7, 0.2, 3600)


@sound
def ibex_voice():
    m = n(1.7)
    return reverb(throat(92, 118, 1.7, 0.7, ((300, 1.0), (760, 0.7), (1700, 0.35)), 0.06, 11) * swell(m, 0.35) + lay(1.7, (bell(880, 1.0, 3), 0.1, 0.12), (bell(1046, 0.9, 3), 0.24, 0.1)), 1.8, 0.45, 3600)


@sound
def ibex_hurt():
    return reverb(throat(150, 98, 0.55, 0.9, ((320, 1.0), (800, 0.7)), 0.08, 14) * swell(n(0.55), 0.1), 0.9, 0.28, 3600)


@sound
def ibex_death():
    return reverb(lay(3.2, (throat(140, 44, 1.9, 0.9, ((300, 1.0), (720, 0.7)), 0.07, 9) * swell(n(1.9), 0.06), 0, 1.1), (boom(1.4, 72, 24, 3), 1.3, 1.4), *[(bell(f, 1.2, 2.4), 1.35 + 0.09 * k, 0.16) for k, f in enumerate((880, 1046, 1318, 784))]), 1.9, 0.4, 3600)


@sound
def mudback_growl():
    m = n(1.2)
    return reverb(throat(58, 46, 1.2, 1.4, ((180, 1.0), (420, 0.7), (980, 0.3)), 0.12, 21) * swell(m, 0.3) + bubbles(1.2) * 0.5, 0.8, 0.25, 2600)


def bubbles(sec):
    parts = []
    for _ in range(int(14 * sec)):
        long = rng.uniform(0.05, 0.12)
        f = rng.uniform(140, 420)
        parts.append((glide(f, f * 2.1, n(long)) * swell(n(long), 0.3), rng.random() * (sec - 0.13), rng.uniform(0.3, 0.9)))
    return lay(sec, *parts)


@sound
def mudback_spit():
    m = n(0.8)
    return reverb(lay(0.8, (throat(90, 170, 0.3, 1.3, ((260, 1.0), (640, 0.7))) * swell(n(0.3), 0.7), 0, 1.0), (band(noise(n(0.35)), 300, 2600) * swell(n(0.35), 0.1), 0.26, 1.0)) + bubbles(0.8) * 0.5, 0.5, 0.18, 3400)


@sound
def mud_land():
    m = n(0.8); t = t_(m)
    return reverb(boom(0.8, 100, 40, 8) + band(noise(m), 200, 1500) * np.exp(-t * 9) + bubbles(0.8) * 0.8, 0.5, 0.18, 2800)


@sound
def mudback_hurt():
    return reverb(throat(84, 60, 0.4, 1.4, ((220, 1.0), (520, 0.7)), 0.1, 24) * swell(n(0.4), 0.1), 0.5, 0.2, 2800)


@sound
def mudback_death():
    return reverb(lay(2.0, (throat(76, 32, 1.4, 1.4, ((190, 1.0), (440, 0.7)), 0.12, 15) * swell(n(1.4), 0.06), 0, 1.1), (boom(1.0, 70, 28, 4), 0.95, 1.2)) + bubbles(2.0) * 0.6, 0.9, 0.26, 2600)


@sound
def marrow_snarl():
    rattle = lay(0.7, *[(hollow(rng.uniform(600, 1500), 0.08, 50), 0.05 * k + rng.random() * 0.03, 0.4) for k in range(11)])
    return reverb(throat(120, 165, 0.7, 1.3, ((420, 1.0), (1100, 0.8), (2400, 0.4)), 0.1, 28) * swell(n(0.7), 0.4) + rattle, 0.5, 0.18, 4600)


@sound
def marrow_hurt():
    return reverb(throat(420, 260, 0.24, 0.8, ((800, 1.0), (1700, 0.7))) * swell(n(0.24), 0.1) + hollow(900, 0.24, 24) * 0.5, 0.4, 0.16, 5000)


@sound
def marrow_death():
    parts = [(hollow(rng.uniform(420, 1500), 0.2, 24), 0.28 + rng.random() ** 1.3 * 0.8, rng.uniform(0.3, 0.8)) for _ in range(18)]
    return reverb(lay(1.4, (throat(380, 150, 0.5, 1.0, ((760, 1.0), (1500, 0.6))) * swell(n(0.5), 0.1), 0, 0.9), *parts), 0.6, 0.22, 5000)


@sound
def bull_voice():
    m = n(1.4)
    return reverb(throat(74, 92, 1.4, 1.0, ((230, 1.0), (560, 0.8), (1200, 0.35)), 0.04, 9) * swell(m, 0.35) + arcs(1.4) * 0.6, 1.3, 0.35, 3800)


def arcs(sec):
    parts = [(highp(noise(n(0.03)), 2500) * np.exp(-t_(n(0.03)) * 140), rng.random() * (sec - 0.04), rng.uniform(0.3, 1.0)) for _ in range(int(30 * sec))]
    return lay(sec, *parts)


@sound
def bull_charge():
    return reverb(hooves(1.8, 16, 0.6, 1.0, 74) + arcs(1.8) + lowp(noise(n(1.8)), 150) * swell(n(1.8), 0.5) * 1.3, 0.9, 0.25, 3600)


@sound
def bull_hurt():
    return reverb(throat(120, 82, 0.45, 1.2, ((260, 1.0), (620, 0.8)), 0.06, 14) * swell(n(0.45), 0.1) + arcs(0.45) * 0.5, 0.7, 0.24, 3800)


@sound
def bull_death():
    m = n(2.4)
    return reverb(lay(2.4, (throat(110, 40, 1.3, 1.1, ((240, 1.0), (560, 0.8)), 0.05, 10) * swell(n(1.3), 0.06), 0, 1.0), (boom(1.3, 80, 26, 3.4), 0.95, 1.3)) + arcs(2.4) * swell(m, 0.6), 1.2, 0.3, 4200)


@sound
def vulture_voice():
    m = n(1.0)
    return reverb(throat(180, 130, 1.0, 1.6, ((900, 1.0), (1900, 0.8), (3200, 0.4)), 0.14, 31) * swell(m, 0.3), 0.9, 0.3, 5200)


@sound
def vulture_scream():
    m = n(1.9)
    return reverb((throat(620, 980, 1.9, 0.7, ((1500, 1.0), (2700, 0.8), (4200, 0.4)), 0.05, 19) + throat(310, 480, 1.9, 1.2, ((1200, 1.0), (2400, 0.6)), 0.08, 23) * 0.6) * swell(m, 0.2), 2.4, 0.5, 6000)


@sound
def vulture_wings():
    parts = [(band(noise(n(0.42)), 90, 900) * swell(n(0.42), 0.35), k * 0.36, 1.0 - 0.16 * k) for k in range(4)]
    return reverb(lay(1.7, *parts), 0.7, 0.24, 2600)


@sound
def vulture_hurt():
    return reverb(throat(420, 280, 0.35, 1.4, ((1200, 1.0), (2300, 0.7)), 0.1, 33) * swell(n(0.35), 0.1), 0.6, 0.22, 5400)


@sound
def vulture_death():
    return reverb(lay(2.8, (throat(560, 140, 1.4, 1.2, ((1200, 1.0), (2300, 0.7)), 0.1, 17) * swell(n(1.4), 0.08), 0, 0.9), (band(noise(n(0.6)), 90, 800) * swell(n(0.6), 0.3), 0.7, 0.9), (boom(1.3, 74, 26, 3.4), 1.2, 1.3)), 1.4, 0.34, 4600)


@sound
def great_voice():
    m = n(1.6)
    return reverb(lay(1.6, (throat(64, 70, 0.6, 1.0, ((260, 1.0), (680, 0.8), (1500, 0.3)), 0.03, 6) * swell(n(0.6), 0.3), 0, 1.0), (throat(72, 52, 0.95, 1.1, ((240, 1.0), (620, 0.8), (1400, 0.3)), 0.03, 6) * swell(n(0.95), 0.2), 0.58, 1.1)), 1.6, 0.4, 3200)


@sound
def great_hurt():
    return reverb(throat(96, 64, 0.55, 1.2, ((260, 1.0), (680, 0.8)), 0.04, 10) * swell(n(0.55), 0.1), 0.9, 0.28, 3200)


@sound
def great_death():
    return reverb(lay(4.4, (throat(92, 30, 2.4, 1.2, ((250, 1.0), (640, 0.8)), 0.04, 7) * swell(n(2.4), 0.05), 0, 1.1), (boom(1.8, 74, 20, 2.4), 2.1, 1.7), (metal(210, 5, 1.6), 2.15, 0.6), *[(bell(f, 1.0, 3), 2.2 + 0.11 * k, 0.2) for k, f in enumerate((660, 740, 554, 880))]), 2.2, 0.42, 3400)


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only: continue
        save(name, np.asarray(fn(), dtype=np.float64))
    print(", ".join('"%s"' % k for k in SOUNDS))
    print("wrote", len(SOUNDS))
