#!/usr/bin/env python3
"""Composes and renders the three music stems: an orchestra playing from real recordings.

    git clone https://github.com/sgossner/VSCO-2-CE     (the samples: CC0, about 3 GB, not kept here)
    python3 tools/make_music.py path/to/VSCO-2-CE        (from the project root)

The three stems of a set have the same tempo and length and stay in step, so the game can fade
between them at any moment (TEMPOS gives a set its own; Campanara's battle runs faster and longer). "night" is the main theme. "hunted" is the same harmony with drums and driving strings.
"dawn" turns the theme to the major for the last stretch of the night.

The tunes and the arrangement are original. Everything is written in plain note names below, so a
change to the music is a change to this file. Pitches are scientific: middle C is C4."""
import glob, os, re, subprocess, sys, tempfile, wave
import numpy as np
from scipy.fft import irfft, rfft
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, sosfilt

SR = 44100
BPM = 80.0
BEAT = 60.0 / BPM
BARS = 32
LENGTH = int(round(BARS * 4 * BEAT * SR))
OUT = "assets/music/"
# How loud each stem ends up, as the average level in dB. The hunted stem is the loudest.
TARGET_RMS = {"night": -15.5, "hunted": -13.5, "dawn": -14.5,
    "mists_night": -16.0, "mists_hunted": -13.5, "mists_dawn": -14.5,
    "fort_night": -15.0, "fort_hunted": -13.5, "fort_dawn": -14.5,
    "mesenlla_night": -15.5, "mesenlla_hunted": -13.5, "mesenlla_dawn": -14.5, "menu_mesenlla": -16.0, "menu_vael": -16.0,
    "bastion_night": -15.5, "bastion_hunted": -13.5, "bastion_dawn": -14.5,
    "vael_night": -15.5, "vael_hunted": -13.5, "vael_dawn": -14.5,
    "lantern_night": -15.5, "lantern_hunted": -13.5, "lantern_dawn": -14.5,
    "fonta_night": -15.5, "fonta_hunted": -13.5, "fonta_dawn": -14.5, "menu_fontanova": -16.0,
    "selva_night": -15.5, "selva_hunted": -13.5, "selva_dawn": -14.5,
    "campana_night": -14.5, "campana_hunted": -13.0, "campana_dawn": -14.0, "menu_campanara": -16.0,
    "astra_night": -15.0, "astra_hunted": -13.3, "astra_dawn": -14.3, "conquest_title": -15.5,
    "gelmar_night": -15.3, "gelmar_hunted": -13.4, "gelmar_dawn": -14.4, "alhora_night": -15.6, "alhora_hunted": -13.5, "alhora_dawn": -14.5,
    "rodamon_night": -15.4, "rodamon_hunted": -13.4, "rodamon_dawn": -14.3,
    "tornada_night": -15.2, "tornada_hunted": -13.2, "tornada_dawn": -14.0,
    "endins_night": -15.4, "endins_hunted": -13.4, "endins_day": -14.4,
    "titella_night": -15.6, "titella_hunted": -13.4, "titella_dawn": -14.4}

NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
SAMPLES = ""


def pitch(name):
    m = re.fullmatch(r"([A-G][#b]?)(-?\d)", name)
    return 12 * (int(m.group(2)) + 1) + NAMES[m.group(1)]


def lowp(x, f, order=2):
    return sosfilt(butter(order, f / (SR / 2), output="sos"), x, axis=0)


def highp(x, f, order=2):
    return sosfilt(butter(order, f / (SR / 2), btype="high", output="sos"), x, axis=0)


