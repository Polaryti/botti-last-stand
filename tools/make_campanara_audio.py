#!/usr/bin/env python3
"""Sounds for Campanara, the island of bells (docs/CAMPANARA.md, DEC-030): its bells, its battle, the
Brass Armada's guns and airships, and the tribes' new fighters. Made from synthesis with the helpers of
tools/make_beyond_audio.py and original. Run from the project root:
    python3 tools/make_campanara_audio.py          (all of them)
    ONLY=campana_peal python3 tools/make_campanara_audio.py
Each sound here is listed in Sfx.NAMES and Net.SOUNDS.

The tower bells are cast-bell partials (hum, prime, tierce, quint, nominal and the upper partials, each
dying at its own rate), struck: the same bells the music rings (tools/make_music.py campana_bell), tuned
to C minor and E-flat major, the night's keys."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_beyond_audio import SR, n, t_, env, noise, band, lowp, highp, glide, reverb, save, thud, curve, throat

rng = np.random.default_rng(3030)
SOUNDS = {}

# A cast bell's partials, as ratios of its strike note, with their loudness and how fast each dies.
BELL_PARTIALS = ((0.5, 0.55, 0.35), (1.0, 0.6, 0.6), (1.183, 0.5, 0.9), (1.506, 0.32, 1.1), (2.0, 0.85, 1.0),
                 (2.5, 0.22, 1.6), (2.662, 0.2, 1.8), (3.011, 0.28, 2.1), (4.166, 0.12, 2.8), (5.433, 0.08, 3.6))
NOTE = {"C": 261.63, "D": 293.66, "Eb": 311.13, "F": 349.23, "G": 392.0, "Ab": 415.3, "Bb": 466.16}


def bell(f, sec, decay=1.0, strike=1.0, detune=0.0):
    """A struck bronze bell on `f` (its strike note), `sec` long."""
    m = n(sec)
    t = t_(m)
    out = np.zeros(m)
    for ratio, amp, d in BELL_PARTIALS:
        # Each partial a pair a hair apart: the slow beating (warble) of a real cast bell.
        for split, share in ((0.0, 0.6), (0.0015 + detune, 0.4)):
            fr = f * ratio * (1 + split)
            if fr > SR / 2 - 500:
                continue
            out += amp * share * np.sin(2 * np.pi * fr * t + rng.random() * 6) * np.exp(-t * d * decay * 0.9)
    # The clapper's strike: a short metallic clang and a thud of iron on bronze.
    k = n(0.06)
    hit = band(noise(k), f * 2.5, min(f * 9, 9000)) * np.exp(-t_(k) * 90) * 1.4 * strike
    out[:k] += hit
    out[:n(0.03)] += lowp(noise(n(0.03)), 400) * 0.8 * strike
    return out


def peal(notes, gap, sec, decay=1.0):
    """Bells struck one after another, each ringing on under the next."""
    m = n(sec)
    out = np.zeros(m)
    for i, f in enumerate(notes):
        s = n(i * gap)
        if s >= m:
            break
        b = bell(f, sec - i * gap, decay)
        out[s:s + len(b)] += b[:m - s]
    return out


def mix(m, *parts):
    out = np.zeros(m)
    for p, at in parts:
        s = n(at)
        e = min(m, s + len(p))
        if e > s:
            out[s:e] += p[:e - s]
    return out


def sound(fn):
    SOUNDS[fn.__name__] = fn
    return fn


# --- The bells ----------------------------------------------------------------------------------

@sound
def campana_toll():
    """The Carillon's minute bell, struck by the jacquemarts: a deep bell, once, ringing long."""
    return reverb(bell(NOTE["C"] * 0.5, 5.5, decay=0.55, strike=1.2), 1.8, 0.35, 2500)


@sound
def campana_peal():
    """A tower's peal: its bell swung full circle, struck twice, and the second ringing on."""
    f = NOTE["G"] * 0.5
    m = n(4.5)
    return reverb(mix(m, (bell(f, 4.5, 0.8), 0.0), (bell(f * 1.003, 4.0, 0.8, 0.8), 0.55)), 1.4, 0.3, 3000)


@sound
def campana_muffled():
    """A bell muffled with tar and wool: a dead clunk where its note should be, and nothing after."""
    m = n(1.2)
    tt = t_(m)
    x = bell(NOTE["G"] * 0.5, 1.2, decay=7.0, strike=1.5)
    x = lowp(x, 900) + lowp(noise(m), 300) * np.exp(-tt * 18) * 0.8
    return x


