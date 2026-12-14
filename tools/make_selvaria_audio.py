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
from make_beyond_audio import SR, n, t_, env, noise, band, lowp, highp, glide, reverb, save, thud, curve, sweep_filter
from make_sunken_audio import at
from make_gods_audio import voice, VOWEL_O, VOWEL_U, VOWEL_A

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


# --- The Springbough: green wood bent under strain, a cord, a trigger, leaves --------------------------

def creak(total, f0, f1, rate=38.0, rough=0.6):
    """Green wood bending under load: stick-slip, a train of tiny grabs at `rate` a second whose pitch
    slides from f0 to f1, each grab ringing the wood's hollow for a moment."""
    m = n(total)
    tt = t_(m)
    phase = np.cumsum(np.linspace(f0, f1, m)) / SR
    # Stick-slip: pulses whose spacing wanders, sharp at the front.
    grab = np.cumsum(rate * (1.0 + rough * (rng.random(m) - 0.5)) / SR)
    pulses = np.maximum(0.0, np.sin(2 * np.pi * grab)) ** 12
    tone = np.sin(2 * np.pi * phase) + 0.5 * np.sin(4 * np.pi * phase + 0.6) + 0.25 * np.sin(6 * np.pi * phase)
    x = band(tone * pulses, f0 * 0.6, max(f0, f1) * 4.0)
    return x * env(m, 0.04, 0.8) * (0.6 + 0.4 * np.sin(np.pi * tt / total))


def leaf_rush(total, lo=1500, hi=7000, a=0.02, p=1.8):
    """Leaves thrashing through the air."""
    m = n(total)
    return band(noise(m), lo, hi) * env(m, a, p)


def springbough_creak():
    """Someone near its noose: the bent saplings creak, the cord hums tight."""
    total = 1.3
    x = creak(1.1, 140, 115, rate=26.0) * 0.9 + at(creak(0.6, 260, 230, rate=44.0) * 0.4, 0.45, 1.1)
    hum = np.sin(2 * np.pi * 410 * t_(n(1.1))) * env(n(1.1), 0.3, 1.2) * 0.05
    return reverb(at(x + hum, 0.0, total) + at(leaf_rush(0.5, p=2.5) * 0.08, 0.2, total), 0.8, 0.2)


def springbough_snap():
    """It springs: the trigger snaps, the saplings whip upright with a roar of leaves, the cord jerks
    taut with a crack, and the trunks shudder to rest."""
    total = 1.5
    m = n(0.04)
    trigger = band(noise(m), 1500, 5500) * np.exp(-t_(m) * 140) * 1.3
    x = at(trigger, 0.0, total)
    whoosh = sweep_filter(noise(n(0.4)), 600, 4800, 0.7) * env(n(0.4), 0.05, 1.2) * 0.9
    x += at(whoosh, 0.02, total)
    x += at(leaf_rush(0.7, 1200, 7500, 0.03, 1.6) * 0.7, 0.05, total)
    m2 = n(0.03)
    taut = (band(noise(m2), 2200, 7000) * np.exp(-t_(m2) * 220) + np.sin(2 * np.pi * 620 * t_(m2)) * np.exp(-t_(m2) * 120)) * 1.1
    x += at(taut, 0.3, total)
    # The trunks ringing as they settle: a low wooden wobble dying away.
    m3 = n(1.0)
    wobble = np.sin(2 * np.pi * 85 * t_(m3)) * np.sin(2 * np.pi * 5.5 * t_(m3)) * np.exp(-t_(m3) * 3.5) * 0.4
    x += at(wobble, 0.3, total) + thud(n(total), 0.3, 0.45, 95) * 0.5
    return reverb(x, 0.9, 0.22)


def springbough_lash():
    """A sapling whipped round at someone: a rising whistle through the air, leaves, a hard slap."""
    total = 0.7
    swish = sweep_filter(noise(n(0.28)), 900, 5200, 0.5) * env(n(0.28), 0.18, 0.6) * 0.9
    x = at(swish, 0.0, total) + at(leaf_rush(0.35, 1800, 7000, 0.02, 2.2) * 0.5, 0.18, total)
    m = n(0.05)
    slap = band(noise(m), 700, 4000) * np.exp(-t_(m) * 110) * 1.2
    return reverb(x + at(slap, 0.27, total) + thud(n(total), 0.27, 0.3, 150) * 0.4, 0.5, 0.15)


def springbough_hurt():
    """Struck: wood splitting a little, a twang of the cord, leaves shaken loose."""
    total = 0.6
    m = n(0.12)
    split = band(noise(m), 900, 5000) * np.exp(-t_(m) * 30) * (0.5 + 0.5 * (rng.random(m) > 0.7))
    m2 = n(0.4)
    twang = glide(520, 440, m2) * np.exp(-t_(m2) * 9) * 0.25
    return reverb(at(split, 0.0, total) + at(twang, 0.02, total) + at(leaf_rush(0.4, p=2.5) * 0.25, 0.04, total)
                  + at(creak(0.35, 180, 150, rate=50.0) * 0.4, 0.1, total), 0.6, 0.18)


def springbough_death():
    """It breaks apart: a long rending split at the knot, then a second, the saplings crashing down
    to either side through the undergrowth, the slack cord slapping the ground."""
    total = 2.4
    x = np.zeros(n(total))
    for start, length, loud in ((0.0, 0.5, 1.0), (0.18, 0.4, 0.8)):
        m = n(length)
        rend = band(noise(m), 500, 4500) * (rng.random(m) > 0.55) * env(m, 0.01, 0.9) * loud
        x += at(rend + creak(length, 120, 70, rate=60.0, rough=1.0) * 0.6 * loud, start, total)
    for when, f in ((0.55, 90), (0.8, 110), (1.05, 80)):
        x += thud(n(total), when, 0.7, f) * 0.7
        x += at(leaf_rush(0.6, 900, 6000, 0.01, 1.8) * 0.45, when - 0.05, total)
    m = n(0.04)
    x += at(band(noise(m), 1200, 4000) * np.exp(-t_(m) * 120) * 0.5, 1.3, total)
    return reverb(x, 1.0, 0.25)


# --- The Glowcap: soft wet fungus, earth, a hiss of spores ----------------------------------------------

def squelch(total, f=180.0, wet=0.6):
    """Soft flesh pressed: a short low bump with a wet, bubbly top."""
    m = n(total)
    tt = t_(m)
    body = np.sin(2 * np.pi * f * tt * (1.0 - 0.4 * tt / total)) * np.exp(-tt * 18)
    bubbles = band(noise(m), 600, 2400) * (rng.random(m) > 0.92) * np.exp(-tt * 12) * wet
    return lowp(body + bubbles, 3000)


def hiss(total, lo=2500, hi=9000, a=0.05, p=1.5):
    m = n(total)
    return band(noise(m), lo, hi) * env(m, a, p)


def glowcap_shuffle():
    """It shuffles: root-feet dragging through leaf-litter, a soft squelch of its caps nodding."""
    total = 1.0
    x = np.zeros(n(total))
    for k, when in enumerate((0.0, 0.22, 0.45, 0.66)):
        x += at(band(noise(n(0.12)), 400, 2200) * env(n(0.12), 0.02, 2.0) * 0.4, when, total)
        x += at(squelch(0.12, 150 + 25 * k, 0.4) * 0.35, when + 0.05, total)
    return reverb(x, 0.4, 0.12)


def glowcap_swell():
    """It swells to burst: a rising wet creak of flesh stretched tight, bubbling faster, a thin hiss
    building above it."""
    total = 1.3
    m = n(total)
    tt = t_(m)
    rise = np.sin(2 * np.pi * np.cumsum(np.linspace(70, 190, m)) / SR) * (0.3 + 0.7 * tt / total)
    rate = np.linspace(8, 40, m)
    pops = np.maximum(0.0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 20
    bubbles = band(noise(m), 500, 2600) * pops * 0.8
    return reverb(lowp(rise, 1400) * 0.6 + bubbles + hiss(total, a=1.0, p=0.5) * 0.12 * (tt / total), 0.5, 0.15)


def glowcap_puff():
    """Struck: a soft pop and a short sigh of spores."""
    total = 0.6
    return reverb(at(squelch(0.1, 220, 0.8) * 0.8, 0.0, total) + at(hiss(0.45, 2000, 8000, 0.01, 2.5) * 0.35, 0.02, total), 0.5, 0.15)


def glowcap_burst():
    """It bursts: a deep wet pop, a whoosh of spores spreading, and a long glittering hiss settling."""
    total = 1.6
    m = n(0.25)
    tt = t_(m)
    pop = (np.sin(2 * np.pi * 90 * tt * (1.0 - 0.5 * tt / 0.25)) * np.exp(-tt * 14) + band(noise(m), 300, 1800) * np.exp(-tt * 30) * 0.7) * 1.1
    whoosh = sweep_filter(noise(n(0.7)), 3000, 700, 0.6) * env(n(0.7), 0.03, 1.3) * 0.6
    sparkle = band(noise(n(1.3)), 5000, 11000) * (rng.random(n(1.3)) > 0.97) * env(n(1.3), 0.1, 1.2) * 1.2
    x = at(pop, 0.0, total) + at(whoosh, 0.02, total) + at(sparkle, 0.15, total) + at(hiss(1.2, 3000, 9000, 0.1, 1.4) * 0.2, 0.1, total)
    return reverb(x, 0.9, 0.22)


def glowcap_hurt():
    """Struck: a wet thud into soft flesh, a squelch."""
    total = 0.4
    return reverb(at(squelch(0.18, 140, 1.0), 0.0, total) + thud(n(total), 0.0, 0.2, 120) * 0.5, 0.35, 0.1)


def glowcap_death():
    """What is left of it sags: a long soft collapse, wet earth settling, a last bubble."""
    total = 1.5
    m = n(1.1)
    sag = lowp(band(noise(m), 120, 900) * env(m, 0.05, 1.0), 1200) * 0.7
    x = at(sag, 0.2, total) + thud(n(total), 0.5, 0.5, 70) * 0.5 + at(squelch(0.15, 160, 1.0) * 0.4, 1.15, total)
    return reverb(x, 0.6, 0.18)


# --- The Hunted: a spectral herd running through the trees -----------------------------------------

def hoof(f=120.0, hard=1.0):
    """One hoof striking earth: a dull thump with a little crack of turf."""
    m = n(0.09)
    tt = t_(m)
    return (np.sin(2 * np.pi * f * tt) * np.exp(-tt * 45) + band(noise(m), 300, 2500) * np.exp(-tt * 70) * 0.5 * hard)


def hunted_rumble():
    """The ground starts to shake: a deep rumble building over four seconds, the patter of far hooves
    rising through it, leaves shivering."""
    total = 4.0
    m = n(total)
    tt = t_(m)
    grow = (tt / total) ** 1.4
    low = lowp(noise(m), 90) * 6.0 * grow
    low += np.sin(2 * np.pi * 38 * tt) * 0.25 * grow
    x = low
    when = 1.0
    while when < total - 0.1:
        f = 90 + rng.random() * 50
        x += at(hoof(f, 0.4) * 0.25 * (when / total) ** 2, when, total)
        when += 0.06 + rng.random() * 0.08 * (1.2 - when / total)
    x += band(noise(m), 2500, 7000) * 0.05 * grow * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * tt))
    return reverb(x, 1.2, 0.3)