def band(x, lo, hi, order=1):
    return sosfilt(butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band", output="sos"), x, axis=0)


def read_wav(path):
    from scipy.io import wavfile
    import warnings
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        sr, x = wavfile.read(path)
    if x.dtype == np.int16:
        x = x / 32768.0
    elif x.dtype == np.int32:
        x = x / 2147483648.0
    elif x.dtype == np.uint8:
        x = (x.astype(np.float32) - 128.0) / 128.0
    if x.ndim == 1:
        x = np.stack([x, x], axis=1)
    assert sr == SR, path
    x = x[:, :2].astype(np.float32)
    # Recordings start with a little silence, and every note should start when it is told to.
    loud = np.abs(x).max(axis=1)
    above = np.nonzero(loud > loud.max() * 0.03)[0]
    start = max(0, int(above[0]) - 100) if len(above) else 0
    return x[start:]


class Instrument:
    """All the recordings of one instrument playing one way. Every recording is levelled the same,
    so how loud a note is depends on what the score says, and the layer it picks changes its tone."""

    def __init__(self, folder, level, pan, send, lead=0.03, release=0.35, short=False, scientific=False, keep=7.5):
        self.folder, self.level, self.pan, self.send = folder, level, pan, send
        self.lead, self.release, self.short, self.scientific, self.keep = lead, release, short, scientific, keep
        self.notes = None
        self.cache = {}

    def _scan(self):
        self.notes = {}
        files = glob.glob(os.path.join(SAMPLES, self.folder, "*.wav"))
        assert files, "no samples in " + self.folder
        for f in files:
            name = os.path.basename(f)
            m = re.search(r"_([A-G]#?)(\d)(?:_|\.wav)", name)
            if not m:
                continue
            # The library calls middle C "C3", apart from the harp.
            midi = 12 * (int(m.group(2)) + (1 if self.scientific else 2)) + NAMES[m.group(1)]
            v = re.search(r"_v(\d)", name)
            d = re.search(r"_(p|mp|mf|f)\.wav", name)
            layer = int(v.group(1)) if v else {"p": 1, "mp": 1, "mf": 2, "f": 3}.get(d.group(1) if d else "mf", 2)
            self.notes.setdefault(layer, []).append((midi, f))
        self.layers = sorted(self.notes)

    def recording(self, path):
        if path not in self.cache:
            x = read_wav(path)
            if self.short:
                x = x / max(1e-5, np.abs(x).max()) * 0.5
            else:
                body = x[int(0.3 * SR):int(2.3 * SR)]
                if len(body) < SR // 2:
                    body = x
                x = x / max(1e-5, np.sqrt((body ** 2).mean())) * 0.12
                x = x[:int(self.keep * SR)]
            self.cache[path] = x.astype(np.float32)
        return self.cache[path]

    def pick(self, midi, vel, rng):
        if self.notes is None:
            self._scan()
        wanted = self.layers[min(int(vel * len(self.layers)), len(self.layers) - 1)]
        # The nearest pitch in the wanted layer, unless another layer has one much closer.
        best = None
        for layer in self.layers:
            for m, f in self.notes[layer]:
                cost = abs(m - midi) * 2.0 + abs(self.layers.index(layer) - self.layers.index(wanted)) * 3.0 + rng.random() * 0.4
                if best is None or cost < best[0]:
                    best = (cost, m, f)
        return best[1], best[2]


def harp_row():
    return Instrument("Strings/Harp", 0.62, -0.42, 0.34, lead=0.0, release=0.6, short=True, scientific=True, keep=6.0)


class Score:
    """One stem being written: notes go on a stave per instrument, and everything is mixed at the end."""

    def __init__(self, name, seed):
        self.name = name
        self.rng = np.random.default_rng(seed)
        self.buses = {}
        self.dynamics = [(1, 1.0), (33, 1.0)]

    def level(self, bar):
        ps = self.dynamics
        return float(np.interp(bar, [p[0] for p in ps], [p[1] for p in ps]))

    def _bus(self, inst):
        key = inst.folder
        if key not in self.buses:
            self.buses[key] = (np.zeros((LENGTH, 2), dtype=np.float32), inst)
        return self.buses[key][0]

    def _add(self, inst, sound, at_seconds):
        bus = self._bus(inst)
        start = int(at_seconds * SR) % LENGTH
        n = len(sound)
        first = min(n, LENGTH - start)
        bus[start:start + first] += sound[:first]
        if n > first:  # past the end of the loop: comes in again at its start
            bus[:n - first] += sound[first:]

    def note(self, inst, midi, beat, beats, vel, end=None, legato=False, detune=0.0, delay=0.0, dyn=True):
        """vel and end run from 0 to 1. end makes the note swell or fade while it sounds."""
        bar = beat // 4 + 1
        rng = self.rng
        v = float(np.clip(vel * (self.level(bar) if dyn else 1.0) * (1.0 + rng.normal(0.0, 0.03)), 0.02, 1.0))
        source, path = inst.pick(midi, v, rng)
        x = inst.recording(path)
        ratio = 2.0 ** ((midi - source + detune / 100.0) / 12.0)
        skip = int(0.07 * SR) if legato and not inst.short else 0
        body = int((beats * BEAT + inst.lead) * SR)
        tail = int(inst.release * SR)
        frames = body + tail
        if inst.short:
            frames = int(min(len(x) / ratio, frames))
        pos = skip + np.arange(frames) * ratio
        pos = pos[pos < len(x) - 1]
        if len(pos) < 64:
            return
        i = pos.astype(np.int32)
        f = (pos - i).astype(np.float32)[:, None]
        y = x[i] * (1.0 - f) + x[i + 1] * f
        n = len(y)
        env = np.ones(n, dtype=np.float32)
        fade = min(n // 2, int((0.09 if legato else 0.004) * SR))
        env[:fade] = np.linspace(0.0, 1.0, fade)
        if n > body:
            env[body:] = np.cos(np.linspace(0.0, np.pi / 2, n - body)) ** 2
        else:
            last = min(n // 2, int(0.05 * SR))
            env[-last:] *= np.linspace(1.0, 0.0, last)
        if end is not None:
            e = float(np.clip(end * (self.level(bar) if dyn else 1.0), 0.02, 1.0))
            env[:min(n, body)] *= np.linspace(1.0, (e / v) ** 1.35, min(n, body), dtype=np.float32)
        y = y * env[:, None] * inst.level * v ** 1.35
        humanize = rng.normal(0.0, 0.006)
        self._add(inst, y, beat * BEAT - inst.lead + humanize + delay)

    def section(self, inst, midi, beat, beats, vel, end=None, legato=False, players=2):
        """Several desks of an instrument: the same note, very slightly out of step with itself."""
        for k in range(players):
            spread = (k - (players - 1) / 2.0)
            self.note(inst, midi, beat, beats, vel * (0.85 if players > 1 else 1.0), end, legato, detune=spread * 7.0 + self.rng.normal(0, 1.5), delay=abs(spread) * 0.012)

    def play_line(self, inst, text, bar, shift=0, vel=0.7, players=1, swell=True):
        """Plays a line written as "D4:2 A4:1.5 | F4:2", with | between bars and r for a rest. Long notes
        swell a little in the middle of the phrase, as a player's breath would."""
        for midi, beat, beats in parse_line(text, bar, shift):
            end = vel * 1.1 if swell and beats >= 2.0 else None
            self.section(inst, midi, beat, beats * 1.03, vel, end=end, legato=True, players=players)


def parse_line(text, bar, shift=0):
    out = []
    for offset, chunk in enumerate(text.split("|")):
        beat = (bar + offset - 1) * 4.0
        for tok in chunk.split():
            name, length = tok.split(":")
            if name != "r":
                out.append((pitch(name) + shift, beat, float(length)))
            beat += float(length)
    return out


# --- Chords -------------------------------------------------------------------------------------

CHORDS = {"Dm": (2, 5, 9), "Bb": (10, 2, 5), "F": (5, 9, 0), "C": (0, 4, 7), "Gm": (7, 10, 2), "A": (9, 1, 4), "Asus": (9, 2, 4), "Am": (9, 0, 4),
    "Em": (4, 7, 11), "G": (7, 11, 2), "D": (2, 6, 9), "B": (11, 3, 6), "Bsus": (11, 4, 6),
    "Cm": (0, 3, 7), "Ab": (8, 0, 3), "Eb": (3, 7, 10), "Fm": (5, 8, 0), "Gsus": (7, 0, 2), "GM": (7, 11, 2),
    "F#m": (6, 9, 1), "E": (4, 8, 11), "Esus": (4, 9, 11), "Bm": (11, 2, 6), "C#m": (1, 4, 8),
    "Dsus": (2, 7, 9)}

NIGHT_CHORDS = ["Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A",
    "Bb", "F", "C", "Dm", "Bb", "F", "Gm", "A",
    "Dm", "Bb", "F", "C", "Dm", "Bb", "Gm", "A",
    "Bb", "F", "C", "Dm", "Gm", "Bb", "Asus", "A"]

DAWN_CHORDS = ["F", "Bb", "F", "C", "Dm", "Bb", "C", "C",
    "Bb", "F", "C", "Dm", "Bb", "F", "C", "F",
    "F", "Bb", "F", "C", "Dm", "Bb", "C", "C",
    "Bb", "F", "Gm", "C", "Bb", "F", "C", "C"]

# The main theme, and its answer. Both written for the middle of the orchestra.
THEME_A = "D4:2 A4:1.5 G4:.5 | F4:2 D4:1 F4:1 | C5:2 A4:1.5 Bb4:.5 | G4:3 E4:1 | D4:2 A4:1.5 Bb4:.5 | D5:2 C5:1 Bb4:1 | A4:1.5 Bb4:.5 G4:2 | A4:4"
THEME_B = "F5:3 D5:1 | C5:2 A4:1 C5:1 | E5:3 C5:1 | D5:2 A4:2 | F5:3 G5:1 | A5:2 G5:1 F5:1 | G5:2 F5:1 D5:1 | E5:2 C#5:1 E5:1"
THEME_B_SHORT = "F5:3 D5:1 | C5:2 A4:1 C5:1 | E5:3 C5:1 | D5:2 A4:2"
CLOSING = "D5:2 Bb4:2 | D5:1 C5:1 Bb4:1 A4:1 | A4:4"
# The same tunes in the light of morning.
DAWN_A = "F4:2 C5:1.5 Bb4:.5 | Bb4:2 F4:1 Bb4:1 | C5:2 A4:1.5 Bb4:.5 | G4:3 E4:1 | D4:2 A4:1.5 Bb4:.5 | D5:2 C5:1 Bb4:1 | C5:1.5 D5:.5 E5:2 | C5:4"
DAWN_B = "F5:3 D5:1 | C5:2 A4:1 C5:1 | E5:3 C5:1 | D5:2 A4:2 | F5:3 G5:1 | A5:2 G5:1 F5:1 | G5:2 E5:1 G5:1 | F5:4"
DAWN_C = "D5:2 F5:2 | A5:3 G5:1 | Bb5:2 G5:1 Bb5:1 | C6:3 G5:1 | D6:2 Bb5:1 F5:1 | A5:2 C6:2 | G5:2 A5:1 Bb5:1 | C6:4"


def tones(chord, lo, hi):
    pcs = CHORDS[chord]
    return [m for m in range(lo, hi + 1) if m % 12 in pcs]


def root_in(chord, lo):
    r = CHORDS[chord][0]
    return lo + (r - lo) % 12


def pad_voices(chords, count, lo, hi, start=None):
    """Chord tones for each bar, each voice moving as little as it can, and never all on the same note."""
    prev = start if start else tones(chords[0], lo, hi)[:count]
    rows = []
    for ch in chords:
        pool = tones(ch, lo, hi)
        row = []
        used = set()
        for p in prev:
            for c in sorted(pool, key=lambda m: abs(m - p)):
                if c % 12 not in used or len(used) >= len(CHORDS[ch]):
                    row.append(c)
                    used.add(c % 12)
                    break
        rows.append(sorted(row))
        prev = row
    return rows


def play_pad(score, inst, chords, first_bar, count, lo, hi, vel, players=1, end=None, start=None):
    """Sustained chords. A voice that stays on the same note keeps it instead of bowing again."""
    rows = pad_voices(chords, count, lo, hi, start)
    for v in range(count):
        i = 0
        while i < len(rows):
            m = rows[i][v]
            j = i + 1
            while j < len(rows) and rows[j][v] == m and j - i < 2:
                j += 1
            score.section(inst, m, (first_bar + i - 1) * 4.0, (j - i) * 4.0 + 0.1, vel, end=end, legato=i > 0, players=players)
            i = j


def harmony_below(line_text, bar, chords_of, shift=0):
    """A second voice under a tune, always on a tone of the bar's chord."""
    out = []
    held = None
    for midi, beat, beats in parse_line(line_text, bar, shift):
        chord = chords_of[int(beat // 4)]
        if beats >= 1.0 or held is None:
            under = [m for m in tones(chord, midi - 9, midi - 3)]
            if under:
                held = min(under, key=lambda m: abs(m - (held if held else midi - 4)))
        out.append((held, beat, beats))
    return out


def harp_bar(score, inst, chord, bar, vel, up_only=False):
    """Up and down the chord in eighth notes."""
    r = root_in(chord, 50)
    pcs = CHORDS[chord]
    third = (pcs[1] - pcs[0]) % 12
    fifth = (pcs[2] - pcs[0]) % 12
    shape = [r, r + fifth, r + 12, r + 12 + third, r + 12 + fifth, r + 12 + third, r + 12, r + fifth]
    if up_only:
        shape = [r, r + fifth, r + 12, r + 12 + third, r + 12 + fifth, r + 24, r + 24 + third, r + 24 + fifth]
    for i, m in enumerate(shape):
        score.note(inst, m, (bar - 1) * 4.0 + i * 0.5, 3.0, vel * (1.0 if i % 4 == 0 else 0.8))


def harp_run(score, inst, beat, beats, low, high, vel, notes=(0, 2, 4, 5, 7, 9, 10)):
    """A sweep up the strings, the way a harp announces something."""
    scale = [m for m in range(low, high + 1) if m % 12 in notes]
    for i, m in enumerate(scale):
        score.note(inst, m, beat + beats * i / len(scale), 2.0, vel * (0.55 + 0.45 * i / len(scale)), dyn=False)


# --- Choir --------------------------------------------------------------------------------------
# The library has no voices, so these are made: a few detuned voices through the resonances of "ah".

def choir_voice(midi, seconds, rng):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    f = 440.0 * 2.0 ** ((midi - 69) / 12.0)
    mix = np.zeros((n, 2))
    for k in range(6):
        cents = rng.normal(0.0, 7.0)
        wob = 1.0 + 0.0035 * np.sin(2 * np.pi * rng.uniform(4.3, 5.4) * t + rng.uniform(0, 6)) + 0.002 * np.sin(2 * np.pi * rng.uniform(0.3, 0.8) * t + rng.uniform(0, 6))
        phase = np.cumsum(f * 2.0 ** (cents / 1200.0) * wob) / SR + rng.random()
        saw = 2.0 * (phase % 1.0) - 1.0
        side = (k / 5.0 - 0.5) * 1.3
        mix[:, 0] += saw * (1.0 - max(0.0, side))
        mix[:, 1] += saw * (1.0 + min(0.0, side))
    mix += rng.normal(0.0, 0.05, mix.shape)
    out = band(mix, 480, 800, 1) * 1.0 + band(mix, 950, 1300, 1) * 0.55 + band(mix, 2300, 3000, 1) * 0.28
    out = lowp(out, 3800)
    return (out / max(1e-6, np.sqrt((out ** 2).mean())) * 0.12).astype(np.float32)


class Choir(Instrument):
    def __init__(self):
        super().__init__("(voices)", 0.34, 0.0, 0.7, lead=0.2, release=1.0)


def sing(score, choir, midi, beat, beats, vel, end=None):
    bar = beat // 4 + 1
    rng = score.rng
    v = vel * score.level(bar)
    seconds = beats * BEAT + choir.release + choir.lead
    y = choir_voice(midi, seconds, rng)
    n = len(y)
    env = np.ones(n, dtype=np.float32)
    rise = min(n // 2, int(0.7 * SR))
    env[:rise] = np.sin(np.linspace(0.0, np.pi / 2, rise)) ** 2
    fall = min(n // 2, int(choir.release * SR))
    env[-fall:] = np.cos(np.linspace(0.0, np.pi / 2, fall)) ** 2
    if end is not None:
        env *= np.linspace(1.0, end / max(vel, 0.01), n, dtype=np.float32)
    score._add(choir, y * env[:, None] * choir.level * v, beat * BEAT - choir.lead)


def choir_chords(score, choir, chords, first_bar, vel, lo=60, hi=76, count=4):
    rows = pad_voices(chords, count, lo, hi)
    for i, row in enumerate(rows):
        for m in row:
            sing(score, choir, m, (first_bar + i - 1) * 4.0, 4.1, vel)


# --- Drums --------------------------------------------------------------------------------------

class Drums:
    """Single hits, kept apart from the pitched instruments because each kind is chosen by name."""
    # The note each of the five kettledrums sounds, measured from the recordings.
    TIMPANI = {1: 41.4, 2: 46.8, 3: 49.5, 4: 52.4, 5: 54.6}

    def __init__(self):
        self.timp_bus = Instrument("Percussion/Timpani", 1.0, 0.1, 0.3, lead=0.0)
        self.big_bus = Instrument("Percussion/BDrum", 1.0, 0.0, 0.34, lead=0.0)
        self.metal_bus = Instrument("Percussion/Cymbals", 1.0, 0.18, 0.42, lead=0.0)
        self.timp_notes = None
        self.cache = {}

    def _read(self, path):
        if path not in self.cache:
            self.cache[path] = read_wav(path)
        return self.cache[path]

    def _timp_scan(self):
        self.timp_notes = []
        for f in sorted(glob.glob(os.path.join(SAMPLES, "Percussion/Timpani/*Hit*.wav"))):
            drum = int(re.search(r"Timpani(\d)_", f).group(1))
            v = int(re.search(r"_v(\d)", f).group(1))
            self.timp_notes.append((self.TIMPANI[drum], v, f))

    def timp(self, score, midi, beat, vel, gain=1.0):
        """A timpani hit on this note."""
        if self.timp_notes is None:
            self._timp_scan()
        v = float(np.clip(vel * score.level(beat // 4 + 1), 0.05, 1.0))
        wanted = 1 + int(v * 3.99)
        cands = sorted(self.timp_notes, key=lambda c: abs(c[0] - midi) + abs(c[1] - wanted) * 1.5 + score.rng.random())
        source, _, path = cands[0]
        x = self._read(path)
        ratio = 2.0 ** ((midi - source) / 12.0)
        pos = np.arange(int(min(len(x) / ratio - 2, SR * 3.0))) * ratio
        i = pos.astype(np.int32)
        f = (pos - i).astype(np.float32)[:, None]
        y = x[i] * (1.0 - f) + x[i + 1] * f
        y = y / max(1e-5, np.abs(y).max()) * 0.9 * v ** 1.2 * gain
        # Phones play no low notes at all: a little of the attack's weight is moved up to where they can.
        y = y + np.tanh(y * 5.0) * 0.1 * v
        score._add(self.timp_bus, y.astype(np.float32), beat * BEAT + score.rng.normal(0, 0.004))

    def roll(self, score, midi, beat, beats, v0, v1):
        """A roll that grows into the next downbeat."""
        drum = min(self.TIMPANI, key=lambda k: abs(self.TIMPANI[k] - midi))
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/Timpani/Rolls/Timpani%d_Roll_*.wav" % drum)))
        x = self._read(files[-1])
        ratio = 2.0 ** ((midi - self.TIMPANI[drum]) / 12.0)
        n = int(beats * BEAT * SR)
        pos = (int(0.2 * SR) + np.arange(n) * ratio) % (len(x) * 0.8 - 2.0)
        i = pos.astype(np.int32)
        f = (pos - i).astype(np.float32)[:, None]
        y = x[i] * (1.0 - f) + x[i + 1] * f
        y = y / max(1e-5, np.sqrt((y ** 2).mean())) * 0.1
        level = score.level(beat // 4 + 1)
        y = y * np.linspace(v0 * level, v1 * level, n, dtype=np.float32)[:, None] ** 1.4
        y[-200:] *= np.linspace(1.0, 0.0, 200, dtype=np.float32)[:, None]
        score._add(self.timp_bus, y.astype(np.float32), beat * BEAT)

    def boom(self, score, beat, vel):
        """The big drum."""
        v = float(np.clip(vel * score.level(beat // 4 + 1), 0.05, 1.0))
        layer = 1 + int(v * 6.99)
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/BDrumNewhit_v%d_*.wav" % layer)))
        x = self._read(files[score.rng.integers(0, len(files))])
        y = x[:int(SR * 2.5)]
        y = y / max(1e-5, np.abs(y).max()) * 0.95 * v ** 1.1
        y = y + np.tanh(y * 6.0) * 0.12 * v
        score._add(self.big_bus, y.astype(np.float32), beat * BEAT + score.rng.normal(0, 0.003))

    def crash(self, score, beat, vel):
        names = ["pp", "mp", "mf", "ff"]
        v = float(np.clip(vel * score.level(beat // 4 + 1), 0.05, 1.0))
        kind = names[min(3, int(v * 4))]
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/cymbal-crash1_%s_*.wav" % kind)))
        x = self._read(files[score.rng.integers(0, len(files))])[:int(SR * 5.0)]
        y = x / max(1e-5, np.abs(x).max()) * 0.5 * v
        score._add(self.metal_bus, y.astype(np.float32), beat * BEAT)

    def swell(self, score, into_beat, vel, size="Median"):
        """A suspended cymbal growing until a downbeat."""
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/susCymb1-cresc-%s_*.wav" % size)))
        x = self._read(files[0])
        loud = np.abs(x).max(axis=1)
        peak = int(np.argmax(lowp(loud, 20.0)))
        y = x / max(1e-5, np.abs(x).max()) * 0.42 * vel * score.level(into_beat // 4 + 1)
        y = y[:peak + int(SR * 2.5)]
        score._add(self.metal_bus, y.astype(np.float32), into_beat * BEAT - peak / SR)

    def _one(self, pattern, vel, score, layers):
        """One file of a drum hit, from the layer nearest the strength asked for."""
        wanted = 1 + vel * (max(layers) - 1)
        layer = min(layers, key=lambda l: abs(l - wanted))
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion", pattern % layer)))
        return self._read(files[score.rng.integers(0, len(files))])

    def snare(self, score, beat, vel):
        """A field drum, snares on: the Fort's march."""
        if not hasattr(self, "snare_bus"):
            self.snare_bus = Instrument("Percussion/Snare2", 0.78, -0.08, 0.3, lead=0.0)
        v = float(np.clip(vel * score.level(beat // 4 + 1), 0.04, 1.0))
        x = self._one("Snare2-HitSN_v%d_*.wav", v, score, [1, 3, 5, 7])[:int(SR * 1.2)]
        y = x / max(1e-5, np.abs(x).max()) * 0.62 * v ** 1.3
        score._add(self.snare_bus, y.astype(np.float32), beat * BEAT + score.rng.normal(0, 0.004))

    def snare_roll(self, score, beat, beats, v0, v1):
        """A roll that grows into the next downbeat."""
        if not hasattr(self, "snare_bus"):
            self.snare_bus = Instrument("Percussion/Snare2", 0.78, -0.08, 0.3, lead=0.0)
        x = self._read(sorted(glob.glob(os.path.join(SAMPLES, "Percussion/Snare2-rollSN_v5_*.wav")))[0])
        n = int(beats * BEAT * SR)
        body = x[int(0.3 * SR):max(int(0.3 * SR) + 4096, len(x) - int(0.5 * SR))]
        pos = np.arange(n) % len(body)
        y = body[pos] / max(1e-5, np.sqrt((body ** 2).mean())) * 0.07
        level = score.level(beat // 4 + 1)
        y = y * np.linspace(v0 * level, v1 * level, n, dtype=np.float32)[:, None] ** 1.3
        y[-200:] *= np.linspace(1.0, 0.0, 200, dtype=np.float32)[:, None]
        score._add(self.snare_bus, y.astype(np.float32), beat * BEAT)

    def bowed(self, score, beat, vel):
        """A cymbal played with a bow: a long shimmer, like wind through the mist."""
        if not hasattr(self, "air_bus"):
            self.air_bus = Instrument("Percussion/susCymb1-bow", 0.8, -0.3, 0.6, lead=0.0)
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/susCymb1-bow-*.wav")))
        x = self._read(files[score.rng.integers(0, len(files))])[:int(SR * 7.0)]
        y = x / max(1e-5, np.abs(x).max()) * 0.32 * vel * score.level(beat // 4 + 1)
        y[-int(SR * 0.5):] *= np.linspace(1.0, 0.0, int(SR * 0.5), dtype=np.float32)[:, None]
        score._add(self.air_bus, y.astype(np.float32), beat * BEAT)

    def triangle(self, score, beat, vel):
        if not hasattr(self, "bright_bus"):
            self.bright_bus = Instrument("Percussion/Triangle3", 0.6, 0.3, 0.5, lead=0.0)
        x = self._one("Triangle3-Hit_v%d_*.wav", float(np.clip(vel, 0.05, 1.0)), score, [1, 2])[:int(SR * 3.0)]
        score._add(self.bright_bus, (x / max(1e-5, np.abs(x).max()) * 0.3 * vel).astype(np.float32), beat * BEAT)

    def belltree(self, score, beat, vel):
        """A bell tree stroke: a shower of little bells, falling."""
        if not hasattr(self, "bells_bus"):
            self.bells_bus = Instrument("Percussion/BellTree", 0.7, -0.24, 0.6, lead=0.0)
        files = sorted(glob.glob(os.path.join(SAMPLES, "Percussion/BellTree_Stroke*_Sum.wav")))
        x = self._read(files[score.rng.integers(0, len(files))])[:int(SR * 4.0)]
        y = x / max(1e-5, np.abs(x).max()) * 0.5 * vel * score.level(beat // 4 + 1)
        score._add(self.bells_bus, y.astype(np.float32), beat * BEAT)

    TUBULAR = {"C4": 60, "G4": 67, "C5": 72, "F5": 77}

    def tubular(self, score, midi, beat, vel):
        """A tubular bell on this note, from the nearest of the four recorded ones: the Bastion's bells."""
        if not hasattr(self, "tower_bus"):
            self.tower_bus = Instrument("Percussion/TB", 0.7, 0.18, 0.62, lead=0.0)
        name = min(self.TUBULAR, key=lambda k: abs(self.TUBULAR[k] - midi))
        path = glob.glob(os.path.join(SAMPLES, "Percussion/TB_hit_%s_*.wav" % name))[0]
        x = self._read(path)
        ratio = 2.0 ** ((midi - self.TUBULAR[name]) / 12.0)
        pos = np.arange(int(min(len(x) / ratio - 2, SR * 5.0))) * ratio
        i = pos.astype(np.int32)
        f = (pos - i).astype(np.float32)[:, None]
        y = x[i] * (1.0 - f) + x[i + 1] * f
        y = y / max(1e-5, np.abs(y).max()) * 0.42 * vel * score.level(beat // 4 + 1)
        y[-int(SR * 0.4):] *= np.linspace(1.0, 0.0, int(SR * 0.4), dtype=np.float32)[:, None]
        score._add(self.tower_bus, y.astype(np.float32), beat * BEAT)

    def gong(self, score, beat, vel):
        names = ["p", "mf", "f", "fff"]
        v = float(np.clip(vel, 0.05, 1.0))
        files = glob.glob(os.path.join(SAMPLES, "Percussion/gongHit_%s.wav" % names[min(3, int(v * 4))]))
        x = self._read(files[0])[:int(SR * 6.0)]
        score._add(self.metal_bus, (x / max(1e-5, np.abs(x).max()) * 0.5 * v).astype(np.float32), beat * BEAT)


# --- The orchestra ------------------------------------------------------------------------------

class Orchestra:
    def __init__(self):
        S, B, W = "Strings/", "Brass/", "Woodwinds/"
        self.violins = Instrument(S + "Violin Section/susVib", 1.0, -0.38, 0.34, lead=0.05, release=0.45)
        self.violas = Instrument(S + "Viola Section/susvib", 0.72, 0.12, 0.32, lead=0.05, release=0.45)
        self.cellos = Instrument(S + "Cello Section/susvib", 0.85, 0.34, 0.3, lead=0.05, release=0.45)
        self.basses = Instrument(S + "Solo Contrabass/SusVib", 0.8, 0.46, 0.26, lead=0.06, release=0.5)
        self.horns = Instrument(B + "F Horn/sus", 1.15, -0.2, 0.46, lead=0.03, release=0.4)
        self.trombones = Instrument(B + "Tenor Trombone/sus", 0.75, 0.28, 0.42, lead=0.03, release=0.4)
        self.trumpets = Instrument(B + "Trumpet/sus", 0.8, 0.14, 0.42, lead=0.02, release=0.35)
        self.flute = Instrument(W + "Flute/susvib", 1.0, -0.14, 0.5, lead=0.04, release=0.5)
        self.harp = harp_row()
        self.vln_short = Instrument(S + "Violin Section/Spic", 0.95, -0.38, 0.26, lead=0.0, release=0.2, short=True)
        self.vla_short = Instrument(S + "Viola Section/spic", 1.15, 0.12, 0.24, lead=0.0, release=0.2, short=True)
        self.cel_short = Instrument(S + "Cello Section/spic", 1.25, 0.34, 0.22, lead=0.0, release=0.2, short=True)
        self.bas_short = Instrument(S + "Solo Contrabass/Spic", 1.0, 0.46, 0.2, lead=0.0, release=0.2, short=True)
        self.hrn_short = Instrument(B + "F Horn/stac", 0.75, -0.2, 0.42, lead=0.0, release=0.25, short=True)
        self.tbn_short = Instrument(B + "Tenor Trombone/stac", 0.7, 0.28, 0.4, lead=0.0, release=0.25, short=True)
        self.tpt_short = Instrument(B + "Trumpet/stac", 0.78, 0.14, 0.4, lead=0.0, release=0.25, short=True)
        self.choir = Choir()
        self.drums = Drums()
        # Colours for the Mists, the Fort and the menu.
        self.solo_violin = Instrument(S + "Solo Violin/Arco Vib", 0.9, -0.22, 0.48, lead=0.05, release=0.5, scientific=True)
        self.vln_trem = Instrument(S + "Violin Section/Trem", 0.62, -0.36, 0.4, lead=0.04, release=0.5)
        self.cel_trem = Instrument(S + "Cello Section/trem", 0.6, 0.34, 0.34, lead=0.04, release=0.5)
        self.vln_pizz = Instrument(S + "Violin Section/Pizz", 0.8, -0.36, 0.3, lead=0.0, release=0.3, short=True)
        self.cel_pizz = Instrument(S + "Cello Section/pizzT", 0.95, 0.34, 0.26, lead=0.0, release=0.3, short=True)
        self.oboe = Instrument(W + "Oboe/Vib", 0.85, 0.08, 0.5, lead=0.04, release=0.45)
        self.bassoon = Instrument(W + "Bassoon/vib", 0.8, 0.22, 0.4, lead=0.04, release=0.4)
        self.glock = Instrument("Percussion/Glock", 0.42, 0.24, 0.55, lead=0.0, release=1.2, short=True, keep=4.0)
        # Mesenlla: a piccolo played softly stands in for the shepherds' recorders.
        self.piccolo = Instrument(W + "Piccolo/Sus", 1.1, 0.2, 0.55, lead=0.04, release=0.45)
        self.flute_short = Instrument(W + "Flute/stac", 0.7, -0.14, 0.45, lead=0.0, release=0.3, short=True)
        # Campanara: the island's cast bells.
        self.cast_bells = CastBells()


def low_strings(s, o, chords, first_bar, vel, basses=True):
    """Cellos and basses on the root of each chord."""
    for i, ch in enumerate(chords):
        b = (first_bar + i - 1) * 4.0
        s.section(o.cellos, root_in(ch, 45), b, 4.1, vel, legato=i > 0, players=2)
        if basses:
            s.note(o.basses, root_in(ch, 33), b, 4.1, vel, legato=i > 0)


ACCENTS = (0, 3, 6, 8, 11, 14)  # the 3 + 3 + 2 that makes it drive


def drive_strings(s, o, chords, first_bar, vel, violins=False):
    """Sixteenth notes that never stop, leaning on the 3 + 3 + 2."""
    for i, ch in enumerate(chords):
        bar = first_bar + i
        r = root_in(ch, 50)
        pcs = CHORDS[ch]
        third = (pcs[1] - pcs[0]) % 12
        fifth = (pcs[2] - pcs[0]) % 12
        shape = [r, r, r + 12, r, r, r + 12, r + fifth, r, r, r, r + 12, r, r, r + 12 + third, r + fifth, r + 12]
        for k, m in enumerate(shape):
            beat = (bar - 1) * 4.0 + k * 0.25
            accent = k in ACCENTS
            s.note(o.vla_short, m, beat, 0.3, vel * (1.0 if accent else 0.55))
            if violins:
                s.note(o.vln_short, m + 12, beat, 0.3, vel * (0.95 if accent else 0.5))
        for k in ACCENTS:
            beat = (bar - 1) * 4.0 + k * 0.25
            s.note(o.cel_short, root_in(ch, 38), beat, 0.4, vel * (1.0 if k in (0, 8) else 0.72))
            s.note(o.bas_short, root_in(ch, 33), beat, 0.4, vel * (1.0 if k in (0, 8) else 0.72))


def pulse_low(s, o, chords, first_bar, vel):
    """A lighter pulse under the quiet parts: long, short, short."""
    for i, ch in enumerate(chords):
        bar = first_bar + i
        for beat_in_bar, a in ((0.0, 1.0), (1.5, 0.7), (2.0, 0.75), (3.5, 0.65)):
            s.note(o.cel_short, root_in(ch, 38), (bar - 1) * 4.0 + beat_in_bar, 0.6, vel * a)
            s.note(o.bas_short, root_in(ch, 33), (bar - 1) * 4.0 + beat_in_bar, 0.6, vel * a)


def drum_bar(s, d, ch, bar, vel, timp_note=None):
    beat = (bar - 1) * 4.0
    t = timp_note if timp_note else root_in(ch, 38)
    s_boom = {0: 1.0, 6: 0.72, 8: 0.92, 14: 0.7}
    for k, a in s_boom.items():
        d.boom(s, beat + k * 0.25, vel * a)
    for k, a in {0: 0.9, 3: 0.55, 6: 0.65, 11: 0.6, 12: 0.7, 15: 0.5}.items():
        d.timp(s, t, beat + k * 0.25, vel * a)


def drum_fill(s, d, ch, bar, vel):
    """The last beats of a phrase rush into the next."""
    beat = (bar - 1) * 4.0
    t = root_in(ch, 38)
    for k in range(8, 16):
        d.timp(s, t + (0 if k < 12 else 7 if t + 7 <= 53 else -5), beat + k * 0.25, vel * (0.4 + 0.6 * (k - 8) / 7.0))
    d.swell(s, beat + 4.0, 0.9, "Short")


def brass_stabs(s, o, ch, bar, vel):
    """Da-da-DAAH on the chord."""
    beat = (bar - 1) * 4.0
    rows = [(o.hrn_short, tones(ch, 57, 70)[:3]), (o.tbn_short, [root_in(ch, 41), root_in(ch, 41) + 7]), (o.tpt_short, tones(ch, 62, 74)[:2])]
    for inst, notes in rows:
        for m in notes:
            for k, a in ((0, 1.0), (3, 0.8), (6, 0.95), (14, 0.75)):
                s.note(inst, m, beat + k * 0.25, 0.4, vel * a)


# --- The three stems ----------------------------------------------------------------------------

OVER_A = (1, 2, 4, 5, 7, 9, 10)  # a sweep over the chord of A has C sharp in it


def compose_night(o):
    s = Score("night", 11)
    d = o.drums
    # It breathes: quiet and wide at first, the whole orchestra in the third part, then back.
    s.dynamics = [(1, 0.5), (8, 0.56), (9, 0.6), (16, 0.72), (17, 0.92), (24, 0.96), (25, 0.8), (29, 0.62), (32, 0.5), (33, 0.5)]
    ch = NIGHT_CHORDS
    low_strings(s, o, ch, 1, 0.62)
    play_pad(s, o.violas, ch, 1, 2, 57, 69, 0.46)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.8 if i < 16 else 0.78)
    # I. A horn alone, far off.
    s.play_line(o.horns, THEME_A, 1, vel=0.8, players=1)
    s.play_line(o.flute, "r:2 G5:.5 A5:.5 G5:1", 4, vel=0.74, swell=False)
    s.play_line(o.flute, "r:1 A5:.5 G5:.5 E5:1 E5:1", 8, vel=0.74, swell=False)
    d.roll(s, 38, 28.0, 4.0, 0.25, 0.55)
    # II. The violins answer, and the voices come in behind.
    s.play_line(o.violins, THEME_B, 9, vel=0.62, players=2)
    play_pad(s, o.horns, ch[8:16], 9, 2, 53, 65, 0.42)
    choir_chords(s, o.choir, ch[8:16], 9, 0.5)
    pulse_low(s, o, ch[12:16], 13, 0.6)
    d.roll(s, root_in("A", 33) + 12, 60.0, 4.0, 0.3, 0.95)
    d.swell(s, 64.0, 0.75, "Median")
    harp_run(s, o.harp, 62.0, 2.0, 57, 88, 0.6, OVER_A)
    # III. Everything: the theme high in the violins, with the horns under it.
    s.play_line(o.violins, THEME_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.violas, THEME_A, 17, vel=0.8, players=2)
    s.play_line(o.horns, THEME_A, 17, vel=0.66, players=3)
    for m, b, l in harmony_below(THEME_A, 17, [None] * 16 + ch[16:24]):
        s.note(o.horns, m, b, l * 1.03, 0.54, legato=True)
    play_pad(s, o.trombones, ch[16:24], 17, 2, 46, 58, 0.66)
    choir_chords(s, o.choir, ch[16:24], 17, 0.95)
    pulse_low(s, o, ch[16:24], 17, 0.86)
    d.crash(s, 64.0, 0.55)
    for bar in range(17, 25):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.72)
        d.boom(s, (bar - 1) * 4.0, 0.62)
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0 + 3.5, 0.42)
    d.swell(s, 80.0, 0.55, "Short")
    harp_run(s, o.harp, 78.0, 2.0, 57, 88, 0.55, OVER_A)
    d.crash(s, 80.0, 0.32)
    # IV. A trumpet takes the answer, and it all falls back to where it started.
    s.play_line(o.trumpets, THEME_B_SHORT, 25, shift=-12, vel=0.6, players=1)
    s.play_line(o.violins, THEME_B_SHORT, 25, vel=0.6, players=2)
    play_pad(s, o.horns, ch[24:28], 25, 2, 53, 65, 0.5)
    choir_chords(s, o.choir, ch[24:30], 25, 0.45)
    s.play_line(o.horns, CLOSING, 29, shift=-12, vel=0.62, players=1)
    s.play_line(o.flute, "A5:1 F5:1 D5:1 A4:1 | Bb5:1 F5:1 D5:1 Bb4:1", 29, vel=0.66, swell=False)
    d.roll(s, 33 + 12, 124.0, 8.0, 0.3, 0.12)
    return s


def compose_hunted(o):
    s = Score("hunted", 22)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.86), (16, 0.92), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = NIGHT_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.8)
    drive_strings(s, o, ch[8:], 9, 0.85, violins=True)
    for i, c in enumerate(ch):
        drum_bar(s, d, c, i + 1, 0.9)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.85)
    for bar in (9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.72)
    d.gong(s, 64.0, 0.55)
    # The theme, low and hard in the brass.
    s.play_line(o.horns, THEME_A, 1, vel=0.78, players=3)
    s.play_line(o.trombones, THEME_A, 1, shift=-12, vel=0.86, players=2)
    # The answer, higher, with trumpets.
    s.play_line(o.trumpets, THEME_B, 9, shift=-12, vel=0.94, players=2)
    s.play_line(o.horns, THEME_B, 9, shift=-12, vel=0.68, players=3)
    s.play_line(o.violins, THEME_B, 9, vel=0.9, players=2)
    play_pad(s, o.trombones, ch[8:16], 9, 2, 46, 58, 0.72)
    choir_chords(s, o.choir, ch[8:16], 9, 0.6)
    # Everything on the theme.
    s.play_line(o.violins, THEME_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trumpets, THEME_A, 17, vel=0.92, players=2)
    s.play_line(o.horns, THEME_A, 17, vel=0.76, players=3)
    s.play_line(o.trombones, THEME_A, 17, shift=-12, vel=0.9, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.95)
    # Hammering on the chords, climbing back to the top.
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.9)
    s.play_line(o.violins, THEME_B_SHORT, 25, vel=0.9, players=3)
    s.play_line(o.violins, CLOSING, 29, vel=0.86, players=3)
    s.play_line(o.horns, CLOSING, 29, shift=-12, vel=0.9, players=3)
    choir_chords(s, o.choir, ch[24:32], 25, 0.7)
    return s


def compose_dawn(o):
    s = Score("dawn", 33)
    d = o.drums
    s.dynamics = [(1, 0.9), (16, 0.95), (17, 0.7), (24, 0.8), (25, 1.0), (33, 0.9)]
    ch = DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.8)
    play_pad(s, o.violas, ch, 1, 3, 57, 72, 0.68, players=2)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.75, up_only=i % 2 == 1)
    for bar in (1, 5, 9, 13, 25, 29):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 57, 88, 0.62)
    choir_chords(s, o.choir, ch[:16], 1, 0.82, lo=62, hi=79)
    # The theme in the major, with the trumpets on top.
    s.play_line(o.trumpets, DAWN_A, 1, vel=0.92, players=2)
    s.play_line(o.horns, DAWN_A, 1, vel=0.7, players=2)
    s.play_line(o.violins, DAWN_A, 1, shift=12, vel=0.92, players=3)
    for m, b, l in harmony_below(DAWN_A, 1, ch):
        s.note(o.horns, m, b, l * 1.03, 0.56, legato=True)
    play_pad(s, o.trombones, ch[:16], 1, 2, 46, 58, 0.62)
    s.play_line(o.trumpets, DAWN_B, 9, shift=-12, vel=0.92, players=2)
    s.play_line(o.horns, DAWN_B, 9, shift=-12, vel=0.7, players=2)
    s.play_line(o.violins, DAWN_B, 9, vel=0.94, players=3)
    for bar in (1, 9, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
        d.gong(s, (bar - 1) * 4.0, 0.45)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        c = ch[bar - 1]
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0, 0.72)
        d.boom(s, (bar - 1) * 4.0, 0.55)
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0 + 2.0, 0.46)
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0 + 3.5, 0.4)
    # Morning: the flute and the violins, and room to breathe.
    s.play_line(o.flute, DAWN_A, 17, shift=12, vel=0.62, swell=True)
    s.play_line(o.horns, DAWN_A, 17, shift=-12, vel=0.54, players=1)
    play_pad(s, o.violins, ch[16:24], 17, 3, 69, 84, 0.42)
    choir_chords(s, o.choir, ch[16:24], 17, 0.42, lo=62, hi=79)
    pulse_low(s, o, ch[20:24], 21, 0.5)
    d.roll(s, 36 + 12, 92.0, 4.0, 0.3, 0.92)
    d.swell(s, 96.0, 0.7, "Median")
    # And the last climb, everything at the top of its voice.
    s.play_line(o.violins, DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, DAWN_C, 25, shift=-12, vel=0.92, players=2)
    s.play_line(o.horns, DAWN_C, 25, shift=-24, vel=0.74, players=2)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 46, 58, 0.72)
    choir_chords(s, o.choir, ch[24:32], 25, 0.92, lo=62, hi=79)
    pulse_low(s, o, ch[24:32], 25, 0.74)
    return s


# --- The menu -----------------------------------------------------------------------------------
# The game's theme as a title theme: remembered by a single violin, answered by the oboe, turned
# to the major by the whole orchestra, then back into the night it came from, and round again.



def sparkle(s, inst, chords, first_bar, every, vel, lo=84, hi=96):
    """A bell-like note at the top of the chord, now and then."""
    for i in range(0, len(chords), every):
        top = tones(chords[i], lo, hi)
        s.note(inst, top[len(top) // 2], (first_bar + i - 1) * 4.0, 2.0, vel * (0.85 + 0.15 * s.rng.random()))


def compose_mists_night(o):
    s = Score("mists_night", 55)
    d = o.drums
    s.dynamics = [(1, 0.46), (8, 0.5), (9, 0.58), (16, 0.68), (17, 0.86), (24, 0.9), (25, 0.7), (29, 0.55), (32, 0.46), (33, 0.46)]
    ch = MISTS_CHORDS
    play_pad(s, o.vln_trem, ch, 1, 3, 64, 79, 0.3)
    low_strings(s, o, ch, 1, 0.44)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.6, up_only=True)
    sparkle(s, o.glock, ch, 1, 2, 0.46)
    for at in (0.0, 32.0, 96.0, 112.0):
        d.bowed(s, at, 0.42)
    # I. A lone violin.
    s.play_line(o.solo_violin, MISTS_A, 1, vel=0.72)
    # II. Flute and oboe share the answer; voices from somewhere below.
    s.play_line(o.flute, MISTS_B_SHORT, 9, vel=0.64, swell=True)
    s.play_line(o.oboe, "G5:3 A5:1 | B5:2 A5:1 G5:1 | A5:2 G5:1 E5:1 | F#5:2 D#5:1 F#5:1", 13, shift=-12, vel=0.66)
    choir_chords(s, o.choir, ch[8:16], 9, 0.45, lo=64, hi=79)
    harp_run(s, o.harp, 62.0, 2.0, 59, 90, 0.5, OVER_B)
    d.swell(s, 64.0, 0.5, "Median")
    # III. The theme in the violins and voices together, the horns far below.
    s.play_line(o.violins, MISTS_A, 17, shift=12, vel=0.84, players=3)
    s.play_line(o.horns, MISTS_A, 17, vel=0.54, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.8, lo=64, hi=79)
    pulse_low(s, o, ch[16:24], 17, 0.58)
    for bar in (17, 19, 21, 23):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.58)
    d.gong(s, 64.0, 0.32)
    # IV. Back into the mist.
    s.play_line(o.solo_violin, MISTS_B_LATE, 25, vel=0.6)
    s.play_line(o.flute, MISTS_CLOSING, 30, vel=0.56, swell=False)
    choir_chords(s, o.choir, ch[24:32], 25, 0.36, lo=64, hi=79)
    return s


def compose_mists_hunted(o):
    s = Score("mists_hunted", 66)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.86), (16, 0.92), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = MISTS_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.78)
    drive_strings(s, o, ch[8:], 9, 0.84, violins=True)
    for i, c in enumerate(ch):
        drum_bar(s, d, c, i + 1, 0.86)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.84)
    for bar in (9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.68)
    # The voices never stop.
    choir_chords(s, o.choir, ch, 1, 0.72, lo=60, hi=76)
    play_pad(s, o.vln_trem, ch[:8], 1, 2, 64, 76, 0.5)
    s.play_line(o.horns, MISTS_A, 1, vel=0.8, players=3)
    s.play_line(o.trombones, MISTS_A, 1, shift=-12, vel=0.82, players=2)
    s.play_line(o.violins, MISTS_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, MISTS_B, 9, shift=-12, vel=0.86, players=2)
    s.play_line(o.violins, MISTS_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trumpets, MISTS_A, 17, vel=0.9, players=2)
    s.play_line(o.trombones, MISTS_A, 17, shift=-12, vel=0.88, players=2)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.88)
    s.play_line(o.violins, MISTS_B_LATE, 25, vel=0.9, players=3)
    s.play_line(o.violins, MISTS_CLOSING, 30, vel=0.86, players=3)
    s.play_line(o.horns, MISTS_CLOSING, 30, shift=-12, vel=0.88, players=3)
    d.gong(s, 64.0, 0.5)
    return s


def compose_mists_dawn(o):
    s = Score("mists_dawn", 77)
    d = o.drums
    s.dynamics = [(1, 0.9), (16, 0.95), (17, 0.7), (24, 0.8), (25, 1.0), (33, 0.9)]
    ch = MISTS_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.78)
    play_pad(s, o.violas, ch, 1, 3, 57, 72, 0.64, players=2)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.72, up_only=True)
    sparkle(s, o.glock, ch, 1, 1, 0.5)
    for bar in (1, 9, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 59, 91, 0.6, (7, 9, 11, 0, 2, 4, 6))
        d.crash(s, (bar - 1) * 4.0, 0.58)
        d.triangle(s, (bar - 1) * 4.0, 0.6)
    choir_chords(s, o.choir, ch[:16], 1, 0.8, lo=62, hi=79)
    s.play_line(o.violins, MISTS_DAWN_A, 1, shift=12, vel=0.9, players=3)
    s.play_line(o.horns, MISTS_DAWN_A, 1, vel=0.68, players=2)
    s.play_line(o.trumpets, MISTS_DAWN_A, 1, vel=0.72, players=1)
    s.play_line(o.violins, MISTS_DAWN_B, 9, vel=0.92, players=3)
    s.play_line(o.horns, MISTS_DAWN_B, 9, shift=-12, vel=0.68, players=2)
    play_pad(s, o.trombones, ch[:16], 1, 2, 46, 58, 0.58)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        c = ch[bar - 1]
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0, 0.66)
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0 + 2.0, 0.42)
    # A breath of morning: the solo violin above the voices.
    s.play_line(o.solo_violin, MISTS_DAWN_A, 17, shift=12, vel=0.66)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 69, 84, 0.34)
    choir_chords(s, o.choir, ch[16:24], 17, 0.44, lo=62, hi=79)
    d.roll(s, 36 + 12, 92.0, 4.0, 0.3, 0.9)
    d.swell(s, 96.0, 0.66, "Median")
    # And the last climb.
    s.play_line(o.violins, MISTS_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, MISTS_DAWN_C, 25, shift=-12, vel=0.9, players=2)
    s.play_line(o.horns, MISTS_DAWN_C, 25, shift=-24, vel=0.72, players=2)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 46, 58, 0.7)
    choir_chords(s, o.choir, ch[24:32], 25, 0.9, lo=62, hi=79)
    pulse_low(s, o, ch[24:32], 25, 0.72)
    return s


# --- The Fort -----------------------------------------------------------------------------------
# C minor, and a march: field drum, low brass and bassoons, a dotted call for the horns.

FORT_CHORDS = ["Cm", "Ab", "Eb", "Bb", "Cm", "Ab", "Fm", "G",
    "Ab", "Eb", "Bb", "Cm", "Ab", "Eb", "Fm", "G",
    "Cm", "Ab", "Eb", "Bb", "Cm", "Ab", "Fm", "G",
    "Ab", "Eb", "Fm", "Cm", "Fm", "Ab", "Gsus", "G"]
FORT_DAWN_CHORDS = ["Eb", "Bb", "Cm", "Ab", "Eb", "Ab", "Bb", "Bb",
    "Ab", "Eb", "Bb", "Cm", "Ab", "Eb", "Bb", "Eb",
    "Eb", "Bb", "Cm", "Ab", "Eb", "Ab", "Bb", "Bb",
    "Ab", "Eb", "Bb", "Cm", "Ab", "Eb", "Bb", "Eb"]
FORT_A = "C4:1.5 C4:.5 G4:2 | Ab4:1 G4:1 F4:1 Eb4:1 | G4:1.5 G4:.5 Bb4:2 | F4:3 D4:1 | C4:1.5 C4:.5 G4:1 C5:1 | C5:2 Bb4:1 Ab4:1 | Ab4:1 G4:1 F4:1 D4:1 | G4:4"
FORT_B = "Eb5:3 C5:1 | Bb4:2 G4:1 Bb4:1 | D5:3 Bb4:1 | C5:2 G4:2 | Eb5:3 F5:1 | G5:2 F5:1 Eb5:1 | F5:2 Eb5:1 C5:1 | D5:2 B4:1 D5:1"
FORT_B_LATE = "Eb5:3 C5:1 | Bb4:2 G4:1 Bb4:1 | C5:3 Ab4:1 | C5:2 G4:2"
FORT_CLOSING = "C5:2 Ab4:2 | C5:1 Bb4:1 Ab4:1 G4:1 | G4:4"
FORT_DAWN_A = "Eb4:1.5 Eb4:.5 Bb4:2 | Bb4:1 F4:1 D4:1 F4:1 | G4:1.5 G4:.5 C5:2 | Ab4:3 C5:1 | Eb4:1.5 Eb4:.5 Bb4:1 Eb5:1 | Eb5:2 D5:1 C5:1 | D5:1 C5:1 Bb4:1 F4:1 | Bb4:4"
FORT_DAWN_B = "Ab5:3 Eb5:1 | G5:2 Eb5:1 G5:1 | F5:3 D5:1 | Eb5:2 C5:2 | C5:3 Eb5:1 | G5:2 F5:1 Eb5:1 | F5:2 D5:1 Bb4:1 | Eb5:4"
FORT_DAWN_C = "C6:2 Ab5:2 | Bb5:3 G5:1 | F5:2 D5:1 F5:1 | G5:3 Eb5:1 | Ab5:2 C6:1 Ab5:1 | G5:2 Bb5:2 | Bb5:2 F5:1 D5:1 | Eb5:4"
OVER_G = (0, 2, 3, 5, 7, 8, 11)  # C harmonic minor, for sweeps over G


def march_bar(s, d, bar, vel, busy=False):
    """The field drum: on the beat, with lighter strokes between, and more of them when it matters."""
    beat = (bar - 1) * 4.0
    hits = {0: 1.0, 4: 0.7, 6: 0.45, 8: 0.85, 12: 0.7, 14: 0.5}
    if busy:
        hits.update({2: 0.4, 3: 0.45, 10: 0.42, 11: 0.48, 13: 0.4, 15: 0.55})
    for k, a in hits.items():
        d.snare(s, beat + k * 0.25, vel * a)


def compose_fort_night(o):
    s = Score("fort_night", 88)
    d = o.drums
    s.dynamics = [(1, 0.56), (8, 0.6), (9, 0.64), (16, 0.74), (17, 0.92), (24, 0.96), (25, 0.8), (29, 0.66), (32, 0.56), (33, 0.56)]
    ch = FORT_CHORDS
    low_strings(s, o, ch, 1, 0.58)
    pulse_low(s, o, ch, 1, 0.5)
    for i in range(32):
        march_bar(s, d, i + 1, 0.42 if i < 16 else 0.6, busy=i >= 16 and i < 24)
    # I. The call, on a horn.
    s.play_line(o.horns, FORT_A, 1, vel=0.8, players=1)
    s.play_line(o.bassoon, FORT_A, 1, shift=-12, vel=0.55)
    play_pad(s, o.violas, ch[:8], 1, 2, 55, 67, 0.36)
    d.timp(s, root_in("Cm", 38), 0.0, 0.6)
    d.timp(s, root_in("Cm", 38), 16.0, 0.5)
    # II. The answer, on oboe and violins, the brass holding the chords.
    s.play_line(o.oboe, FORT_B, 9, shift=-12, vel=0.72)
    s.play_line(o.violins, FORT_B, 9, vel=0.56, players=2)
    play_pad(s, o.horns, ch[8:16], 9, 2, 53, 65, 0.44)
    d.snare_roll(s, 60.0, 4.0, 0.2, 0.8)
    harp_run(s, o.harp, 62.0, 2.0, 55, 86, 0.5, OVER_G)
    # III. Everyone on the walls: trumpets and horns on the call.
    s.play_line(o.trumpets, FORT_A, 17, shift=12, vel=0.9, players=2)
    s.play_line(o.horns, FORT_A, 17, vel=0.74, players=3)
    s.play_line(o.trombones, FORT_A, 17, shift=-12, vel=0.7, players=2)
    play_pad(s, o.violins, ch[16:24], 17, 3, 67, 79, 0.5, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.7, lo=55, hi=72)
    d.crash(s, 64.0, 0.5)
    for bar in range(17, 25):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.68)
        d.boom(s, (bar - 1) * 4.0, 0.58)
    # IV. The watch goes on.
    s.play_line(o.violins, FORT_B_LATE, 25, vel=0.62, players=2)
    s.play_line(o.bassoon, FORT_B_LATE, 25, shift=-24, vel=0.5)
    s.play_line(o.horns, FORT_CLOSING, 30, shift=-12, vel=0.66, players=2)
    d.snare_roll(s, 124.0, 4.0, 0.15, 0.6)
    return s


def compose_fort_hunted(o):
    s = Score("fort_hunted", 99)
    d = o.drums
    s.dynamics = [(1, 0.84), (8, 0.88), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.84)]
    ch = FORT_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.8)
    drive_strings(s, o, ch[8:], 9, 0.86, violins=True)
    for i, c in enumerate(ch):
        drum_bar(s, d, c, i + 1, 0.86)
        march_bar(s, d, i + 1, 0.7, busy=True)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.86)
        d.snare_roll(s, (bar - 1) * 4.0 + 2.0, 2.0, 0.3, 0.95)
    for bar in (9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.72)
    s.play_line(o.trombones, FORT_A, 1, vel=0.88, players=2)
    s.play_line(o.horns, FORT_A, 1, shift=12, vel=0.78, players=3)
    s.play_line(o.trumpets, FORT_B, 9, shift=-12, vel=0.94, players=2)
    s.play_line(o.violins, FORT_B, 9, vel=0.9, players=3)
    play_pad(s, o.trombones, ch[8:16], 9, 2, 46, 58, 0.72)
    s.play_line(o.trumpets, FORT_A, 17, shift=12, vel=0.94, players=2)
    s.play_line(o.violins, FORT_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, FORT_A, 17, vel=0.9, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.86, lo=55, hi=72)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.9)
    s.play_line(o.violins, FORT_B_LATE, 25, vel=0.9, players=3)
    s.play_line(o.horns, FORT_CLOSING, 30, vel=0.9, players=3)
    return s