@sound
def campana_ring_rope():
    """A bell rope hauled: the rope creaking through its guide, the headstock turning, the bell coming up."""
    m = n(1.6)
    tt = t_(m)
    creak = band(noise(m), 700, 1600) * (0.5 + 0.5 * np.sin(2 * np.pi * 7 * tt)) * np.exp(-tt * 1.2)
    groan = glide(180, 140, m) * np.exp(-tt * 2.0) * 0.4
    tail = np.zeros(m)
    b = bell(NOTE["G"] * 0.5, 0.5, 2.0, 0.5)
    tail[n(1.1):n(1.1) + len(b)] += b[:m - n(1.1)]
    return creak * 0.6 + groan + tail * 0.5


@sound
def great_peal():
    """Dawn on Campanara: every bell on the island in rounds, from the treble down to the Great Bell, three
    times round, ringing on."""
    ring = [NOTE["Eb"] * 2, NOTE["D"] * 2, NOTE["C"] * 2, NOTE["Bb"], NOTE["Ab"], NOTE["G"], NOTE["F"], NOTE["Eb"]]
    notes = ring * 3 + [NOTE["Eb"] * 0.5]
    x = peal(notes, 0.32, 11.0, decay=0.7)
    return reverb(x, 2.2, 0.35, 3500)


@sound
def dawn_campanara():
    """The dawn sensed (the last two minutes): the Great Bell, once, and the carillon answering it high."""
    m = n(6.0)
    x = mix(m, (bell(NOTE["Eb"] * 0.25, 6.0, 0.5, 1.3), 0.0),
            (peal([NOTE["Eb"] * 2, NOTE["Bb"], NOTE["G"], NOTE["Eb"]], 0.28, 4.0, 1.2), 1.4))
    return reverb(x, 2.0, 0.35, 3000)


# --- The Armada's guns and airships ----------------------------------------------------------------

def cannon(m, at, weight=1.0, bright=1.0):
    """A gun's report: the crack, the boom rolling under it, and the shot's air."""
    out = np.zeros(m)
    s = n(at)
    k = m - s
    if k <= 0:
        return out
    tt = t_(k)
    crack = highp(noise(k), 900) * np.exp(-tt * 60) * 1.2 * bright
    boom = lowp(noise(k), 160, 3) * np.exp(-tt * 3.5) * 4.0 * weight
    thump = glide(70, 35, k) * np.exp(-tt * 7) * 1.5 * weight
    out[s:] = crack + boom + thump
    return out


@sound
def broadside_fire():
    """A gunship's broadside: its guns going off down the side one after another, rolling over the island."""
    m = n(3.2)
    x = np.zeros(m)
    for i in range(5):
        x += cannon(m, i * 0.14 + rng.random() * 0.05, 1.0, 0.6)
    return reverb(x, 1.6, 0.4, 1800)


@sound
def campana_shell():
    """A shell bursting on the ground: the blast, earth thrown up, and stones falling."""
    m = n(2.2)
    tt = t_(m)
    x = cannon(m, 0.0, 1.4, 1.3)
    debris = band(noise(m), 1500, 5000) * np.exp(-(tt - 0.5) ** 2 * 8) * 0.35
    return x + debris


@sound
def airship_drone():
    """An airship going over: its propellers' beat and its engine's hum, rising and falling as it passes."""
    m = n(6.0)
    tt = t_(m)
    beat = (0.5 + 0.5 * np.sin(2 * np.pi * 9.5 * tt)) ** 3
    prop = lowp(noise(m), 260, 3) * beat * 2.0
    # The engine: a steam engine's chuff and a rumble of noise, not held notes (its old hum of pure
    # sines sounded like an organ under the music).
    chuff = (0.5 + 0.5 * np.sin(2 * np.pi * 3.1 * tt)) ** 6
    rumble = lowp(noise(m), 120, 3) * 1.4 + band(noise(m), 300, 900, 2) * chuff * 0.5
    swell = np.sin(np.linspace(0, np.pi, m)) ** 1.5
    return (prop + rumble) * swell


@sound
def armada_volley():
    """A rank of the Armada's musketeers firing together, a ragged volley."""
    m = n(1.8)
    x = np.zeros(m)
    for i in range(6):
        x += cannon(m, rng.random() * 0.18, 0.25, 1.4)
    return reverb(x, 1.0, 0.3, 2500)