def hunted_birds():
    """Birds burst up out of the trees: a clatter of wings and alarm cries."""
    total = 2.2
    x = np.zeros(n(total))
    for k in range(14):
        m = n(0.25)
        flap = band(noise(m), 500, 3000) * (np.maximum(0.0, np.sin(2 * np.pi * (14 + rng.random() * 6) * t_(m))) ** 3) * env(m, 0.01, 1.2)
        x += at(flap * 0.4, rng.random() * 0.9, total)
    for k in range(6):
        m = n(0.18)
        f0 = 1800 + rng.random() * 900
        cry = glide(f0, f0 * 0.75, m) * env(m, 0.01, 1.5) * 0.25
        x += at(cry + glide(f0 * 2, f0 * 1.5, m) * env(m, 0.01, 1.5) * 0.08, 0.1 + rng.random() * 1.6, total)
    return reverb(x, 0.9, 0.25)


def hunted_call():
    """A great stag's bellow, as if from far off and long ago: a hoarse roar, hollow, ringing away."""
    total = 3.0
    m = n(1.6)
    tt = t_(m)
    f = 110 * (1.0 + 0.25 * np.sin(np.pi * tt / 1.6))
    phase = np.cumsum(f) / SR
    roar = (np.sin(2 * np.pi * phase) + 0.6 * np.sin(4 * np.pi * phase) + 0.35 * np.sin(6 * np.pi * phase + 0.3))
    roar = band(roar * (0.7 + 0.3 * band(noise(m), 60, 300) * 4.0), 90, 1800) * env(m, 0.15, 1.2)
    breath = band(noise(m), 400, 2200) * env(m, 0.1, 1.5) * 0.3
    return reverb(at(roar * 0.6 + breath, 0.0, total), 1.8, 0.45)


def hunted_gallop():
    """A herd at full gallop going by: hooves drumming in the rotary rhythm, many beasts out of step."""
    total = 0.75
    x = np.zeros(n(total))
    for beast in range(5):
        start = rng.random() * 0.12
        for k, off in enumerate((0.0, 0.05, 0.19, 0.24)):
            for stride in (0.0, 0.42):
                when = start + stride + off
                if when < total - 0.1:
                    x += at(hoof(100 + rng.random() * 60) * (0.5 + 0.3 * rng.random()), when, total)
    x += band(noise(n(total)), 1500, 6000) * env(n(total), 0.05, 1.0) * 0.06  # leaves and air
    return reverb(x, 0.5, 0.15)


def hunted_trample():
    """Run down: a heavy blow, then hooves hammering over."""
    total = 0.8
    x = thud(n(total), 0.0, 0.5, 70) * 1.0
    for k in range(6):
        x += at(hoof(110 + 20 * k) * 0.6, 0.05 + k * 0.07, total)
    return reverb(x, 0.5, 0.15)


# --- The Master of the Horn: a huntsman's deep voice, his great horn, spear and bolas -----------------

def horn_note(total, f, swell=0.25, fall=0.4, rough=0.15, bend=0.0):
    """A great aurochs horn: a reedy brass-like tone, rich in odd and even partials, swelling in and
    dying out, bent a little at the end."""
    m = n(total)
    tt = t_(m)
    shape = np.minimum(1.0, tt / swell) * np.minimum(1.0, (total - tt) / fall)
    pitch = f * (1.0 + bend * np.maximum(0.0, tt - (total - fall)) / fall) * (1.0 + 0.004 * np.sin(2 * np.pi * 5.0 * tt))
    phase = np.cumsum(pitch) / SR
    tone = sum(np.sin(2 * np.pi * k * phase) / (k ** (1.1 - 0.5 * shape)) for k in range(1, 9))
    buzz = band(noise(m), f * 2, f * 6) * rough * shape
    return lowp(tone * shape * (0.6 + 0.4 * shape) + buzz, 2600) * 0.4


def master_horn():
    """His horn, blown hard: one long, deep, rising blast with the rasp of breath in it."""
    total = 2.4
    x = horn_note(2.1, 92, swell=0.18, fall=0.5, rough=0.3, bend=-0.06) + horn_note(2.1, 92 * 1.5, swell=0.25, fall=0.5, rough=0.1) * 0.35
    return reverb(at(x, 0.05, total), 1.4, 0.32)


def master_arrives():
    """Far off through the forest, his horn sounds the hunt's call: three notes, the last held."""
    total = 4.2
    x = np.zeros(n(total))
    for when, f, length in ((0.0, 110, 0.45), (0.55, 110, 0.45), (1.1, 147, 1.8)):
        x += at(horn_note(length, f, swell=0.08, fall=0.3 if length < 1 else 0.7, rough=0.2), when, total)
    return reverb(lowp(x, 1600), 2.2, 0.45)


def master_voice():
    """His voice: a deep, unhurried huntsman's call, half a laugh."""
    m = n(1.0)
    call = voice(m, curve(m, (0, 98), (0.25, 120), (0.6, 110), (1, 82)), VOWEL_A, breath=0.35, rough=0.35)
    huh = voice(n(0.25), curve(n(0.25), (0, 105), (1, 90)), VOWEL_U, breath=0.6, rough=0.4)
    total = 1.5
    return reverb(lowp(at(call * env(m, 0.05, 1.1), 0.0, total) + at(huh * env(n(0.25), 0.01, 3.0) * 0.6, 1.05, total), 2400) * 0.8, 0.6, 0.18)


def master_hurt():
    """Struck: a short angry grunt through his teeth."""
    m = n(0.35)
    return reverb(lowp(voice(m, curve(m, (0, 140), (1, 95)), VOWEL_U, breath=0.55, rough=0.6) * env(m, 0.005, 4.0), 2200) * 0.9, 0.3, 0.1)


def master_death():
    """He falls: a long failing groan, and his horn, dropped, sounds one last cracked note."""
    total = 3.0
    m = n(1.4)
    groan = voice(m, curve(m, (0, 120), (0.4, 105), (1, 62)), VOWEL_O, breath=0.5, rough=0.45) * env(m, 0.05, 1.1)
    x = at(lowp(groan, 2000) * 0.8, 0.0, total) + thud(n(total), 1.0, 0.6, 70) * 0.6
    x += at(horn_note(1.1, 80, swell=0.06, fall=0.8, rough=0.5, bend=-0.25) * 0.4, 1.4, total)
    return reverb(x, 1.2, 0.3)


def master_spear_draw():
    """He draws back the spear: leather creaking, a grunt of effort."""
    total = 0.9
    creak_ = band(noise(n(0.5)), 300, 1400) * (np.maximum(0.0, np.sin(2 * np.pi * 30 * t_(n(0.5)))) ** 10) * env(n(0.5), 0.1, 1.0)
    grunt = voice(n(0.4), curve(n(0.4), (0, 110), (1, 130)), VOWEL_U, breath=0.6, rough=0.4) * env(n(0.4), 0.15, 1.5)
    return reverb(at(creak_ * 0.5, 0.0, total) + at(lowp(grunt, 1800) * 0.6, 0.35, total), 0.4, 0.12)


def master_spear_hit():
    """The spear: a hiss through the air, then a heavy thunk into the earth, the shaft juddering."""
    total = 0.9
    whoosh = sweep_filter(noise(n(0.25)), 1500, 5000, 0.5) * env(n(0.25), 0.15, 0.5) * 0.6
    m = n(0.5)
    judder = np.sin(2 * np.pi * 180 * t_(m)) * np.sin(2 * np.pi * 22 * t_(m)) * np.exp(-t_(m) * 7) * 0.4
    return reverb(at(whoosh, 0.0, total) + thud(n(total), 0.22, 0.5, 90) * 0.9 + at(judder, 0.24, total), 0.5, 0.14)