def compose_fort_dawn(o):
    s = Score("fort_dawn", 111)
    d = o.drums
    s.dynamics = [(1, 0.9), (16, 0.95), (17, 0.72), (24, 0.82), (25, 1.0), (33, 0.9)]
    ch = FORT_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.8)
    play_pad(s, o.violas, ch, 1, 3, 55, 70, 0.62, players=2)
    for i in range(32):
        if i < 16 or i >= 24:
            march_bar(s, d, i + 1, 0.55, busy=i % 4 == 3)
    for bar in (1, 9, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
        d.gong(s, (bar - 1) * 4.0, 0.4)
    # Victory: the call in the major, trumpets on top.
    s.play_line(o.trumpets, FORT_DAWN_A, 1, shift=12, vel=0.92, players=2)
    s.play_line(o.horns, FORT_DAWN_A, 1, vel=0.72, players=3)
    s.play_line(o.violins, FORT_DAWN_A, 1, shift=12, vel=0.86, players=3)
    play_pad(s, o.trombones, ch[:16], 1, 2, 46, 58, 0.62)
    s.play_line(o.trumpets, FORT_DAWN_B, 9, shift=-12, vel=0.9, players=2)
    s.play_line(o.violins, FORT_DAWN_B, 9, vel=0.94, players=3)
    choir_chords(s, o.choir, ch[:16], 1, 0.78, lo=58, hi=75)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        c = ch[bar - 1]
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0, 0.7)
        d.boom(s, (bar - 1) * 4.0, 0.5)
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0 + 3.0, 0.42)
    # The walls quiet down for a moment: a bassoon and the oboe in the light.
    s.play_line(o.oboe, FORT_DAWN_A, 17, vel=0.66)
    s.play_line(o.bassoon, FORT_DAWN_A, 17, shift=-12, vel=0.5)
    play_pad(s, o.violins, ch[16:24], 17, 3, 67, 82, 0.4)
    pulse_low(s, o, ch[20:24], 21, 0.5)
    d.snare_roll(s, 92.0, 4.0, 0.2, 0.9)
    # And the last salute.
    s.play_line(o.violins, FORT_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, FORT_DAWN_C, 25, shift=-12, vel=0.92, players=2)
    s.play_line(o.horns, FORT_DAWN_C, 25, shift=-24, vel=0.74, players=2)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 46, 58, 0.72)
    choir_chords(s, o.choir, ch[24:32], 25, 0.9, lo=58, hi=75)
    pulse_low(s, o, ch[24:32], 25, 0.72)
    return s


# --- Mixing -------------------------------------------------------------------------------------

# --- Mesenlla -----------------------------------------------------------------------------------
# F sharp minor, luminous rather than dark: harp everywhere, strings like evening air, a flute and a
# piccolo for the shepherds' pipes, and bells (glockenspiel, bell tree, triangle). Its own theme.

MES_CHORDS = ["F#m", "D", "A", "E", "F#m", "D", "Bm", "Esus",
    "D", "A", "E", "F#m", "G", "D", "Esus", "E",
    "F#m", "D", "A", "E", "F#m", "D", "Bm", "Esus",
    "D", "A", "G", "D", "Bm", "D", "Esus", "E"]
MES_DAWN_CHORDS = ["A", "E", "F#m", "D", "A", "D", "E", "E",
    "D", "A", "E", "F#m", "D", "A", "E", "A",
    "A", "E", "F#m", "D", "A", "D", "E", "E",
    "D", "A", "Bm", "E", "D", "A", "E", "A"]
MES_A = "F#4:2 C#5:1.5 B4:.5 | A4:2 F#4:1 A4:1 | E5:2 C#5:1.5 D5:.5 | B4:3 G#4:1 | F#4:2 C#5:1.5 D5:.5 | F#5:2 E5:1 D5:1 | C#5:1.5 D5:.5 B4:2 | B4:4"
MES_B = "A5:3 F#5:1 | E5:2 C#5:1 E5:1 | G#5:3 E5:1 | F#5:2 C#5:2 | D5:3 B4:1 | A5:2 F#5:1 D5:1 | E5:2 B4:1 E5:1 | G#5:2 E5:1 B4:1"
MES_B_LATE = "A5:3 F#5:1 | E5:2 C#5:1 E5:1 | D5:3 B4:1 | F#5:2 D5:2"
MES_CLOSING = "F#5:2 D5:2 | E5:1 B4:1 A4:1 B4:1 | B4:4"
MES_DAWN_A = "A4:2 E5:1.5 D5:.5 | B4:2 G#4:1 B4:1 | F#5:2 C#5:1.5 A4:.5 | D5:3 F#5:1 | E5:2 A5:1.5 G#5:.5 | F#5:2 E5:1 D5:1 | E5:1.5 F#5:.5 G#5:2 | E5:4"
MES_DAWN_B = "F#5:3 A5:1 | E5:2 C#5:1 E5:1 | G#5:3 B5:1 | A5:2 F#5:1 C#5:1 | D5:3 F#5:1 | E5:2 C#5:1 A4:1 | B4:2 G#4:1 B4:1 | A4:4"
MES_DAWN_C = "A5:2 F#5:2 | E5:3 C#5:1 | D5:2 F#5:1 B5:1 | B5:3 G#5:1 | A5:2 F#5:1 D5:1 | C#6:2 A5:2 | B5:2 G#5:1 E5:1 | A5:4"
OVER_E = (6, 8, 9, 11, 1, 2, 4)  # A major from F sharp, for sweeps over E


def piping(s, inst, chords, first_bar, vel):
    """A shepherd's pipe tune in short notes over the chord, like a call across the valley."""
    figure = ((0, 0.0, 0.5), (1, 0.5, 0.5), (2, 1.0, 1.0), (1, 2.0, 0.5), (0, 2.5, 1.5))
    for i, ch in enumerate(chords):
        top = tones(ch, 74, 86)
        beat = (first_bar + i - 1) * 4.0
        for k, (step, at, length) in enumerate(figure):
            s.note(inst, top[min(step, len(top) - 1)], beat + at, length, vel * (1.0 if k == 0 else 0.8))


def compose_mesenlla_night(o):
    s = Score("mesenlla_night", 88)
    d = o.drums
    s.dynamics = [(1, 0.5), (8, 0.55), (9, 0.6), (16, 0.7), (17, 0.88), (24, 0.92), (25, 0.72), (29, 0.58), (32, 0.5), (33, 0.5)]
    ch = MES_CHORDS
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.66, up_only=i % 4 == 3)
    play_pad(s, o.violas, ch, 1, 2, 57, 69, 0.32)
    low_strings(s, o, ch, 1, 0.44, basses=False)
    sparkle(s, o.glock, ch, 1, 1, 0.72, lo=81, hi=93)
    for bar in (1, 9, 17, 25):
        d.belltree(s, (bar - 1) * 4.0, 0.6)
    # I. The flute alone over the harp.
    s.play_line(o.flute, MES_A, 1, vel=0.7)
    # II. The pipes answer from across the valley; violins take the answer.
    s.play_line(o.violins, MES_B, 9, vel=0.62, players=2)
    piping(s, o.piccolo, ch[8:12], 9, 0.55)
    play_pad(s, o.vln_trem, ch[12:16], 13, 2, 69, 81, 0.28)
    harp_run(s, o.harp, 62.0, 2.0, 57, 88, 0.55, OVER_E)
    d.swell(s, 64.0, 0.42, "Median")
    # III. The theme in the strings and flute together, the horns very far off.
    s.play_line(o.violins, MES_A, 17, shift=12, vel=0.82, players=3)
    s.play_line(o.flute, MES_A, 17, shift=12, vel=0.5)
    s.play_line(o.horns, MES_A, 17, vel=0.42, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.52)
    for bar in (17, 19, 21, 23):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.48)
        d.triangle(s, (bar - 1) * 4.0, 0.42)
    # IV. The light fading: pipes, flute and bells.
    s.play_line(o.flute, MES_B_LATE, 25, vel=0.6, swell=True)
    piping(s, o.piccolo, ch[24:28], 25, 0.36)
    s.play_line(o.violins, MES_CLOSING, 30, vel=0.58, players=2)
    return s


def compose_mesenlla_hunted(o):
    s = Score("mesenlla_hunted", 99)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.86), (16, 0.92), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = MES_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.76)
    drive_strings(s, o, ch[8:], 9, 0.84, violins=True)
    for i, c in enumerate(ch):
        drum_bar(s, d, c, i + 1, 0.84)
        harp_bar(s, o.harp, c, i + 1, 0.58, up_only=True)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.82)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
        d.belltree(s, (bar - 1) * 4.0, 0.8)
    s.play_line(o.horns, MES_A, 1, vel=0.8, players=3)
    s.play_line(o.flute, MES_A, 1, shift=12, vel=0.6)
    s.play_line(o.violins, MES_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, MES_B, 9, shift=-12, vel=0.8, players=2)
    s.play_line(o.violins, MES_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, MES_A, 17, shift=-12, vel=0.86, players=2)
    s.play_line(o.piccolo, MES_A, 17, shift=12, vel=0.55)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.86)
    s.play_line(o.violins, MES_B_LATE, 25, vel=0.9, players=3)
    s.play_line(o.violins, MES_CLOSING, 30, vel=0.86, players=3)
    s.play_line(o.horns, MES_CLOSING, 30, shift=-12, vel=0.86, players=3)
    sparkle(s, o.glock, ch, 1, 1, 0.66, lo=81, hi=93)
    return s


def compose_mesenlla_dawn(o):
    s = Score("mesenlla_dawn", 111)
    d = o.drums
    s.dynamics = [(1, 0.9), (16, 0.95), (17, 0.7), (24, 0.8), (25, 1.0), (33, 0.9)]
    ch = MES_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.76)
    play_pad(s, o.violas, ch, 1, 3, 57, 72, 0.62, players=2)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.74, up_only=True)
    sparkle(s, o.glock, ch, 1, 1, 0.72, lo=81, hi=93)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 57, 90, 0.6, (9, 11, 1, 2, 4, 6, 8))
        d.belltree(s, (bar - 1) * 4.0, 0.8)
        d.triangle(s, (bar - 1) * 4.0, 0.55)
    s.play_line(o.violins, MES_DAWN_A, 1, shift=12, vel=0.9, players=3)
    s.play_line(o.flute, MES_DAWN_A, 1, shift=12, vel=0.62)
    s.play_line(o.horns, MES_DAWN_A, 1, vel=0.64, players=2)
    s.play_line(o.violins, MES_DAWN_B, 9, vel=0.92, players=3)
    piping(s, o.piccolo, ch[8:16], 9, 0.5)
    play_pad(s, o.trombones, ch[:16], 1, 2, 45, 57, 0.54)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        c = ch[bar - 1]
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0, 0.62)
    # A breath of morning: the flute and harp alone.
    s.play_line(o.flute, MES_DAWN_A, 17, shift=12, vel=0.66)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 69, 84, 0.32)
    d.roll(s, 37 + 12, 92.0, 4.0, 0.3, 0.9)
    d.swell(s, 96.0, 0.62, "Median")
    # And the sunrise over the peaks.
    s.play_line(o.violins, MES_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, MES_DAWN_C, 25, shift=-12, vel=0.86, players=2)
    s.play_line(o.piccolo, MES_DAWN_C, 25, vel=0.5)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 45, 57, 0.66)
    pulse_low(s, o, ch[24:32], 25, 0.7)
    return s


def compose_menu_mesenlla(o):
    """The main menu over the Valleys: the theme as a lullaby for harp, flute and bells, then the pipes and strings."""
    s = Score("menu_mesenlla", 122)
    d = o.drums
    s.dynamics = [(1, 0.5), (8, 0.55), (9, 0.6), (16, 0.7), (17, 0.86), (24, 0.92), (25, 0.68), (32, 0.5), (33, 0.5)]
    ch = MES_CHORDS[:16] + MES_DAWN_CHORDS[16:24] + MES_CHORDS[24:32]
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.7, up_only=i % 2 == 1)
    low_strings(s, o, ch, 1, 0.44, basses=False)
    sparkle(s, o.glock, ch, 1, 1, 0.7, lo=81, hi=93)
    for bar in (1, 9, 17, 25):
        d.belltree(s, (bar - 1) * 4.0, 0.62)
    s.play_line(o.flute, MES_A, 1, vel=0.66)
    play_pad(s, o.violas, ch[:8], 1, 2, 57, 69, 0.32)
    s.play_line(o.solo_violin, MES_B, 9, vel=0.66)
    piping(s, o.piccolo, ch[12:16], 13, 0.4)
    play_pad(s, o.violins, ch[8:16], 9, 3, 65, 77, 0.32)
    harp_run(s, o.harp, 62.0, 2.0, 57, 88, 0.55, OVER_E)
    s.play_line(o.violins, MES_DAWN_A, 17, shift=12, vel=0.84, players=3)
    s.play_line(o.horns, MES_DAWN_A, 17, vel=0.52, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.5)
    for bar in (17, 19, 21, 23):
        d.triangle(s, (bar - 1) * 4.0, 0.45)
    s.play_line(o.flute, MES_B_LATE, 25, vel=0.6, swell=True)
    s.play_line(o.solo_violin, MES_CLOSING, 30, vel=0.6)
    play_pad(s, o.violas, ch[24:32], 25, 2, 57, 69, 0.34)
    return s


# --- Mist Bastion ---------------------------------------------------------------------------------
# E minor on the peaks, solemn and bright at once: the citadel's tubular bells tolling, the harp
# turning like the Great Portal, strings, a flute and piccolo calling from the walls. Its own theme.

BAS_CHORDS = ["Em", "C", "G", "D", "Em", "Am", "Bsus", "B",
    "C", "G", "D", "Em", "Am", "Em", "Bsus", "B",
    "Em", "C", "G", "D", "Em", "Am", "Bsus", "B",
    "C", "G", "D", "Em", "Am", "C", "Bsus", "B"]
BAS_DAWN_CHORDS = ["G", "D", "Em", "C", "G", "C", "D", "D",
    "C", "G", "D", "Em", "C", "G", "D", "G",
    "G", "D", "Em", "C", "G", "C", "D", "D",
    "C", "G", "Am", "D", "C", "G", "D", "G"]
BAS_A = "E5:2 B4:1 E5:1 | G5:3 E5:1 | D5:1.5 B4:.5 G4:2 | A4:2 F#5:1 D5:1 | E5:2 G5:1 B5:1 | C6:2 A5:1 E5:1 | E5:1.5 F#5:.5 E5:2 | D#5:4"
BAS_B = "G5:3 E5:1 | D5:2 B4:1 D5:1 | F#5:3 D5:1 | E5:2 B4:2 | A5:3 C6:1 | B5:2 G5:1 E5:1 | F#5:2 E5:1 B4:1 | D#5:2 F#5:1 B4:1"
BAS_B_LATE = "G5:3 E5:1 | D5:2 B4:1 D5:1 | F#5:3 A5:1 | G5:2 E5:2"
BAS_CLOSING = "E5:2 C5:2 | F#5:1 E5:1 B4:1 E5:1 | D#5:4"
BAS_DAWN_A = "G4:2 D5:1.5 C5:.5 | A4:2 F#4:1 A4:1 | E5:2 B4:1.5 G4:.5 | C5:3 E5:1 | D5:2 G5:1.5 F#5:.5 | E5:2 D5:1 C5:1 | D5:1.5 E5:.5 F#5:2 | D5:4"
BAS_DAWN_B = "E5:3 G5:1 | D5:2 B4:1 D5:1 | F#5:3 A5:1 | G5:2 E5:1 B4:1 | C5:3 E5:1 | D5:2 B4:1 G4:1 | A4:2 F#4:1 A4:1 | G4:4"
BAS_DAWN_C = "G5:2 E5:2 | D5:3 B4:1 | C5:2 E5:1 A5:1 | A5:3 F#5:1 | G5:2 E5:1 C5:1 | B5:2 G5:2 | A5:2 F#5:1 D5:1 | G5:4"
OVER_B = (4, 6, 7, 9, 11, 0, 2)  # E minor, for sweeps


def toll(s, d, chords, first_bar, every, vel, lo=60, hi=76):
    """The citadel's bells: the chord's root high in the tower, now and then its fifth after it."""
    for i, ch in enumerate(chords):
        if i % every:
            continue
        beat = (first_bar + i - 1) * 4.0
        root = root_in(ch, lo)
        d.tubular(s, root, beat, vel)
        if i % (every * 2) == every:
            d.tubular(s, min(hi, root + 7), beat + 2.0, vel * 0.7)


def compose_bastion_night(o):
    s = Score("bastion_night", 133)
    d = o.drums
    s.dynamics = [(1, 0.52), (8, 0.56), (9, 0.62), (16, 0.72), (17, 0.9), (24, 0.94), (25, 0.74), (29, 0.6), (32, 0.52), (33, 0.52)]
    ch = BAS_CHORDS
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.64, up_only=i % 2 == 0)
    low_strings(s, o, ch, 1, 0.5)
    play_pad(s, o.violas, ch, 1, 2, 55, 67, 0.32)
    toll(s, d, ch[:16], 1, 2, 0.8)
    toll(s, d, ch[24:], 25, 4, 0.7)
    # I. A horn far off on the walls, the flute answering.
    s.play_line(o.horns, BAS_A, 1, vel=0.6, players=2)
    piping(s, o.flute_short, ch[4:8], 5, 0.75)
    # II. Violins take the answer; the piccolo calls from the next tower.
    s.play_line(o.violins, BAS_B, 9, vel=0.6, players=2)
    piping(s, o.piccolo, ch[12:16], 13, 0.5)
    sparkle(s, o.glock, ch[8:16], 9, 1, 0.85, lo=79, hi=91)
    harp_run(s, o.harp, 62.0, 2.0, 52, 88, 0.55, OVER_B)
    d.swell(s, 64.0, 0.42, "Median")
    # III. Everyone on the walls: the theme in strings and flute, horns beneath, the bells on every bar.
    s.play_line(o.violins, BAS_A, 17, vel=0.84, players=3)
    s.play_line(o.flute, BAS_A, 17, vel=0.56)
    s.play_line(o.horns, BAS_A, 17, shift=-12, vel=0.56, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.56)
    toll(s, d, ch[16:24], 17, 1, 0.6)
    for bar in (17, 19, 21, 23):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.52)
    for bar in (17, 25):
        d.belltree(s, (bar - 1) * 4.0, 0.62)
    # IV. The watch goes on.
    s.play_line(o.flute, BAS_B_LATE, 25, vel=0.62, swell=True)
    piping(s, o.piccolo, ch[24:28], 25, 0.34)
    s.play_line(o.violins, BAS_CLOSING, 30, vel=0.58, players=2)
    return s


def compose_bastion_hunted(o):
    s = Score("bastion_hunted", 144)
    d = o.drums
    s.dynamics = [(1, 0.84), (8, 0.88), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.84)]
    ch = BAS_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.78)
    drive_strings(s, o, ch[8:], 9, 0.86, violins=True)
    for i, c in enumerate(ch):
        drum_bar(s, d, c, i + 1, 0.84)
        march_bar(s, d, i + 1, 0.5, busy=i >= 16)
        harp_bar(s, o.harp, c, i + 1, 0.56, up_only=True)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.82)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.64)
    toll(s, d, ch, 1, 2, 0.74)
    s.play_line(o.horns, BAS_A, 1, vel=0.82, players=3)
    s.play_line(o.flute, BAS_A, 1, vel=0.56)
    s.play_line(o.violins, BAS_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, BAS_B, 9, shift=-12, vel=0.78, players=2)
    s.play_line(o.violins, BAS_A, 17, vel=1.0, players=3)
    s.play_line(o.trombones, BAS_A, 17, shift=-24, vel=0.84, players=2)
    s.play_line(o.piccolo, BAS_A, 17, vel=0.5)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.84)
    s.play_line(o.violins, BAS_B_LATE, 25, vel=0.9, players=3)
    s.play_line(o.violins, BAS_CLOSING, 30, vel=0.86, players=3)
    s.play_line(o.horns, BAS_CLOSING, 30, shift=-12, vel=0.86, players=3)
    return s


def compose_bastion_dawn(o):
    s = Score("bastion_dawn", 155)
    d = o.drums
    s.dynamics = [(1, 0.9), (16, 0.95), (17, 0.7), (24, 0.8), (25, 1.0), (33, 0.9)]
    ch = BAS_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.76)
    play_pad(s, o.violas, ch, 1, 3, 55, 71, 0.6, players=2)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.72, up_only=True)
    sparkle(s, o.glock, ch, 1, 2, 0.66, lo=79, hi=91)
    toll(s, d, ch, 1, 2, 0.8)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 55, 91, 0.6, (7, 9, 11, 0, 2, 4, 6))
        d.belltree(s, (bar - 1) * 4.0, 0.78)
    s.play_line(o.violins, BAS_DAWN_A, 1, shift=12, vel=0.9, players=3)
    s.play_line(o.flute, BAS_DAWN_A, 1, shift=12, vel=0.6)
    s.play_line(o.horns, BAS_DAWN_A, 1, vel=0.66, players=2)
    s.play_line(o.violins, BAS_DAWN_B, 9, shift=12, vel=0.92, players=3)
    piping(s, o.piccolo, ch[8:16], 9, 0.48)
    play_pad(s, o.trombones, ch[:16], 1, 2, 43, 55, 0.54)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.6)
    # The bells alone with the flute, as the light reaches the walls.
    s.play_line(o.flute, BAS_DAWN_A, 17, shift=12, vel=0.66)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 67, 83, 0.32)
    toll(s, d, ch[16:24], 17, 1, 0.66)
    d.swell(s, 96.0, 0.62, "Median")
    # And the sun over the peaks.
    s.play_line(o.violins, BAS_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, BAS_DAWN_C, 25, shift=-12, vel=0.84, players=2)
    s.play_line(o.piccolo, BAS_DAWN_C, 25, vel=0.48)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 43, 55, 0.66)
    pulse_low(s, o, ch[24:32], 25, 0.7)
    return s


# --- Port Vael ----------------------------------------------------------------------------------
# G dorian, and a sailors' lament: a shanty the drowned harbour still remembers. The fiddle sings it
# over a harp that rises and falls like the swell; low strings breathe in and out with the tide; a
# foghorn of trombones sounds far out over the water, and the bells of the sunken town toll beneath.
# Hunted: the same song stamped out like a capstan shanty, big drum on the downbeat. Dawn: B flat
# major, the harbour as it was.

VAEL_CHORDS = ["Gm", "F", "Gm", "Dm", "Eb", "Bb", "C", "D",
    "Gm", "F", "Eb", "Bb", "Cm", "Gm", "D", "D",
    "Gm", "F", "Gm", "Dm", "Eb", "Bb", "C", "D",
    "Eb", "Bb", "F", "Gm", "Cm", "Eb", "Dsus", "D"]
VAEL_DAWN_CHORDS = ["Bb", "Cm", "Bb", "F", "Gm", "Bb", "F", "Bb",
    "Eb", "Bb", "F", "Gm", "Eb", "Bb", "F", "F",
    "Bb", "Cm", "Bb", "F", "Gm", "Bb", "F", "Bb",
    "Eb", "Bb", "Cm", "F", "Gm", "Eb", "F", "Bb"]
VAEL_A = "G4:1.5 A4:.5 Bb4:1 D5:1 | C5:1.5 Bb4:.5 A4:2 | G4:1 Bb4:1 A4:1 G4:1 | F4:3 D4:1 | Eb4:1.5 F4:.5 G4:1 Bb4:1 | D5:2 C5:1 Bb4:1 | C5:1.5 Bb4:.5 A4:1 E4:1 | D4:4"
VAEL_B = "D5:3 Bb4:1 | C5:2 A4:1 F4:1 | G4:1.5 Bb4:.5 Eb5:2 | D5:3 F5:1 | Eb5:2 D5:1 C5:1 | Bb4:2 G4:1 Bb4:1 | A4:1.5 F#4:.5 A4:1 C5:1 | F#4:2 A4:1 D5:1"
VAEL_C = "G5:3 F5:1 | D5:2 Bb4:1 D5:1 | F5:2 C5:1 A4:1 | Bb4:3 G4:1 | C5:1.5 D5:.5 Eb5:1 G5:1 | G5:2 F5:1 Eb5:1 | D5:2 G4:1 A4:1 | A4:2 F#4:1 D4:1"
VAEL_DAWN_A = "Bb4:1.5 C5:.5 D5:1 F5:1 | Eb5:1.5 D5:.5 C5:2 | Bb4:1 D5:1 C5:1 Bb4:1 | A4:3 F4:1 | G4:1.5 A4:.5 Bb4:1 D5:1 | F5:2 Eb5:1 D5:1 | Eb5:1.5 D5:.5 C5:1 A4:1 | Bb4:4"
VAEL_DAWN_B = "G5:3 Eb5:1 | F5:2 D5:1 Bb4:1 | C5:1.5 D5:.5 F5:2 | D5:3 Bb4:1 | Eb5:2 G5:1 Bb5:1 | F5:2 D5:1 Bb4:1 | C5:1.5 D5:.5 Eb5:1 C5:1 | A4:2 C5:1 F5:1"
VAEL_DAWN_C = "G5:2 Bb5:2 | F5:3 D5:1 | Eb5:2 G5:1 C6:1 | A5:3 F5:1 | Bb5:2 G5:1 D5:1 | Eb5:2 G5:1 Bb5:1 | A5:2 C6:1 A5:1 | Bb5:4"
G_DORIAN = (7, 9, 10, 0, 2, 4, 5)


def tide_swell(s, inst, chords, first_bar, vel, lo, hi, players=2):
    """Chords that breathe in and out over two bars, like water drawing back and coming in."""
    for i in range(0, len(chords), 2):
        rows = pad_voices(chords[i:i + 2], 3, lo, hi)
        for m in rows[0]:
            s.section(inst, m, (first_bar + i - 1) * 4.0, 4.0, vel * 0.55, end=vel, players=players)
        for m in rows[-1]:
            s.section(inst, m, (first_bar + i) * 4.0, 4.1, vel, end=vel * 0.4, legato=True, players=players)


def foghorn(s, o, chord, bar, vel):
    """A long low call far out over the water: the root, swelling and dying away over two bars."""
    s.section(o.trombones, root_in(chord, 38), (bar - 1) * 4.0, 7.5, vel * 0.5, end=vel, players=2)
    s.section(o.horns, root_in(chord, 50), (bar - 1) * 4.0 + 0.5, 7.0, vel * 0.35, end=vel * 0.7, players=2)


def capstan(s, d, chord, bar, vel):
    """The crew stamping round the capstan: the big drum on one and three, a clap of snare on four."""
    beat = (bar - 1) * 4.0
    d.boom(s, beat, vel)
    d.boom(s, beat + 2.0, vel * 0.8)
    d.snare(s, beat + 3.0, vel * 0.7)
    d.snare(s, beat + 3.5, vel * 0.45)
    d.timp(s, root_in(chord, 38), beat, vel * 0.7)


def compose_vael_night(o):
    s = Score("vael_night", 231)
    d = o.drums
    s.dynamics = [(1, 0.5), (8, 0.58), (9, 0.62), (16, 0.72), (17, 0.86), (24, 0.9), (25, 0.7), (32, 0.52), (33, 0.5)]
    ch = VAEL_CHORDS
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.6, up_only=i % 2 == 1)
    tide_swell(s, o.cellos, ch, 1, 0.4, 43, 58)
    tide_swell(s, o.violas, ch, 1, 0.3, 55, 67)
    for bar in (1, 9, 17, 25):
        foghorn(s, o, ch[bar - 1], bar, 0.46)
    toll(s, d, ch, 1, 4, 0.5, lo=55, hi=67)
    # I. The fiddle alone over the swell.
    s.play_line(o.solo_violin, VAEL_A, 1, vel=0.92)
    # II. The oboe and bassoon answer like a squeezebox in a harbour tavern; strings take the answer.
    s.play_line(o.violins, VAEL_B, 9, vel=0.6, players=2)
    s.play_line(o.oboe, VAEL_B, 9, vel=0.42)
    choir_chords(s, o.choir, ch[12:16], 13, 0.34, lo=55, hi=72, count=3)
    harp_run(s, o.harp, 62.0, 2.0, 55, 86, 0.5, G_DORIAN)
    d.swell(s, 64.0, 0.4, "Median")
    # III. The song again, everyone: fiddle and violins an octave up, horns far below.
    s.play_line(o.violins, VAEL_A, 17, shift=12, vel=0.8, players=3)
    s.play_line(o.solo_violin, VAEL_A, 17, vel=0.6)
    s.play_line(o.horns, VAEL_A, 17, shift=-12, vel=0.4, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.5)
    for bar in (17, 19, 21, 23):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.46)
    # IV. The drowned bells and the choir, and the fiddle going down into the deep.
    s.play_line(o.solo_violin, VAEL_C, 25, vel=0.86)
    s.play_line(o.bassoon, VAEL_C, 25, shift=-24, vel=0.4)
    choir_chords(s, o.choir, ch[24:32], 25, 0.3, lo=55, hi=72, count=3)
    toll(s, d, ch[24:32], 25, 2, 0.58, lo=55, hi=67)
    d.bowed(s, 112.0, 0.4)
    return s