@sound
def armada_muster():
    """The Armada's bugle calling a soldier up: a rising brass call, bright and short."""
    m = n(1.3)
    out = np.zeros(m)
    for at_s, f, d in ((0.0, NOTE["G"], 0.18), (0.2, NOTE["C"] * 2, 0.18), (0.4, NOTE["Eb"] * 2, 0.18), (0.6, NOTE["G"] * 2, 0.6)):
        k = n(d)
        tt = t_(k)
        ph = np.cumsum(np.full(k, f) * (1 + 0.004 * np.sin(2 * np.pi * 5 * tt))) / SR
        saw = 2 * (ph % 1) - 1
        tone = band(saw, f * 0.9, f * 6) * np.minimum(1, tt / 0.02) * np.exp(-tt * (1.5 if d > 0.3 else 0.5))
        s = n(at_s)
        out[s:s + k] += tone[:m - s]
    return reverb(out, 0.9, 0.3, 4000)


@sound
def grenade_burst():
    """A Steam Grenadier's bell-grenade: a clang as it lands, then its burst."""
    m = n(1.6)
    return mix(m, (bell(NOTE["Ab"] * 2, 0.4, 4.0, 0.8) * 0.4, 0.0), (cannon(n(1.4), 0.0, 0.9, 1.2), 0.18))


@sound
def ship_crash():
    """Compline coming down: timbers breaking, its envelope tearing, the crash and the blast."""
    m = n(6.5)
    tt = t_(m)
    tear = band(noise(m), 300, 2500) * np.clip(1 - np.abs(tt - 1.2) / 1.2, 0, 1) * 0.6
    creak = band(noise(m), 500, 1100) * (0.5 + 0.5 * np.sin(2 * np.pi * 4 * tt)) * np.clip(1 - tt / 2.5, 0, 1) * 0.5
    x = tear + creak + cannon(m, 2.4, 2.5, 1.0) + cannon(m, 2.7, 1.5, 0.8) + thud(m, 2.45, 2.0, 80)
    return reverb(x, 2.0, 0.4, 2000)


@sound
def flagship_horn():
    """Lauds' steam horn: a deep chord blown long over the island."""
    m = n(4.0)
    tt = t_(m)
    shape = np.minimum(1, tt / 0.4) * np.minimum(1, (4.0 - tt) / 0.8)
    x = np.zeros(m)
    for f in (NOTE["Eb"] * 0.25, NOTE["G"] * 0.25, NOTE["Bb"] * 0.25):
        ph = np.cumsum(np.full(m, f) * (1 + 0.003 * np.sin(2 * np.pi * 3 * tt))) / SR
        x += band(2 * (ph % 1) - 1, f * 0.8, f * 8)
    x += band(noise(m), 600, 2400) * 0.15
    return reverb(x * shape, 2.0, 0.35, 2500)


@sound
def swivel_shot():
    """A swivel gun on Vespers' rail: a sharp bang and the shell's whine away."""
    m = n(1.2)
    tt = t_(m)
    whine = glide(1800, 900, m) * np.exp(-tt * 4) * 0.15
    return cannon(m, 0.0, 0.6, 1.5) + whine


@sound
def canopy_open():
    """A drop-canopy snapping open above you: cloth filling with air, its lines going taut."""
    m = n(0.9)
    tt = t_(m)
    whoosh = band(noise(m), 300, 1800) * np.exp(-tt * 6) * 1.2
    snap = band(noise(n(0.05)), 1200, 5000) * np.exp(-t_(n(0.05)) * 80)
    out = whoosh
    out[n(0.12):n(0.12) + len(snap)] += snap * 1.5
    return out


@sound
def ladder_grab():
    """Grabbing the rope ladder: rope creaking and a jolt as it takes your weight."""
    m = n(0.8)
    tt = t_(m)
    return band(noise(m), 500, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * tt)) * np.exp(-tt * 3) + thud(m, 0.05, 0.6, 140)