def master_bolas_whirl():
    """Bolas whirled overhead: cords whirring faster and faster."""
    total = 1.0
    m = n(total)
    rate = np.linspace(4, 9, m)
    whirr = band(noise(m), 300, 2200) * (0.4 + 0.6 * np.maximum(0.0, np.sin(2 * np.pi * np.cumsum(rate) / SR)) ** 2)
    return reverb(whirr * env(m, 0.1, 0.7) * 0.6, 0.3, 0.1)


def master_bolas_wrap():
    """Bolas wrap round someone's legs: cords snapping tight, stones clacking together."""
    total = 0.6
    x = np.zeros(n(total))
    for k, when in enumerate((0.0, 0.05, 0.11)):
        x += at(band(noise(n(0.04)), 1500, 6000) * np.exp(-t_(n(0.04)) * 90) * 0.6, when, total)
        x += at(np.sin(2 * np.pi * (1500 + 300 * k) * t_(n(0.06))) * np.exp(-t_(n(0.06)) * 60) * 0.35, when + 0.12, total)
    return reverb(x, 0.3, 0.1)


# --- Venadora, the Huntress --------------------------------------------------------------------------

def bell(f, total, amp=1.0):
    """A struck bell: inharmonic partials dying at their own rates, as Pelagros's bells are made."""
    m = n(total)
    tt = t_(m)
    x = np.zeros(m)
    for ratio, gain, rate in ((1.0, 0.58, 0.9), (2.01, 0.19, 3.5), (3.07, 0.14, 6.2), (4.23, 0.08, 7.0), (0.5, 0.12, 1.2)):
        x += np.sin(2 * np.pi * f * ratio * tt) * gain * np.exp(-tt * rate)
    return x * np.minimum(1.0, tt * 300) * amp


def her_voice(m, f_curve, vowel=VOWEL_O, breath=0.3, rough=0.15):
    """Her voice: a woman's, low and calm, with a second voice an octave under it like the forest
    speaking with her."""
    high = voice(m, f_curve, vowel, breath=breath, rough=rough)
    low = voice(m, f_curve * 0.5, VOWEL_U, breath=breath * 0.5, rough=rough)
    return lowp(high * 0.7 + low * 0.45, 3200)


def boss_bells_venadora():
    """Venadora comes out of the forest: a hunting horn calls far off (D), and bells answer it in D
    Dorian, falling, then the low D struck twice under the horn's held note."""
    total = 7.0
    x = np.zeros(n(total))
    x += at(horn_note(0.4, 147, swell=0.06, fall=0.2, rough=0.15) * 0.8, 0.0, total)
    x += at(horn_note(0.4, 147, swell=0.06, fall=0.2, rough=0.15) * 0.8, 0.5, total)
    x += at(horn_note(2.2, 220, swell=0.1, fall=0.8, rough=0.2) * 0.8, 1.0, total)
    for when, midi, amp in ((1.25, 74, 0.55), (1.5, 72, 0.55), (2.4, 69, 0.6), (2.4, 62, 0.75), (3.2, 65, 0.5), (3.6, 62, 0.85), (3.6, 50, 0.8), (4.6, 69, 0.4)):
        x += at(bell(440 * 2 ** ((midi - 69) / 12), 3.0, amp) * 0.6, when, total)
    x += thud(n(total), 3.6, 1.0, 55) * 0.4
    return reverb(x, 2.0, 0.4)


def venadora_voice():
    """She speaks: a long low call through the trees."""
    m = n(1.6)
    return reverb(her_voice(m, curve(m, (0, 220), (0.3, 262), (0.7, 247), (1, 196))) * env(m, 0.1, 1.0) * 0.8, 1.4, 0.35)


def venadora_hurt():
    m = n(0.45)
    return reverb(her_voice(m, curve(m, (0, 330), (1, 247)), VOWEL_A, breath=0.5, rough=0.4) * env(m, 0.01, 3.0) * 0.8, 0.5, 0.15)


def venadora_death():
    """She falls: a long sigh, falling, the forest's voice going with hers; leaves; a last bell."""
    total = 4.5
    m = n(2.6)
    sigh = her_voice(m, curve(m, (0, 262), (0.5, 220), (1, 131)), VOWEL_O, breath=0.6, rough=0.2) * env(m, 0.1, 1.0)
    x = at(sigh * 0.8, 0.0, total) + at(leaf_rush(1.4, 900, 6000, 0.3, 1.2) * 0.25, 2.0, total)
    x += at(bell(147, 2.0, 0.5), 2.6, total)
    return reverb(x, 1.8, 0.4)


def venadora_draw():
    """Her longbow drawn: wood creaking under the pull, a breath held."""
    total = 1.2
    m = n(1.0)
    pull = band(noise(m), 300, 1500) * (np.maximum(0.0, np.sin(2 * np.pi * np.cumsum(np.linspace(18, 40, m)) / SR)) ** 12) * env(m, 0.3, 0.6)
    return reverb(at(pull * 0.7 + creak(1.0, 160, 220, rate=30.0) * 0.4, 0.0, total), 0.5, 0.15)


def venadora_arrows():
    """A volley coming down: a rising whistle, then arrows thudding into the earth in a rush."""
    total = 0.9
    x = at(sweep_filter(noise(n(0.35)), 2500, 7000, 0.4) * env(n(0.35), 0.25, 0.4) * 0.4, 0.0, total)
    for k in range(5):
        x += thud(n(total), 0.33 + k * 0.035, 0.15, 160 + 20 * k) * 0.5
        x += at(band(noise(n(0.04)), 1500, 5000) * np.exp(-t_(n(0.04)) * 80) * 0.4, 0.33 + k * 0.035, total)
    return reverb(x, 0.4, 0.12)


def venadora_snort():
    """Her antlers lowered: a stag's snort and a hoof pawing the earth."""
    total = 1.1
    m = n(0.35)
    snort = band(noise(m), 200, 1800) * env(m, 0.02, 2.0) * 0.8
    x = at(snort, 0.0, total)
    for k in range(3):
        x += at(hoof(90, 0.6) * 0.5, 0.45 + k * 0.18, total)
    return reverb(x, 0.4, 0.12)


def venadora_charge():
    """Her charge: hooves hammering, faster and faster, a roar of breath."""
    total = 1.2
    x = np.zeros(n(total))
    when = 0.0
    k = 0
    while when < total - 0.1:
        x += at(hoof(100 + 10 * (k % 3)) * 0.7, when, total)
        when += 0.16 - 0.06 * when / total
        k += 1
    m = n(0.8)
    x += at(her_voice(m, curve(m, (0, 196), (1, 220)), VOWEL_A, breath=0.8, rough=0.6) * env(m, 0.05, 1.0) * 0.4, 0.1, total)
    return reverb(x, 0.5, 0.14)


def venadora_tree():
    """Into a trunk: a huge wooden crack, the tree's crown shaken, leaves falling, a dazed groan."""
    total = 2.0
    m = n(0.3)
    crack = (band(noise(m), 400, 3500) * np.exp(-t_(m) * 14) + np.sin(2 * np.pi * 70 * t_(m)) * np.exp(-t_(m) * 9)) * 1.1
    x = at(crack, 0.0, total) + thud(n(total), 0.0, 0.8, 55) * 0.8 + at(leaf_rush(1.4, 900, 6000, 0.05, 1.3) * 0.4, 0.05, total)
    m2 = n(0.9)
    x += at(her_voice(m2, curve(m2, (0, 247), (1, 175)), VOWEL_O, breath=0.6, rough=0.3) * env(m2, 0.05, 1.5) * 0.4, 0.4, total)
    return reverb(x, 0.9, 0.22)


def venadora_snare():
    """Her palm on the earth: the ground murmurs, roots stirring under it."""
    total = 1.5
    m = n(1.4)
    murmur = lowp(noise(m), 140) * 4.0 * env(m, 0.5, 0.8)
    stir = creak(1.2, 90, 120, rate=20.0, rough=1.0) * 0.6
    return reverb(at(murmur, 0.0, total) + at(stir, 0.1, total), 0.8, 0.2)


def venadora_roots():
    """The snare closes: roots tearing up out of the ground and lashing tight."""
    total = 0.8
    x = np.zeros(n(total))
    for k in range(5):
        x += at(band(noise(n(0.12)), 300, 2500) * np.exp(-t_(n(0.12)) * 25) * 0.6, k * 0.05, total)
    x += thud(n(total), 0.0, 0.3, 80) * 0.6 + at(creak(0.4, 150, 90, rate=60.0) * 0.4, 0.2, total)
    return reverb(x, 0.5, 0.15)


def venadora_call_rise():
    """She raises her horn: a deep drawn breath, the forest going quiet, a low thrum rising."""
    total = 4.0
    m = n(total)
    breath = band(noise(m), 300, 2500) * env(m, 1.5, 0.8) * 0.2
    thrum = lowp(np.sin(2 * np.pi * np.cumsum(np.linspace(55, 82, m)) / SR) * (t_(m) / total), 300) * 0.4
    return reverb(breath + thrum, 1.2, 0.3)