def compose_vael_hunted(o):
    s = Score("vael_hunted", 232)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = VAEL_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.74)
    drive_strings(s, o, ch[8:], 9, 0.84, violins=True)
    for i, c in enumerate(ch):
        capstan(s, d, c, i + 1, 0.82)
        harp_bar(s, o.harp, c, i + 1, 0.52, up_only=True)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.82)
    for bar in (1, 17):
        foghorn(s, o, ch[bar - 1], bar, 0.8)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
    s.play_line(o.horns, VAEL_A, 1, vel=0.82, players=3)
    s.play_line(o.solo_violin, VAEL_A, 1, shift=12, vel=0.62)
    s.play_line(o.violins, VAEL_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, VAEL_B, 9, shift=-12, vel=0.78, players=2)
    s.play_line(o.violins, VAEL_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, VAEL_A, 17, shift=-12, vel=0.86, players=2)
    s.play_line(o.piccolo, VAEL_A, 17, shift=12, vel=0.5)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.86)
    s.play_line(o.violins, VAEL_C, 25, vel=0.92, players=3)
    s.play_line(o.horns, VAEL_C, 25, shift=-12, vel=0.8, players=3)
    choir_chords(s, o.choir, ch[24:32], 25, 0.5, lo=55, hi=74, count=3)
    return s


def compose_vael_dawn(o):
    s = Score("vael_dawn", 233)
    d = o.drums
    s.dynamics = [(1, 0.86), (16, 0.92), (17, 0.72), (24, 0.8), (25, 1.0), (33, 0.88)]
    ch = VAEL_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.72)
    tide_swell(s, o.violas, ch, 1, 0.5, 55, 70)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.7, up_only=True)
    sparkle(s, o.glock, ch, 1, 2, 0.62, lo=79, hi=91)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 53, 89, 0.58, (10, 0, 2, 3, 5, 7, 9))
        d.belltree(s, (bar - 1) * 4.0, 0.72)
    s.play_line(o.violins, VAEL_DAWN_A, 1, shift=12, vel=0.88, players=3)
    s.play_line(o.flute, VAEL_DAWN_A, 1, shift=12, vel=0.56)
    s.play_line(o.horns, VAEL_DAWN_A, 1, vel=0.62, players=2)
    s.play_line(o.violins, VAEL_DAWN_B, 9, vel=0.9, players=3)
    s.play_line(o.oboe, VAEL_DAWN_B, 9, vel=0.5)
    play_pad(s, o.trombones, ch[:16], 1, 2, 43, 55, 0.5)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.56)
    # The fiddle alone with the harbour bells, as the fog lifts off the water.
    s.play_line(o.solo_violin, VAEL_DAWN_A, 17, shift=12, vel=0.7)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 67, 83, 0.3)
    toll(s, d, ch[16:24], 17, 2, 0.62, lo=58, hi=70)
    d.swell(s, 96.0, 0.6, "Median")
    # And the sun on the sea.
    s.play_line(o.violins, VAEL_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, VAEL_DAWN_C, 25, shift=-12, vel=0.82, players=2)
    s.play_line(o.piccolo, VAEL_DAWN_C, 25, vel=0.46)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 43, 55, 0.64)
    pulse_low(s, o, ch[24:32], 25, 0.68)
    return s


# --- The Lantern Road ---------------------------------------------------------------------------
# D dorian, a processional: the pilgrims' hymn the lamp-keepers sang as they walked the barge out to
# the Isle of Lamps. Pizzicato basses walk under it, one step to a beat, as the barge creeps on; a
# celesta-bright glockenspiel is the lantern swinging at the prow. Hunted: the hymn driven on, drums
# at every step. Dawn: D major, the lighthouse burning over a calm sea.

LANTERN_CHORDS = ["Dm", "C", "Dm", "Am", "Bb", "F", "Gm", "A",
    "Dm", "C", "F", "C", "Bb", "Gm", "Asus", "A",
    "Dm", "C", "Dm", "Am", "Bb", "F", "Gm", "A",
    "Bb", "C", "Dm", "F", "Gm", "Bb", "Asus", "A"]
LANTERN_DAWN_CHORDS = ["D", "G", "D", "A", "Bm", "G", "Em", "A",
    "D", "G", "Bm", "F#m", "G", "D", "Esus", "A",
    "D", "G", "D", "A", "Bm", "G", "Em", "A",
    "G", "A", "Bm", "D", "G", "Em", "Asus", "D"]
LANTERN_A = "D4:2 F4:1 G4:1 | E4:2 C4:2 | D4:1 F4:1 A4:1 G4:1 | E4:4 | F4:2 D4:1 F4:1 | A4:2 C5:2 | Bb4:1 A4:1 G4:1 F4:1 | E4:4"
LANTERN_B = "A4:2 C5:1 D5:1 | E5:2 C5:2 | A4:1 C5:1 F5:1 E5:1 | C5:4 | D5:2 Bb4:1 D5:1 | G5:2 F5:1 E5:1 | D5:1 C5:1 B4:1 C#5:1 | A4:4"
LANTERN_C = "F5:2 E5:1 D5:1 | E5:2 G5:2 | A5:1 G5:1 F5:1 A5:1 | F5:4 | G5:2 F5:1 E5:1 | D5:2 A4:2 | Bb4:1 D5:1 E5:1 C#5:1 | D5:4"
LANTERN_DAWN_A = "D5:2 F#5:1 G5:1 | A5:2 E5:2 | F#5:1 A5:1 D6:1 C#6:1 | A5:4 | B5:2 F#5:1 B5:1 | D6:2 B5:2 | G5:1 B5:1 A5:1 G5:1 | E5:4"
LANTERN_DAWN_C = "F#5:2 E5:1 D5:1 | E5:2 A5:2 | B5:1 A5:1 F#5:1 B5:1 | A5:4 | B5:2 A5:1 G5:1 | E5:2 B4:2 | E5:1 G5:1 F#5:1 E5:1 | D5:4"
D_DORIAN = (2, 4, 5, 7, 9, 11, 0)
D_MAJOR = (2, 4, 6, 7, 9, 11, 1)


# --- The main menu of The Sunken Crown ------------------------------------------------------------
# G minor, the drowned kingdom's own key: a new tune, "The Sunken Crown", that rises out of the deep
# low in the cellos under a wordless choir and the harp's tide, is answered high by the fiddle of
# Port Vael, is sung out by the whole orchestra with the horns, and sinks back to the bells.

CROWN_CHORDS = ["Gm", "Eb", "Bb", "F", "Gm", "Cm", "D", "D",
    "Eb", "Bb", "Cm", "Gm", "Eb", "F", "Dsus", "D",
    "Gm", "Eb", "Bb", "F", "Gm", "Cm", "D", "D",
    "Eb", "Bb", "Cm", "Gm", "Eb", "Cm", "D", "D"]
CROWN_A = "G4:2 D5:2 | Eb5:1.5 D5:.5 C5:1 Bb4:1 | D5:3 F5:1 | C5:2 A4:2 | Bb4:1.5 C5:.5 D5:1 G5:1 | Eb5:2 C5:1 G4:1 | A4:1.5 Bb4:.5 C5:1 A4:1 | F#4:2 A4:1 D5:1"
CROWN_B = "G5:3 Eb5:1 | F5:2 D5:1 Bb4:1 | Eb5:1.5 D5:.5 C5:2 | D5:3 Bb4:1 | C5:1 Eb5:1 G5:1 Bb5:1 | A5:2 F5:1 C5:1 | G5:2 A5:1 G5:1 | F#5:3 A4:1"
CROWN_CLOSE = "Bb4:3 G4:1 | F4:2 D4:1 F4:1 | G4:1.5 Eb4:.5 C5:2 | Bb4:4 | G4:2 Bb4:1 Eb5:1 | C5:2 Eb5:1 G4:1 | A4:2 F#4:2 | D4:4"


def compose_menu_vael(o):
    """The main menu of The Sunken Crown, over Port Vael and the drowned city."""
    s = Score("menu_vael", 241)
    d = o.drums
    s.dynamics = [(1, 0.46), (8, 0.56), (9, 0.6), (16, 0.72), (17, 0.9), (24, 0.94), (25, 0.64), (32, 0.48), (33, 0.46)]
    ch = CROWN_CHORDS
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.62, up_only=i % 2 == 1)
    tide_swell(s, o.violas, ch[:16], 1, 0.3, 55, 67)
    # I. Out of the deep: the cellos carry the tune low, the choir breathes under it.
    s.play_line(o.cellos, CROWN_A, 1, shift=-12, vel=0.78, players=2)
    choir_chords(s, o.choir, ch[:8], 1, 0.3, lo=55, hi=70, count=3)
    foghorn(s, o, ch[0], 1, 0.42)
    d.belltree(s, 0.0, 0.5)
    # II. The fiddle of Port Vael answers, high and alone; violins hold the light under it.
    s.play_line(o.solo_violin, CROWN_B, 9, vel=0.86)
    play_pad(s, o.violins, ch[8:16], 9, 3, 65, 77, 0.3)
    sparkle(s, o.glock, ch[8:16], 9, 2, 0.5, lo=79, hi=91)
    toll(s, d, ch[8:16], 9, 4, 0.48, lo=55, hi=67)
    harp_run(s, o.harp, 62.0, 2.0, 55, 86, 0.52, (7, 9, 10, 0, 2, 3, 6)) # G harmonic minor, up to the D
    d.swell(s, 64.0, 0.46, "Median")
    # III. The crown raised: everyone, the tune in the violins and the horns, the choir up high.
    s.play_line(o.violins, CROWN_A, 17, shift=12, vel=0.88, players=3)
    s.play_line(o.horns, CROWN_A, 17, vel=0.62, players=3)
    s.play_line(o.trombones, CROWN_A, 17, shift=-12, vel=0.4, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.52)
    choir_chords(s, o.choir, ch[16:24], 17, 0.44, lo=60, hi=76, count=4)
    d.crash(s, 64.0, 0.5)
    for bar in (17, 19, 21, 23):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.5)
    # IV. Sinking back: the fiddle low, the drowned bells, and the swell going out, round to the start.
    s.play_line(o.solo_violin, CROWN_CLOSE, 25, vel=0.78)
    tide_swell(s, o.cellos, ch[24:32], 25, 0.36, 43, 58)
    choir_chords(s, o.choir, ch[24:32], 25, 0.26, lo=55, hi=70, count=3)
    toll(s, d, ch[24:32], 25, 2, 0.52, lo=55, hi=67)
    foghorn(s, o, ch[24], 25, 0.36)
    d.bowed(s, 112.0, 0.36)
    return s


def pilgrim_steps(s, inst, chords, first_bar, vel):
    """The basses walking, one plucked step to a beat: root, fifth, octave, fifth."""
    for i, c in enumerate(chords):
        root = root_in(c, 36)
        fifth = tones(c, root + 5, root + 9)
        fifth = fifth[0] if fifth else root + 7
        beat = (first_bar + i - 1) * 4.0
        for k, m in enumerate((root, fifth, root + 12, fifth)):
            s.note(inst, m, beat + k, 0.9, vel * (1.0 if k == 0 else 0.72))


def swinging_lamp(s, inst, chords, first_bar, vel):
    """The lantern at the prow: a high fifth and third rocking on beats two and four."""
    for i, c in enumerate(chords):
        notes = tones(c, 74, 89)
        if len(notes) < 2:
            continue
        beat = (first_bar + i - 1) * 4.0
        s.note(inst, notes[-1], beat + 1.0, 1.0, vel)
        s.note(inst, notes[-2], beat + 3.0, 1.0, vel * 0.8)


def compose_lantern_night(o):
    s = Score("lantern_night", 241)
    d = o.drums
    s.dynamics = [(1, 0.5), (8, 0.56), (9, 0.6), (16, 0.7), (17, 0.84), (24, 0.88), (25, 0.72), (32, 0.56), (33, 0.5)]
    ch = LANTERN_CHORDS
    pilgrim_steps(s, o.cel_pizz, ch, 1, 0.62)
    swinging_lamp(s, o.glock, ch, 1, 0.34)
    tide_swell(s, o.violas, ch, 1, 0.3, 55, 67)
    for bar in (1, 17):
        foghorn(s, o, ch[bar - 1], bar, 0.42)
    # I. The hymn on a single horn, as the barge leaves the quay.
    s.play_line(o.horns, LANTERN_A, 1, vel=0.72)
    play_pad(s, o.cellos, ch[:8], 1, 2, 45, 57, 0.34)
    # II. The pilgrims take it up: choir and oboe.
    choir_chords(s, o.choir, ch[8:16], 9, 0.36, lo=57, hi=72, count=3)
    s.play_line(o.oboe, LANTERN_B, 9, vel=0.5)
    s.play_line(o.violas, LANTERN_B, 9, shift=-12, vel=0.4, players=2)
    harp_run(s, o.harp, 62.0, 2.0, 50, 86, 0.5, D_DORIAN)
    # III. Everyone, strings an octave up, a soft drum on each step.
    s.play_line(o.violins, LANTERN_A, 17, shift=12, vel=0.78, players=3)
    s.play_line(o.horns, LANTERN_A, 17, vel=0.56, players=2)
    pulse_low(s, o, ch[16:24], 17, 0.5)
    for bar in range(17, 25):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.42)
    # IV. The light far ahead: the fiddle climbs over the bells.
    s.play_line(o.solo_violin, LANTERN_C, 25, vel=0.86)
    choir_chords(s, o.choir, ch[24:32], 25, 0.3, lo=57, hi=72, count=3)
    toll(s, d, ch[24:32], 25, 2, 0.52, lo=55, hi=67)
    d.bowed(s, 112.0, 0.4)
    return s


def compose_lantern_hunted(o):
    s = Score("lantern_hunted", 242)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = LANTERN_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.74)
    drive_strings(s, o, ch[8:], 9, 0.84, violins=True)
    pilgrim_steps(s, o.cel_pizz, ch, 1, 0.7)
    for i, c in enumerate(ch):
        march_bar(s, d, i + 1, 0.5, busy=i >= 16)
        d.timp(s, root_in(c, 38), i * 4.0, 0.7)
        d.boom(s, i * 4.0 + 2.0, 0.6)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.82)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
    s.play_line(o.horns, LANTERN_A, 1, vel=0.84, players=3)
    s.play_line(o.trombones, LANTERN_A, 1, shift=-12, vel=0.6, players=2)
    s.play_line(o.violins, LANTERN_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, LANTERN_B, 9, shift=-12, vel=0.76, players=2)
    s.play_line(o.violins, LANTERN_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, LANTERN_A, 17, vel=0.84, players=2)
    s.play_line(o.piccolo, LANTERN_A, 17, shift=24, vel=0.46)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.86)
    s.play_line(o.violins, LANTERN_C, 25, vel=0.92, players=3)
    s.play_line(o.horns, LANTERN_C, 25, shift=-12, vel=0.8, players=3)
    choir_chords(s, o.choir, ch[24:32], 25, 0.5, lo=57, hi=74, count=3)
    return s


def compose_lantern_dawn(o):
    s = Score("lantern_dawn", 243)
    d = o.drums
    s.dynamics = [(1, 0.86), (16, 0.92), (17, 0.72), (24, 0.8), (25, 1.0), (33, 0.88)]
    ch = LANTERN_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.72)
    tide_swell(s, o.violas, ch, 1, 0.5, 57, 71)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.68, up_only=True)
    sparkle(s, o.glock, ch, 1, 2, 0.62, lo=78, hi=93)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 50, 90, 0.58, D_MAJOR)
        d.belltree(s, (bar - 1) * 4.0, 0.72)
    s.play_line(o.violins, LANTERN_DAWN_A, 1, vel=0.88, players=3)
    s.play_line(o.flute, LANTERN_DAWN_A, 1, vel=0.54)
    s.play_line(o.horns, LANTERN_DAWN_A, 1, shift=-12, vel=0.62, players=2)
    s.play_line(o.violins, LANTERN_DAWN_C, 9, vel=0.86, players=3)
    s.play_line(o.oboe, LANTERN_DAWN_C, 9, vel=0.5)
    play_pad(s, o.trombones, ch[:16], 1, 2, 43, 55, 0.5)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.56)
    # The hymn alone on the fiddle, the lighthouse turning above it.
    s.play_line(o.solo_violin, LANTERN_DAWN_A, 17, vel=0.7)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 69, 83, 0.3)
    swinging_lamp(s, o.glock, ch[16:24], 17, 0.4)
    d.swell(s, 96.0, 0.6, "Median")
    # And the light over the whole sea.
    s.play_line(o.violins, LANTERN_DAWN_A, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, LANTERN_DAWN_A, 25, shift=-12, vel=0.82, players=2)
    s.play_line(o.piccolo, LANTERN_DAWN_A, 25, vel=0.44)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 43, 55, 0.64)
    pulse_low(s, o, ch[24:32], 25, 0.68)
    return s


# --- Fontanova, the Archipelagos of the Forgotten Gods -------------------------------------------
# E Phrygian dominant, the old Mediterranean mode (E F G# A B C D): warm, and wrong at the edges. The
# harp is a lyre picking its 3+3+2 rhythm, plucked strings answer it like guitars, the oboe is the
# shepherd's pipe the worshippers played, and a frame drum keeps its old pattern. Under it all a low
# chant of the cult hangs on one note, and the bowed cymbal and the gong are the god, Al'quimelea,
# stirring. Hunted: the dance driven hard. Dawn: A major, the sun coming up out of the sea over the olives.

FONTA_CHORDS = ["E", "F", "E", "Dm", "E", "F", "G", "E",
    "Am", "G", "F", "E", "Dm", "F", "Esus", "E",
    "E", "F", "E", "Dm", "E", "F", "G", "E",
    "F", "G", "Am", "G", "F", "Dm", "F", "E"]
FONTA_DAWN_CHORDS = ["A", "D", "A", "E", "F#m", "D", "Bm", "E",
    "A", "D", "F#m", "C#m", "D", "A", "Esus", "E",
    "A", "D", "A", "E", "F#m", "D", "Bm", "E",
    "D", "E", "F#m", "D", "Bm", "D", "Esus", "A"]
FONTA_A = "E4:1.5 F4:.5 G#4:1 A4:1 | B4:2 A4:1 G#4:1 | F4:1 G#4:1 A4:1 C5:1 | B4:4 | A4:1.5 G#4:.5 F4:1 E4:1 | F4:2 D4:1 F4:1 | E4:1 F4:1 G4:1 F4:1 | E4:4"
FONTA_B = "B4:2 C5:1 D5:1 | E5:2 D5:1 C5:1 | B4:1 C5:1 A4:1 B4:1 | G#4:4 | A4:2 C5:1 E5:1 | D5:1.5 C5:.5 B4:1 A4:1 | G#4:1 A4:1 B4:1 G#4:1 | E4:4"
FONTA_C = "E5:2 F5:1 E5:1 | D5:2 C5:2 | B4:1 C5:1 D5:1 F5:1 | E5:4 | C5:2 B4:1 A4:1 | G#4:2 F4:2 | E4:1 F4:1 G#4:1 F4:1 | E4:4"
FONTA_DAWN_A = "A4:2 C#5:1 D5:1 | E5:2 D5:1 C#5:1 | B4:1 C#5:1 E5:1 A5:1 | G#5:4 | F#5:2 E5:1 D5:1 | C#5:2 B4:1 A4:1 | B4:1 C#5:1 D5:1 B4:1 | E5:4"
FONTA_DAWN_C = "C#5:2 E5:1 F#5:1 | A5:2 E5:2 | F#5:1 E5:1 C#5:1 F#5:1 | E5:4 | D5:2 F#5:1 B5:1 | A5:2 F#5:1 E5:1 | D5:1 B4:1 C#5:1 B4:1 | A4:4"
E_PHRYGIAN_DOM = (4, 5, 8, 9, 11, 0, 2)
A_MAJOR = (9, 11, 1, 2, 4, 6, 8)


def lyre(s, inst, chords, first_bar, vel, rng_seed=0):
    """The harp as a lyre: each bar picked 3+3+2, low-high-middle, the last pluck of the bar lighter."""
    for i, c in enumerate(chords):
        notes = tones(c, 52, 76)
        beat = (first_bar + i - 1) * 4.0
        for k, at in enumerate((0.0, 1.5, 3.0)):
            pick = notes[(k * 2 + i) % len(notes)]
            s.note(inst, pick, beat + at, 1.2, vel * (1.0 if k == 0 else 0.8))
            s.note(inst, notes[(k * 2 + i + 2) % len(notes)], beat + at + 0.75, 0.6, vel * 0.55)


def guitars(s, inst, chords, first_bar, vel):
    """Plucked strings strummed in the same 3+3+2, the whole chord low, like a guitar under a song."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        notes = tones(c, 40, 59)
        for k, at in enumerate((0.0, 1.5, 3.0)):
            for n, m in enumerate(notes[:4]):
                s.note(inst, m, beat + at + n * 0.04, 0.5, vel * (0.95 if k == 0 else 0.72))


def frame_drum(s, d, bar, vel, busy=False):
    """The frame drum's old pattern: a deep stroke on one and on the and of two, taps between."""
    beat = (bar - 1) * 4.0
    d.boom(s, beat, vel)
    d.boom(s, beat + 1.5, vel * 0.75)
    d.snare(s, beat + 3.0, vel * 0.5)
    if busy:
        d.snare(s, beat + 2.5, vel * 0.35)
        d.snare(s, beat + 3.5, vel * 0.42)
        d.boom(s, beat + 3.0, vel * 0.6)


def cult_chant(s, choir, chords, first_bar, vel):
    """The worshippers' chant: the choir low on the root, held, swelling over each four bars."""
    for i in range(0, len(chords), 4):
        root = root_in(chords[i], 45)
        sing(s, choir, root, (first_bar + i - 1) * 4.0, 15.5, vel)
        sing(s, choir, root + 7, (first_bar + i - 1) * 4.0 + 4.0, 11.5, vel * 0.7)


def compose_fonta_night(o):
    s = Score("fonta_night", 251)
    d = o.drums
    s.dynamics = [(1, 0.5), (8, 0.56), (9, 0.62), (16, 0.72), (17, 0.86), (24, 0.9), (25, 0.66), (32, 0.5), (33, 0.5)]
    ch = FONTA_CHORDS
    lyre(s, o.harp, ch, 1, 0.62)
    cult_chant(s, o.choir, ch, 1, 0.32)
    play_pad(s, o.cellos, ch, 1, 2, 40, 55, 0.3)
    # I. The shepherd's pipe alone over the lyre, in the dark.
    s.play_line(o.oboe, FONTA_A, 1, vel=0.86)
    d.bowed(s, 0.0, 0.32)
    # II. Plucked strings come in under the second tune; the flute answers the oboe.
    guitars(s, o.vln_pizz, ch[8:16], 9, 0.5)
    s.play_line(o.flute, FONTA_B, 9, vel=0.6)
    s.play_line(o.oboe, FONTA_B, 9, shift=-12, vel=0.4)
    for bar in range(9, 17):
        frame_drum(s, d, bar, 0.42)
    harp_run(s, o.harp, 62.0, 2.0, 52, 88, 0.5, E_PHRYGIAN_DOM)
    d.swell(s, 64.0, 0.42, "Median")
    # III. The whole island sings it: violins high, the solo violin, horns far below.
    s.play_line(o.violins, FONTA_A, 17, shift=12, vel=0.78, players=3)
    s.play_line(o.solo_violin, FONTA_A, 17, vel=0.6)
    s.play_line(o.horns, FONTA_A, 17, shift=-12, vel=0.38, players=2)
    guitars(s, o.cel_pizz, ch[16:24], 17, 0.55)
    for bar in range(17, 25):
        frame_drum(s, d, bar, 0.5, busy=bar % 2 == 0)
    # IV. The god stirs: the chant louder, the gong, and the pipe going down into it.
    s.play_line(o.oboe, FONTA_C, 25, vel=0.86)
    s.play_line(o.bassoon, FONTA_C, 25, shift=-24, vel=0.42)
    cult_chant(s, o.choir, ch[24:32], 25, 0.42)
    d.gong(s, 96.0, 0.42)
    d.bowed(s, 112.0, 0.42)
    return s


def compose_fonta_hunted(o):
    s = Score("fonta_hunted", 252)
    d = o.drums
    s.dynamics = [(1, 0.82), (8, 0.86), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.82)]
    ch = FONTA_CHORDS
    drive_strings(s, o, ch[:8], 1, 0.74)
    drive_strings(s, o, ch[8:], 9, 0.84, violins=True)
    lyre(s, o.harp, ch, 1, 0.55)
    guitars(s, o.cel_pizz, ch, 1, 0.66)
    for i, c in enumerate(ch):
        frame_drum(s, d, i + 1, 0.82, busy=True)
        d.timp(s, root_in(c, 38), i * 4.0, 0.6)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.8)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.6)
    s.play_line(o.horns, FONTA_A, 1, vel=0.82, players=3)
    s.play_line(o.oboe, FONTA_A, 1, shift=12, vel=0.56)
    s.play_line(o.violins, FONTA_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, FONTA_B, 9, shift=-12, vel=0.76, players=2)
    s.play_line(o.violins, FONTA_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, FONTA_A, 17, shift=-12, vel=0.86, players=2)
    s.play_line(o.piccolo, FONTA_A, 17, shift=12, vel=0.48)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.86)
    s.play_line(o.violins, FONTA_C, 25, vel=0.92, players=3)
    s.play_line(o.horns, FONTA_C, 25, shift=-12, vel=0.8, players=3)
    cult_chant(s, o.choir, ch[24:32], 25, 0.56)
    d.gong(s, 96.0, 0.6)
    return s


def compose_fonta_dawn(o):
    s = Score("fonta_dawn", 253)
    d = o.drums
    s.dynamics = [(1, 0.86), (16, 0.92), (17, 0.72), (24, 0.8), (25, 1.0), (33, 0.88)]
    ch = FONTA_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.7)
    lyre(s, o.harp, ch, 1, 0.7)
    sparkle(s, o.glock, ch, 1, 2, 0.58, lo=81, hi=93)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 57, 93, 0.58, A_MAJOR)
        d.belltree(s, (bar - 1) * 4.0, 0.7)
    s.play_line(o.violins, FONTA_DAWN_A, 1, vel=0.88, players=3)
    s.play_line(o.flute, FONTA_DAWN_A, 1, vel=0.54)
    s.play_line(o.horns, FONTA_DAWN_A, 1, shift=-12, vel=0.6, players=2)
    guitars(s, o.vln_pizz, ch[:16], 1, 0.46)
    s.play_line(o.violins, FONTA_DAWN_C, 9, vel=0.88, players=3)
    s.play_line(o.oboe, FONTA_DAWN_C, 9, vel=0.52)
    play_pad(s, o.trombones, ch[:16], 1, 2, 45, 57, 0.48)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        frame_drum(s, d, bar, 0.5)
    # The pipe alone again, now in the light, over the sea.
    s.play_line(o.oboe, FONTA_DAWN_A, 17, vel=0.74)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 69, 85, 0.28)
    d.swell(s, 96.0, 0.6, "Median")
    # And the sun on the olive terraces.
    s.play_line(o.violins, FONTA_DAWN_A, 25, shift=12, vel=0.95, players=3)
    s.play_line(o.trumpets, FONTA_DAWN_A, 25, shift=-12, vel=0.8, players=2)
    s.play_line(o.piccolo, FONTA_DAWN_A, 25, shift=12, vel=0.42)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 45, 57, 0.62)
    pulse_low(s, o, ch[24:32], 25, 0.66)
    return s


# The main menu of the Archipelagos of the Forgotten Gods: a new tune in A Phrygian dominant,
# "The Forgotten Gods", that starts on the lyre and the pipe like a song from the island, is taken up
# by the strings as the ship comes in, rings out with the horns and the cult's choir, and goes back
# to the lyre and the sea.
MENU_GODS_CHORDS = ["Am", "Bb", "Am", "Gm", "A", "Bb", "C", "A",
    "Dm", "C", "Bb", "A", "Gm", "Bb", "Asus", "A",
    "Am", "Bb", "Am", "Gm", "A", "Bb", "C", "A",
    "Bb", "C", "Dm", "C", "Bb", "Gm", "Bb", "A"]
MENU_GODS_A = "A4:3 Bb4:1 | C#5:2 D5:2 | E5:1.5 F5:.5 E5:1 D5:1 | C#5:4 | D5:2 Bb4:1 G4:1 | A4:2 F4:1 E4:1 | F4:1 G4:1 A4:1 Bb4:1 | A4:4"
MENU_GODS_B = "E5:2 F5:1 G5:1 | A5:2 G5:1 F5:1 | E5:1 F5:1 D5:1 E5:1 | C#5:4 | D5:2 F5:1 A5:1 | G5:1.5 F5:.5 E5:1 D5:1 | C#5:1 D5:1 E5:1 C#5:1 | A4:4"
A_PHRYGIAN_DOM = (9, 10, 1, 2, 4, 5, 7)