@sound
def battle_far():
    """The battle away along the front, heard from behind the lines (looped): musketry crackling in
    volleys, cannon thudding, a roar of voices rising and falling, steel on steel faint under it."""
    m = n(9.0)
    tt = t_(m)
    x = np.zeros(m)
    for i in range(70):
        s = rng.integers(0, m - n(0.2))
        k = n(0.12)
        x[s:s + k] += lowp(noise(k), 2200) * np.exp(-t_(k) * 40) * rng.uniform(0.2, 0.7)
    for i in range(7):
        s = rng.integers(0, m - n(1.5))
        k = n(1.5)
        x[s:s + k] += lowp(noise(k), 140, 3) * np.exp(-t_(k) * 3.0) * 2.0 + glide(60, 35, k) * np.exp(-t_(k) * 5) * 0.8
    roar = band(noise(m), 300, 1400) * (0.5 + 0.35 * np.sin(2 * np.pi * 0.17 * tt) + 0.15 * np.sin(2 * np.pi * 0.43 * tt)) * 0.35
    clash = band(noise(m), 2500, 6000) * (np.sin(2 * np.pi * 3.1 * tt) > 0.92) * 0.15
    x = lowp(x + roar + clash, 3500)
    # Seamless: the end crossfaded into the start.
    f = n(0.6)
    x[:f] = x[:f] * np.linspace(0, 1, f) + x[-f:] * np.linspace(1, 0, f)
    return x[:-f]


# --- The tribes' new fighters -------------------------------------------------------------------

SILENCER_FORMANTS = ((420, 0.35, 1.0), (900, 0.3, 0.6), (2000, 0.25, 0.2))


@sound
def silencer_climb():
    """A Silencer's feet and hands on an iron ladder, rung after rung."""
    m = n(2.0)
    x = np.zeros(m)
    for i in range(7):
        k = n(0.08)
        s = n(i * 0.28)
        tt = t_(k)
        x[s:s + k] += (band(noise(k), 1500, 4000) * np.exp(-tt * 60) + np.sin(2 * np.pi * 620 * tt) * np.exp(-tt * 40) * 0.4)
    return x


@sound
def silencer_thud():
    """A Silencer's mallet driving tarred wool against the bell: a dead thud with a ring choked under it."""
    m = n(0.6)
    tt = t_(m)
    return thud(m, 0.0, 1.0, 150) + lowp(bell(NOTE["G"] * 0.5, 0.6, 9.0, 0.6), 1200) * 0.5


@sound
def silencer_voice():
    m = n(1.1)
    return throat(m, curve(m, (0, 120), (0.5, 135), (1, 100)), SILENCER_FORMANTS, breath=0.5, rough=0.6) * env(m, 0.08, 1.4)


@sound
def silencer_hurt():
    m = n(0.5)
    return throat(m, curve(m, (0, 170), (0.3, 210), (1, 140)), SILENCER_FORMANTS, breath=0.4, rough=0.5) * env(m, 0.01, 2.0)


@sound
def silencer_death():
    m = n(1.4)
    return throat(m, curve(m, (0, 180), (0.4, 120), (1, 70)), SILENCER_FORMANTS, breath=0.6, rough=0.7) * env(m, 0.02, 1.2) + thud(m, 1.1, 0.8, 120)


RAIDER_FORMANTS = ((700, 0.35, 1.0), (1400, 0.3, 0.8), (2600, 0.2, 0.3))


@sound
def raider_glide():
    """A Kite-Raider coming down: wind in its sail, the sail's cloth flapping."""
    m = n(2.5)
    tt = t_(m)
    wind = band(noise(m), 250, 1200) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.8 * tt))
    flap = band(noise(m), 800, 2500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 6 * tt))) * 0.3
    return (wind + flap) * np.sin(np.linspace(0, np.pi, m))


@sound
def raider_voice():
    m = n(0.9)
    return throat(m, curve(m, (0, 200), (0.3, 300), (1, 220)), RAIDER_FORMANTS, breath=0.3, rough=0.4) * env(m, 0.03, 1.5)


@sound
def raider_hurt():
    m = n(0.45)
    return throat(m, curve(m, (0, 260), (0.4, 330), (1, 220)), RAIDER_FORMANTS, breath=0.3, rough=0.4) * env(m, 0.01, 2.0)


@sound
def raider_death():
    m = n(1.2)
    return throat(m, curve(m, (0, 300), (0.5, 200), (1, 120)), RAIDER_FORMANTS, breath=0.5, rough=0.5) * env(m, 0.02, 1.2) + thud(m, 0.95, 0.7, 130)


@sound
def ram_roll():
    """The Godsbreaker Ram rolling: heavy wheels on stone, timbers groaning, the pushers grunting in time."""
    m = n(3.0)
    tt = t_(m)
    rumble = lowp(noise(m), 120, 3) * 2.0 * (0.7 + 0.3 * np.sin(2 * np.pi * 1.4 * tt))
    groan = band(noise(m), 160, 420) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.7 * tt)) * 0.6
    grunts = np.zeros(m)
    for i in range(4):
        k = n(0.25)
        s = n(0.3 + i * 0.7)
        grunts[s:s + k] += throat(k, curve(k, (0, 150), (1, 110)), SILENCER_FORMANTS, breath=0.5, rough=0.6) * env(k, 0.02, 2.0) * 0.5
    return rumble + groan + grunts