def venadora_call():
    """Her horn: the hunt's great call, two long rising notes, heard across the island."""
    total = 4.5
    x = at(horn_note(1.4, 110, swell=0.2, fall=0.5, rough=0.3, bend=0.04), 0.0, total) + at(horn_note(2.2, 165, swell=0.25, fall=0.9, rough=0.3), 1.3, total)
    x += at(horn_note(2.2, 110, swell=0.25, fall=0.9, rough=0.2) * 0.5, 1.3, total)
    return reverb(x, 2.4, 0.45)


def venadora_sink():
    """She sinks into the undergrowth: ferns swishing closed, then nothing."""
    total = 1.2
    return reverb(at(leaf_rush(0.8, 800, 5000, 0.05, 2.0) * 0.6, 0.0, total), 0.6, 0.15)


def venadora_pounce():
    """Out of the green: leaves bursting, a snarl."""
    total = 0.9
    m = n(0.5)
    x = at(leaf_rush(0.4, 900, 6000, 0.01, 3.0) * 0.8, 0.0, total)
    x += at(her_voice(m, curve(m, (0, 294), (1, 220)), VOWEL_A, breath=0.7, rough=0.7) * env(m, 0.01, 2.5) * 0.6, 0.05, total)
    return reverb(x, 0.5, 0.14)


def venadora_strike():
    """The pounce lands: a heavy blow, hooves."""
    total = 0.6
    return reverb(thud(n(total), 0.0, 0.4, 70) + at(hoof(110) * 0.6, 0.08, total) + at(hoof(95) * 0.5, 0.15, total), 0.4, 0.12)


def venadora_flee():
    """She breaks off and flees: a cry, and hooves going away fast."""
    total = 2.2
    m = n(0.9)
    x = at(her_voice(m, curve(m, (0, 330), (0.5, 392), (1, 294)), VOWEL_A, breath=0.5, rough=0.3) * env(m, 0.05, 1.2) * 0.7, 0.0, total)
    when = 0.6
    k = 0
    while when < total - 0.1:
        x += at(hoof(110 + 10 * (k % 2)) * 0.5 * (1.0 - (when - 0.6) / (total - 0.6)), when, total)
        when += 0.11
        k += 1
    return reverb(x, 1.0, 0.25)


def venadora_heal():
    """At the Heart Oak she heals: a deep hum of the old tree, bells of light, leaves stirring."""
    total = 3.0
    m = n(2.6)
    hum = lowp(np.sin(2 * np.pi * 73 * t_(m)) + 0.5 * np.sin(2 * np.pi * 110 * t_(m)), 400) * env(m, 0.6, 0.8) * 0.4
    x = at(hum, 0.0, total)
    for when, midi in ((0.3, 74), (0.8, 77), (1.3, 81), (1.8, 86)):
        x += at(bell(440 * 2 ** ((midi - 69) / 12), 1.5, 0.35), when, total)
    return reverb(x + at(leaf_rush(1.5, 1500, 7000, 0.4, 1.2) * 0.15, 0.4, total), 1.5, 0.35)



# --- The Trophy Thralls: a deer's skull on a board for a head, the breath rasping through it ----------

def skull_breath(total, lo=300, hi=1600, rising=True):
    """Breath dragged through a hollow skull: a hoarse rasp, the bone ringing a little round it."""
    m = n(total)
    x = noise(m)
    x = sweep_filter(x, lo if rising else hi, hi if rising else lo, 0.6)
    ring = band(x, 700, 1100) * 0.6
    return band(x, 200, 3200) * 0.8 + ring


def thrall_inhale():
    """It throws its head back: the trophy board creaking on its chest, and a short low breath. (No rasp
    through the skull: Mario found it, with the old whistle after it, a scream.)"""
    total = 0.7
    gm = n(0.4)
    breath = lowp(band(noise(gm), 120, 700), 700) * env(gm, 0.15, 1.5)
    x = at(breath * 0.35, 0.0, total) + at(creak(0.45, 140, 110, rate=26.0, rough=0.5) * 0.25, 0.05, total)
    return reverb(x, 0.4, 0.15)


def thrall_bugle():
    """It calls the others: a deep hollow bellow out of the dead chest, twice, and the board knocking. Low
    and short, nothing shrill in it (it was a stag's whistle, which Mario heard as a scream)."""
    total = 1.6
    x = np.zeros(n(total))
    for k, (start, f0, f1, length) in enumerate([(0.0, 88, 70, 0.62), (0.75, 80, 64, 0.5)]):
        mm = n(length)
        bellow = voice(mm, curve(mm, (0, f0), (0.3, f0 * 1.08), (1, f1)), VOWEL_O, breath=0.4, rough=0.7) * env(mm, 0.06, 1.2)
        x += at(lowp(bellow, 700) * (0.75 if k == 0 else 0.55), start, total)
    x += at(bone_knock(700) * 0.4, 0.55, total) + at(bone_knock(820) * 0.3, 1.3, total)
    return reverb(x, 0.9, 0.25)


def thrall_voice():
    """A Thrall that has seen you: a hoarse grunt low in its dead throat and a second shorter one, the
    trophy board knocking against its chest. Low and short, with no whistle or wail in it: a crowd of
    them must not sound like a Banshee (it was a breath swept up through the skull, which did)."""
    total = 1.0
    x = np.zeros(n(total))
    for k, (start, f0, f1, length) in enumerate([(0.0, 105, 82, 0.34), (0.42, 96, 78, 0.22)]):
        mm = n(length)
        grunt = voice(mm, curve(mm, (0, f0), (1, f1)), VOWEL_U, breath=0.45, rough=0.75) * env(mm, 0.03, 1.8)
        x += at(lowp(grunt, 900) * (0.6 if k == 0 else 0.42), start, total)
    x += at(bone_knock(820) * 0.45, 0.2, total) + at(bone_knock(980) * 0.3, 0.33, total)
    return reverb(x, 0.35, 0.12)


def thrall_hurt():
    """Struck: bone cracking on the board, a choked grunt through the skull."""
    total = 0.7
    gm = n(0.3)
    grunt = lowp(voice(gm, curve(gm, (0, 140), (1, 100)), VOWEL_A, breath=0.6, rough=0.8), 1800) * env(gm, 0.01, 2.0)
    return reverb(at(bone_knock(700) * 0.8, 0.0, total) + at(grunt * 0.6, 0.03, total) + at(skull_breath(0.25, 600, 1500) * env(n(0.25), 0.02, 2.0) * 0.3, 0.05, total), 0.4, 0.15)


def thrall_death():
    """It falls: the breath going out of the skull in a long rattle, the trophy board striking the ground
    and clattering, the body slumping into moss."""
    total = 2.2
    x = at(skull_breath(1.0, 1200, 250, rising=False) * env(n(1.0), 0.05, 1.2) * 0.6, 0.0, total)
    x += at(bone_knock(500) * 0.9, 0.75, total) + at(bone_knock(650) * 0.5, 0.92, total) + at(bone_knock(800) * 0.3, 1.02, total)
    x += thud(n(total), 0.9, 0.8, 80) * 0.5
    x += at(leaf_rush(0.6, 800, 4000, 0.05, 2.0) * 0.25, 0.95, total)
    return reverb(x, 0.6, 0.2)


# --- The Bristle Sow and her Tusklings: grunts, squeals, hooves, earth ------------------------------

def grunt(length=0.22, f=95.0, rough=0.6, nasal=(180, 900)):
    """One grunt of a pig: a short low voiced burst through the snout, rough and nasal."""
    m = n(length)
    tt = t_(m)
    f0 = f * (1.0 + 0.12 * (1 - tt / length))
    phase = np.cumsum(f0) / SR
    pulse = np.sign(np.sin(2 * np.pi * phase)) * 0.5 + np.sin(2 * np.pi * phase)
    x = band(pulse * (1.0 + rough * band(noise(m), 40, 200) * 6.0), nasal[0], nasal[1]) + band(noise(m), 300, 1500) * 0.25
    return x * env(m, 0.015, 1.6)


def squeal(length=0.6, f0=900.0, f1=1300.0, wobble=0.06, harsh=0.6):
    """A pig's squeal: high, harsh, wavering, nasal."""
    m = n(length)
    tt = t_(m)
    f = np.interp(tt, [0, length * 0.3, length], [f0, f1, f0 * 0.85]) * (1.0 + wobble * np.sin(2 * np.pi * 11 * tt))
    phase = np.cumsum(f) / SR
    tone = np.sin(2 * np.pi * phase) + 0.6 * np.sin(4 * np.pi * phase) + 0.35 * np.sin(6 * np.pi * phase)
    tone = tone * (1.0 + harsh * band(noise(m), 100, 600) * 4.0)
    return band(tone, 500, 5000) * env(m, 0.03, 1.2)


def snuffle(total, rate=7.0):
    """A snout working through the leaves: quick wet sniffs."""
    m = n(total)
    x = np.zeros(m)
    k = 0.0
    while k < total - 0.1:
        sm = n(0.07)
        x += at(band(noise(sm), 800, 3500) * env(sm, 0.01, 2.0) * rng.uniform(0.4, 0.9), k, total)
        k += rng.uniform(0.6, 1.4) / rate
    return x


def sow_grunt():
    """The sow grazing: deep contented grunts, a snuffle in the leaves."""
    total = 1.6
    x = at(snuffle(1.2) * 0.35, 0.0, total)
    for k, when in enumerate((0.1, 0.55, 0.85)):
        x += at(lowp(grunt(0.24, 85 + k * 6), 1400) * 0.8, when, total)
    return reverb(x, 0.4, 0.12)