def compose_menu_fontanova(o):
    """The main menu of the Archipelagos of the Forgotten Gods, over Fontanova at night."""
    s = Score("menu_fontanova", 261)
    d = o.drums
    s.dynamics = [(1, 0.46), (8, 0.56), (9, 0.62), (16, 0.72), (17, 0.9), (24, 0.94), (25, 0.64), (32, 0.48), (33, 0.46)]
    ch = MENU_GODS_CHORDS
    lyre(s, o.harp, ch, 1, 0.6)
    # I. A song from the island: the pipe over the lyre.
    s.play_line(o.oboe, MENU_GODS_A, 1, vel=0.82)
    play_pad(s, o.cellos, ch[:8], 1, 2, 40, 55, 0.28)
    d.bowed(s, 0.0, 0.3)
    # II. The ship comes in: the strings take the second tune, plucked strings under them.
    s.play_line(o.violins, MENU_GODS_B, 9, vel=0.74, players=3)
    s.play_line(o.flute, MENU_GODS_B, 9, vel=0.46)
    guitars(s, o.cel_pizz, ch[8:16], 9, 0.5)
    for bar in range(9, 17):
        frame_drum(s, d, bar, 0.4)
    harp_run(s, o.harp, 62.0, 2.0, 57, 88, 0.52, A_PHRYGIAN_DOM)
    d.swell(s, 64.0, 0.46, "Median")
    # III. The forgotten gods: the tune in the violins and horns, the cult's choir high, the gong.
    s.play_line(o.violins, MENU_GODS_A, 17, shift=12, vel=0.88, players=3)
    s.play_line(o.horns, MENU_GODS_A, 17, vel=0.62, players=3)
    s.play_line(o.trombones, MENU_GODS_A, 17, shift=-12, vel=0.4, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.44, lo=57, hi=76, count=4)
    pulse_low(s, o, ch[16:24], 17, 0.52)
    for bar in range(17, 25):
        frame_drum(s, d, bar, 0.56, busy=bar % 2 == 0)
    d.gong(s, 64.0, 0.4)
    # IV. Back to the lyre and the sea, round to the start.
    s.play_line(o.oboe, MENU_GODS_A, 25, vel=0.74)
    cult_chant(s, o.choir, ch[24:32], 25, 0.28)
    play_pad(s, o.cellos, ch[24:32], 25, 2, 40, 55, 0.3)
    d.bowed(s, 112.0, 0.36)
    return s


def hall(seconds=2.9, seed=5):
    """The room everything is played in: a big stone hall, bright for a moment, then dark."""
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    channels = []
    for side in range(2):
        noise = rng.normal(0.0, 1.0, n)
        low = lowp(noise, 450, 2) * np.exp(-t / 0.72)
        mid = band(noise, 450, 2400, 1) * np.exp(-t / 0.56)
        top = highp(noise, 2400, 2) * np.exp(-t / 0.24) * 0.5
        ir = low * 1.1 + mid + top
        ir *= np.minimum(1.0, t / 0.03)
        for k in range(14):
            at = int(rng.uniform(0.018, 0.11) * SR)
            ir[at] += rng.choice([-1.0, 1.0]) * rng.uniform(1.0, 3.5) * np.exp(-at / SR / 0.1)
        channels.append(ir)
    ir = np.stack(channels, axis=1)
    return ir / np.sqrt((ir ** 2).sum(axis=0).mean())


def mix(score):
    dry = np.zeros((LENGTH, 2), dtype=np.float64)
    send = np.zeros((LENGTH, 2), dtype=np.float64)
    report = []
    for folder, (bus, inst) in score.buses.items():
        x = bus.astype(np.float64)
        x = highp(x, 34.0, 2)
        left = min(1.0, 1.0 - inst.pan)
        right = min(1.0, 1.0 + inst.pan)
        x[:, 0] *= left
        x[:, 1] *= right
        dry += x * (1.0 - inst.send * 0.35)
        send += x * inst.send
        parts = np.array_split(x, 4)
        report.append((folder, [float(np.sqrt((p ** 2).mean())) for p in parts]))
    # The hall takes no deep bass, or everything turns to mud.
    send = highp(send, 110.0, 2)
    ir = hall()
    wet = np.zeros_like(send)
    for c in range(2):
        pad = np.zeros(LENGTH)
        m = min(LENGTH, len(ir))
        pad[:m] = ir[:m, c]
        # Circular, so the end of the loop rings on into its start.
        wet[:, c] = irfft(rfft(send[:, c], workers=2) * rfft(pad, workers=2), n=LENGTH, workers=2)
    out = dry + wet * 0.85
    # A touch of warmth from the instruments' middle, where a phone's speaker can play them.
    out = out + band(out, 500, 2600, 1) * 0.28
    return out, report


def limit(x, ceiling=0.93):
    """Keeps the loudest moments under the ceiling without changing anything else. Runs around the loop."""
    loud = np.abs(x).max(axis=1)
    need = np.minimum(1.0, ceiling / np.maximum(loud, 1e-6))
    # Hold each reduction a little, then let go slowly. Run twice so it works across the join.
    window = int(0.005 * SR)
    hold = minimum_filter1d(need, window * 2 + 1, mode="wrap")
    gain = uniform_filter1d(hold, window * 2 + 1, mode="wrap")
    gain = np.minimum(gain, hold)
    return x * gain[:, None]


def even_out(x, amount=0.5):
    """Lifts the quiet parts and lowers the loud ones, part of the way. An orchestra's full range would
    be lost under the game's sounds and a phone's small speaker."""
    power = (x ** 2).mean(axis=1)
    local = np.sqrt(uniform_filter1d(power, int(3.0 * SR), mode="wrap"))
    gain = (np.sqrt(power.mean()) / np.maximum(local, 1e-6)) ** amount
    return x * uniform_filter1d(gain, int(1.5 * SR), mode="wrap")[:, None]


def finish(score):
    x, report = mix(score)
    x = even_out(x)
    # Not too wide: on a phone both speakers are a hand's width apart.
    middle = x.mean(axis=1, keepdims=True)
    x = middle + (x - middle) * 0.7
    rms = float(np.sqrt((x ** 2).mean()))
    x = x * 10.0 ** (TARGET_RMS[score.name] / 20.0) / max(rms, 1e-9)
    print(score.name, "peak before limiting: %.2f, moments over the ceiling: %.2f%%" % (np.abs(x).max(), 100.0 * float((np.abs(x).max(axis=1) > 0.93).mean())))
    # The peaks are shaved, then the whole is set again, so the stem reaches its level.
    for _ in range(3):
        x = limit(x)
        rms = float(np.sqrt((x ** 2).mean()))
        x = x * 10.0 ** (TARGET_RMS[score.name] / 20.0) / max(rms, 1e-9)
    x = limit(x, 0.97)
    return x, report


def write(name, x):
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype(np.int16)
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, name + ".wav")
        with wave.open(path, "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "2.6", "-map_metadata", "-1", OUT + name + ".ogg"], check=True)


# --- Selvaria: Venadora's hunting forest -----------------------------------------------------------
# G minor, leaning on the hunt. A horn call (up the chord and back, the old hunting signal) opens the
# night far off and comes back as the hunt runs; the theme goes to the horn, then the violins. Under it,
# pizzicato footsteps creeping in the dark, an owl on the low flute, wind in a bowed cymbal. The hunt
# gallops: long, short, short, in the strings and the kettledrums. At dawn the theme turns to B flat
# major and the birds wake in the piccolo.

SELVA_CHORDS = ["Gm", "Gm", "Eb", "F", "Gm", "Cm", "D", "D",
    "Eb", "Bb", "F", "Gm", "Cm", "Gm", "Dsus", "D",
    "Gm", "Eb", "Bb", "F", "Gm", "Eb", "Cm", "D",
    "Eb", "F", "Gm", "Eb", "Cm", "Gm", "Dsus", "D"]

SELVA_DAWN_CHORDS = ["Bb", "F", "Gm", "Eb", "Bb", "Eb", "F", "F",
    "Gm", "Eb", "Bb", "F", "Eb", "Bb", "F", "F",
    "Bb", "F", "Gm", "Eb", "Bb", "Eb", "F", "F",
    "Bb", "F", "Gm", "Eb", "Bb", "Eb", "F", "F"]

SELVA_CALL = "D4:1 G4:.5 Bb4:.5 D5:2 | Bb4:1 D5:.5 Bb4:.5 G4:2"
SELVA_ECHO = "Eb4:1 G4:.5 Bb4:.5 Eb5:2 | C5:1 A4:.5 F4:.5 F4:2"
SELVA_A = "G4:2 D5:1.5 C5:.5 | Bb4:2 A4:1 G4:1 | G4:1.5 Bb4:.5 Eb5:2 | D5:2 C5:1 A4:1 | Bb4:1.5 A4:.5 G4:1 D4:1 | Eb4:2 G4:1 C5:1 | A4:1.5 Bb4:.5 F#4:2 | A4:4"
SELVA_A_LATE = "Bb4:1.5 A4:.5 G4:1 D4:1 | Eb4:2 G4:1 C5:1 | A4:1.5 Bb4:.5 F#4:2 | A4:4"  # its second half
SELVA_B = "Bb5:3 G5:1 | F5:2 D5:1 F5:1 | A5:3 F5:1 | G5:2 D5:2 | Eb5:3 G5:1 | D5:2 Bb4:1 D5:1 | G5:2 A5:1 G5:1 | F#5:2 D5:1 A4:1"
SELVA_B_SHORT = "Bb5:3 G5:1 | F5:2 D5:1 F5:1 | A5:3 F5:1 | G5:2 D5:2"
SELVA_CLOSING = "Eb5:2 G5:2 | D5:2 Bb4:1 D5:1 | G5:2 A5:1 G5:1 | F#5:2 D5:1 A4:1"
SELVA_DAWN_A = "Bb4:2 F5:1.5 Eb5:.5 | C5:2 A4:1 F4:1 | Bb4:1.5 D5:.5 G5:2 | G5:2 F5:1 Eb5:1 | D5:1.5 C5:.5 Bb4:1 F4:1 | G4:2 Bb4:1 Eb5:1 | C5:1.5 D5:.5 A4:2 | C5:4"
SELVA_DAWN_B = "D5:3 Bb4:1 | G5:2 Eb5:1 G5:1 | F5:3 D5:1 | C5:2 A4:2 | Bb4:2 Eb5:1 G5:1 | F5:2 D5:1 Bb4:1 | C5:2 F5:1 A5:1 | A5:4"
SELVA_DAWN_C = "F5:2 D5:2 | C5:3 A4:1 | D5:2 Bb4:1 G5:1 | G5:3 Bb5:1 | F5:2 D5:1 Bb4:1 | G5:2 Bb5:2 | A5:2 C6:1 A5:1 | F5:4"
G_MINOR = (7, 9, 10, 0, 2, 3, 5, 6)  # with F sharp, for a sweep over D


def footsteps(s, o, chords, first_bar, vel):
    """Something creeping through the undergrowth: a soft pizzicato on the root, two steps and a pause."""
    for i, ch in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        for at, a in ((0.0, 1.0), (1.0, 0.7), (2.5, 0.8)):
            s.note(o.cel_pizz, root_in(ch, 38), beat + at, 0.8, vel * a)


def owl(s, o, bar, vel):
    """An owl, far off in the trees: the low flute, a short note and a long falling one."""
    s.play_line(o.flute, "r:1 D5:.5 r:.5 D5:.75 Bb4:1.25", bar, vel=vel, swell=False)


def gallop(s, o, chords, first_bar, vel, violins=False):
    """The hunt at full stretch: long, short, short on every beat, the chord's root and fifth."""
    for i, ch in enumerate(chords):
        bar = first_bar + i
        r = root_in(ch, 50)
        fifth = (CHORDS[ch][2] - CHORDS[ch][0]) % 12
        for b in range(4):
            beat = (bar - 1) * 4.0 + b
            for at, a in ((0.0, 1.0), (0.5, 0.62), (0.75, 0.7)):
                m = r + (fifth if b % 2 == 1 and at == 0.0 else 0)
                s.note(o.vla_short, m, beat + at, 0.3, vel * a)
                s.note(o.cel_short, root_in(ch, 38), beat + at, 0.3, vel * a * 0.9)
                if violins:
                    s.note(o.vln_short, m + 12, beat + at, 0.3, vel * a * 0.85)
        s.note(o.bas_short, root_in(ch, 33), (bar - 1) * 4.0, 0.5, vel)
        s.note(o.bas_short, root_in(ch, 33), (bar - 1) * 4.0 + 2.0, 0.5, vel * 0.8)


def gallop_drums(s, d, ch, bar, vel):
    """The kettledrums at the gallop, the big drum on the strong beats."""
    beat = (bar - 1) * 4.0
    t = root_in(ch, 38)
    for b in range(4):
        for at, a in ((0.0, 1.0), (0.5, 0.5), (0.75, 0.6)):
            d.timp(s, t, beat + b + at, vel * a * (1.0 if b % 2 == 0 else 0.8))
    d.boom(s, beat, vel * 0.9)
    d.boom(s, beat + 2.0, vel * 0.7)


def birds(s, o, chords, first_bar, vel):
    """Morning birds in the piccolo: quick little calls at the top of each chord, never twice the same."""
    for i, ch in enumerate(chords):
        top = tones(ch, 84, 96)
        beat = (first_bar + i - 1) * 4.0
        start = 1.0 + (i % 3) * 0.5
        for k in range(3):
            s.note(o.piccolo, top[(i + k * 2) % len(top)], beat + start + k * 0.25, 0.22, vel * (0.9 - k * 0.15), dyn=False)


def compose_selva_night(o):
    s = Score("selva_night", 301)
    d = o.drums
    s.dynamics = [(1, 0.48), (8, 0.54), (9, 0.6), (16, 0.7), (17, 0.88), (24, 0.92), (25, 0.68), (29, 0.56), (32, 0.48), (33, 0.48)]
    ch = SELVA_CHORDS
    play_pad(s, o.cellos, ch, 1, 2, 40, 55, 0.32)
    s.note(o.basses, root_in(ch[0], 31), 0.0, 8.1, 0.4)
    for i, c in enumerate(ch):
        if i % 2 == 0:
            harp_bar(s, o.harp, c, i + 1, 0.5, up_only=i % 4 == 2)
    footsteps(s, o, ch[:8], 1, 0.42)
    for beat in (0.0, 48.0, 96.0):
        d.bowed(s, beat, 0.3)
    # I. Far off, a hunting horn, and its echo from across the forest; then the theme, on the horn.
    s.play_line(o.horns, SELVA_CALL, 1, vel=0.66, players=1)
    s.play_line(o.horns, SELVA_ECHO, 3, vel=0.42, players=1)
    s.play_line(o.horns, SELVA_A_LATE, 5, vel=0.72, players=1)
    owl(s, o, 4, 0.5)
    # II. The violins answer; voices far back, the pizzicato still creeping.
    s.play_line(o.violins, SELVA_B, 9, vel=0.58, players=2)
    s.play_line(o.oboe, "r:2 D5:1 Eb5:1 | F5:4", 11, vel=0.5)
    choir_chords(s, o.choir, ch[8:16], 9, 0.38)
    footsteps(s, o, ch[8:16], 9, 0.5)
    owl(s, o, 14, 0.46)
    d.roll(s, 38 + 12, 60.0, 4.0, 0.3, 0.85)
    d.swell(s, 64.0, 0.6, "Median")
    harp_run(s, o.harp, 62.0, 2.0, 55, 86, 0.55, G_MINOR)
    # III. The whole forest: the theme high in the violins, the horns under it, the drums.
    s.play_line(o.violins, SELVA_A, 17, shift=12, vel=0.96, players=3)
    s.play_line(o.violas, SELVA_A, 17, vel=0.72, players=2)
    s.play_line(o.horns, SELVA_A, 17, vel=0.62, players=3)
    for m, b, l in harmony_below(SELVA_A, 17, [None] * 16 + ch[16:24]):
        s.note(o.horns, m, b, l * 1.03, 0.5, legato=True)
    play_pad(s, o.trombones, ch[16:24], 17, 2, 43, 55, 0.58)
    choir_chords(s, o.choir, ch[16:24], 17, 0.86)
    pulse_low(s, o, ch[16:24], 17, 0.8)
    d.crash(s, 64.0, 0.5)
    for bar in range(17, 25):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.68)
        d.boom(s, (bar - 1) * 4.0, 0.55)
    # IV. The call again, nearer, and the closing; then the forest goes quiet.
    s.play_line(o.horns, SELVA_CALL, 25, vel=0.78, players=2)
    s.play_line(o.violins, SELVA_CLOSING, 29, vel=0.56, players=2)
    s.play_line(o.horns, SELVA_ECHO, 27, vel=0.36, players=1)
    footsteps(s, o, ch[24:32], 25, 0.44)
    owl(s, o, 31, 0.4)
    d.roll(s, 31 + 12, 124.0, 8.0, 0.28, 0.1)
    return s


def compose_selva_hunted(o):
    s = Score("selva_hunted", 302)
    d = o.drums
    s.dynamics = [(1, 0.84), (8, 0.88), (9, 0.88), (16, 0.94), (17, 1.0), (24, 1.0), (25, 0.9), (32, 0.96), (33, 0.84)]
    ch = SELVA_CHORDS
    gallop(s, o, ch[:8], 1, 0.74)
    gallop(s, o, ch[8:], 9, 0.84, violins=True)
    for i, c in enumerate(ch):
        gallop_drums(s, d, c, i + 1, 0.56)
    for bar in (8, 16, 24, 32):
        drum_fill(s, d, ch[bar - 1], bar, 0.8)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.62)
    # The call, blared every phrase, as the hunt closes in.
    for bar in (1, 9, 17, 25):
        s.play_line(o.horns, SELVA_CALL, bar, vel=0.92, players=3)
        s.play_line(o.trumpets, SELVA_CALL, bar, vel=0.62, players=1)
    s.play_line(o.trombones, SELVA_A, 1, shift=-12, vel=0.84, players=2)
    s.play_line(o.violins, SELVA_B, 9, vel=0.9, players=3)
    s.play_line(o.horns, SELVA_B, 11, shift=-12, vel=0.66, players=3)
    s.play_line(o.violins, SELVA_A, 17, shift=12, vel=1.0, players=3)
    s.play_line(o.trombones, SELVA_A, 17, shift=-12, vel=0.86, players=2)
    choir_chords(s, o.choir, ch[16:24], 17, 0.9)
    for i in range(24, 32):
        brass_stabs(s, o, ch[i], i + 1, 0.86)
    s.play_line(o.violins, SELVA_B_SHORT, 25, vel=0.9, players=3)
    s.play_line(o.violins, SELVA_CLOSING, 29, vel=0.88, players=3)
    s.play_line(o.horns, SELVA_CLOSING, 29, shift=-12, vel=0.86, players=3)
    choir_chords(s, o.choir, ch[24:32], 25, 0.66)
    return s


def compose_selva_dawn(o):
    s = Score("selva_dawn", 303)
    d = o.drums
    s.dynamics = [(1, 0.86), (16, 0.92), (17, 0.7), (24, 0.8), (25, 1.0), (33, 0.88)]
    ch = SELVA_DAWN_CHORDS
    low_strings(s, o, ch, 1, 0.74)
    play_pad(s, o.violas, ch, 1, 3, 57, 72, 0.6, players=2)
    for i, c in enumerate(ch):
        harp_bar(s, o.harp, c, i + 1, 0.7, up_only=i % 2 == 1)
    birds(s, o, ch, 1, 0.42)
    for bar in (1, 9, 17, 25):
        harp_run(s, o.harp, (bar - 1) * 4.0 - 2.0, 2.0, 55, 89, 0.58, (10, 0, 2, 3, 5, 7, 9))
        d.belltree(s, (bar - 1) * 4.0, 0.62)
    # The horn's call, once, in the major: the hunt called off.
    s.play_line(o.horns, "F4:1 Bb4:.5 D5:.5 F5:2 | D5:1 F5:.5 D5:.5 Bb4:2", 1, vel=0.7, players=2)
    s.play_line(o.violins, SELVA_DAWN_A, 1, shift=12, vel=0.88, players=3)
    s.play_line(o.flute, SELVA_DAWN_A, 1, shift=12, vel=0.58)
    play_pad(s, o.trombones, ch[:16], 1, 2, 46, 58, 0.52)
    s.play_line(o.violins, SELVA_DAWN_B, 9, vel=0.9, players=3)
    s.play_line(o.trumpets, SELVA_DAWN_B, 9, shift=-12, vel=0.72, players=2)
    choir_chords(s, o.choir, ch[8:16], 9, 0.62, lo=62, hi=79)
    for bar in list(range(1, 17)) + list(range(25, 33)):
        c = ch[bar - 1]
        d.timp(s, root_in(c, 38), (bar - 1) * 4.0, 0.6)
    # A breath of morning: the flute, the birds and the harp.
    s.play_line(o.flute, SELVA_DAWN_A, 17, shift=12, vel=0.62)
    play_pad(s, o.vln_trem, ch[16:24], 17, 3, 69, 84, 0.3)
    d.roll(s, 34 + 12, 92.0, 4.0, 0.3, 0.88)
    d.swell(s, 96.0, 0.6, "Median")
    # And the sun over the forest.
    s.play_line(o.violins, SELVA_DAWN_C, 25, vel=0.95, players=3)
    s.play_line(o.trumpets, SELVA_DAWN_C, 25, shift=-12, vel=0.84, players=2)
    s.play_line(o.horns, SELVA_DAWN_C, 25, shift=-24, vel=0.68, players=2)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 46, 58, 0.66)
    choir_chords(s, o.choir, ch[24:32], 25, 0.84, lo=62, hi=79)
    pulse_low(s, o, ch[24:32], 25, 0.7)
    return s


# --- Campanara: the battle for the bells ------------------------------------------------------------
# C minor, a battle: the snare and the timpani march, the brass hammer, the strings drive; and over
# everything the island's bells. Eight cast bells (synthesized from a cast bell's partials, the same
# bells the towers ring in the game, tools/make_campanara_audio.py) ring changes as bell-ringers do:
# rounds, then Plain Bob Major, one change to a bar, its order shifting every pull (only where the bells
# are alone: under the battle they toll the tune and mark the phrases, no more). Tuned to E-flat
# major (C minor's own notes), treble to tenor. Dawn turns it all to E-flat major: the Great Peal.

CAMP_CHORDS = ["Cm", "Ab", "Cm", "G", "Ab", "Bb", "G", "Cm",
    "Eb", "Cm", "Fm", "Eb", "Ab", "Cm", "G", "Cm",
    "Cm", "Ab", "Cm", "G", "Ab", "Bb", "G", "Cm",
    "Eb", "Cm", "Fm", "Eb", "Ab", "Cm", "G", "G"]
CAMP_DAWN_CHORDS = ["Eb", "Ab", "Eb", "Bb", "Cm", "Bb", "Bb", "Eb",
    "Ab", "Eb", "Bb", "Cm", "Ab", "Eb", "Bb", "Eb",
    "Eb", "Ab", "Eb", "Bb", "Cm", "Bb", "Bb", "Eb",
    "Ab", "Eb", "Bb", "Cm", "Ab", "Eb", "Bb", "Eb"]
CAMP_A = "C4:1.5 Eb4:.5 G4:2 | Ab4:1.5 G4:.5 F4:1 Eb4:1 | Eb4:1 F4:1 G4:1 C5:1 | B4:3 G4:1 | C5:1.5 D5:.5 Eb5:2 | D5:1 C5:1 Bb4:1 Ab4:1 | G4:1.5 F4:.5 D4:1 B3:1 | C4:4"
CAMP_B = "Eb5:3 D5:1 | C5:2 G4:2 | Ab4:3 Bb4:1 | G4:4 | Eb5:3 F5:1 | G5:2 Eb5:2 | F5:2 D5:1 B4:1 | C5:4"
CAMP_B_LATE = "Eb5:3 D5:1 | C5:2 G4:2 | Ab4:3 Bb4:1 | G4:2 Bb4:2 | C5:3 Eb5:1 | G5:2 Eb5:2 | D5:2 B4:1 D5:1 | G5:4"
CAMP_DAWN_A = "Eb4:1.5 G4:.5 Bb4:2 | C5:1.5 Bb4:.5 Ab4:2 | G4:1 Ab4:1 Bb4:1 Eb5:1 | D5:3 Bb4:1 | Eb5:1.5 F5:.5 G5:2 | F5:1 Eb5:1 D5:1 C5:1 | Bb4:1.5 Ab4:.5 G4:1 F4:1 | Eb4:4"
CAMP_DAWN_B = "C5:3 Bb4:1 | G4:2 Eb5:2 | D5:3 F5:1 | Eb5:4 | C5:3 Eb5:1 | G5:2 Bb5:2 | Ab5:2 F5:1 D5:1 | Eb5:4"
# The eight bells, treble to tenor: E-flat major down an octave and a note.
CAMP_BELLS = [pitch(n) for n in ("Eb5", "D5", "C5", "Bb4", "Ab4", "G4", "F4", "Eb4")]


