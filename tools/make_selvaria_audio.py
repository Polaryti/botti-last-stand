#!/usr/bin/env python3
"""Sounds for Selvaria, the forest island of Venadora (docs/SELVARIA.md): its hunt and its creatures.
Made from synthesis with the helpers of tools/make_beyond_audio.py, tools/make_sunken_audio.py and
tools/make_gods_audio.py, and original. Run from the project root:
    python3 tools/make_selvaria_audio.py          (all of them)
    ONLY=beater_rattle python3 tools/make_selvaria_audio.py
Each sound here is listed in Sfx.NAMES and Net.SOUNDS."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, env, noise, band, lowp, highp, glide, reverb, save, thud, curve
from make_sunken_audio import at
from make_gods_audio import voice, VOWEL_O, VOWEL_U

rng = np.random.default_rng(5150)
SOUNDS = {}


# --- What a Beater carries: a gourd of seeds on a stick, knuckle-bones on its belt, an ash pole --------

def seed_click(f):
    """One seed striking the inside of a dry gourd: a bright tick that rings for a few milliseconds, and
    the gourd's hollow answering it lower down."""
    m = n(0.05)
    tt = t_(m)
    tick = band(noise(m), f * 0.7, f * 1.4) * np.exp(-tt * 260)
    ring = np.sin(2 * np.pi * f * tt) * np.exp(-tt * 140) * 0.4
    hollow = np.sin(2 * np.pi * (330 + f * 0.04) * tt) * np.exp(-tt * 60) * 0.35
    return tick + ring + hollow


def shake(total, shakes, rate, spread=0.035, seeds=7, loud=1.0, slowing=0.0):
    """A gourd rattle shaken `shakes` times, `rate` shakes a second (each shake a burst of seeds landing
    against one side, then the other), slowing as it goes if asked."""
    out = np.zeros(n(total))
    when = 0.02
    for s in range(shakes):
        for k in range(seeds):
            f = rng.uniform(1700, 3400)
            hit = when + abs(rng.normal(0, spread))
            if hit < total - 0.01:
                out += at(seed_click(f) * loud * rng.uniform(0.4, 1.0), hit, total)
        when += 1.0 / rate * (1.0 + slowing * s)
    return out


def bone_knock(f=1500):
    """Two knuckle-bones knocking together: a short hard click with a woody body."""
    m = n(0.06)
    tt = t_(m)
    return (band(noise(m), f * 0.6, f * 1.8) * np.exp(-tt * 180) + np.sin(2 * np.pi * f * 0.55 * tt) * np.exp(-tt * 90) * 0.5) * 0.7


def muffled(x):
    """A voice behind a basket of wicker: the high part stopped, a rustle of its own breath in the weave."""
    return lowp(x, 1100, 2) + band(noise(len(x)), 2500, 6000) * 0.02 * np.abs(x).max()


def beater_rattle():
    """A Beater lifts its rattle: fast, hard shaking, the line's warning before it drives you on."""
    total = 0.8
    x = shake(total, 7, 11.0, seeds=8, loud=1.0)
    x += sum(at(bone_knock(rng.uniform(1300, 1800)), 0.05 + k * 0.17, total) for k in range(4)) * 0.6
    return reverb(x * env(n(total), 0.01, 0.6), 0.6, 0.18)


def beater_clatter():
    """A Beater on the march: a lazy shake or two, bones knocking at its belt, a low call through the mask."""
    total = 1.6
    x = shake(total, 3, 4.5, seeds=5, loud=0.6, slowing=0.2)
    x += sum(at(bone_knock(rng.uniform(1200, 1700)), 0.2 + k * 0.33, total) for k in range(4)) * 0.45
    m = n(0.7)
    call = muffled(voice(m, curve(m, (0, 150), (0.3, 168), (1, 132)), VOWEL_O, breath=0.3, rough=0.25) * env(m, 0.08, 1.2))
    return reverb(x + at(call * 0.55, 0.75, total), 0.8, 0.22)


def beater_drive():
    """The line drives you on: a pole sweeping through leaves, a thump, the rattle in your ear."""
    total = 0.7
    leaves = band(noise(n(0.35)), 1800, 6500) * env(n(0.35), 0.05, 1.5) * 0.6
    x = at(leaves, 0.0, total) + thud(n(total), 0.12, 0.7, 120) * 0.8
    x += shake(total, 3, 14.0, seeds=6, loud=0.8)
    return reverb(x, 0.5, 0.15)


def beater_hurt():
    """Struck: a grunt behind the wicker, and the rattle jerking once."""
    total = 0.45
    m = n(0.28)
    grunt = muffled(voice(m, curve(m, (0, 190), (1, 140)), VOWEL_U, breath=0.5, rough=0.5) * env(m, 0.005, 2.5))
    return at(grunt, 0.0, total) + shake(total, 1, 10.0, seeds=6, loud=0.5)


def beater_death():
    """It falls: a breath going out of it under the mask, the rattle hitting the ground and bouncing,
    the wicker mask landing and rolling away."""
    total = 1.7
    m = n(0.6)
    sigh = muffled(voice(m, curve(m, (0, 170), (1, 95)), VOWEL_O, breath=0.7, rough=0.35) * env(m, 0.02, 1.6))
    x = at(sigh, 0.0, total)
    # The rattle: each bounce lower and sooner than the last, seeds spilling inside it.
    when, loud = 0.45, 1.0
    for k in range(5):
        x += thud(n(total), when, 0.25 * loud, 260) * 0.6
        x += at(shake(0.12, 1, 20.0, seeds=6, loud=loud * 0.8), when, total)
        when += 0.2 * (0.62 ** k)
        loud *= 0.6
    # The mask: a light hollow thud, then wicker scraping the ground as it rolls.
    x += thud(n(total), 0.62, 0.35, 180)
    roll = band(noise(n(0.6)), 900, 3800) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * t_(n(0.6)))) * env(n(0.6), 0.02, 2) * 0.25
    x += at(roll, 0.7, total)
    return reverb(x, 0.7, 0.2)


SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("beater_rattle", 0.75), ("beater_clatter", 0.6), ("beater_drive", 0.8), ("beater_hurt", 0.65), ("beater_death", 0.75))})

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for name, (make, gain) in SOUNDS.items():
        if only and name not in only:
            continue
        save(name, make(), gain)
        print("made", name)