def sow_warn():
    """She bristles: hard huffing grunts, faster and louder, teeth champing, a forefoot thumping."""
    total = 2.0
    x = np.zeros(n(total))
    for k in range(7):
        when = 0.05 + k * (0.28 - k * 0.015)
        x += at(lowp(grunt(0.18, 110 + k * 4, rough=0.9), 1800) * (0.6 + k * 0.06), when, total)
        x += at(bone_knock(1100) * 0.3, when + 0.12, total) # teeth champing
    for k in range(4):
        x += at(hoof(100, 0.7) * 0.5, 0.2 + k * 0.42, total)
    return reverb(x, 0.4, 0.15)


def sow_charge():
    """She charges: a roaring squeal and hooves hammering the earth."""
    total = 1.6
    x = at(squeal(0.9, 500, 750, wobble=0.08, harsh=1.0) * 0.6, 0.0, total)
    x += at(lowp(grunt(0.3, 120, rough=1.0), 1500) * 0.7, 0.0, total)
    for k in range(10):
        x += at(hoof(110 + (k % 2) * 20, 0.9) * 0.55, 0.15 + k * 0.13, total)
    return reverb(x, 0.4, 0.15)


def sow_gore():
    """Run down: a heavy blow, a snort, the leaves flying."""
    total = 0.9
    x = thud(n(total), 0.0, 1.2, 90) * 0.8 + at(lowp(grunt(0.2, 130, rough=1.0), 1500) * 0.6, 0.05, total)
    return reverb(x + at(leaf_rush(0.4, 1000, 6000, 0.03, 2.0) * 0.3, 0.02, total), 0.3, 0.12)


def sow_tree():
    """Into a tree: a deep wooden thump, the trunk shuddering, a dazed squeal and snort."""
    total = 1.8
    x = thud(n(total), 0.0, 1.5, 70) * 0.9 + at(creak(0.4, 90, 70, rate=25.0) * 0.35, 0.05, total)
    x += at(squeal(0.4, 700, 600, wobble=0.12, harsh=0.4) * 0.35, 0.25, total)
    x += at(lowp(grunt(0.3, 80, rough=1.0), 1200) * 0.6, 0.9, total)
    return reverb(x + at(leaf_rush(0.8, 1500, 6000, 0.1, 1.6) * 0.25, 0.05, total), 0.6, 0.2)


def sow_hurt():
    """Struck: a short angry squeal-grunt."""
    total = 0.7
    return reverb(at(squeal(0.35, 650, 900, harsh=0.9) * 0.6, 0.0, total) + at(lowp(grunt(0.2, 120, rough=1.0), 1600) * 0.6, 0.0, total), 0.3, 0.1)


def sow_death():
    """She goes down: a long squeal falling away into a groan, a heavy fall, a last breath."""
    total = 3.0
    x = at(squeal(1.2, 800, 500, wobble=0.1, harsh=0.8) * 0.5, 0.0, total)
    gm = n(0.8)
    groan = lowp(voice(gm, curve(gm, (0, 110), (1, 70)), VOWEL_U, breath=0.6, rough=0.9), 1200) * env(gm, 0.1, 1.5)
    x += at(groan * 0.6, 1.0, total) + thud(n(total), 1.2, 1.2, 70) * 0.6
    bm = n(0.6)
    x += at(band(noise(bm), 300, 1500) * env(bm, 0.3, 1.5) * 0.25, 2.0, total)
    return reverb(x, 0.6, 0.2)


def tuskling_squeak():
    """A piglet trotting: little grunts and squeaks, a snuffle."""
    total = 1.0
    x = at(snuffle(0.6, 10.0) * 0.25, 0.0, total)
    x += at(lowp(grunt(0.1, 210, rough=0.5, nasal=(300, 1800)), 2500) * 0.6, 0.1, total)
    x += at(squeal(0.12, 1500, 1800, harsh=0.3) * 0.35, 0.35, total)
    x += at(lowp(grunt(0.09, 230, rough=0.5, nasal=(300, 1800)), 2500) * 0.5, 0.6, total)
    return reverb(x, 0.3, 0.1)


def tuskling_root():
    """Rooting: a snout shoving through the earth, snuffling, roots tearing, earth thrown."""
    total = 3.6
    x = at(snuffle(3.4, 9.0) * 0.6, 0.0, total)
    for k in range(5):
        x += at(creak(0.25, 300, 200, rate=60.0, rough=0.9) * 0.25, 0.4 + k * 0.6, total) # roots tearing
        x += at(lowp(grunt(0.09, 220, rough=0.6, nasal=(300, 1800)), 2400) * 0.4, 0.2 + k * 0.7, total)
    return reverb(x + at(lowp(noise(n(3.2)), 900) * env(n(3.2), 0.3, 0.6) * 0.15, 0.2, total), 0.3, 0.1)


def tuskling_nip():
    """A piglet's snap at your ankle: a click of teeth and a squeak."""
    total = 0.5
    return reverb(at(bone_knock(1800) * 0.7, 0.0, total) + at(squeal(0.12, 1600, 1900, harsh=0.4) * 0.4, 0.03, total), 0.2, 0.08)


def tuskling_hurt():
    """Struck: a piercing squeal."""
    total = 0.8
    return reverb(at(squeal(0.45, 1500, 2100, wobble=0.1, harsh=0.7) * 0.6, 0.0, total), 0.3, 0.1)


def tuskling_death():
    """It falls: a squeal cut short, a little thump in the leaves."""
    total = 0.9
    return reverb(at(squeal(0.3, 1700, 1300, wobble=0.12, harsh=0.6) * 0.6, 0.0, total) + thud(n(total), 0.3, 0.4, 160) * 0.4, 0.3, 0.1)


def thicket_torn():
    """A thicket torn up: brambles ripping, ferns snapping, earth thrown about."""
    total = 1.4
    x = at(leaf_rush(1.0, 800, 6000, 0.05, 1.4) * 0.5, 0.0, total)
    for k in range(6):
        x += at(creak(0.12, 500, 300, rate=90.0, rough=1.0) * 0.4, 0.05 + k * 0.15, total)
    return reverb(x + at(lowp(noise(n(0.8)), 700) * env(n(0.8), 0.05, 1.2) * 0.3, 0.1, total), 0.4, 0.12)


# --- The Bloodtick: dry legs on bark, a soft drop, a wet bite ------------------------------------------

def skitter(total, rate=28.0, lo=2500, hi=8000):
    """Many small hard legs on bark: a dry ticking patter."""
    m = n(total)
    x = np.zeros(m)
    k = 0.0
    while k < total - 0.02:
        cm = n(0.012)
        x += at(band(noise(cm), lo, hi) * env(cm, 0.001, 3.0) * rng.uniform(0.3, 1.0), k, total)
        k += rng.uniform(0.4, 1.6) / rate
    return x


def tick_quest():
    """It wakes on its trunk: its legs clicking on the bark, feeling the air."""
    total = 1.1
    return reverb(at(skitter(0.9, 24.0) * env(n(0.9), 0.2, 0.8) * 0.7, 0.05, total), 0.3, 0.12)


def tick_drop():
    """It lets go: a scrape on the bark, a short soft fall, a patter."""
    total = 0.8
    x = at(skitter(0.15, 50.0) * 0.6, 0.0, total) + at(band(noise(n(0.25)), 500, 3000) * env(n(0.25), 0.02, 1.5) * 0.3, 0.1, total)
    return reverb(x + thud(n(total), 0.4, 0.25, 220) * 0.3, 0.2, 0.08)


def tick_latch():
    """It clamps on: a hard click of its beak going in, a wet squelch, legs gripping cloth."""
    total = 0.9
    x = at(bone_knock(2200) * 0.6, 0.0, total) + at(squelch(0.3, 260, 0.9) * 0.6, 0.03, total)
    x += at(band(noise(n(0.4)), 1500, 5000) * env(n(0.4), 0.05, 1.2) * 0.25, 0.15, total)
    return reverb(x, 0.25, 0.1)


def tick_burn():
    """The fire gets it: a sizzle, a hiss and a small pop."""
    total = 1.2
    x = at(hiss(0.9, 2000, 9000, 0.02, 1.2) * 0.5, 0.0, total) + at(squelch(0.12, 400, 1.0) * 0.6, 0.55, total)
    return reverb(x + at(bone_knock(1600) * 0.4, 0.6, total), 0.3, 0.1)


def tick_hurt():
    """Struck: the crack of its shell, a scrabble of legs."""
    total = 0.6
    return reverb(at(bone_knock(1300) * 0.8, 0.0, total) + at(skitter(0.3, 40.0) * 0.5, 0.05, total), 0.2, 0.08)


def tick_death():
    """It dies: its shell crunching, a wet burst, legs scrabbling and going still."""
    total = 1.2
    x = at(bone_knock(900) * 0.8, 0.0, total) + at(squelch(0.35, 200, 1.0) * 0.7, 0.05, total)
    return reverb(x + at(skitter(0.6, 30.0) * env(n(0.6), 0.01, 1.4) * 0.5, 0.2, total), 0.3, 0.1)


# --- The White Hart: a deer's alarm bark, bounding hooves, a cry, and light ---------------------------