class CastBells:
    """The island's bells, from the orchestra's real tubular bells (VSCO's four recordings, each taken
    to its note): struck, ringing away in a few seconds. They were once synthesized from a cast
    bell's partials, pure sines that hung on under one another and hummed like an organ under the
    whole battle (Mario, 21 Dec: "a constant background of notes like an organ, very awful"). The
    great bell is the low tubular bell with the gong under it. Each bell sits at its own place across
    the stereo, as in a tower."""

    TUBULAR = {"C4": 60, "G4": 67, "C5": 72, "F5": 77}

    def __init__(self):
        self.bus = Instrument("Campana/CastBells", 0.95, 0.0, 0.62, lead=0.0)
        self.great_bus = Instrument("Campana/GreatBell", 1.2, 0.0, 0.7, lead=0.0)
        self.cache = {}
        self.files = {}

    def _read(self, path):
        if path not in self.files:
            x = read_wav(path)
            self.files[path] = x.mean(axis=1) if x.ndim == 2 else x
        return self.files[path]

    def _bell(self, midi, seconds, decay):
        key = (midi, seconds, decay)
        if key not in self.cache:
            name = min(self.TUBULAR, key=lambda k: abs(self.TUBULAR[k] - midi))
            x = self._read(glob.glob(os.path.join(SAMPLES, "Percussion/TB_hit_%s_*.wav" % name))[0])
            ratio = 2.0 ** ((midi - self.TUBULAR[name]) / 12.0)
            n = int(min(len(x) / ratio - 2, seconds * SR))
            pos = np.arange(n) * ratio
            i = pos.astype(np.int32)
            f = (pos - i).astype(np.float32)
            y = x[i] * (1.0 - f) + x[i + 1] * f
            if midi < 55:
                # The great bell: the gong's shimmer under the low bell.
                g = self._read(os.path.join(SAMPLES, "Percussion/gongHit_p.wav"))[:n]
                y[:len(g)] += g / max(1e-5, np.abs(g).max()) * np.abs(y).max() * 0.45
            t = np.arange(n) / SR
            y = y * np.exp(-t * decay * 0.55)
            fade = min(n, int(0.35 * SR))
            y[-fade:] *= np.linspace(1.0, 0.0, fade)
            self.cache[key] = (y / max(1e-5, np.abs(y).max())).astype(np.float32)
        return self.cache[key]

    def strike(self, score, midi, beat, vel, pan=0.0, seconds=4.0, decay=1.0, great=False):
        x = self._bell(midi, seconds, decay)
        v = float(np.clip(vel * score.level(beat // 4 + 1), 0.0, 1.0))
        bus = self.great_bus if great else self.bus
        y = np.zeros((len(x), 2), dtype=np.float32)
        y[:, 0] = x * min(1.0, 1.0 - pan) * 0.5 * v * bus.level
        y[:, 1] = x * min(1.0, 1.0 + pan) * 0.5 * v * bus.level
        score._add(bus, y, beat * BEAT)


def plain_bob_major(leads):
    """Rows of eight bells (0 the treble): rounds, then Plain Bob Major for `leads` leads, each lead
    sixteen changes of plain hunting with a bob-dodge at the lead end."""
    row = list(range(8))
    rows = [row[:]]
    for lead in range(leads):
        for k in range(16):
            if k % 2 == 0:
                pairs = [(0, 1), (2, 3), (4, 5), (6, 7)]
            elif k == 15:
                pairs = [(2, 3), (4, 5), (6, 7)]  # the lead end: the treble leads, the rest dodge
            else:
                pairs = [(1, 2), (3, 4), (5, 6)]
            for a, b in pairs:
                row[a], row[b] = row[b], row[a]
            rows.append(row[:])
    return rows


def ring_changes(s, bells, rows, first_bar, bars, vel, spread=0.7):
    """One change a bar: the eight bells in the order of the row, on the eighths, the tenor heaviest."""
    for i in range(bars):
        row = rows[i % len(rows)]
        for k, bell in enumerate(row):
            beat = (first_bar + i - 1) * 4.0 + k * 0.5
            pan = (bell / 7.0 - 0.5) * spread
            weight = 0.75 + 0.25 * bell / 7.0
            bells.strike(s, CAMP_BELLS[bell], beat, vel * weight, pan, seconds=3.5, decay=1.1)


def great_bell(s, bells, midi, beat, vel):
    bells.strike(s, midi, beat, vel, 0.0, seconds=7.0, decay=0.5, great=True)


# Campanara's battle music runs faster and longer than the other sets (its three stems keep in step
# with each other): TEMPOS sets it while they are composed. Its bells carry the tune: the cast bells
# toll the hook and ring changes all through, the tubular bells double the theme, the great bell
# marks every phrase. Over them a full battle orchestra: driving strings, horns and trombones on the
# theme, trumpet fanfares, choir, taiko-like booms, field drums and timpani.
TEMPOS = {"campana": (104.0, 48)}

CAMPANA_CHORDS = (["Cm", "Cm", "Ab", "G"]                                      # 1-4 the bells call
    + ["Cm", "Ab", "Eb", "Bb", "Cm", "Ab", "G", "G"]                          # 5-12 the theme, horns
    + ["Cm", "Ab", "Eb", "Bb", "Fm", "Ab", "G", "G"]                          # 13-20 the theme, all brass
    + ["Ab", "Bb", "Eb", "Cm", "Ab", "Bb", "G", "G"]                          # 21-28 the answer, strings
    + ["Cm", "Ab", "Eb", "Bb", "Cm", "Ab", "G", "Cm"]                         # 29-36 everything
    + ["Cm", "Cm", "Ab", "Ab", "Fm", "Fm", "G", "G"]                          # 37-44 the bells alone, rising
    + ["Cm", "Ab", "G", "G"])                                                 # 45-48 round again
CAMPANA_DAWN_CHORDS = (["Eb", "Eb", "Ab", "Bb"]
    + ["Eb", "Ab", "Cm", "Bb", "Eb", "Ab", "Bb", "Bb"]
    + ["Eb", "Ab", "Cm", "Bb", "Fm", "Ab", "Bb", "Bb"]
    + ["Ab", "Bb", "Eb", "Cm", "Ab", "Bb", "Eb", "Eb"]
    + ["Eb", "Ab", "Cm", "Bb", "Eb", "Ab", "Bb", "Eb"]
    + ["Eb", "Eb", "Ab", "Ab", "Fm", "Fm", "Bb", "Bb"]
    + ["Eb", "Ab", "Bb", "Bb"])
# The hook the bells toll: a falling peal, answered.
CAMPANA_HOOK = "C5:1 G4:1 Ab4:1 Eb4:1 | C5:1 G4:1 Ab4:1 Eb4:1 | Eb5:1 C5:1 Ab4:1 Eb4:1 | D5:1 B4:1 G4:2"
CAMPANA_A = "C4:2 G4:2 | Ab4:1.5 G4:.5 F4:1 Eb4:1 | G4:2 Bb4:1 Eb5:1 | D5:3 Bb4:1 | C5:1.5 D5:.5 Eb5:2 | F5:1 Eb5:1 C5:1 Ab4:1 | G4:3 B4:1 | D5:4"
CAMPANA_A2 = "C4:2 G4:2 | Ab4:1.5 G4:.5 F4:1 Eb4:1 | G4:2 Bb4:1 Eb5:1 | D5:3 Bb4:1 | F5:1.5 Eb5:.5 C5:2 | Eb5:1 D5:1 C5:1 Ab4:1 | B4:2 D5:1 G5:1 | G5:4"
CAMPANA_B = "Eb5:3 C5:1 | D5:3 Bb4:1 | G5:2 F5:1 Eb5:1 | Eb5:2 C5:2 | Ab5:3 G5:1 | F5:2 D5:1 Bb4:1 | B4:2 D5:1 F5:1 | G5:4"
CAMPANA_FANFARE = "G4:.5 G4:.5 C5:1 G4:1 Eb5:1 | r:4"
CAMPANA_DAWN_HOOK = "Eb5:1 Bb4:1 C5:1 G4:1 | Eb5:1 Bb4:1 C5:1 G4:1 | G5:1 Eb5:1 C5:1 Ab4:1 | F5:1 D5:1 Bb4:2"
CAMPANA_DAWN_A = "Eb4:2 Bb4:2 | C5:1.5 Bb4:.5 Ab4:1 G4:1 | Bb4:2 C5:1 Eb5:1 | D5:3 Bb4:1 | Eb5:1.5 F5:.5 G5:2 | Ab5:1 G5:1 Eb5:1 C5:1 | Bb4:3 D5:1 | F5:4"
CAMPANA_DAWN_B = "C5:3 Ab4:1 | Bb4:3 F4:1 | G5:2 F5:1 Eb5:1 | Eb5:2 C5:2 | Ab5:3 G5:1 | F5:2 D5:1 Bb4:1 | Eb5:2 G5:1 Bb5:1 | Eb5:4"


def bell_line(s, bells, text, bar, shift=0, vel=0.8, seconds=3.2, spread=0.6):
    """A tune on the cast bells: each note struck, ringing on under the next."""
    for k, (midi, beat, beats) in enumerate(parse_line(text, bar, shift)):
        pan = ((midi % 8) / 7.0 - 0.5) * spread
        bells.strike(s, midi, beat, vel, pan, seconds=max(seconds, beats * BEAT + 1.5), decay=0.9)


def tubular_line(s, d, text, bar, shift=0, vel=0.7):
    """The same tune on the orchestra's tubular bells, which are real recordings."""
    for midi, beat, beats in parse_line(text, bar, shift):
        d.tubular(s, midi, beat, vel)


def battle_drums(s, d, ch, bar, vel, busy=False):
    """The battle's drums: booms on the beat and before it, the field drum, timpani on the root."""
    beat = (bar - 1) * 4.0
    for k, a in ({0: 1.0, 4: 0.6, 8: 0.9, 10: 0.55, 12: 0.75, 14: 0.6} if busy else {0: 1.0, 8: 0.85, 14: 0.5}).items():
        d.boom(s, beat + k * 0.25, vel * a)
    march_bar(s, d, bar, vel * 0.7, busy=busy)
    d.timp(s, root_in(ch, 38), beat, vel * 0.85)
    if busy:
        d.timp(s, root_in(ch, 38), beat + 2.0, vel * 0.6)


def campana_score(name, seed, o, chords, hook, theme_a, theme_a2, theme_b, fierce, dawn=False):
    """The Campanara stems share this shape (48 bars) and differ by how hard they drive: `fierce` 0 for
    the night, 1 when the player is hunted. The dawn stem is the same in the major."""
    s = Score(name, seed)
    d = o.drums
    b = o.cast_bells
    ch = chords
    f = fierce
    s.dynamics = [(1, 0.72 + 0.15 * f), (4, 0.82 + 0.1 * f), (5, 0.84 + 0.1 * f), (12, 0.88 + 0.08 * f), (13, 0.92 + 0.06 * f),
        (28, 0.94 + 0.04 * f), (29, 1.0), (36, 1.0), (37, 0.78 + 0.12 * f), (44, 0.94), (45, 0.86 + 0.08 * f), (49, 0.72 + 0.15 * f)]
    rows = plain_bob_major(3)
    great = pitch("Eb3") if dawn else pitch("C3")
    # 1-4: the bells call. The great bell on each bar, the hook tolled, a drone and a timpani roll.
    for bar in (1, 3):
        great_bell(s, b, great, (bar - 1) * 4.0, 0.95)
    bell_line(s, b, hook, 1, vel=0.95)
    low_strings(s, o, ch[:4], 1, 0.62 + 0.15 * f)
    d.roll(s, root_in(ch[3], 38), 12.0, 4.0, 0.25, 0.9)
    d.swell(s, 16.0, 0.8 + 0.1 * f)
    if f > 0:
        for bar in range(1, 5):
            battle_drums(s, d, ch[bar - 1], bar, 0.7, busy=True)
    # 5-20: the theme twice: horns first over the strings' drive, then all the brass with the choir.
    drive_strings(s, o, ch[4:20], 5, 0.58 + 0.25 * f, violins=f > 0)
    for bar in range(5, 21):
        battle_drums(s, d, ch[bar - 1], bar, 0.66 + 0.24 * f, busy=bar >= 13 or f > 0)
    s.play_line(o.horns, theme_a, 5, vel=0.86, players=3)
    s.play_line(o.trombones, theme_a, 5, shift=-12, vel=0.62, players=2)
    tubular_line(s, d, theme_a, 5, shift=12 if not dawn else 0, vel=0.62)
    s.play_line(o.trumpets, theme_a2, 13, shift=12, vel=0.9, players=2)
    s.play_line(o.horns, theme_a2, 13, vel=0.84, players=3)
    s.play_line(o.trombones, theme_a2, 13, shift=-12, vel=0.78, players=2)
    bell_line(s, b, theme_a2, 13, vel=0.62)
    for bar in (5, 13):
        great_bell(s, b, great, (bar - 1) * 4.0, 0.9)
        d.crash(s, (bar - 1) * 4.0, 0.6 + 0.2 * f)
    drum_fill(s, d, ch[11], 12, 0.8)
    d.snare_roll(s, 76.0, 4.0, 0.25, 0.95)
    # 21-28: the answer high on the strings, the brass stabbing, the bells in rounds.
    s.play_line(o.violins, theme_b, 21, vel=0.86, players=3)
    s.play_line(o.horns, theme_b, 21, shift=-12, vel=0.66, players=2)
    drive_strings(s, o, ch[20:28], 21, 0.62 + 0.22 * f)
    for bar in range(21, 29):
        brass_stabs(s, o, ch[bar - 1], bar, 0.62 + 0.25 * f)
        battle_drums(s, d, ch[bar - 1], bar, 0.7 + 0.22 * f, busy=True)
    for bar in (21, 25):
        ring_changes(s, b, [list(range(8))], bar, 1, 0.5 + 0.1 * f, spread=0.9)
    great_bell(s, b, great, 80.0, 0.9)
    d.snare_roll(s, 108.0, 4.0, 0.3, 1.0)
    drum_fill(s, d, ch[27], 28, 0.9)
    # 29-36: everything: the theme in octaves, choir, every bell, the great bell every bar.
    s.play_line(o.trumpets, theme_a, 29, shift=12, vel=0.98, players=2)
    s.play_line(o.violins, theme_a, 29, shift=12, vel=0.96, players=3)
    s.play_line(o.horns, theme_a, 29, vel=0.9, players=3)
    s.play_line(o.trombones, theme_a, 29, shift=-12, vel=0.86, players=2)
    s.play_line(o.cellos, theme_a, 29, shift=-12, vel=0.8, players=2)
    bell_line(s, b, theme_a, 29, vel=0.8)
    tubular_line(s, d, theme_a, 29, vel=0.75)
    drive_strings(s, o, ch[28:36], 29, 0.7 + 0.2 * f)
    for bar in range(29, 37):
        if bar % 4 == 1:
            great_bell(s, b, great, (bar - 1) * 4.0, 0.85)
        battle_drums(s, d, ch[bar - 1], bar, 0.82 + 0.18 * f, busy=True)
    for bar in (29, 33):
        d.crash(s, (bar - 1) * 4.0, 0.8)
        d.gong(s, (bar - 1) * 4.0, 0.5)
    # 37-44: the bells alone ring the changes over a pulse, the drums gathering again.
    ring_changes(s, b, rows[40:], 37, 8, 0.74 + 0.1 * f, spread=0.95)
    bell_line(s, b, hook, 37, vel=0.9)
    bell_line(s, b, hook, 41, shift=12 if not dawn else 0, vel=0.82)
    pulse_low(s, o, ch[36:44], 37, 0.62 + 0.2 * f)
    for bar in range(37, 45):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.5 + 0.06 * (bar - 37))
        if f > 0 or bar >= 41:
            battle_drums(s, d, ch[bar - 1], bar, 0.5 + 0.06 * (bar - 37) + 0.2 * f, busy=bar >= 43)
    s.play_line(o.vln_trem, "G4:16 | | | | Ab4:8 | | B4:8", 37, vel=0.5 + 0.2 * f, players=2)
    d.roll(s, root_in(ch[43], 38), 172.0, 4.0, 0.3, 1.0)
    # 45-48: round again: the fanfare, the hook, the drums on, into bar 1.
    for bar in (45, 47):
        s.play_line(o.trumpets, CAMPANA_FANFARE, bar, shift=0 if not dawn else 3, vel=0.92, players=2)
    bell_line(s, b, hook, 45, vel=0.92)
    drive_strings(s, o, ch[44:48], 45, 0.64 + 0.2 * f)
    for bar in range(45, 49):
        battle_drums(s, d, ch[bar - 1], bar, 0.74 + 0.2 * f, busy=True)
    great_bell(s, b, great, 176.0, 0.95)
    d.snare_roll(s, 188.0, 4.0, 0.3, 1.0)
    return s


def compose_campana_night(o):
    return campana_score("campana_night", 404, o, CAMPANA_CHORDS, CAMPANA_HOOK, CAMPANA_A, CAMPANA_A2, CAMPANA_B, 0.0)


def compose_campana_hunted(o):
    return campana_score("campana_hunted", 414, o, CAMPANA_CHORDS, CAMPANA_HOOK, CAMPANA_A, CAMPANA_A2, CAMPANA_B, 1.0)


def compose_campana_dawn(o):
    return campana_score("campana_dawn", 424, o, CAMPANA_DAWN_CHORDS, CAMPANA_DAWN_HOOK, CAMPANA_DAWN_A, CAMPANA_DAWN_A, CAMPANA_DAWN_B, 0.5, dawn=True)


def compose_menu_campanara(o):
    """The main menu over Campanara: the bell-founders' mountain at night, its airships out. The bells'
    hook on the harp and the tubular bells, the theme on the horns, the answer on the strings, the
    great bell under each phrase; then the bells alone, softly, round to the start. No drones."""
    s = Score("menu_campanara", 471)
    d = o.drums
    b = o.cast_bells
    ch = CAMPANA_CHORDS[4:36]
    s.dynamics = [(1, 0.5), (8, 0.6), (9, 0.64), (16, 0.74), (17, 0.86), (24, 0.92), (25, 0.62), (32, 0.5), (33, 0.5)]
    great = pitch("C3")
    # I. The island at night: the harp, the hook tolled on the bells, the cellos low and plucked.
    for bar in range(1, 9):
        harp_bar(s, o.harp, ch[bar - 1], bar, 0.5, up_only=bar % 2 == 1)
    bell_line(s, b, CAMPANA_HOOK, 1, vel=0.62, seconds=2.6)
    bell_line(s, b, CAMPANA_HOOK, 5, shift=12, vel=0.5, seconds=2.2)
    guitars(s, o.cel_pizz, ch[:8], 1, 0.42)
    great_bell(s, b, great, 0.0, 0.7)
    # II. The founders' theme on the horns, the strings plucking under it.
    s.play_line(o.horns, CAMPANA_A, 9, vel=0.7, players=3)
    s.play_line(o.flute, CAMPANA_A, 9, shift=12, vel=0.36)
    guitars(s, o.vln_pizz, ch[8:16], 9, 0.4)
    guitars(s, o.cel_pizz, ch[8:16], 9, 0.46)
    for bar in (9, 13):
        great_bell(s, b, great, (bar - 1) * 4.0, 0.66)
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.42)
    harp_run(s, o.harp, 62.0, 2.0, 55, 86, 0.46, (0, 2, 3, 5, 7, 8, 10))
    # III. The Armada: the answer high on the violins, the brass under it, the drums marching softly.
    s.play_line(o.violins, CAMPANA_B, 17, vel=0.8, players=3)
    s.play_line(o.horns, CAMPANA_B, 17, shift=-12, vel=0.56, players=2)
    tubular_line(s, d, CAMPANA_B, 17, vel=0.42)
    for bar in range(17, 25):
        harp_bar(s, o.harp, ch[bar - 1], bar, 0.4)
        d.boom(s, (bar - 1) * 4.0, 0.34)
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0 + 2.0, 0.3)
    for bar in (19, 23):
        s.play_line(o.trumpets, CAMPANA_FANFARE, bar, vel=0.5, players=2)
    d.crash(s, 64.0, 0.4)
    great_bell(s, b, great, 64.0, 0.8)
    # IV. The bells alone, rung softly in rounds and then changes, the harp under them, to the start.
    rows = plain_bob_major(1)
    ring_changes(s, b, rows, 25, 6, 0.36, spread=0.9)
    for bar in range(25, 33):
        harp_bar(s, o.harp, ch[bar - 1], bar, 0.42, up_only=True)
    bell_line(s, b, CAMPANA_HOOK, 29, vel=0.5, seconds=2.4)
    great_bell(s, b, great, 112.0, 0.6)
    return s


# --- Astravale: a conquest from the air (docs/ASTRAVALE.md). By day, and in arms: a marching song of the
# fleet, quicker and longer than the night maps' music, in B minor and out into D. The tune is the brass's and
# the drums never let go of it; a hornpipe for the piccolo and the fiddle in the middle. No choir, no harp
# and no bells: those belong to the Mists and to Campanara.
TEMPOS["astra"] = (132.0, 48)
CHORDS["F#"] = (6, 10, 1)
ASTRA_CHORDS = (["Bm", "Bm", "G", "A"]                       # 1-4 the call
    + ["Bm", "Bm", "G", "A", "Bm", "D", "G", "F#"]           # 5-12 the song
    + ["D", "A", "Bm", "G", "D", "A", "G", "A"]              # 13-20 the open sky
    + ["Bm", "G", "D", "A", "Bm", "G", "Em", "F#"]           # 21-28 the song, climbing
    + ["D", "G", "D", "A", "Bm", "G", "F#", "F#"]            # 29-36 the hornpipe
    + ["Bm", "Bm", "G", "A", "Bm", "D", "G", "F#"]           # 37-44 all of it
    + ["Em", "G", "F#", "F#"])                               # 45-48 and round
ASTRA_CALL = "B3:.75 B3:.25 F#4:1 B4:2 | C#5:.5 D5:.5 C#5:.5 A4:.5 F#4:2 | G4:.75 G4:.25 B4:1 D5:2 | C#5:.5 B4:.5 A4:.5 B4:.5 C#5:2"
ASTRA_SONG = ("B4:1.5 F#4:.5 B4:1 C#5:1 | D5:1.5 C#5:.5 B4:2 | D5:1.5 B4:.5 G4:1 B4:1 | C#5:1 D5:1 E5:2 | "
    "F#5:1.5 E5:.5 D5:1 C#5:1 | D5:1 A4:1 F#5:2 | G5:1.5 F#5:.5 E5:1 D5:1 | C#5:1 A#4:1 F#4:2")
ASTRA_SKY = ("A5:3 F#5:1 | E5:1.5 C#5:.5 A4:2 | D5:1.5 E5:.5 F#5:2 | B5:1 A5:1 G5:1 D5:1 | "
    "A5:2 F#5:1 D5:1 | E5:1 A5:1 C#6:2 | B5:1.5 A5:.5 G5:1 F#5:1 | E5:4")
ASTRA_CLIMB = ("B4:1.5 F#4:.5 B4:1 C#5:1 | D5:1.5 C#5:.5 B4:1 G4:1 | A4:1.5 D5:.5 F#5:2 | E5:1 C#5:1 A4:2 | "
    "B4:1 D5:1 F#5:1 B5:1 | B5:1.5 A5:.5 G5:2 | G5:1 F#5:1 E5:1 G5:1 | F#5:2 A#4:1 C#5:1")
ASTRA_PIPE = ("D5:.5 F#5:.5 A5:.5 F#5:.5 D5:.5 E5:.5 F#5:1 | G5:.5 F#5:.5 E5:.5 D5:.5 B4:1 D5:1 | A4:.5 D5:.5 F#5:.5 A5:.5 F#5:1 D5:1 | E5:.5 C#5:.5 A4:.5 C#5:.5 E5:2 | "
    "F#5:.5 E5:.5 D5:.5 C#5:.5 B4:1 F#5:1 | G5:.5 A5:.5 B5:.5 A5:.5 G5:1 D5:1 | C#5:1 F#5:1 A#5:1 C#6:1 | F#5:1 C#5:1 A#4:1 F#4:1")


def deck_drums(s, d, ch, bar, vel, hard):
    """The side drum of a ship's band in a quick march: two bars that answer each other, with a roll into every
    eighth; under fire the big drum and the timpani come in on the off beats."""
    beat = (bar - 1) * 4.0
    odd = bar % 2 == 1
    hits = {0: 1.0, 3: 0.5, 4: 0.75, 6: 0.55, 7: 0.5, 8: 0.95, 10: 0.5, 12: 0.8, 14: 0.55, 15: 0.5} if odd else {0: 1.0, 2: 0.5, 3: 0.55, 4: 0.8, 8: 0.95, 9: 0.45, 10: 0.55, 11: 0.5, 12: 0.85, 13: 0.5, 14: 0.6, 15: 0.65}
    for k, a in hits.items():
        d.snare(s, beat + k * 0.25, vel * a * (0.9 if hard else 0.7))
    if bar % 8 == 4:
        d.snare_roll(s, beat + 2.0, 2.0, vel * 0.3, vel * 0.85)
    d.boom(s, beat, vel)
    d.boom(s, beat + 2.0, vel * 0.7)
    if hard:
        d.boom(s, beat + 1.5, vel * 0.7)
        d.boom(s, beat + 3.5, vel * 0.66)
        for k, a in ((0, 0.95), (1.5, 0.7), (2.0, 0.8), (3.0, 0.62), (3.5, 0.7)):
            d.timp(s, root_in(ch, 38), beat + k, vel * a)


def oom_pah(s, o, chords, first_bar, vel):
    """Low, high, low, high: basses and cellos plucked on the beat, the violas and second fiddles off it."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        root = root_in(c, 38)
        fifth = root + 7 if root + 7 <= 50 else root - 5
        for k in range(4):
            s.note(o.cel_pizz, root if k % 2 == 0 else fifth, beat + k, 0.5, vel * (1.0 if k == 0 else 0.8))
            s.note(o.bas_short, root_in(c, 33), beat + k, 0.4, vel * (0.7 if k % 2 == 0 else 0.3))
            for m in tones(c, 57, 70)[:3]:
                s.note(o.vln_pizz, m, beat + k + 0.5, 0.4, vel * 0.62)


def astra_score(name, seed, o, fierce, dawn=False):
    """The three stems share this shape and differ by how hard they fight: `fierce` 0 while nobody is near, 1
    hunted. The dawn stem is the fleet home: slower to burn, all the brass, and a last phrase that ends in D."""
    s = Score(name, seed)
    d = o.drums
    hard = fierce > 0.5
    if hard:
        s.dynamics = [(1, 0.9), (4, 0.94), (5, 0.9), (12, 0.96), (13, 1.0), (20, 0.98), (21, 0.94), (28, 1.0), (29, 0.88), (36, 0.98), (37, 1.0), (48, 0.94), (49, 0.9)]
    else:
        s.dynamics = [(1, 0.7), (4, 0.74), (5, 0.7), (12, 0.78), (13, 0.86), (20, 0.84), (21, 0.76), (28, 0.86), (29, 0.66), (36, 0.76), (37, 0.92), (44, 0.94), (48, 0.72), (49, 0.7)]
    ch = list(ASTRA_CHORDS)
    if dawn:
        ch[44:] = ["G", "A", "D", "D"]
    if hard:
        drive_strings(s, o, ch, 1, 0.8, violins=True)
        pulse_low(s, o, ch, 1, 0.7)
    else:
        oom_pah(s, o, ch, 1, 0.6)
    for i, c in enumerate(ch):
        deck_drums(s, d, c, i + 1, 0.84 if hard else 0.52, hard)
    for bar in (5, 13, 21, 29, 37):
        d.crash(s, (bar - 1) * 4.0, 0.62 if hard else 0.36)
    for bar in (4, 12, 20, 28, 36, 44):
        if hard:
            drum_fill(s, d, ch[bar - 1], bar, 0.85)
        else:
            d.swell(s, bar * 4.0, 0.36, "Short")
    # 1-4. The call: trombones and horns, and the trumpets an octave up on its second half.
    s.play_line(o.horns, ASTRA_CALL, 1, vel=0.84 if hard else 0.7, players=3)
    s.play_line(o.trombones, ASTRA_CALL, 1, shift=-12, vel=0.74 if hard else 0.5, players=2)
    # 5-12. The song. Horns alone when it is quiet; hunted, trombones under them.
    s.play_line(o.horns, ASTRA_SONG, 5, vel=0.88 if hard else 0.76, players=3)
    s.play_line(o.bassoon, ASTRA_SONG, 5, shift=-12, vel=0.5)
    if hard:
        s.play_line(o.trombones, ASTRA_SONG, 5, shift=-12, vel=0.74, players=2)
        for bar in (6, 8, 10, 12):
            brass_stabs(s, o, ch[bar - 1], bar, 0.5)
    # 13-20. The open sky: violins and trumpets, the horns answering a sixth below.
    s.play_line(o.violins, ASTRA_SKY, 13, vel=0.96 if hard else 0.84, players=3)
    s.play_line(o.trumpets, ASTRA_SKY, 13, vel=0.74 if hard else 0.5, players=2)
    s.play_line(o.piccolo, ASTRA_SKY, 13, shift=12, vel=0.4)
    play_pad(s, o.horns, ch[12:20], 13, 3, 54, 68, 0.54 if hard else 0.42)
    # 21-28. The song climbing, on the trumpets, the low strings and trombones walking up after it.
    s.play_line(o.trumpets, ASTRA_CLIMB, 21, vel=0.82 if hard else 0.62, players=2)
    s.play_line(o.violas, ASTRA_CLIMB, 21, vel=0.7, players=2)
    low_strings(s, o, ch[20:28], 21, 0.62)
    if hard:
        s.play_line(o.trombones, ASTRA_CLIMB, 21, shift=-12, vel=0.76, players=2)
    # 29-36. The hornpipe, piccolo and fiddle, the horns calling across it.
    s.play_line(o.piccolo, ASTRA_PIPE, 29, shift=12, vel=0.62, swell=False)
    s.play_line(o.solo_violin, ASTRA_PIPE, 29, vel=0.9, swell=False)
    s.play_line(o.flute, ASTRA_PIPE, 29, vel=0.5, swell=False)
    if hard:
        s.play_line(o.trombones, "D3:2 F#3:2 | G3:2 B3:2 | A3:2 F#3:2 | E3:2 A3:2 | B3:2 F#3:2 | G3:2 B3:2 | A#3:2 C#4:2 | F#3:4", 29, vel=0.86, players=3)
    # 37-44. All of it: the song in every octave.
    s.play_line(o.trumpets, ASTRA_SONG, 37, vel=0.86 if hard else 0.66, players=2)
    s.play_line(o.violins, ASTRA_SONG, 37, shift=12, vel=0.98 if hard else 0.86, players=3)
    s.play_line(o.horns, ASTRA_SONG, 37, vel=0.88 if hard else 0.74, players=3)
    s.play_line(o.trombones, ASTRA_SONG, 37, shift=-12, vel=0.66 if hard else 0.56, players=2)
    # 45-48. Round again; or, with the land taken, home.
    if dawn:
        end = "B4:1 D5:1 G5:2 | A5:1.5 G5:.5 E5:1 C#5:1 | D5:1 F#5:1 A5:2 | D6:3 r:1"
        for inst, shift, vel, players in ((o.violins, 0, 0.94, 3), (o.trumpets, -12, 0.74, 2), (o.horns, -12, 0.8, 3), (o.trombones, -24, 0.66, 2)):
            s.play_line(inst, end, 45, shift=shift, vel=vel, players=players)
        d.crash(s, 46 * 4.0, 0.7)
    else:
        end = "E4:1 G4:1 B4:2 | D5:1 B4:1 G4:2 | F#4:1 A#4:1 C#5:1 E5:1 | F#5:2 F#4:2"
        s.play_line(o.horns, end, 45, vel=0.84 if hard else 0.66, players=3)
        s.play_line(o.cellos, end, 45, shift=-12, vel=0.7, players=2)
        if hard:
            s.play_line(o.trumpets, end, 45, vel=0.7, players=2)
            for bar in (47, 48):
                brass_stabs(s, o, "F#", bar, 0.8)
    return s


def compose_astra_night(o):
    return astra_score("astra_night", 911, o, 0.0)


def compose_astra_hunted(o):
    return astra_score("astra_hunted", 912, o, 1.0)


def compose_astra_dawn(o):
    return astra_score("astra_dawn", 913, o, 0.4, dawn=True)


# --- The title of Times of Conquest: the fleet's march as an overture, at half its pace. It begins with one horn
# over an empty sky, and the whole Navy has joined by the end.
TEMPOS["conquest"] = (92.0, 36)


def compose_conquest_title(o):
    s = Score("conquest_title", 921)
    d = o.drums
    ch = ASTRA_CHORDS[:28] + ASTRA_CHORDS[36:44]
    s.dynamics = [(1, 0.5), (4, 0.58), (5, 0.62), (12, 0.74), (13, 0.84), (20, 0.9), (21, 0.8), (28, 1.0), (29, 1.0), (34, 0.98), (36, 0.6), (37, 0.5)]
    # 1-4. The empty sky: the violas and cellos holding, one horn calling, another answering from far off.
    play_pad(s, o.violas, ch[:12], 1, 3, 52, 68, 0.42, players=2)
    low_strings(s, o, ch[:12], 1, 0.44)
    s.play_line(o.horns, ASTRA_CALL, 1, vel=0.66)
    s.play_line(o.flute, ASTRA_CALL, 1, shift=12, vel=0.3)
    for bar in (1, 3):
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0, 0.36)
    # 5-12. The song on the horns, the cellos singing under it, a slow drum far below.
    s.play_line(o.horns, ASTRA_SONG, 5, vel=0.74, players=3)
    s.play_line(o.cellos, ASTRA_SONG, 5, shift=-12, vel=0.62, players=2)
    for bar in range(5, 13):
        d.boom(s, (bar - 1) * 4.0, 0.3)
        d.timp(s, root_in(ch[bar - 1], 38), (bar - 1) * 4.0 + 2.5, 0.28)
    d.swell(s, 48.0, 0.5)
    # 13-20. The clouds open: the violins over the top of everything, the brass spread wide under them.
    d.crash(s, 48.0, 0.55)
    s.play_line(o.violins, ASTRA_SKY, 13, vel=0.92, players=3)
    s.play_line(o.violas, ASTRA_SKY, 13, shift=-12, vel=0.7, players=2)
    s.play_line(o.piccolo, ASTRA_SKY, 13, shift=12, vel=0.3)
    play_pad(s, o.horns, ch[12:20], 13, 3, 54, 68, 0.56, players=2)
    low_strings(s, o, ch[12:20], 13, 0.7)
    for bar in range(13, 21):
        beat = (bar - 1) * 4.0
        d.boom(s, beat, 0.62)
        d.boom(s, beat + 2.5, 0.42)
        for k, a in ((0, 0.6), (1.5, 0.36), (2.0, 0.44), (3.5, 0.4)):
            d.timp(s, root_in(ch[bar - 1], 38), beat + k, a)
    # 21-28. Under way: the strings begin to drive, the trumpets climb, the ship's drum comes in and grows.
    drive_strings(s, o, ch[20:36], 21, 0.62, violins=False)
    s.play_line(o.trumpets, ASTRA_CLIMB, 21, vel=0.68, players=2)
    s.play_line(o.horns, ASTRA_CLIMB, 21, vel=0.66, players=3)
    for bar in range(21, 29):
        deck_drums(s, d, ch[bar - 1], bar, 0.4 + (bar - 21) * 0.05, bar >= 25)
    drum_fill(s, d, ch[27], 28, 0.85)
    d.swell(s, 112.0, 0.7)
    # 29-36. All of them: the song in every octave, and then the horn alone again, which is the beginning.
    d.crash(s, 112.0, 0.8)
    d.crash(s, 128.0, 0.6)
    s.play_line(o.violins, ASTRA_SONG, 29, shift=12, vel=0.98, players=3)
    s.play_line(o.trumpets, ASTRA_SONG, 29, vel=0.84, players=2)
    s.play_line(o.horns, ASTRA_SONG, 29, vel=0.86, players=3)
    s.play_line(o.trombones, ASTRA_SONG, 29, shift=-12, vel=0.8, players=2)
    low_strings(s, o, ch[28:36], 29, 0.8)
    for bar in range(29, 36):
        deck_drums(s, d, ch[bar - 1], bar, 0.86, True)
    d.timp(s, root_in(ch[35], 38), 140.0, 0.7)
    return s


# --- Gelmar: a fort on the ice, and four armies under it (docs/GELMAR.md). E minor, slow and square, the pace of men
# marching on something that may not hold. Over it one figure that never stops, the ice's: the glockenspiel and the
# plucked violins, four notes going round. The tune is the horns', and it is a lament for whoever is coming.
TEMPOS["gelmar"] = (96.0, 36)
GELMAR_CHORDS = (["Em", "Em", "C", "D", "Em", "G", "Am", "B"]          # 1-8 the ice, and the first of them
    + ["Em", "D", "C", "G", "Am", "Em", "C", "B"]                       # 9-16 the march
    + ["G", "D", "Em", "C", "G", "D", "Am", "B"]                        # 17-24 what they came for
    + ["Em", "C", "G", "D", "Em", "C", "Am", "B"]                       # 25-32 all of them
    + ["Em", "C", "Am", "B"])                                            # 33-36 the ice again
GELMAR_LAMENT = "E4:2 G4:1 F#4:1 | E4:2 B3:2 | C4:1.5 D4:.5 E4:1 G4:1 | F#4:4 | G4:2 F#4:1 E4:1 | D4:1 B3:1 D4:1 G4:1 | A4:1.5 G4:.5 E4:1 C4:1 | D#4:2 F#4:2"
GELMAR_MARCH = "B4:1.5 E4:.5 G4:1 B4:1 | A4:1 F#4:1 D4:2 | E4:1 G4:1 C5:1.5 B4:.5 | B4:2 D5:2 | C5:1.5 B4:.5 A4:1 E4:1 | G4:1 F#4:1 E4:2 | E5:1.5 D5:.5 C5:1 G4:1 | F#4:2 B4:2"
GELMAR_SEA = "D5:2 B4:1 G4:1 | A4:1.5 B4:.5 F#4:2 | G4:1 B4:1 E5:2 | E5:1 D5:1 C5:1 G4:1 | D5:1.5 E5:.5 G5:2 | F#5:1 D5:1 A4:2 | C5:1 E5:1 A5:1.5 G5:.5 | F#5:2 D#5:2"


def ice_figure(s, o, chords, first_bar, vel, both=True):
    """Four notes going round over every bar, each a little late, as ice ticks."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        high = tones(c, 76, 90)[:4]
        order = [0, 2, 1, 3] if i % 2 == 0 else [3, 1, 2, 0]
        for k in range(8):
            m = high[order[k % 4] % len(high)]
            s.note(o.glock, m, beat + k * 0.5, 0.5, vel * (0.9 if k % 4 == 0 else 0.55))
            if both and k % 2 == 1:
                s.note(o.vln_pizz, m - 12, beat + k * 0.5, 0.4, vel * 0.8)