@sound
def ram_crash():
    """The Ram's head striking a barricade: a great crack of timber and iron."""
    m = n(2.0)
    tt = t_(m)
    return thud(m, 0.0, 2.2, 90) + band(noise(m), 400, 3000) * np.exp(-tt * 9) * 1.2 + cannon(m, 0.02, 0.6, 0.6)


@sound
def ram_hurt():
    m = n(0.6)
    tt = t_(m)
    return band(noise(m), 300, 1500) * np.exp(-tt * 12) + thud(m, 0.0, 0.5, 160)


@sound
def ram_death():
    """The Ram breaking apart: its roof falling in, its timbers splitting, its wheels coming off."""
    m = n(2.8)
    tt = t_(m)
    return thud(m, 0.0, 1.5, 100) + thud(m, 0.6, 1.0, 140) + thud(m, 1.3, 1.2, 90) + band(noise(m), 300, 2500) * np.exp(-tt * 2.0) * 0.8


@sound
def ram_voice():
    """The Ram's pushers chanting their gods' names as they heave."""
    m = n(1.6)
    out = np.zeros(m)
    for i in range(3):
        k = n(0.45)
        s = n(i * 0.5)
        out[s:s + k] += throat(k, curve(k, (0, 130 + i * 10), (1, 110)), SILENCER_FORMANTS, breath=0.4, rough=0.5) * env(k, 0.05, 1.5)
    return reverb(out, 0.8, 0.3, 2500)


# --- Map weapons and the Clock Room ---------------------------------------------------------------

@sound
def blunderbuss_shot():
    """The Bellmouth Blunderbuss: a wide boom of shot, and the ring of its bell-mouth after it."""
    m = n(1.6)
    return cannon(m, 0.0, 0.8, 1.6) + bell(NOTE["C"] * 2, 1.6, 3.0, 0.3) * 0.25


@sound
def rocket_launch():
    """The Armada Signal Rocket going up: a fizzing whistle climbing."""
    m = n(1.4)
    tt = t_(m)
    whistle = glide(900, 2600, m) * np.exp(-tt * 1.2) * 0.4
    fizz = highp(noise(m), 2000) * np.exp(-tt * 1.5) * 0.6
    return whistle + fizz


@sound
def rocket_burst():
    """The rocket bursting high: a crack and a shower of sparks."""
    m = n(1.6)
    tt = t_(m)
    return cannon(m, 0.0, 0.3, 1.8) + highp(noise(m), 3000) * np.exp(-tt * 3) * 0.5


@sound
def handbell_ring():
    """The Founder's Handbell: a bright little bell rung hard, again and again."""
    m = n(1.8)
    x = np.zeros(m)
    for i in range(4):
        b = bell(NOTE["Eb"] * 4, 1.8 - i * 0.18, 2.0)
        s = n(i * 0.18)
        x[s:s + len(b)] += b[:m - s]
    return x


@sound
def halberd_ring():
    """The Founder's Halberd's second blow ringing: its head humming like a struck bell."""
    return bell(NOTE["G"] * 2, 1.2, 2.2, 0.8)


@sound
def clockroom_open():
    """The Clock Room's grille opening: gears turning, a ratchet, and the carillon's little bells."""
    m = n(2.6)
    tt = t_(m)
    ratchet = band(noise(m), 1500, 5000) * (np.sin(2 * np.pi * 14 * tt) > 0.6) * np.clip(1 - tt / 1.5, 0, 1) * 0.5
    grind = band(noise(m), 200, 600) * np.clip(1 - tt / 1.6, 0, 1) * 0.5
    chime = np.zeros(m)
    p = peal([NOTE["G"] * 2, NOTE["Eb"] * 2, NOTE["C"] * 2], 0.2, 1.4, 1.5)
    s = n(1.2)
    chime[s:s + len(p)] += p[:m - s]
    return ratchet + grind + chime * 0.6


if __name__ == "__main__":
    only = os.environ.get("ONLY", "")
    for name, fn in SOUNDS.items():
        if only and name != only:
            continue
        save(name, fn())
        print("wrote", name)