def hart_alarm():
    """It startles: a deer's sharp alarm bark, twice, and a stamp."""
    total = 1.1
    x = np.zeros(n(total))
    for when, f in ((0.0, 520), (0.42, 480)):
        m = n(0.16)
        tt = t_(m)
        bark = band(noise(m) * 0.6 + np.sin(2 * np.pi * np.cumsum(np.interp(tt, [0, 0.16], [f, f * 0.7])) / SR), 300, 2600) * env(m, 0.005, 2.2)
        x += at(bark * 0.8, when, total)
    x += at(hoof(140, 0.8) * 0.5, 0.25, total)
    return reverb(x, 0.6, 0.25)


def hart_flee():
    """It bolts: hooves bounding away through the leaves, fading."""
    total = 2.2
    x = np.zeros(n(total))
    for k in range(7):
        fade = 1.0 - k / 8.0
        x += at(hoof(130, 0.9) * 0.6 * fade, 0.05 + k * 0.28, total)
        x += at(hoof(150, 0.7) * 0.45 * fade, 0.12 + k * 0.28, total)
    x += at(leaf_rush(1.6, 1200, 6000, 0.05, 1.5) * 0.25, 0.05, total)
    return reverb(x, 0.6, 0.2)


def hart_voice():
    """It grazes: grass torn by its teeth, a soft huff through the nose."""
    total = 1.4
    x = np.zeros(n(total))
    for k in range(3):
        cm = n(0.08)
        x += at(band(noise(cm), 1500, 5000) * env(cm, 0.005, 2.0) * 0.4, 0.1 + k * 0.22, total)
    hm = n(0.35)
    x += at(band(noise(hm), 300, 1400) * env(hm, 0.08, 1.4) * 0.45, 0.9, total)
    return reverb(x, 0.3, 0.1)


def hart_hurt():
    """Struck: a high bleating cry."""
    total = 0.9
    m = n(0.5)
    f = np.interp(t_(m), [0, 0.15, 0.5], [620, 760, 540])
    cry = np.sin(2 * np.pi * np.cumsum(f * (1 + 0.05 * np.sin(2 * np.pi * 9 * t_(m)))) / SR)
    cry = band(cry + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / SR), 400, 4000) * env(m, 0.02, 1.4)
    return reverb(at(cry * 0.6, 0.0, total), 0.5, 0.2)


def hart_death():
    """It falls: a long falling cry, a soft fall into the leaves, and a shimmer of light rising."""
    total = 3.6
    m = n(1.2)
    f = np.interp(t_(m), [0, 0.3, 1.2], [700, 620, 300])
    cry = band(np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.3 * np.sin(4 * np.pi * np.cumsum(f) / SR), 300, 3500) * env(m, 0.03, 1.2)
    x = at(cry * 0.55, 0.0, total) + thud(n(total), 1.0, 0.7, 90) * 0.4
    for when, midi in ((2.0, 88), (2.3, 91), (2.6, 95), (2.9, 100)):
        x += at(bell(440 * 2 ** ((midi - 69) / 12), 1.0, 0.25), when, total)
    return reverb(x, 1.4, 0.35)


def hart_slain():
    """The goddess's sacred beast is dead: far off, her horn sounds once, long and low, over a bell."""
    total = 4.0
    x = at(horn_note(2.6, 98, swell=0.2, fall=0.6, rough=0.25) * 0.7, 0.2, total)
    x += at(bell(146.8, 3.0, 0.5) * 0.5, 0.0, total)
    return reverb(lowp(x, 2200), 2.0, 0.45)


# --- The Adorer of Venadora: the horn that makes a Pack ---------------------------------------------

def pack_horn():
    """Venadora's Horn, blown by her Adorer: a bright rallying call, two short notes and a long rising
    third, the forest answering."""
    total = 2.6
    x = np.zeros(n(total))
    for when, f, length, bend in ((0.0, 196, 0.22, 0.0), (0.28, 196, 0.22, 0.0), (0.56, 247, 1.2, 0.04)):
        x += at(horn_note(length, f, swell=0.05, fall=0.25 if length < 1 else 0.5, rough=0.12, bend=bend) * 0.75, when, total)
    x += at(horn_note(1.2, 494, swell=0.1, fall=0.5, rough=0.05) * 0.18, 0.6, total)
    return reverb(x, 1.6, 0.35)


def pack_brought_down():
    """An enemy brought down: a heavy blow, the ground thumping, a snarl of the hunt."""
    total = 1.0
    gm = n(0.4)
    snarl = lowp(voice(gm, curve(gm, (0, 130), (1, 95)), VOWEL_A, breath=0.6, rough=1.0), 1800) * env(gm, 0.02, 1.4)
    x = thud(n(total), 0.0, 1.4, 80) * 0.8 + at(bone_knock(600) * 0.6, 0.0, total) + at(snarl * 0.45, 0.04, total)
    return reverb(x + at(leaf_rush(0.4, 900, 5000, 0.02, 2.0) * 0.25, 0.02, total), 0.5, 0.15)


def turned_hunt():
    """The Turned Hunt: a rush of hooves of light, a stag's far bellow, bells shimmering as they pass."""
    total = 2.4
    x = np.zeros(n(total))
    for k in range(10):
        x += at(hoof(120 + (k % 3) * 15, 0.9) * (0.4 + 0.06 * k), 0.05 + k * 0.08, total)
    x += at(hunted_call() * 0.35, 0.2, total)
    for when, midi in ((0.3, 86), (0.45, 90), (0.6, 93), (0.8, 98)):
        x += at(bell(440 * 2 ** ((midi - 69) / 12), 1.0, 0.25), when, total)
    return reverb(x + at(leaf_rush(1.2, 1500, 8000, 0.05, 1.2) * 0.3, 0.05, total), 1.2, 0.3)


SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("pack_horn", 0.8), ("pack_brought_down", 0.75), ("turned_hunt", 0.8))})


# --- The Trophy Hall (SelvaHall), Venadora's Recurve and the Mantle of Leaves -----------------------

def trophy_take():
    """A Thrall's trophy taken up: the board knocks on its rim, the antlers clatter against each other."""
    total = 0.6
    x = thud(n(total), 0.0, 3.0, 240) * 0.35 + at(bone_knock(1300) * 0.7, 0.03, total)
    for when, f in ((0.09, 1700), (0.16, 2100), (0.22, 1500)):
        x += at(bone_knock(f) * 0.4, when, total)
    return reverb(x, 0.25, 0.08)


def trophy_hang():
    """A trophy hung on its peg: the board drops onto the iron with a hard clink, knocks the beam once,
    and the antlers rattle still; far off, a single low note of the horn answers."""
    total = 1.6
    m = n(0.4)
    tt = t_(m)
    clink = (np.sin(2 * np.pi * 2300 * tt) + 0.6 * np.sin(2 * np.pi * 3700 * tt)) * np.exp(-tt * 30) * 0.25
    x = at(clink, 0.0, total) + thud(n(total), 0.02, 2.2, 160) * 0.55 + at(bone_knock(900) * 0.6, 0.02, total)
    for when, f in ((0.12, 1600), (0.2, 1900)):
        x += at(bone_knock(f) * 0.3, when, total)
    x += at(horn_note(1.0, 147, swell=0.2, fall=0.5, rough=0.05) * 0.22, 0.45, total)
    return reverb(x, 0.9, 0.25)


def hall_open():
    """The Trophy Hall's gate swings open: the bar lifts, the great timber leaves groan on their iron
    hinges and swing in, and the horn sounds deep and long, the Hall's welcome."""
    total = 4.2
    x = at(bone_knock(500) * 0.8, 0.0, total) + thud(n(total), 0.05, 2.5, 90) * 0.6
    x += at(creak(2.4, 70, 52, rate=22.0, rough=0.8) * 0.9, 0.25, total)
    x += at(creak(2.2, 96, 70, rate=30.0, rough=0.7) * 0.6, 0.4, total)
    x += thud(n(total), 2.6, 1.8, 70) * 0.7 # the leaves come to rest
    x += at(horn_note(2.6, 110, swell=0.6, fall=1.2, rough=0.1) * 0.5, 1.2, total)
    x += at(horn_note(2.0, 165, swell=0.5, fall=1.0, rough=0.05) * 0.2, 1.5, total)
    return reverb(x, 2.2, 0.4)


def recurve_shot():
    """Venadora's Recurve loosed: a deep, clean twang with the snap of the turned tips, and the arrow's
    thin whistle away."""
    total = 0.7
    m = n(total)
    tt = t_(m)
    twang = (np.sin(2 * np.pi * 118 * tt) + 0.5 * np.sin(2 * np.pi * 236 * tt + 0.4)) * np.exp(-tt * 14) * 0.5
    snap = band(noise(m), 1800, 5000) * np.exp(-tt * 120) * 0.5
    whistle = np.sin(2 * np.pi * np.cumsum(np.linspace(2600, 1900, m)) / SR) * env(m, 0.05, 2.0) * 0.06
    return reverb(twang + snap + whistle, 0.3, 0.1)


def quarry_mark():
    """The hunt's mark laid on an enemy: a short, soft bell high up and a low thrum under it."""
    total = 1.0
    m = n(total)
    tt = t_(m)
    thrum = np.sin(2 * np.pi * 98 * tt) * np.exp(-tt * 6) * np.minimum(1.0, tt * 60) * 0.3
    return reverb(bell(1175, total, 0.35) + at(bell(1760, 0.6, 0.12), 0.06, total) + thrum, 0.6, 0.2)