def ice_drums(s, d, ch, bar, vel, hard):
    """A drum on a sledge: one, and the and of two, and four; under fire the timpani walk with it."""
    beat = (bar - 1) * 4.0
    for k, a in ((0.0, 1.0), (1.5, 0.6), (3.0, 0.72)):
        d.boom(s, beat + k, vel * a)
        d.timp(s, root_in(ch, 38), beat + k, vel * a * 0.8)
    if hard:
        for k in range(16):
            d.snare(s, beat + k * 0.25, vel * (0.85 if k % 4 == 0 else 0.3 + 0.2 * (k % 3 == 0)))
        for k in (0.75, 2.0, 2.5, 3.5):
            d.timp(s, root_in(ch, 38), beat + k, vel * 0.62)


def gelmar_score(name, seed, o, fierce, dawn=False):
    s = Score(name, seed)
    d = o.drums
    hard = fierce > 0.5
    s.dynamics = [(1, 0.86), (8, 0.92), (9, 0.94), (16, 1.0), (17, 0.96), (24, 1.0), (25, 1.0), (32, 1.0), (33, 0.86), (36, 0.86)] if hard else [(1, 0.6), (8, 0.68), (9, 0.74), (16, 0.8), (17, 0.84), (24, 0.9), (25, 0.94), (32, 0.9), (33, 0.62), (36, 0.6)]
    ch = list(GELMAR_CHORDS)
    if dawn:
        ch[24:] = ["G", "C", "G", "D", "Em", "C", "D", "D", "G", "C", "D", "G"]
    ice_figure(s, o, ch, 1, 0.5 if hard else 0.62)
    if hard:
        drive_strings(s, o, ch, 1, 0.78)
        pulse_low(s, o, ch, 1, 0.7)
    else:
        play_pad(s, o.violas, ch, 1, 3, 50, 66, 0.5, players=2)
        low_strings(s, o, ch, 1, 0.5)
    for i, c in enumerate(ch):
        bar = i + 1
        if hard or bar >= 9 or bar % 2 == 1:
            ice_drums(s, d, c, bar, 0.86 if hard else 0.34 + 0.12 * (bar >= 17), hard)
    for bar in (9, 17, 25):
        d.crash(s, (bar - 1) * 4.0, 0.7 if hard else 0.34)
        if hard:
            drum_fill(s, d, ch[bar - 2], bar - 1, 0.85)
        else:
            d.swell(s, (bar - 1) * 4.0, 0.36, "Short")
    # The lament: one horn, a bassoon under it; hunted, all of them and the trombones.
    s.play_line(o.horns, GELMAR_LAMENT, 1, vel=0.86 if hard else 0.72, players=3 if hard else 1)
    s.play_line(o.bassoon, GELMAR_LAMENT, 1, shift=-12, vel=0.5)
    # The march.
    s.play_line(o.trombones, GELMAR_MARCH, 9, shift=-12, vel=0.84 if hard else 0.6, players=2)
    s.play_line(o.horns, GELMAR_MARCH, 9, vel=0.84 if hard else 0.62, players=2)
    if hard:
        for bar in (10, 12, 14, 16):
            brass_stabs(s, o, ch[bar - 1], bar, 0.62)
    # What they came for: a sea nobody had taken. Violins over the brass.
    s.play_line(o.violins, GELMAR_SEA, 17, vel=0.94 if hard else 0.84, players=3)
    s.play_line(o.cellos, GELMAR_SEA, 17, shift=-12, vel=0.7, players=2)
    play_pad(s, o.horns, ch[16:24], 17, 3, 52, 67, 0.54 if hard else 0.44)
    if hard:
        s.play_line(o.trumpets, GELMAR_SEA, 17, shift=-12, vel=0.62, players=2)
    if dawn:
        end = "B4:1 D5:1 G5:2 | E5:1.5 D5:.5 C5:2 | D5:1 G5:1 B5:2 | A5:4 | G5:1.5 F#5:.5 E5:1 B4:1 | C5:1 E5:1 G5:2 | A5:1 F#5:1 D5:2 | A4:1 D5:1 F#5:2 | G5:2 D5:1 B4:1 | C5:1 E5:1 G5:2 | F#5:1 A5:1 D6:2 | G5:4"
        s.play_line(o.violins, end, 25, vel=0.94, players=3)
        s.play_line(o.horns, end, 25, shift=-12, vel=0.82, players=3)
        s.play_line(o.flute, end, 25, shift=12, vel=0.4)
        d.crash(s, 34 * 4.0, 0.5)
        return s
    # All of them at once: the march on the brass and the lament over the top of it.
    s.play_line(o.violins, GELMAR_LAMENT, 25, shift=12, vel=0.98 if hard else 0.8, players=3)
    s.play_line(o.trumpets, GELMAR_LAMENT, 25, shift=12, vel=0.7 if hard else 0.4, players=2)
    s.play_line(o.horns, "E4:2 B3:2 | C4:1 E4:1 G4:2 | B3:1 D4:1 G4:2 | F#4:1.5 E4:.5 D4:2 | E4:2 G4:2 | E4:1 G4:1 C5:2 | A4:1 G4:1 E4:2 | F#4:2 D#4:2", 25, vel=0.84 if hard else 0.62, players=3)
    s.play_line(o.trombones, "E3:2 G3:2 | C3:2 E3:2 | G3:2 B3:2 | D3:2 F#3:2 | E3:2 B3:2 | C3:2 G3:2 | A3:2 E3:2 | B3:4", 25, vel=0.8 if hard else 0.5, players=2)
    # And the ice alone, going round to the start.
    s.play_line(o.horns, "E4:3 F#4:1 | G4:4 | E4:2 C4:2 | B3:4", 33, vel=0.7 if hard else 0.5)
    return s


def compose_gelmar_night(o):
    return gelmar_score("gelmar_night", 1201, o, 0.0)


def compose_gelmar_hunted(o):
    return gelmar_score("gelmar_hunted", 1202, o, 1.0)


def compose_gelmar_dawn(o):
    return gelmar_score("gelmar_dawn", 1203, o, 0.4, dawn=True)


# --- Alhora: a city in two times (docs/ALHORA.md). D with a low second and a high third, the mode of the old south, in
# three and three and two. A song everybody in the city knew: whole on the fiddle and the oboe where the city lives, and
# elsewhere only pieces of it, on the harp, with a water clock dropping under them.
TEMPOS["alhora"] = (100.0, 40)
CHORDS["Ebm"] = (3, 6, 10)
ALHORA_CHORDS = (["D", "D", "Eb", "D", "D", "Gm", "Eb", "D"]            # 1-8 the clock
    + ["D", "Eb", "D", "Gm", "Cm", "Eb", "Gm", "D"]                      # 9-16 the song
    + ["Gm", "Cm", "F", "Bb", "Gm", "Cm", "Eb", "D"]                     # 17-24 the Queen's
    + ["D", "Eb", "D", "Gm", "Cm", "Eb", "D", "D"]                       # 25-32 the song again
    + ["Gm", "Gm", "Eb", "D", "Cm", "Gm", "Eb", "D"])                    # 33-40 the water
ALHORA_SONG = ("A4:1.5 Bb4:.5 A4:1 G4:1 | G4:.5 F#4:.5 Eb4:1 G4:2 | F#4:1 A4:1 D5:1.5 C5:.5 | Bb4:1 A4:.5 G4:.5 Bb4:2 | "
    "C5:1.5 D5:.5 Eb5:1 D5:1 | C5:.5 Bb4:.5 G4:1 Bb4:2 | A4:1 G4:.5 F#4:.5 G4:1 Bb4:1 | A4:4")
ALHORA_QUEEN = ("D5:3 Bb4:1 | C5:1.5 D5:.5 Eb5:2 | F5:2 Eb5:1 C5:1 | D5:4 | G5:2 F5:1 D5:1 | Eb5:1.5 D5:.5 C5:1 G4:1 | Bb4:1 G4:1 Eb5:1 C5:1 | D5:2 F#4:2")
ALHORA_DROPS = ("D5:3 r:1 | r:2 A4:2 | G4:1 r:3 | F#4:3 r:1 | r:4 | Bb4:2 r:2 | r:1 G4:1 r:2 | A4:4")


def water_clock(s, o, chords, first_bar, vel):
    """A drop into a basin: two notes, never on the beat one waits for."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        high = tones(c, 74, 90)
        for k, at in enumerate((0.0, 1.5, 3.0)):
            s.note(o.glock, high[(i + k) % len(high)], beat + at, 0.6, vel * (0.9 if k == 0 else 0.55))
        s.note(o.harp, root_in(c, 50), beat, 1.8, vel * 0.8)


def hands(s, d, bar, vel, busy):
    """Clapping, in the threes: the side drum's rim standing for hands, and the frame drum under them."""
    beat = (bar - 1) * 4.0
    frame_drum(s, d, bar, vel, busy)
    for k in ((0.75, 1.5, 2.25, 3.0, 3.75) if busy else (1.5, 3.0)):
        d.snare(s, beat + k, vel * 0.4)


def alhora_score(name, seed, o, fierce, dawn=False):
    s = Score(name, seed)
    d = o.drums
    hard = fierce > 0.5
    s.dynamics = [(1, 0.84), (8, 0.92), (9, 0.96), (16, 1.0), (17, 0.94), (24, 1.0), (25, 1.0), (32, 1.0), (33, 0.88), (40, 0.86)] if hard else [(1, 0.56), (8, 0.62), (9, 0.74), (16, 0.82), (17, 0.82), (24, 0.9), (25, 0.88), (32, 0.86), (33, 0.62), (40, 0.56)]
    ch = list(ALHORA_CHORDS)
    if dawn:
        ch[24:] = ["D", "Eb", "D", "Gm", "Cm", "Bb", "A", "D", "D", "G", "D", "A", "G", "D", "A", "D"]
    water_clock(s, o, ch, 1, 0.44 if hard else 0.62)
    if hard:
        drive_strings(s, o, ch, 1, 0.76)
        pulse_low(s, o, ch, 1, 0.66)
        guitars(s, o.cel_pizz, ch, 1, 0.7)
    else:
        play_pad(s, o.violas, ch, 1, 3, 50, 65, 0.42, players=2)
        guitars(s, o.cel_pizz, ch[8:32], 9, 0.62)
    for i, c in enumerate(ch):
        bar = i + 1
        if hard or 9 <= bar <= 32:
            hands(s, d, bar, 0.84 if hard else 0.42, hard or bar >= 25)
        if hard:
            beat = i * 4.0
            for k, a in ((0, 0.9), (1.5, 0.7), (3.0, 0.8)):
                d.timp(s, root_in(c, 38), beat + k, 0.8 * a)
    for bar in (9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.6 if hard else 0.26)
        if hard:
            drum_fill(s, d, ch[bar - 2], bar - 1, 0.8)
    # The clock, and what is left of the song.
    s.play_line(o.flute, ALHORA_DROPS, 1, vel=0.62)
    if hard:
        s.play_line(o.trombones, "D3:2 D3:2 | D3:3 A3:1 | Eb3:2 G3:2 | D3:4 | D3:2 A3:2 | G3:2 Bb3:2 | Eb3:2 Bb3:2 | D3:2 F#3:2", 1, vel=0.8, players=2)
        s.play_line(o.horns, ALHORA_DROPS, 1, shift=-12, vel=0.7, players=2)
    # The song, whole.
    s.play_line(o.solo_violin, ALHORA_SONG, 9, vel=0.94)
    s.play_line(o.oboe, ALHORA_SONG, 9, vel=0.62 if hard else 0.56)
    if hard:
        s.play_line(o.horns, ALHORA_SONG, 9, shift=-12, vel=0.84, players=3)
        for bar in (10, 12, 14, 16):
            brass_stabs(s, o, ch[bar - 1], bar, 0.58)
    # The Queen's: long notes over the city, the choir with her.
    s.play_line(o.violins, ALHORA_QUEEN, 17, vel=0.94 if hard else 0.82, players=3)
    s.play_line(o.cellos, ALHORA_QUEEN, 17, shift=-12, vel=0.7, players=2)
    for i in range(0, 8, 2):
        sing(s, o.choir, root_in(ch[16 + i], 57), (16 + i) * 4.0, 7.6, 0.5 if hard else 0.4)
    if hard:
        s.play_line(o.trumpets, ALHORA_QUEEN, 17, vel=0.62, players=2)
    if dawn:
        end = ("A4:1.5 Bb4:.5 A4:1 G4:1 | G4:.5 F#4:.5 Eb4:1 G4:2 | F#4:1 A4:1 D5:1.5 C5:.5 | Bb4:1 A4:.5 G4:.5 Bb4:2 | C5:1.5 D5:.5 Eb5:1 D5:1 | D5:1 F5:1 Bb5:2 | A5:1.5 G5:.5 E5:1 C#5:1 | D5:4 | "
            "F#5:1.5 G5:.5 F#5:1 D5:1 | B4:1 D5:1 G5:2 | F#5:1 A5:1 D6:1.5 A5:.5 | E5:4 | G5:1.5 F#5:.5 E5:1 D5:1 | F#5:1 D5:1 A4:2 | C#5:1 E5:1 A5:1 G5:1 | F#5:2 D5:2")
        s.play_line(o.violins, end, 25, vel=0.92, players=3)
        s.play_line(o.solo_violin, end, 25, vel=0.8)
        s.play_line(o.horns, end, 25, shift=-12, vel=0.72, players=3)
        s.play_line(o.oboe, end, 25, vel=0.5)
        return s
    s.play_line(o.violins, ALHORA_SONG, 25, shift=12, vel=0.96 if hard else 0.76, players=3)
    s.play_line(o.solo_violin, ALHORA_SONG, 25, vel=0.86)
    s.play_line(o.oboe, "F#4:2 D4:2 | Eb4:2 Bb3:2 | A3:1 D4:1 F#4:2 | G4:2 D4:2 | Eb4:2 G4:2 | G4:1 Eb4:1 Bb3:2 | F#4:2 D4:2 | F#4:4", 25, vel=0.5)
    if hard:
        s.play_line(o.trumpets, ALHORA_SONG, 25, vel=0.74, players=2)
        s.play_line(o.trombones, ALHORA_SONG, 25, shift=-12, vel=0.76, players=2)
    # The water, running down to the start.
    s.play_line(o.cellos, "Bb3:2 G3:2 | D3:4 | Eb3:2 G3:2 | F#3:4 | C3:2 Eb3:2 | G3:2 D3:2 | Eb3:1 D3:1 C3:2 | D3:4", 33, vel=0.66, players=2)
    s.play_line(o.flute, "D5:2 r:2 | Bb4:1 A4:1 G4:2 | r:2 Eb5:2 | D5:4 | r:1 C5:1 G4:2 | Bb4:3 r:1 | G4:1 F#4:1 Eb4:2 | D4:4", 33, vel=0.56)
    return s


def compose_alhora_night(o):
    return alhora_score("alhora_night", 1301, o, 0.0)


def compose_alhora_hunted(o):
    return alhora_score("alhora_hunted", 1302, o, 1.0)


def compose_alhora_dawn(o):
    return alhora_score("alhora_dawn", 1303, o, 0.4, dawn=True)


# --- Rodamón: a town on the back of a beast (docs/RODAMON.md). G with a low seventh, in twelve eighths: a walking tune for
# shawm and small drum, as every village of that coast has one. The beast is the drummer: one of its feet comes down every
# 2.2 seconds (RodamonBeast.PERIOD), and that is exactly one bar.
TEMPOS["rodamon"] = (4 * 60.0 / 2.2, 40)
RODAMON_CHORDS = (["G", "G", "F", "G", "G", "C", "F", "G"]              # 1-8 walking
    + ["G", "F", "C", "G", "Em", "C", "D", "G"]                          # 9-16 the tune
    + ["Em", "C", "G", "D", "Em", "Am", "C", "D"]                        # 17-24 the others, in their chains
    + ["G", "F", "C", "G", "Em", "C", "F", "G"]                          # 25-32 the tune, all of them
    + ["C", "G", "F", "C", "G", "F", "D", "G"])                          # 33-40 the road goes on
# Lengths in eighths, twelve to a bar.
RODAMON_TUNE = ("D5:2 B4:1 G4:2 A4:1 B4:3 G4:3 | A4:2 G4:1 F4:2 G4:1 A4:3 F4:3 | G4:2 A4:1 B4:2 C5:1 D5:2 E5:1 C5:3 | B4:3 D5:3 G4:6 | "
    "E5:2 D5:1 B4:2 G4:1 E4:3 G4:3 | C5:2 B4:1 A4:2 G4:1 E4:3 C5:3 | A4:2 B4:1 A4:2 F#4:1 D4:3 F#4:3 | G4:9 r:3")
RODAMON_TUNE_END = ("D5:2 B4:1 G4:2 A4:1 B4:3 D5:3 | C5:2 A4:1 F4:2 A4:1 C5:3 F5:3 | E5:2 D5:1 C5:2 B4:1 C5:2 D5:1 E5:3 | D5:3 B4:3 G4:6 | "
    "E5:2 F#5:1 G5:2 F#5:1 E5:3 B4:3 | C5:2 D5:1 E5:2 D5:1 C5:3 G4:3 | A4:2 C5:1 F5:2 E5:1 D5:2 C5:1 A4:3 | G4:9 r:3")
RODAMON_CHAINS = ("E5:6 B4:6 | C5:9 E5:3 | D5:6 B4:6 | A4:12 | G4:6 B4:6 | C5:9 B4:3 | A4:6 G4:3 E4:3 | F#4:12")
RODAMON_ROAD = ("E4:3 G4:3 C5:6 | B4:6 D5:3 B4:3 | A4:3 C5:3 F5:6 | E5:6 C5:6 | D5:3 B4:3 G4:6 | A4:6 F4:6 | F#4:3 A4:3 D5:6 | G4:12")
RODAMON_CALL = "G4:3 D5:9 | r:12 | F4:3 C5:9 | r:12 | G4:3 D5:6 E5:3 | C5:12 | A4:3 F4:9 | G4:12"


def eighths(text):
    """A tune told in eighths, in the beats play_line reads: three eighths to a beat."""
    return re.sub(r":(\d+)", lambda m: ":%.5f" % (int(m.group(1)) / 3.0), text)


def tread(s, d, chords, first_bar, vel, both):
    """Its footfalls: one on every bar's first beat, and between them the other pair, softer."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        d.boom(s, beat, vel)
        d.timp(s, root_in(c, 38), beat, vel * 0.72)
        if both:
            d.boom(s, beat + 2.0, vel * 0.62)


def small_drum(s, d, bar, vel, busy):
    """The tabalet: long, short, long, short, with the roll the drummer cannot help before a new line."""
    beat = (bar - 1) * 4.0
    for k in range(12):
        if k % 3 == 1 and not busy:
            continue
        a = 1.0 if k in (0, 6) else 0.72 if k % 3 == 0 else 0.46 if k % 3 == 2 else 0.26
        d.snare(s, beat + k / 3.0, vel * a)
    if bar % 8 == 0:
        d.snare_roll(s, beat + 3.0, 1.0, vel * 0.3, vel * 0.85)


def jogging(s, inst, chords, first_bar, vel, lo=43):
    """Plucked or bowed short: root, fifth, octave, at a walk that swings."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        r = root_in(c, lo)
        fifth = (CHORDS[c][2] - CHORDS[c][0]) % 12
        third = (CHORDS[c][1] - CHORDS[c][0]) % 12
        for k, m in ((0, r), (2, r + fifth), (3, r + 12), (5, r + fifth), (6, r), (8, r + 12 + third if i % 2 else r + fifth), (9, r + 12), (11, r + fifth)):
            s.note(inst, m, beat + k / 3.0, 0.4, vel * (1.0 if k in (0, 6) else 0.7))


def rodamon_score(name, seed, o, fierce, dawn=False):
    s = Score(name, seed)
    d = o.drums
    hard = fierce > 0.5
    s.dynamics = [(1, 0.86), (8, 0.92), (9, 0.96), (16, 1.0), (17, 0.94), (24, 1.0), (25, 1.0), (32, 1.0), (33, 0.9), (40, 0.88)] if hard else [(1, 0.6), (8, 0.66), (9, 0.78), (16, 0.84), (17, 0.76), (24, 0.88), (25, 0.94), (32, 0.9), (33, 0.68), (40, 0.6)]
    ch = list(RODAMON_CHORDS)
    if dawn:
        ch[16:24] = ["C", "G", "Am", "Em", "C", "G", "D", "D"]
    tread(s, d, ch, 1, 0.94 if hard else 0.74, hard)
    jogging(s, o.cel_pizz if not hard else o.cel_short, ch, 1, 0.8 if hard else 0.62)
    if hard:
        jogging(s, o.vla_short, ch, 1, 0.66, 55)
        pulse_low(s, o, ch, 1, 0.6)
    else:
        play_pad(s, o.violas, ch, 1, 3, 50, 65, 0.42, players=2)
    # The drone a shawm's piper would have under him.
    for i in range(0, 40, 2):
        s.note(o.bassoon, root_in(ch[i], 43), i * 4.0, 8.1, 0.5 if hard else 0.4, legato=i > 0)
    for bar in range(1, 41):
        if hard or 9 <= bar <= 16 or 25 <= bar <= 36:
            small_drum(s, d, bar, 1.0 if hard else 0.66, hard or bar >= 25)
    for bar in (9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.62 if hard else 0.28)
        if hard:
            drum_fill(s, d, ch[bar - 2], bar - 1, 0.8)
    # The horn on the prow, and something a long way off that answers it.
    s.play_line(o.horns, eighths(RODAMON_CALL), 1, vel=0.8 if hard else 0.66, players=2)
    s.play_line(o.flute, eighths("r:12 | D5:3 G5:9 | r:12 | C5:3 F5:9 | r:12 | G5:3 E5:9 | r:12 | D5:12"), 1, vel=0.4)
    if hard:
        s.play_line(o.trombones, eighths("G3:9 D3:3 | G3:12 | F3:9 C3:3 | G3:12 | G3:9 B3:3 | C3:12 | F3:9 A3:3 | G3:12"), 1, vel=0.72, players=2)
    # The tune: the shawm first (an oboe pushed hard, the piccolo an octave over), then everybody.
    s.play_line(o.oboe, eighths(RODAMON_TUNE), 9, vel=0.96)
    s.play_line(o.piccolo, eighths(RODAMON_TUNE), 9, vel=0.34 if hard else 0.24)
    if hard:
        s.play_line(o.trumpets, eighths(RODAMON_TUNE), 9, vel=0.6, players=2)
        for bar in (10, 12, 14, 16):
            brass_stabs(s, o, ch[bar - 1], bar, 0.56)
    # The others of its kind: long notes low in the strings, and voices.
    chains = "E5:6 G5:6 | D5:9 B4:3 | C5:6 E5:6 | B4:12 | C5:6 E5:6 | D5:9 G5:3 | F#5:6 A5:3 F#5:3 | D5:12" if dawn else RODAMON_CHAINS
    s.play_line(o.violins, eighths(chains), 17, vel=0.94 if hard else 0.8, players=3)
    s.play_line(o.cellos, eighths(chains), 17, shift=-12, vel=0.74, players=2)
    for i in range(0, 8, 2):
        sing(s, o.choir, root_in(ch[16 + i], 52), (16 + i) * 4.0, 7.6, 0.56 if hard else 0.46)
        sing(s, o.choir, root_in(ch[16 + i], 52) + 7, (16 + i) * 4.0, 7.6, 0.4 if hard else 0.3)
    if hard:
        s.play_line(o.horns, eighths(chains), 17, shift=-12, vel=0.6, players=2)
    # The tune again, over the top.
    s.play_line(o.violins, eighths(RODAMON_TUNE_END), 25, shift=12 if dawn else 0, vel=0.96 if hard or dawn else 0.8, players=3)
    s.play_line(o.oboe, eighths(RODAMON_TUNE_END), 25, vel=0.86)
    s.play_line(o.piccolo, eighths(RODAMON_TUNE_END), 25, vel=0.36 if hard or dawn else 0.26)
    s.play_line(o.horns, eighths("B3:6 D4:6 | A3:6 C4:6 | G3:6 E4:6 | D4:12 | B3:6 E4:6 | C4:6 G3:6 | A3:6 C4:6 | B3:12"), 25, vel=0.66 if hard else 0.56, players=2)
    if hard:
        s.play_line(o.trumpets, eighths(RODAMON_TUNE_END), 25, vel=0.78, players=2)
        s.play_line(o.trombones, eighths("G3:6 D3:6 | F3:6 C3:6 | C3:6 E3:6 | G3:12 | E3:6 B3:6 | C3:6 E3:6 | F3:6 A3:6 | G3:12"), 25, vel=0.78, players=2)
    # And the road, going on to where it began.
    s.play_line(o.solo_violin if not hard else o.violins, eighths(RODAMON_ROAD), 33, vel=0.8, players=1 if not hard else 2)
    s.play_line(o.cellos, eighths("C3:6 E3:6 | G3:12 | F3:6 A3:6 | C3:12 | G3:6 B3:6 | F3:12 | D3:6 F#3:6 | G3:12"), 33, vel=0.6, players=2)
    if dawn:
        s.play_line(o.horns, eighths(RODAMON_ROAD), 33, vel=0.66, players=3)
        for i in range(8):
            harp_bar(s, o.harp, ch[32 + i], 33 + i, 0.4)
    return s


def compose_rodamon_night(o):
    return rodamon_score("rodamon_night", 1401, o, 0.0)


def compose_rodamon_hunted(o):
    return rodamon_score("rodamon_hunted", 1402, o, 1.0)


def compose_rodamon_dawn(o):
    return rodamon_score("rodamon_dawn", 1403, o, 0.4, dawn=True)

# --- Endins: the inside of the world (docs/ENDINS.md). One tune for the whole of it, in A minor with the E major of the
# south, and the three stems share every chord: by day guitars have it, with a flute and a violin; by night the same tune
# is low, on a bassoon and a glockenspiel, over clay drums. The game goes from one to the other as the line of the day
# passes whoever listens (World, Sfx.mood), so they must be the same bars.
TEMPOS["endins"] = (4 * 60.0 / 2.5, 40)
ENDINS_CHORDS = (["Am", "G", "F", "E", "Am", "G", "F", "E"]             # 1-8 four steps down, as every guitar there goes
    + ["Am", "G", "F", "E", "Am", "G", "C", "E"]                        # 9-16 the tune
    + ["F", "C", "Dm", "Am", "F", "G", "E", "E"]                        # 17-24 the fields overhead
    + ["Am", "G", "F", "E", "Am", "G", "C", "E"]                        # 25-32 the tune, higher
    + ["F", "G", "Am", "Am", "Dm", "F", "E", "E"])                      # 33-40 and round