def mantle_hide():
    """The Mantle of Leaves settles round you: a soft rustle of leaves, falling still."""
    total = 0.9
    m = n(total)
    rustle = band(noise(m), 1200, 6000) * env(m, 0.08, 2.2) * (0.6 + 0.4 * np.sin(np.linspace(0, 9, m)) ** 2)
    return reverb(lowp(rustle, 5000) * 0.5, 0.3, 0.12)


def spear_braced():
    """A charge run onto a braced Boar Spear: the crossbar's iron rings on the blow, the ash shaft groans
    as it bends and holds, and the beast's weight hits it with a heavy, wet thud."""
    total = 1.1
    m = n(0.6)
    tt = t_(m)
    clang = (np.sin(2 * np.pi * 820 * tt) + 0.5 * np.sin(2 * np.pi * 1370 * tt) + 0.3 * np.sin(2 * np.pi * 2150 * tt)) * np.exp(-tt * 9) * 0.3
    x = thud(n(total), 0.0, 1.6, 70) * 0.9 + at(clang, 0.01, total) + at(squelch(0.25, 150, 0.8) * 0.5, 0.02, total)
    x += at(creak(0.5, 140, 95, rate=55.0, rough=0.5) * 0.6, 0.05, total)
    return reverb(x, 0.5, 0.15)


def falls_roar():
    """Selvaria's falls, looped (MapSelva "falls" plays it where the stream drops): the deep roar of the
    water landing, the hiss of the sheet, and gurgles in the pool. Its end runs into its start."""
    total = 6.0
    m = n(total + 1.0)
    roar = lowp(noise(m), 420) * 0.9 + band(noise(m), 600, 2400) * 0.35 + band(noise(m), 3000, 9000) * 0.12
    slow = 0.85 + 0.15 * np.sin(2 * np.pi * 0.37 * t_(m)) * np.sin(2 * np.pi * 0.11 * t_(m) + 1.0)
    x = roar * slow
    for k in range(40):
        g = n(0.08)
        f = rng.uniform(250, 700)
        blob = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.6, g)) / SR) * env(g, 0.01, 2.5) * 0.15
        x += at(blob, rng.uniform(0.0, total), total + 1.0)
    # Crossfade the extra second back over the start, so the loop has no seam.
    tail = x[n(total):n(total) + n(1.0)]
    head = x[:n(1.0)]
    fade = np.linspace(0.0, 1.0, len(head))
    x = x[:n(total)].copy()
    x[:len(head)] = head * fade + tail[:len(head)] * (1.0 - fade)
    return x


def _wade(seed):
    """A step through shallow water: the slosh of the leg pushing through, the splash as the foot comes
    down, a few drops and bubbles after (Player._footsteps, when wading)."""
    r = np.random.default_rng(seed)
    total = 0.55
    m = n(0.4)
    push = band(noise(m), 250, 1400) * env(m, 0.12, 1.4) * 0.5
    sm = n(0.18)
    splash = band(noise(sm), 900, 5200) * env(sm, 0.005, 3.0) * 0.55
    x = at(push, 0.0, total) + at(splash, 0.12, total)
    for k in range(5):
        g = n(0.05)
        f = r.uniform(500, 1300)
        blob = np.sin(2 * np.pi * np.cumsum(np.linspace(f, f * 1.7, g)) / SR) * env(g, 0.005, 3.0) * 0.12
        x += at(blob, 0.16 + r.uniform(0.0, 0.3), total)
    return lowp(x, 6000)


def wade_a():
    return _wade(11)


def wade_b():
    return _wade(23)


def chirp(f, length, rise=1.25):
    """One small bird's note: a quick upward sweep that falls away, with its own faint overtone."""
    m = n(length)
    tt = t_(m)
    shape = np.sin(np.pi * np.minimum(1.0, tt / length)) ** 2
    sweep = np.cumsum(f * (1.0 + (rise - 1.0) * np.sin(np.pi * tt / length))) / SR
    return (np.sin(2 * np.pi * sweep) + 0.25 * np.sin(4 * np.pi * sweep)) * shape


def dawn_selvaria():
    """Dawn over Selvaria: far off, Venadora's horn sounds once more and fades, the hunt called off; the
    wood breathes out, and the first birds wake in the trees, one, then answering, then many."""
    total = 7.0
    x = at(horn_note(3.2, 147, swell=0.8, fall=2.0, rough=0.05) * 0.35, 0.0, total)
    x += at(horn_note(2.6, 220, swell=0.6, fall=1.6, rough=0.03) * 0.12, 0.3, total)
    x += at(leaf_rush(4.0, 600, 3000, 1.2, 1.4) * 0.12, 0.8, total)
    when = 2.2
    for k in range(26):
        f = rng.uniform(2600, 4600)
        trill = rng.integers(1, 4)
        for j in range(trill):
            x += at(chirp(f * (1.0 + 0.06 * j), rng.uniform(0.06, 0.12), rng.uniform(1.15, 1.5)) * rng.uniform(0.05, 0.12), when + j * 0.09, total)
        when += max(0.04, 0.32 - k * 0.011) * rng.uniform(0.5, 1.5)
        if when > total - 0.4:
            break
    return reverb(x, 1.8, 0.35)



# --- The Hounds of Venadora: big rough deerhounds ------------------------------------------------------

def dog_bark(f=210.0, length=0.32, rough=0.5, vowel=VOWEL_A, fall=0.75):
    """One deep bark: a hard voiced burst out of a big chest, its pitch dropping, a rasp of breath on it."""
    m = n(length)
    tt = t_(m)
    f0 = np.interp(tt, [0, length * 0.25, length], [f * 0.85, f, f * fall])
    x = voice(m, f0, vowel, breath=0.35, rough=rough) + band(noise(m), 600, 3000) * 0.12
    return lowp(x, 2600) * env(m, 0.006, 2.4)


def vhound_bay():
    """A hound has seen you and bays the pack in: three deep baying barks, each drawn out at its end, from
    far off through the trees. A bark, not a wail: low and broken, never a long rising cry."""
    total = 2.2
    x = np.zeros(n(total))
    for k, when in enumerate((0.0, 0.55, 1.15)):
        x += at(dog_bark(230 - k * 8, 0.5 if k < 2 else 0.7, 0.45, VOWEL_O, 0.62) * (0.9 - k * 0.1), when, total)
    return reverb(x, 1.3, 0.35)


def vhound_snarl():
    """Crouched to spring: a low rattling snarl through bared teeth."""
    total = 0.9
    m = n(0.8)
    tt = t_(m)
    rattle = 1.0 + 0.8 * np.sin(2 * np.pi * 28 * tt)
    x = voice(m, np.interp(tt, [0, 0.8], [95, 82]), VOWEL_U, breath=0.6, rough=0.9) * rattle
    x = lowp(x + band(noise(m), 300, 1800) * 0.3 * rattle, 1800) * env(m, 0.06, 1.2)
    return reverb(at(x * 0.9, 0.0, total), 0.3, 0.08)


def vhound_bite():
    """It lands on you: a snap of jaws and a short worrying growl."""
    total = 0.7
    sm = n(0.05)
    snap = band(noise(sm), 1200, 6000) * env(sm, 0.001, 3.0)
    x = at(snap * 0.9, 0.0, total) + at(thud(n(0.2), 0.2, 0.4, 140), 0.0, total) * 0.5
    m = n(0.5)
    tt = t_(m)
    growl = voice(m, np.full(m, 110.0), VOWEL_U, breath=0.5, rough=0.9) * (1.0 + 0.7 * np.sin(2 * np.pi * 9 * tt))
    x += at(lowp(growl, 1500) * env(m, 0.02, 2.0) * 0.6, 0.06, total)
    return reverb(x, 0.25, 0.08)


def vhound_hurt():
    """Struck: a sharp yelp, cut off."""
    total = 0.5
    m = n(0.22)
    f = np.interp(t_(m), [0, 0.05, 0.22], [700, 980, 520])
    yelp = voice(m, f, VOWEL_A, breath=0.3, rough=0.25)
    return reverb(at(lowp(yelp, 3500) * env(m, 0.004, 2.6) * 0.8, 0.0, total), 0.3, 0.12)


def vhound_death():
    """It falls: a last yelp sinking to a whine, a heavy fall in the leaves, and a long breath out."""
    total = 2.2
    m = n(0.9)
    f = np.interp(t_(m), [0, 0.08, 0.9], [760, 640, 260])
    whine = lowp(voice(m, f, VOWEL_U, breath=0.4, rough=0.3), 2500) * env(m, 0.01, 1.6)
    x = at(whine * 0.7, 0.0, total) + at(thud(n(1.2), 0.8, 0.8, 85), 0.5, total) * 0.5
    bm = n(0.8)
    x += at(band(noise(bm), 250, 1200) * env(bm, 0.1, 1.5) * 0.25, 1.2, total)
    return reverb(x, 0.8, 0.25)


# --- The Night Owls -------------------------------------------------------------------------------------

def owl_note(f=330.0, length=0.45, fall=0.88):
    """One owl's hoot: a soft round low whistle, breathy, falling a little at its end."""
    m = n(length)
    tt = t_(m)
    f0 = np.interp(tt, [0, length * 0.2, length], [f * 0.94, f, f * fall])
    ph = np.cumsum(f0) / SR
    x = np.sin(2 * np.pi * ph) + 0.12 * np.sin(4 * np.pi * ph) + band(noise(m), f * 0.8, f * 2.5) * 0.15
    return x * env(m, 0.05, 1.3)