ENDINS_TUNE = ("E5:1.5 D5:.5 C5:1 B4:1 | D5:1.5 C5:.5 B4:1 G4:1 | C5:1.5 B4:.5 A4:1 F4:1 | B4:.5 C5:.5 B4:.5 A4:.5 G#4:2 | "
    "A4:1 C5:1 E5:2 | D5:1 G5:1 F5:.5 E5:.5 D5:1 | E5:1.5 D5:.5 C5:1 G4:1 | B4:2 G#4:1 E4:1")
ENDINS_OVER = ("A5:2 F5:1 C5:1 | G5:1.5 F5:.5 E5:2 | F5:1 E5:1 D5:1 F5:1 | E5:3 C5:1 | A4:1 C5:1 F5:2 | G5:1 F5:.5 D5:.5 B4:2 | "
    "G#4:1 B4:1 E5:1 D5:.5 C5:.5 | B4:4")
ENDINS_ROUND = "C5:1 A4:1 F4:2 | B4:1 D5:1 G5:2 | E5:1.5 D5:.5 C5:1 A4:1 | E4:4 | F4:1 A4:1 D5:2 | C5:1 A4:1 F4:2 | G#4:1 B4:1 E5:2 | E5:4"


def clay_drums(s, d, chords, first_bar, vel, busy):
    """Jars struck with the flat of the hand: two big ones that answer each other, and small ones between."""
    for i, c in enumerate(chords):
        beat = (first_bar + i - 1) * 4.0
        for k, a, up in ((0, 1.0, 0), (1.5, 0.6, 7), (2.5, 0.72, 0), (3, 0.5, 7)) if not busy else ((0, 1.0, 0), (.75, 0.5, 7), (1.5, 0.8, 0), (2, 0.6, 7), (2.75, 0.8, 0), (3.5, 0.6, 7)):
            d.timp(s, root_in(c, 40) + up, beat + k, vel * a)
        d.boom(s, beat, vel * 0.7)


def endins_score(name, seed, o, fierce, day=False):
    s = Score(name, seed)
    d = o.drums
    hard = fierce > 0.5
    s.dynamics = [(1, 0.86), (8, 0.92), (9, 0.96), (16, 1.0), (17, 0.94), (24, 1.0), (25, 1.0), (32, 1.0), (33, 0.9), (40, 0.88)] if hard else [(1, 0.6), (8, 0.68), (9, 0.8), (16, 0.86), (17, 0.8), (24, 0.9), (25, 0.94), (32, 0.9), (33, 0.7), (40, 0.6)]
    ch = list(ENDINS_CHORDS)
    if day:
        guitars(s, o.cel_pizz, ch, 1, 0.78)
        for bar in range(1, 41):
            harp_bar(s, o.harp, ch[bar - 1], bar, 0.42 if bar < 9 or bar > 32 else 0.56)
            if 9 <= bar <= 32:
                hands(s, d, bar, 0.4, bar >= 25)
        for i in range(0, 40, 2):
            s.note(o.basses, root_in(ch[i], 33), i * 4.0, 3.9, 0.5, legato=i > 0)
        s.play_line(o.vln_pizz, ENDINS_TUNE, 1, shift=-12, vel=0.5)
        s.play_line(o.vln_pizz, ENDINS_TUNE, 9, vel=0.9)
        s.play_line(o.flute, ENDINS_TUNE, 9, vel=0.82)
        s.play_line(o.solo_violin, ENDINS_OVER, 17, vel=0.95)
        s.play_line(o.violins, ENDINS_OVER, 17, vel=0.6, players=3)
        s.play_line(o.cellos, ENDINS_OVER, 17, shift=-12, vel=0.52, players=2)
        play_pad(s, o.violas, ch[8:32], 9, 3, 52, 67, 0.4, players=2)
        s.play_line(o.flute, ENDINS_TUNE, 25, shift=12, vel=0.66)
        s.play_line(o.violins, ENDINS_TUNE, 25, vel=0.82, players=3)
        s.play_line(o.vln_pizz, ENDINS_TUNE, 25, vel=0.9)
        s.play_line(o.oboe, ENDINS_TUNE, 25, vel=0.5)
        s.play_line(o.solo_violin, ENDINS_ROUND, 33, vel=0.8)
        s.play_line(o.vln_pizz, ENDINS_ROUND, 33, vel=0.6)
        return s
    clay_drums(s, d, ch, 1, 0.95 if hard else 0.72, hard)
    if hard:
        drive_strings(s, o, ch, 1, 0.78)
        pulse_low(s, o, ch, 1, 0.66)
        for bar in range(1, 41):
            hands(s, d, bar, 0.8, True)
        for bar in (9, 17, 25, 33):
            d.crash(s, (bar - 1) * 4.0, 0.62)
            drum_fill(s, d, ch[bar - 2], bar - 1, 0.8)
        s.play_line(o.trombones, "A3:3 E3:1 | G3:3 D3:1 | F3:3 C3:1 | E3:2 G#3:2 | A3:3 E3:1 | G3:3 D3:1 | F3:2 A3:2 | E3:4", 1, vel=0.76, players=2)
    else:
        play_pad(s, o.cel_trem, ch, 1, 2, 40, 55, 0.4)
        for bar in range(9, 33):
            hands(s, d, bar, 0.34, bar >= 25)
    # The tune, under its breath: low, and with the small bells of the lamps over it.
    s.play_line(o.glock, "E5:1 r:3 | D5:1 r:3 | C5:1 r:1 A4:1 r:1 | B4:1 r:3 | E5:1 r:3 | D5:1 r:3 | C5:1 r:1 A4:1 r:1 | G#4:1 r:3", 1, vel=0.5)
    s.play_line(o.bassoon, ENDINS_TUNE, 9, shift=-12, vel=0.94)
    s.play_line(o.horns if hard else o.cellos, ENDINS_TUNE, 9, shift=-12, vel=0.86 if hard else 0.62, players=3 if hard else 2)
    s.play_line(o.glock, ENDINS_TUNE, 9, vel=0.34)
    if hard:
        for bar in (10, 12, 14, 16):
            brass_stabs(s, o, ch[bar - 1], bar, 0.58)
    for i in range(0, 8, 2):
        sing(s, o.choir, root_in(ch[16 + i], 50), (16 + i) * 4.0, 7.6, 0.6 if hard else 0.5)
        sing(s, o.choir, root_in(ch[16 + i], 50) + 7, (16 + i) * 4.0, 7.6, 0.44 if hard else 0.34)
    s.play_line(o.violas, ENDINS_OVER, 17, shift=-12, vel=0.86, players=3)
    s.play_line(o.oboe, ENDINS_OVER, 17, vel=0.5)
    if hard:
        s.play_line(o.violins, ENDINS_OVER, 17, vel=0.92, players=3)
        s.play_line(o.trumpets, ENDINS_TUNE, 25, vel=0.76, players=2)
        s.play_line(o.trombones, ENDINS_TUNE, 25, shift=-12, vel=0.76, players=2)
        s.play_line(o.violins, ENDINS_TUNE, 25, shift=12, vel=0.94, players=3)
    s.play_line(o.bassoon, ENDINS_TUNE, 25, shift=-12, vel=0.9)
    s.play_line(o.cellos, ENDINS_TUNE, 25, shift=-12, vel=0.8, players=2)
    s.play_line(o.glock, ENDINS_TUNE, 25, vel=0.4)
    s.play_line(o.horns, ENDINS_ROUND, 33, shift=-12, vel=0.8 if hard else 0.5, players=2)
    s.play_line(o.glock, ENDINS_ROUND, 33, vel=0.36)
    return s


def compose_endins_night(o):
    return endins_score("endins_night", 1501, o, 0.0)


def compose_endins_hunted(o):
    return endins_score("endins_hunted", 1502, o, 1.0)


def compose_endins_day(o):
    return endins_score("endins_day", 1503, o, 0.0, day=True)



# --- Titella: a ruined opera house, and the waltz its last play never got to the end of (docs/TITELLA.md). A bar here is
# four turns of the waltz (three crotchets each, told in eighths() as threes), in A minor with a middle in C that
# remembers better nights. "night" is a music box and plucked strings; "hunted" the whole pit, too fast to dance to.
TEMPOS["titella"] = (60.0 / 1.08, 32)
CHORDS["G#dim"] = (8, 11, 2)
TITELLA_A = ["Am Am E Am", "Dm Dm Am Dm", "Am E Am Am", "Dm E Am Am"]
TITELLA_B = ["C C F G", "F F Dm G", "C C Am F", "E E G#dim E"]
TITELLA_C = ["Am Am E E", "Bb Bb Dm Dm", "Am Am F F", "E E G#dim E"]
TITELLA_TURNS = " ".join(TITELLA_A + TITELLA_A + TITELLA_B + TITELLA_B + TITELLA_C + TITELLA_C + TITELLA_A + TITELLA_A).split()
TITELLA_TUNE = ("E5:2 D#5:1 E5:2 C5:1 B4:2 G#4:1 A4:3 | F5:2 E5:1 F5:2 D5:1 C5:2 E5:1 D5:3 | E5:2 D#5:1 E5:2 G#5:1 A5:2 B5:1 C6:3 | "
    "B5:2 A5:1 G#5:2 E5:1 A5:3 E5:3 | E5:2 D#5:1 E5:2 C5:1 B4:2 G#4:1 A4:3 | F5:2 E5:1 F5:2 A5:1 C6:2 B5:1 D6:3 | "
    "C6:2 B5:1 G#5:2 B5:1 A5:2 E5:1 C5:3 | D5:2 F5:1 E5:1 D5:1 B4:1 A4:3 r:3")
TITELLA_BALL = ("G5:3 E5:3 C6:3 B5:3 | A5:3 F5:3 D5:2 E5:1 F5:2 D5:1 | G5:3 C6:3 E6:3 D6:2 C6:1 | B5:2 G#5:1 E5:3 D6:2 B5:1 G#5:3 | "
    "G5:3 E5:3 C6:3 D6:3 | C6:3 A5:3 F5:2 G5:1 A5:2 B5:1 | C6:3 E6:3 C6:2 A5:1 F5:3 | E5:2 G#5:1 B5:3 D6:3 B5:3")
TITELLA_LOW = ("A3:2 C4:1 E4:3 D#4:2 E4:1 B3:3 | Bb3:2 D4:1 F4:3 E4:2 F4:1 A3:3 | A3:2 C4:1 E4:3 F4:2 E4:1 C4:3 | E4:2 G#4:1 B4:3 D5:2 B4:1 G#4:3 | "
    "A3:2 C4:1 E4:3 D#4:2 E4:1 B3:3 | Bb3:2 D4:1 F4:3 A4:2 G4:1 F4:3 | E4:2 C4:1 A3:3 F3:2 A3:1 C4:3 | B3:2 E4:1 G#4:3 B4:2 G#4:1 E4:3")


def titella_turn(s, o, d, vel, hard, from_bar=1, to_bar=32):
    """One, two, three: the bass, and two light ones over it."""
    for i, c in enumerate(TITELLA_TURNS):
        beat = float(i)
        bar = i // 4 + 1
        if bar < from_bar or bar > to_bar:
            continue
        low = root_in(c, 36) + (7 if i % 2 else 0)
        s.note(o.cel_pizz, low if low >= 36 else low + 12, beat, 0.6, vel)
        if hard:
            s.note(o.bas_short, root_in(c, 33), beat, 0.5, vel)
            d.timp(s, root_in(c, 40), beat, vel * (0.8 if i % 2 == 0 else 0.45))
        upper = tones(c, 57, 71)
        for k in (1, 2):
            for m in upper[1:4]:
                s.note(o.vla_short if hard else o.vln_pizz, m, beat + k / 3.0, 0.24, vel * (0.62 if k == 1 else 0.5))


def titella_score(name, seed, o, hard, bright=False):
    s = Score(name, seed)
    d = o.drums
    s.dynamics = [(1, 0.84), (8, 0.92), (9, 0.94), (16, 1.0), (17, 0.96), (24, 1.0), (25, 1.0), (32, 0.9)] if hard else [(1, 0.6), (8, 0.7), (9, 0.82), (16, 0.86), (17, 0.7), (24, 0.8), (25, 0.86), (32, 0.62)]
    chords = [TITELLA_TURNS[i * 4] for i in range(32)]
    tune, ball, low = eighths(TITELLA_TUNE), eighths(TITELLA_BALL), eighths(TITELLA_LOW)
    if not hard and not bright: # a music box by itself, and then somebody plucking along
        titella_turn(s, o, d, 0.5, False, 5, 30)
        s.play_line(o.glock, tune, 1, vel=0.72, swell=False)
        s.play_line(o.glock, tune, 1, shift=-12, vel=0.3, swell=False)
        play_pad(s, o.cel_trem, chords[:8], 1, 2, 43, 58, 0.3)
        s.play_line(o.solo_violin, ball, 9, vel=0.84)
        s.play_line(o.glock, ball, 9, vel=0.34, swell=False)
        play_pad(s, o.violas, chords[8:16], 9, 2, 53, 67, 0.36, players=2)
        s.play_line(o.bassoon, low, 17, vel=0.92)
        s.play_line(o.cellos, low, 17, vel=0.5, players=2)
        play_pad(s, o.vln_trem, chords[16:24], 17, 2, 64, 79, 0.3)
        for i in range(0, 8, 2):
            sing(s, o.choir, root_in(chords[16 + i], 57), (16 + i) * 4.0, 7.6, 0.4)
        s.play_line(o.glock, tune, 25, vel=0.7, swell=False)
        s.play_line(o.oboe, tune, 25, shift=-12, vel=0.66)
        return s
    titella_turn(s, o, d, 0.86 if hard else 0.66, hard)
    if bright:
        for bar in range(1, 33):
            harp_bar(s, o.harp, chords[bar - 1], bar, 0.5)
    s.play_line(o.violins, tune, 1, vel=0.92, players=3)
    s.play_line(o.glock, tune, 1, vel=0.42, swell=False)
    s.play_line(o.oboe, tune, 1, shift=-12, vel=0.62)
    if hard:
        for bar in range(1, 33):
            beat = (bar - 1) * 4.0
            for k in range(4):
                d.boom(s, beat + k, 0.62 if k % 2 == 0 else 0.34)
        for bar in (4, 8, 16, 24, 32):
            drum_fill(s, d, chords[bar - 1], bar, 0.74)
        for bar in (1, 9, 17, 25):
            d.crash(s, (bar - 1) * 4.0, 0.6)
        play_pad(s, o.trombones, chords[:8], 1, 2, 45, 58, 0.5)
    s.play_line(o.violins, ball, 9, vel=0.96, players=3)
    s.play_line(o.violas, ball, 9, shift=-12, vel=0.7, players=2)
    s.play_line(o.horns, ball, 9, shift=-12, vel=0.6 if hard else 0.5, players=2)
    s.play_line(o.trombones, low, 17, vel=0.86 if hard else 0.5, players=2)
    s.play_line(o.cellos, low, 17, vel=0.86, players=3)
    s.play_line(o.bassoon, low, 17, vel=0.7)
    play_pad(s, o.vln_trem, chords[16:24], 17, 3, 64, 82, 0.6 if hard else 0.36)
    for i in range(0, 8, 2):
        sing(s, o.choir, root_in(chords[16 + i], 57), (16 + i) * 4.0, 7.6, 0.62)
        sing(s, o.choir, root_in(chords[16 + i], 57) + 7, (16 + i) * 4.0, 7.6, 0.46)
    s.play_line(o.violins, tune, 25, shift=0, vel=1.0, players=3)
    s.play_line(o.piccolo, tune, 25, vel=0.4)
    if hard:
        s.play_line(o.trumpets, tune, 25, shift=-12, vel=0.74, players=2)
        play_pad(s, o.horns, chords[24:], 25, 2, 50, 64, 0.6, players=2)
        play_pad(s, o.trombones, chords[24:], 25, 2, 45, 58, 0.6)
    return s


def compose_titella_night(o):
    return titella_score("titella_night", 1601, o, False)


def compose_titella_hunted(o):
    return titella_score("titella_hunted", 1602, o, True)


def compose_titella_dawn(o):
    return titella_score("titella_dawn", 1603, o, False, bright=True)


# --- Tornada: the capital, and two armies in its streets (docs/TORNADA.md). Two tunes that fit the same bars. The Guard's is
# an anthem in E flat, square-shouldered and a little sad. The Ferrals' is a tread in C minor that leans on the flat second
# and the raised fourth, low, on trombones and bassoon. "night" has the anthem far off, on one horn; in "hunted" the two are
# played against each other; "dawn", for a city that is winning, gives it to everyone.
TEMPOS["tornada"] = (4 * 60.0 / 2.25, 40)
CHORDS.setdefault("Db", (1, 5, 8))
TORNADA_CHORDS = (["Cm", "Cm", "Db", "Cm", "Cm", "Fm", "Db", "G"]        # 1-8 the tread, by itself
    + ["Eb", "Bb", "Cm", "Ab", "Eb", "Fm", "Bb", "Bb"]                  # 9-16 the anthem
    + ["Cm", "Db", "Cm", "Fm", "Cm", "Ab", "Db", "G"]                   # 17-24 the tread, with the other over it
    + ["Eb", "Bb", "Cm", "Ab", "Fm", "Eb", "Bb", "Eb"]                  # 25-32 the anthem, whole
    + ["Cm", "Ab", "Fm", "Db", "Cm", "Ab", "Db", "G"])                  # 33-40 and into the streets again
TORNADA_TREAD = ("C3:1 C3:.5 Eb3:.5 C3:1 F#3:1 | G3:1.5 F#3:.5 Eb3:1 C3:1 | Db3:1 Db3:.5 F3:.5 Ab3:1 F3:1 | Eb3:1 Db3:1 C3:2 | "
    "C3:1 C3:.5 Eb3:.5 C3:1 G3:1 | Ab3:1.5 G3:.5 F3:1 C3:1 | Db3:1 F3:1 Ab3:1 Bb3:1 | B3:1 G3:1 D3:2")
TORNADA_ANTHEM = ("Bb4:1 Eb5:2 F5:1 | D5:1.5 C5:.5 Bb4:2 | C5:1 Eb5:1 G5:1.5 F5:.5 | Eb5:3 C5:1 | "
    "Bb4:1 Eb5:2 G5:1 | Ab5:1.5 G5:.5 F5:1 Eb5:1 | F5:1 D5:1 Bb4:1 C5:.5 D5:.5 | F5:4")
TORNADA_ANTHEM_B = ("Bb4:1 Eb5:2 F5:1 | D5:1.5 C5:.5 Bb4:1 D5:1 | C5:1 Eb5:1 G5:1.5 Bb5:.5 | C6:3 Bb5:1 | "
    "Ab5:1.5 G5:.5 F5:1 Ab5:1 | G5:2 Eb5:1 G5:1 | F5:1.5 Eb5:.5 D5:1 F5:1 | Eb5:4")
TORNADA_OVER = ("G4:2 Eb4:1 G4:1 | Ab4:3 F4:1 | G4:1 C5:1 Eb5:1.5 D5:.5 | C5:3 Ab4:1 | G4:1 C5:1 Eb5:1 G5:1 | F5:1.5 Eb5:.5 C5:2 | Db5:1 F5:1 Ab5:1.5 F5:.5 | G5:2 D5:2")


def tornada_score(name, seed, o, hard, bright=False):
    s = Score(name, seed)
    d = o.drums
    s.dynamics = [(1, 0.9), (8, 0.96), (9, 0.96), (16, 1.0), (17, 0.96), (24, 1.0), (25, 1.0), (32, 1.0), (33, 0.92), (40, 0.92)] if hard else [(1, 0.6), (8, 0.7), (9, 0.8), (16, 0.86), (17, 0.76), (24, 0.88), (25, 0.94), (32, 0.9), (33, 0.68), (40, 0.6)]
    ch = list(TORNADA_CHORDS)
    if not hard and not bright: # a city holding its breath: somebody drilling in a square, and a horn on a wall
        for bar in range(1, 41):
            if bar % 8 != 0:
                march_bar(s, d, bar, 0.26 if bar < 9 or bar > 32 else 0.36, False)
            if bar % 2 == 1:
                d.timp(s, root_in(ch[bar - 1], 40), (bar - 1) * 4.0, 0.5)
        pulse_low(s, o, ch, 1, 0.44)
        play_pad(s, o.cel_trem, ch, 1, 2, 43, 58, 0.34)
        s.play_line(o.bassoon, TORNADA_TREAD, 1, vel=0.86)
        s.play_line(o.cel_pizz, TORNADA_TREAD, 1, vel=0.5)
        s.play_line(o.horns, TORNADA_ANTHEM, 9, shift=-12, vel=0.86)
        play_pad(s, o.violas, ch[8:16], 9, 3, 53, 68, 0.44, players=2)
        s.play_line(o.bassoon, TORNADA_TREAD, 17, vel=0.8)
        s.play_line(o.oboe, TORNADA_OVER, 17, vel=0.8)
        s.play_line(o.violas, TORNADA_OVER, 17, shift=-12, vel=0.5, players=2)
        s.play_line(o.solo_violin, TORNADA_ANTHEM_B, 25, vel=0.92)
        s.play_line(o.horns, TORNADA_ANTHEM_B, 25, shift=-12, vel=0.6, players=2)
        play_pad(s, o.violins, ch[24:32], 25, 2, 62, 76, 0.4, players=2)
        s.play_line(o.cellos, TORNADA_TREAD, 33, vel=0.66, players=2)
        for i in range(0, 8, 2):
            sing(s, o.choir, root_in(ch[32 + i], 48), (32 + i) * 4.0, 7.6, 0.42)
        return s
    if bright: # the whole city out in its streets
        for bar in range(1, 41):
            march_bar(s, d, bar, 0.62, bar >= 25)
            harp_bar(s, o.harp, ch[bar - 1], bar, 0.4)
        pulse_low(s, o, ch, 1, 0.62)
        s.play_line(o.horns, TORNADA_OVER, 1, shift=-12, vel=0.74, players=2)
        s.play_line(o.cellos, TORNADA_OVER, 1, shift=-12, vel=0.7, players=2)
        s.play_line(o.trumpets, TORNADA_ANTHEM, 9, vel=0.76, players=2)
        s.play_line(o.violins, TORNADA_ANTHEM, 9, vel=0.94, players=3)
        play_pad(s, o.trombones, ch[8:16], 9, 2, 46, 60, 0.52)
        s.play_line(o.violins, TORNADA_OVER, 17, vel=0.9, players=3)
        s.play_line(o.violas, TORNADA_OVER, 17, shift=-12, vel=0.7, players=2)
        s.play_line(o.flute, TORNADA_OVER, 17, shift=12, vel=0.5)
        s.play_line(o.trumpets, TORNADA_ANTHEM_B, 25, vel=0.86, players=3)
        s.play_line(o.horns, TORNADA_ANTHEM_B, 25, shift=-12, vel=0.86, players=3)
        s.play_line(o.violins, TORNADA_ANTHEM_B, 25, shift=12, vel=0.84, players=3)
        play_pad(s, o.trombones, ch[24:32], 25, 3, 44, 60, 0.6)
        for i in range(8):
            for up in (0, 7):
                sing(s, o.choir, root_in(ch[24 + i], 53) + up, (24 + i) * 4.0, 3.8, 0.6)
        for bar in (9, 17, 25, 33):
            d.crash(s, (bar - 1) * 4.0, 0.6)
        for i, m in enumerate((63, 70, 67, 58) * 2):
            d.tubular(s, m, (24 + i) * 4.0, 0.5)
        s.play_line(o.oboe, TORNADA_OVER, 33, vel=0.6)
        s.play_line(o.violas, TORNADA_OVER, 33, shift=-12, vel=0.62, players=2)
        return s
    drive_strings(s, o, ch, 1, 0.76)
    for bar in range(1, 41):
        march_bar(s, d, bar, 0.74, bar % 4 in (3, 0))
        d.boom(s, (bar - 1) * 4.0, 0.74)
        d.boom(s, (bar - 1) * 4.0 + 2.0, 0.44)
        d.timp(s, root_in(ch[bar - 1], 40), (bar - 1) * 4.0, 0.84)
    for bar in (8, 16, 24, 32, 40):
        drum_fill(s, d, ch[bar - 1], bar, 0.84)
    for bar in (1, 9, 17, 25, 33):
        d.crash(s, (bar - 1) * 4.0, 0.64)
    for at, end in ((1, 8), (17, 24), (33, 40)): # the Ferrals have these
        s.play_line(o.trombones, TORNADA_TREAD, at, vel=0.96, players=3)
        s.play_line(o.bassoon, TORNADA_TREAD, at, vel=0.8)
        s.play_line(o.cellos, TORNADA_TREAD, at, vel=0.84, players=3)
        s.play_line(o.basses, TORNADA_TREAD, at, shift=-12, vel=0.8)
    for bar in (2, 4, 6, 34, 36, 38):
        brass_stabs(s, o, ch[bar - 1], bar, 0.56)
    s.play_line(o.trumpets, TORNADA_ANTHEM, 9, vel=0.84, players=3) # and the Guard answers
    s.play_line(o.horns, TORNADA_ANTHEM, 9, shift=-12, vel=0.86, players=3)
    s.play_line(o.violins, TORNADA_ANTHEM, 9, vel=0.8, players=3)
    s.play_line(o.violins, TORNADA_OVER, 17, shift=0, vel=0.94, players=3)
    s.play_line(o.horns, TORNADA_OVER, 17, shift=-12, vel=0.72, players=2)
    s.play_line(o.trumpets, TORNADA_ANTHEM_B, 25, vel=0.9, players=3)
    s.play_line(o.violins, TORNADA_ANTHEM_B, 25, shift=12, vel=0.9, players=3)
    s.play_line(o.horns, TORNADA_ANTHEM_B, 25, shift=-12, vel=0.84, players=2)
    play_pad(s, o.trombones, ch[24:32], 25, 2, 44, 58, 0.66)
    for i in range(8):
        for up in (0, 7):
            sing(s, o.choir, root_in(ch[24 + i], 50) + up, (24 + i) * 4.0, 3.8, 0.66)
    play_pad(s, o.vln_trem, ch[32:], 33, 3, 63, 80, 0.6)
    return s


def compose_tornada_night(o):
    return tornada_score("tornada_night", 1701, o, False)


def compose_tornada_hunted(o):
    return tornada_score("tornada_hunted", 1702, o, True)


def compose_tornada_dawn(o):
    return tornada_score("tornada_dawn", 1703, o, False, bright=True)


COMPOSERS = {"conquest_title": compose_conquest_title, "night": compose_night, "hunted": compose_hunted, "dawn": compose_dawn,
    "mists_night": compose_mists_night, "mists_hunted": compose_mists_hunted, "mists_dawn": compose_mists_dawn,
    "fort_night": compose_fort_night, "fort_hunted": compose_fort_hunted, "fort_dawn": compose_fort_dawn,
    "mesenlla_night": compose_mesenlla_night, "mesenlla_hunted": compose_mesenlla_hunted, "mesenlla_dawn": compose_mesenlla_dawn,
    "menu_mesenlla": compose_menu_mesenlla,
    "bastion_night": compose_bastion_night, "bastion_hunted": compose_bastion_hunted, "bastion_dawn": compose_bastion_dawn,
    "vael_night": compose_vael_night, "vael_hunted": compose_vael_hunted, "vael_dawn": compose_vael_dawn,
    "lantern_night": compose_lantern_night, "lantern_hunted": compose_lantern_hunted, "lantern_dawn": compose_lantern_dawn,
    "menu_vael": compose_menu_vael,
    "fonta_night": compose_fonta_night, "fonta_hunted": compose_fonta_hunted, "fonta_dawn": compose_fonta_dawn,
    "menu_fontanova": compose_menu_fontanova,
    "selva_night": compose_selva_night, "selva_hunted": compose_selva_hunted, "selva_dawn": compose_selva_dawn,
    "campana_night": compose_campana_night, "campana_hunted": compose_campana_hunted, "campana_dawn": compose_campana_dawn,
    "menu_campanara": compose_menu_campanara,
    "astra_night": compose_astra_night, "astra_hunted": compose_astra_hunted, "astra_dawn": compose_astra_dawn,
    "gelmar_night": compose_gelmar_night, "gelmar_hunted": compose_gelmar_hunted, "gelmar_dawn": compose_gelmar_dawn,
    "alhora_night": compose_alhora_night, "alhora_hunted": compose_alhora_hunted, "alhora_dawn": compose_alhora_dawn,
    "rodamon_night": compose_rodamon_night, "rodamon_hunted": compose_rodamon_hunted, "rodamon_dawn": compose_rodamon_dawn,
    "endins_night": compose_endins_night, "endins_hunted": compose_endins_hunted, "endins_day": compose_endins_day,
    "titella_night": compose_titella_night, "titella_hunted": compose_titella_hunted, "titella_dawn": compose_titella_dawn,
    "tornada_night": compose_tornada_night, "tornada_hunted": compose_tornada_hunted, "tornada_dawn": compose_tornada_dawn}


def main():
    global SAMPLES
    if len(sys.argv) < 2:
        print(__doc__)
        return
    SAMPLES = sys.argv[1]
    wanted = sys.argv[2:] or list(COMPOSERS)
    orchestra = Orchestra()
    global BPM, BEAT, BARS, LENGTH
    default = (BPM, BARS)
    for name in wanted:
        BPM, BARS = TEMPOS.get(name.split("_")[0], default)
        BEAT = 60.0 / BPM
        LENGTH = int(round(BARS * 4 * BEAT * SR))
        score = COMPOSERS[name](orchestra)
        x, report = finish(score)
        write(name, x)
        print(name, "peak %.2f, rms %.1f dB" % (np.abs(x).max(), 20.0 * np.log10(np.sqrt((x ** 2).mean()))))
        # How loud each instrument is in each of the four parts, before the stem is levelled.
        for folder, levels in sorted(report, key=lambda r: -max(r[1])):
            print("   %-32s" % folder, " ".join("%6.1f" % (20.0 * np.log10(max(v, 1e-6))) for v in levels))


if __name__ == "__main__":
    main()