def nightowl_hoot():
    """An owl has found you and tells the hunt: the long call of a great owl, low and soft and carrying,
    hoo, hoo-hoo, hoooo."""
    total = 2.4
    x = np.zeros(n(total))
    for when, f, length in ((0.0, 330, 0.42), (0.62, 340, 0.2), (0.86, 340, 0.2), (1.16, 320, 0.8)):
        x += at(owl_note(f, length) * 0.7, when, total)
    return reverb(lowp(x, 2000), 1.6, 0.4)


def nightowl_screech():
    """It stoops: a short rasping hiss of a screech, harsh and breathy (not a sung wail)."""
    total = 0.9
    m = n(0.6)
    tt = t_(m)
    rasp = band(noise(m), 2200, 7000) * (1.0 + 0.6 * np.sin(2 * np.pi * 37 * tt))
    tone = np.sin(2 * np.pi * np.cumsum(np.interp(tt, [0, 0.6], [1700, 1300])) / SR) * 0.25
    x = (rasp + tone) * env(m, 0.02, 1.8)
    x = at(x * 0.7, 0.0, total) + at(leaf_rush(0.6, 800, 4000, 0.02, 1.4) * 0.2, 0.25, total)
    return reverb(x, 0.4, 0.15)


def nightowl_hurt():
    """Struck: a clatter of wings and a sharp chitter."""
    total = 0.6
    x = at(leaf_rush(0.35, 600, 3500, 0.01, 2.0) * 0.5, 0.0, total)
    for k in range(4):
        x += at(chirp(1900 - k * 120, 0.05, 1.1) * 0.35, 0.05 + k * 0.06, total)
    return reverb(x, 0.3, 0.12)


def nightowl_death():
    """It falls: one broken hoot, a flurry of wings, and a soft fall into the leaves."""
    total = 1.8
    x = at(owl_note(300, 0.5, 0.6) * 0.6, 0.0, total)
    x += at(leaf_rush(0.6, 500, 3000, 0.02, 1.5) * 0.45, 0.25, total)
    x += at(thud(n(0.8), 0.5, 0.4, 110), 0.9, total) * 0.35
    return reverb(x, 0.8, 0.25)

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("vhound_bay", 0.8), ("vhound_snarl", 0.6), ("vhound_bite", 0.7), ("vhound_hurt", 0.55), ("vhound_death", 0.65),
    ("nightowl_hoot", 0.7), ("nightowl_screech", 0.6), ("nightowl_hurt", 0.5), ("nightowl_death", 0.55))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("spear_braced", 0.85), ("dawn_selvaria", 0.75), ("falls_roar", 0.55), ("wade_a", 0.6), ("wade_b", 0.6),
    ("trophy_take", 0.6), ("trophy_hang", 0.7), ("hall_open", 0.85), ("recurve_shot", 0.7), ("quarry_mark", 0.5), ("mantle_hide", 0.35))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("hart_alarm", 0.7), ("hart_flee", 0.65), ("hart_voice", 0.4), ("hart_hurt", 0.6), ("hart_death", 0.7), ("hart_slain", 0.8))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("tick_quest", 0.45), ("tick_drop", 0.55), ("tick_latch", 0.7), ("tick_burn", 0.65), ("tick_hurt", 0.55), ("tick_death", 0.6))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("sow_grunt", 0.55), ("sow_warn", 0.75), ("sow_charge", 0.85), ("sow_gore", 0.8), ("sow_tree", 0.8), ("sow_hurt", 0.65), ("sow_death", 0.75),
    ("tuskling_squeak", 0.45), ("tuskling_root", 0.5), ("tuskling_nip", 0.55), ("tuskling_hurt", 0.55), ("tuskling_death", 0.6), ("thicket_torn", 0.65))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("thrall_inhale", 0.55), ("thrall_bugle", 0.85), ("thrall_voice", 0.5), ("thrall_hurt", 0.65), ("thrall_death", 0.75))})

SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("boss_bells_venadora", 0.8), ("venadora_voice", 0.7), ("venadora_hurt", 0.65), ("venadora_death", 0.8), ("venadora_draw", 0.6),
    ("venadora_arrows", 0.75), ("venadora_snort", 0.65), ("venadora_charge", 0.8), ("venadora_tree", 0.85), ("venadora_snare", 0.6),
    ("venadora_roots", 0.7), ("venadora_call_rise", 0.4), ("venadora_call", 0.85), ("venadora_sink", 0.55), ("venadora_pounce", 0.75),
    ("venadora_strike", 0.75), ("venadora_flee", 0.75), ("venadora_heal", 0.7))})
SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("master_horn", 0.85), ("master_arrives", 0.8), ("master_voice", 0.7), ("master_hurt", 0.65), ("master_death", 0.8),
    ("master_spear_draw", 0.6), ("master_spear_hit", 0.8), ("master_bolas_whirl", 0.55), ("master_bolas_wrap", 0.65))})
SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("hunted_rumble", 0.75), ("hunted_birds", 0.65), ("hunted_call", 0.7), ("hunted_gallop", 0.5), ("hunted_trample", 0.8))})
SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("glowcap_shuffle", 0.45), ("glowcap_swell", 0.42), ("glowcap_puff", 0.6), ("glowcap_burst", 0.85), ("glowcap_hurt", 0.6), ("glowcap_death", 0.7))})
SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("beater_rattle", 0.75), ("beater_clatter", 0.6), ("beater_drive", 0.8), ("beater_hurt", 0.65), ("beater_death", 0.75),
    ("springbough_creak", 0.6), ("springbough_snap", 0.85), ("springbough_lash", 0.75), ("springbough_hurt", 0.6), ("springbough_death", 0.8))})


# --- The Archer of the Hunt: a yew longbow, a cloak of leaves, a dry whisper of a voice -------------------

def sarcher_draw():
    """An Archer draws: the yew bow creaking slowly under the pull, the string's fibres ticking, leaves
    rustling on its cloak as the arm comes back. Mid and low: the tell to hear from behind a tree."""
    total = 1.05
    m = n(0.95)
    pull = band(noise(m), 260, 1200) * (np.maximum(0.0, np.sin(2 * np.pi * np.cumsum(np.linspace(9, 26, m)) / SR)) ** 10) * env(m, 0.5, 0.5)
    x = at(pull * 0.6 + creak(0.95, 120, 175, rate=22.0) * 0.5, 0.0, total)
    x += at(leaf_rush(0.35, 700, 3200, 0.05, 2.0) * 0.18, 0.02, total)
    return reverb(x, 0.4, 0.12)


def sarcher_loose():
    """Loosed: a dry twang of the long string and the bow's limbs, and the arrow hissing away."""
    total = 0.6
    m = n(total)
    tt = t_(m)
    twang = (np.sin(2 * np.pi * 150 * tt) + 0.4 * np.sin(2 * np.pi * 301 * tt + 0.3)) * np.exp(-tt * 18) * 0.5
    slap = band(noise(m), 900, 3200) * np.exp(-tt * 90) * 0.45
    hiss = band(noise(m), 2400, 6000) * env(m, 0.04, 2.4) * 0.08
    return reverb(twang + slap + hiss, 0.3, 0.1)


def sarcher_voice():
    """It has seen you: a whispered word from deep in the hood, low and breathy, and the leaves of its
    cloak shifting."""
    total = 0.9
    mm = n(0.5)
    whisper = band(noise(mm), 500, 2600) * env(mm, 0.08, 1.5) * 0.35
    murmur = lowp(voice(mm, curve(mm, (0, 118), (1, 96)), VOWEL_O, breath=0.8, rough=0.4), 800) * env(mm, 0.06, 1.6) * 0.35
    return reverb(at(whisper + murmur, 0.0, total) + at(leaf_rush(0.3, 800, 3600, 0.05, 2.0) * 0.15, 0.35, total), 0.4, 0.15)


def sarcher_hurt():
    """Struck: a sharp breath out of the hood, and the bow knocking on its leathers."""
    total = 0.6
    gm = n(0.24)
    gasp = lowp(voice(gm, curve(gm, (0, 160), (1, 118)), VOWEL_A, breath=0.75, rough=0.6), 1500) * env(gm, 0.01, 2.0)
    return reverb(at(gasp * 0.55, 0.0, total) + at(bone_knock(620) * 0.4, 0.05, total), 0.35, 0.12)


def sarcher_death():
    """It falls: a long breath going out, the bow clattering on roots, the cloak of leaves settling."""
    total = 1.8
    mm = n(0.9)
    breath = lowp(voice(mm, curve(mm, (0, 120), (1, 70)), VOWEL_O, breath=0.9, rough=0.5), 700) * env(mm, 0.05, 1.3) * 0.45
    x = at(breath, 0.0, total)
    x += at(bone_knock(560) * 0.6, 0.62, total) + at(bone_knock(720) * 0.35, 0.74, total)
    x += thud(n(total), 0.7, 0.6, 85) * 0.4
    x += at(leaf_rush(0.7, 700, 3600, 0.05, 2.0) * 0.3, 0.72, total)
    return reverb(x, 0.55, 0.2)


SOUNDS.update({name: (globals()[name], gain) for name, gain in (
    ("sarcher_draw", 0.62), ("sarcher_loose", 0.7), ("sarcher_voice", 0.45), ("sarcher_hurt", 0.6), ("sarcher_death", 0.7))})

if __name__ == "__main__":
    only = [s for s in os.environ.get("ONLY", "").split(",") if s]
    for name, (make, gain) in SOUNDS.items():
        if only and name not in only:
            continue
        save(name, make(), gain)
        print("made", name)
