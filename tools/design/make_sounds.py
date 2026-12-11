#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Synthesise the Lagoon sound set into assets/sounds.

    python3 tools/design/make_sounds.py            write the files
    python3 tools/design/make_sounds.py --check    fail if a committed file differs
    python3 tools/design/make_sounds.py --report   write them and print length, peak and loudness

Every sound is made here from sine waves and seeded noise, with the Python standard library only:
no sample is recorded, bought or downloaded, so the set is the project's own work and is
reproducible byte for byte (the data.sounds test runs --check).

The brief is docs/design/lagoon/sound.md: wood, water and warmth; every pitched sound in G major
pentatonic; attacks of 5 ms or more; nothing below 120 Hz or above 8 kHz; cues peaking at -6 dBFS
and near -18 LUFS, the music bed near -30 LUFS.
"""

from __future__ import annotations

import argparse
import math
import random
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sounds"

RATE = 22050  # the cues: 16-bit PCM
MUSIC_RATE = 11025  # the bed: soft, nothing above 4 kHz, and a third of the program's audio
TAU = 2.0 * math.pi

CUE_PEAK_DB = -6.0
CUE_LOUDNESS = -18.0
MUSIC_LOUDNESS = -30.0

# G major pentatonic, equal temperament, A4 = 440 Hz.
NOTE = {
    name: 440.0 * 2.0 ** ((midi - 69) / 12.0)
    for name, midi in {
        "D3": 50, "E3": 52, "G3": 55, "A3": 57, "B3": 59,
        "D4": 62, "E4": 64, "G4": 67, "A4": 69, "B4": 71,
        "D5": 74, "E5": 76, "G5": 79, "A5": 81, "B5": 83,
        "D6": 86, "E6": 88, "G6": 91,
    }.items()
}  # fmt: skip


class Sound:
    """A mono buffer of floats. With `loop` set, whatever runs past the end wraps to the start."""

    def __init__(self, seconds: float, rate: int = RATE, loop: bool = False) -> None:
        self.rate = rate
        self.loop = loop
        self.samples = [0.0] * round(seconds * rate)

    def add(self, start: float, values: list[float]) -> None:
        first = round(start * self.rate)
        length = len(self.samples)
        for i, value in enumerate(values):
            at = first + i
            if at >= length:
                if not self.loop:
                    break
                at %= length
            self.samples[at] += value


# --- the instruments ------------------------------------------------------------------------------


def envelope(i: int, count: int, rate: int, attack: float, decay: float) -> float:
    """A raised-cosine attack, an exponential decay, and a short fade so that a cut tail is silent."""
    t = i / rate
    level = math.exp(-t / decay)
    if t < attack:
        level *= 0.5 - 0.5 * math.cos(math.pi * t / attack)
    fade = min(count // 4, round(0.012 * rate))
    left = count - 1 - i
    if left < fade:
        level *= left / fade
    return level


def partials(
    rate: int,
    frequency: float,
    seconds: float,
    amplitude: float,
    table: tuple[tuple[float, float, float], ...],
    attack: float = 0.006,
) -> list[float]:
    """A struck note: (frequency ratio, level, decay in seconds) for each partial."""
    count = round(seconds * rate)
    out = [0.0] * count
    for ratio, level, decay in table:
        f = frequency * ratio
        if f > min(7800.0, rate * 0.45):
            continue
        step = TAU * f / rate
        for i in range(count):
            out[i] += amplitude * level * envelope(i, count, rate, attack, decay) * math.sin(step * i)
    return out


def marimba(sound: Sound, start: float, note: str, seconds: float, amplitude: float) -> None:
    f = NOTE[note]
    sound.add(
        start,
        partials(
            sound.rate,
            f,
            seconds,
            amplitude,
            ((1.0, 1.0, seconds * 0.40), (3.93, 0.16, seconds * 0.10), (9.2, 0.025, seconds * 0.04)),
        ),
    )


def kalimba(sound: Sound, start: float, note: str, seconds: float, amplitude: float) -> None:
    f = NOTE[note]
    sound.add(
        start,
        partials(
            sound.rate,
            f,
            seconds,
            amplitude,
            (
                (1.0, 1.0, seconds * 0.45),
                (2.0, 0.10, seconds * 0.25),
                (5.95, 0.12, seconds * 0.07),
            ),
            attack=0.005,
        ),
    )


def glass(sound: Sound, start: float, note: str, seconds: float, amplitude: float) -> None:
    f = NOTE[note]
    sound.add(
        start,
        partials(
            sound.rate,
            f,
            seconds,
            amplitude,
            (
                (1.0, 1.0, seconds * 0.40),
                (1.003, 0.45, seconds * 0.40),  # a slow beat: the shimmer
                (2.76, 0.22, seconds * 0.18),
                (5.40, 0.07, seconds * 0.07),
            ),
            attack=0.007,
        ),
    )


def sweep(
    sound: Sound,
    start: float,
    seconds: float,
    low: float,
    high: float,
    amplitude: float,
    decay: float,
    attack: float = 0.006,
) -> None:
    """A sine whose pitch slides from `low` to `high`: a bubble, a drop, a chirp."""
    count = round(seconds * sound.rate)
    phase = 0.0
    out = []
    for i in range(count):
        x = i / max(1, count - 1)
        f = low * (high / low) ** (x * x * (3.0 - 2.0 * x))
        phase += TAU * f / sound.rate
        out.append(amplitude * envelope(i, count, sound.rate, attack, decay) * math.sin(phase))
    sound.add(start, out)


def biquad(values: list[float], b0: float, b1: float, b2: float, a1: float, a2: float) -> list[float]:
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in values:
        y = b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1 = x1, x
        y2, y1 = y1, y
        out.append(y)
    return out


def rbj(kind: str, rate: int, frequency: float, q: float) -> tuple[float, float, float, float, float]:
    """The usual audio-EQ-cookbook filters: low pass, high pass or band pass."""
    w = TAU * frequency / rate
    cos_w = math.cos(w)
    alpha = math.sin(w) / (2.0 * q)
    a0 = 1.0 + alpha
    if kind == "low":
        b = ((1.0 - cos_w) / 2.0, 1.0 - cos_w, (1.0 - cos_w) / 2.0)
    elif kind == "high":
        b = ((1.0 + cos_w) / 2.0, -(1.0 + cos_w), (1.0 + cos_w) / 2.0)
    else:
        b = (alpha, 0.0, -alpha)
    return (b[0] / a0, b[1] / a0, b[2] / a0, -2.0 * cos_w / a0, (1.0 - alpha) / a0)


def noise(
    sound: Sound,
    start: float,
    seconds: float,
    centre: float,
    q: float,
    amplitude: float,
    rng: random.Random,
    attack: float = 0.006,
    decay: float | None = None,
    swell: bool = False,
) -> None:
    """Band-passed noise: a shaker, a wooden scrape, a cymbal swell."""
    count = round(seconds * sound.rate)
    raw = [rng.random() * 2.0 - 1.0 for _ in range(count)]
    band = biquad(raw, *rbj("band", sound.rate, centre, q))
    out = []
    for i, value in enumerate(band):
        if swell:
            level = math.sin(math.pi * i / count) ** 2
        else:
            level = envelope(i, count, sound.rate, attack, decay or seconds * 0.35)
        out.append(amplitude * level * value)
    sound.add(start, out)


def knock(
    sound: Sound, start: float, frequency: float, amplitude: float, rng: random.Random, ring: float = 0.018
) -> None:
    """Wood on wood: two inharmonic modes that die at once, and a breath of noise for the contact."""
    sound.add(
        start,
        partials(
            sound.rate,
            frequency,
            ring * 5.0,
            amplitude,
            ((1.0, 1.0, ring), (2.57, 0.38, ring * 0.55), (4.1, 0.10, ring * 0.35)),
            attack=0.005,
        ),
    )
    noise(sound, start, 0.025, min(frequency * 3.0, 4000.0), 1.2, amplitude * 0.5, rng, decay=0.006)


# --- the cues -------------------------------------------------------------------------------------


def tap(take: int) -> Sound:
    sound = Sound(0.075)
    low, high = ((430.0, NOTE["G5"]), (480.0, NOTE["A5"]))[take]
    sweep(sound, 0.0, 0.07, low, high, 0.5, 0.022)
    return sound


def rattle(take: int) -> Sound:
    rng = random.Random(1100 + take)
    sound = Sound(0.70)
    at = 0.0
    while at < 0.50:
        strength = 0.18 + 0.22 * rng.random()
        knock(sound, at, 420.0 + 750.0 * rng.random(), strength, rng, ring=0.010 + 0.008 * rng.random())
        at += 0.028 + 0.040 * rng.random()
    # The lid.
    knock(sound, 0.575, 262.0 + 14.0 * take, 0.55, rng, ring=0.026)
    knock(sound, 0.581, 590.0 + 25.0 * take, 0.18, rng, ring=0.015)
    return sound


def land(take: int) -> Sound:
    rng = random.Random(1200 + take)
    sound = Sound(0.11)
    semitones = (-2.0, -0.7, 0.7, 2.0)[take]
    knock(sound, 0.0, NOTE["D5"] * 2.0 ** (semitones / 12.0), 0.5, rng, ring=0.020)
    return sound


TILE_NOTES = ("G4", "A4", "B4", "D5", "E5", "G5", "A5", "B5")


def tile(take: int) -> Sound:
    sound = Sound(0.22)
    marimba(sound, 0.0, TILE_NOTES[take], 0.22, 0.5)
    return sound


def word(take: int) -> Sound:
    """Three flourishes, each starting a step higher, so that successive finds rise."""
    rng = random.Random(1300 + take)
    sound = Sound(0.50)
    notes = (("G4", "B4", "D5", "G5"), ("A4", "D5", "E5", "A5"), ("B4", "D5", "G5", "B5"))[take]
    for i, (note, start) in enumerate(zip(notes, (0.0, 0.065, 0.13, 0.195))):
        kalimba(sound, start, note, 0.30 if i == 3 else 0.18, 0.40 if i == 3 else 0.30)
    for start, level in ((0.01, 0.07), (0.075, 0.06), (0.14, 0.07), (0.205, 0.11)):
        noise(sound, start, 0.07, 4800.0, 1.4, level, rng, attack=0.012, decay=0.020)
    return sound


def jewel() -> Sound:
    sound = Sound(0.50)
    glass(sound, 0.0, "D6", 0.50, 0.45)
    glass(sound, 0.012, "G5", 0.45, 0.12)
    return sound


def bonus(take: int) -> Sound:
    """Two notes up and a drop of water: smaller than a goal word, and a different shape."""
    sound = Sound(0.40)
    first, second = (("D5", "E5"), ("E5", "G5"))[take]
    marimba(sound, 0.0, first, 0.16, 0.34)
    marimba(sound, 0.095, second, 0.20, 0.38)
    top = NOTE["D6"] if take == 0 else NOTE["E6"]
    sweep(sound, 0.255, 0.13, top * 0.52, top, 0.26, 0.040, attack=0.008)
    return sound


def hint() -> Sound:
    """A question: a note, then one a fifth above it that lifts a little at the end."""
    sound = Sound(0.45)
    kalimba(sound, 0.0, "A4", 0.24, 0.36)
    kalimba(sound, 0.17, "E5", 0.28, 0.32)
    sweep(sound, 0.30, 0.15, NOTE["E5"], NOTE["E5"] * 1.035, 0.07, 0.07, attack=0.040)
    return sound


def tick() -> Sound:
    rng = random.Random(1400)
    sound = Sound(0.08)
    knock(sound, 0.0, NOTE["B4"], 0.45, rng, ring=0.014)
    return sound


def chime() -> Sound:
    sound = Sound(0.70)
    glass(sound, 0.0, "G5", 0.45, 0.30)
    glass(sound, 0.14, "B5", 0.45, 0.28)
    glass(sound, 0.28, "D6", 0.42, 0.30)
    return sound


def cleared(take: int) -> Sound:
    """Seven notes that come home to G, over a chord, with a soft swell as they arrive."""
    rng = random.Random(1500 + take)
    sound = Sound(1.40)
    tune = (
        ("D5", "E5", "G5", "E5", "A5", "B5", "G5"),
        ("B4", "D5", "E5", "G5", "A5", "D5", "G5"),
    )[take]
    for note, start in zip(tune[:6], (0.0, 0.11, 0.22, 0.38, 0.49, 0.60)):
        marimba(sound, start, note, 0.26, 0.34)
        kalimba(sound, start + 0.008, note, 0.22, 0.14)
    marimba(sound, 0.78, tune[6], 0.62, 0.38)
    kalimba(sound, 0.788, tune[6], 0.60, 0.20)
    for note, level in (("G4", 0.20), ("B4", 0.14), ("D5", 0.12)):
        marimba(sound, 0.78, note, 0.62, level)
    noise(sound, 0.42, 0.90, 5600.0, 0.9, 0.075, rng, swell=True)
    return sound


def pip(take: int) -> Sound:
    """Two syllables, friendly and wordless: the pitch slides, as a small bird's would."""
    sound = Sound(0.30)
    shapes = (
        (("D5", "G5"), ("E5", "B5")),
        (("G5", "E5"), ("G5", "D6")),
        (("E5", "A5"), ("B5", "G5")),
    )[take]
    for (low, high), start, seconds in zip(shapes, (0.0, 0.14), (0.11, 0.16)):
        sweep(sound, start, seconds, NOTE[low], NOTE[high], 0.36, seconds * 0.55, attack=0.016)
        # A soft octave above gives it a voice rather than a whistle.
        sweep(sound, start, seconds, NOTE[low] * 2, NOTE[high] * 2, 0.07, seconds * 0.35, attack=0.016)
    return sound


def already() -> Sound:
    """"You have that one": the same note twice, softly."""
    sound = Sound(0.30)
    kalimba(sound, 0.0, "B4", 0.16, 0.32)
    kalimba(sound, 0.12, "B4", 0.18, 0.22)
    return sound


def not_a_word() -> Sound:
    """One low, round drop. It does not fall away or buzz: nothing was done wrong."""
    sound = Sound(0.24)
    sweep(sound, 0.0, 0.14, NOTE["G4"] * 0.9, NOTE["A4"], 0.32, 0.055, attack=0.014)
    marimba(sound, 0.05, "D4", 0.19, 0.22)
    return sound


def screen() -> Sound:
    """A small wash of water and one quiet note under it."""
    rng = random.Random(1600)
    sound = Sound(0.28)
    noise(sound, 0.0, 0.24, 1500.0, 1.1, 0.20, rng, swell=True)
    sweep(sound, 0.04, 0.22, NOTE["D5"], NOTE["G5"], 0.16, 0.09, attack=0.040)
    return sound


# The file stems, in the order they are written, with the loudness each aims for. The first take of a
# cue keeps the name the program has always used; the others are -2, -3 and so on.
def takes(stem: str, make, count: int, loudness: float = CUE_LOUDNESS):
    return [
        (stem if i == 0 else f"{stem}-{i + 1}", (lambda i=i: make(i)), loudness) for i in range(count)
    ]


CUES = (
    takes("tap", tap, 2)
    + takes("rattle", rattle, 3)
    + takes("land", land, 4)
    + takes("letter", tile, 8)
    + takes("cheer", word, 3)
    + [("jewel", jewel, CUE_LOUDNESS)]
    + takes("bonus", bonus, 2, CUE_LOUDNESS - 2.0)
    + [("hint", hint, CUE_LOUDNESS), ("tick", tick, CUE_LOUDNESS), ("chime", chime, CUE_LOUDNESS)]
    + takes("cleared", cleared, 2)
    + takes("pip", pip, 3)
    + [
        ("already", already, CUE_LOUDNESS - 2.0),
        ("not-a-word", not_a_word, CUE_LOUDNESS - 3.0),
        ("screen", screen, CUE_LOUDNESS - 4.0),
    ]
)


# --- the music bed --------------------------------------------------------------------------------

BAR = 3.0  # four beats at 80 a minute
BARS = 20  # 60 seconds

# One chord a bar, as pad notes and the notes the marimba may pick from. All pentatonic, so any cue
# agrees with whatever is under it.
CHORDS = {
    "G": (("G3", "B3", "D4"), ("G4", "B4", "D5", "G5")),
    "Em": (("E3", "G3", "B3"), ("E4", "G4", "B4", "E5")),
    "Asus": (("A3", "D4", "E4"), ("A4", "D5", "E5", "A5")),
    "Dsus": (("D3", "A3", "E4"), ("D4", "A4", "E5", "D5")),
}
PROGRESSION = (
    "G", "G", "Em", "Em", "Asus", "Asus", "Dsus", "Dsus", "G", "Em",
    "Asus", "Dsus", "G", "G", "Em", "Asus", "Em", "Dsus", "G", "Dsus",
)  # fmt: skip


def pad(sound: Sound, start: float, note: str, amplitude: float) -> None:
    """A slow, soft tone that overlaps the next bar's. Two voices a hair apart make it warm."""
    seconds = BAR + 1.2
    count = round(seconds * sound.rate)
    f = NOTE[note]
    steps = (TAU * f / sound.rate, TAU * f * 1.0025 / sound.rate, TAU * f * 2.0 / sound.rate)
    ramp = round(1.2 * sound.rate)
    out = []
    for i in range(count):
        edge = min(i, count - 1 - i, ramp) / ramp
        level = amplitude * edge * edge * (3.0 - 2.0 * edge)
        out.append(
            level
            * (math.sin(steps[0] * i) + 0.7 * math.sin(steps[1] * i) + 0.12 * math.sin(steps[2] * i))
        )
    sound.add(start, out)


def music() -> Sound:
    rng = random.Random(2000)
    sound = Sound(BARS * BAR, MUSIC_RATE, loop=True)
    beat = BAR / 4.0
    for bar, chord in enumerate(PROGRESSION):
        at = bar * BAR
        held, picked = CHORDS[chord]
        for note in held:
            pad(sound, at - 0.6 if bar else BARS * BAR - 0.6, note, 0.055)
        # Two or three quiet notes of the chord, never on a pattern long enough to be a tune.
        places = [0.0, 1.5 if rng.random() < 0.5 else 2.0]
        if rng.random() < 0.55:
            places.append(3.0 if rng.random() < 0.5 else 3.5)
        previous = None
        for place in places:
            choices = [n for n in picked if n != previous]
            note = choices[int(rng.random() * len(choices))]
            previous = note
            marimba(sound, at + place * beat, note, 1.1, 0.085 + 0.025 * rng.random())
        for place in (1.0, 3.0):
            noise(sound, at + place * beat, 0.09, 3200.0, 1.6, 0.022, rng, attack=0.020, decay=0.025)
    return sound


# --- finishing, measuring and writing -------------------------------------------------------------


def band_limit(sound: Sound) -> None:
    """Nothing a tablet speaker cannot play, nothing that bites."""
    values = sound.samples
    filters = [rbj("high", sound.rate, 140.0, 0.707)]
    if sound.rate == RATE:
        filters.append(rbj("low", sound.rate, 7000.0, 0.707))
    if sound.loop:
        # Run over the end of the loop first, so that the filters arrive at the seam already moving.
        lead = values[-sound.rate :]
        values = lead + values
    for coefficients in filters:
        values = biquad(values, *coefficients)
    if sound.loop:
        values = values[sound.rate :]
    else:
        fade = round(0.004 * sound.rate)
        for i in range(fade):
            values[-1 - i] *= i / fade
    sound.samples = values


def k_weighted(values: list[float], rate: int) -> list[float]:
    """The two filters of ITU-R BS.1770, designed for this sample rate."""
    gain = 3.999843853973347
    a = 10.0 ** (gain / 40.0)
    w = TAU * 1681.974450955533 / rate
    alpha = math.sin(w) / (2.0 * 0.7071752369554196)
    cos_w = math.cos(w)
    root = 2.0 * math.sqrt(a) * alpha
    a0 = (a + 1) - (a - 1) * cos_w + root
    shelf = (
        a * ((a + 1) + (a - 1) * cos_w + root) / a0,
        -2 * a * ((a - 1) + (a + 1) * cos_w) / a0,
        a * ((a + 1) + (a - 1) * cos_w - root) / a0,
        2 * ((a - 1) - (a + 1) * cos_w) / a0,
        ((a + 1) - (a - 1) * cos_w - root) / a0,
    )
    return biquad(biquad(values, *shelf), *rbj("high", rate, 38.13547087602444, 0.5003270373238773))


def loudness(sound: Sound) -> float:
    """LUFS. A cue: its loudest 400 ms (a shorter one is padded with silence, as the ear hears it).
    The bed: the whole loop."""
    weighted = k_weighted(sound.samples, sound.rate)
    squares = [v * v for v in weighted]
    if sound.loop:
        mean = math.fsum(squares) / len(squares)
    else:
        window = round(0.4 * sound.rate)
        squares += [0.0] * max(0, window - len(squares))
        total = math.fsum(squares[:window])
        best = total
        for i in range(window, len(squares)):
            total += squares[i] - squares[i - window]
            best = max(best, total)
        mean = best / window
    return -0.691 + 10.0 * math.log10(mean)


def peak_db(sound: Sound) -> float:
    return 20.0 * math.log10(max(abs(v) for v in sound.samples))


def normalise(sound: Sound, target: float) -> None:
    """To the target loudness, or as near as the peak ceiling allows."""
    gain_db = min(target - loudness(sound), CUE_PEAK_DB - peak_db(sound))
    gain = 10.0 ** (gain_db / 20.0)
    sound.samples = [v * gain for v in sound.samples]


def pcm16(value: float) -> int:
    return max(-32767, min(32767, math.floor(value * 32767.0 + 0.5)))


def mulaw(sample: int) -> int:
    """ITU-T G.711 mu-law: 16 bits to 8, finest where the signal is quiet."""
    sign = 0x80 if sample < 0 else 0
    magnitude = min(abs(sample), 32635) + 132
    exponent = magnitude.bit_length() - 8
    mantissa = (magnitude >> (exponent + 3)) & 0x0F
    return ~(sign | (exponent << 4) | mantissa) & 0xFF


def riff(chunks: list[tuple[bytes, bytes]]) -> bytes:
    body = b"WAVE"
    for name, data in chunks:
        body += name + struct.pack("<I", len(data)) + data + b"\0" * (len(data) % 2)
    return b"RIFF" + struct.pack("<I", len(body)) + body


def wav_pcm16(sound: Sound) -> bytes:
    fmt = struct.pack("<HHIIHH", 1, 1, sound.rate, sound.rate * 2, 2, 16)
    data = struct.pack(f"<{len(sound.samples)}h", *(pcm16(v) for v in sound.samples))
    return riff([(b"fmt ", fmt), (b"data", data)])


def wav_mulaw(sound: Sound) -> bytes:
    fmt = struct.pack("<HHIIHHH", 7, 1, sound.rate, sound.rate, 1, 8, 0)
    data = bytes(mulaw(pcm16(v)) for v in sound.samples)
    return riff([(b"fmt ", fmt), (b"fact", struct.pack("<I", len(data))), (b"data", data)])


def build() -> list[tuple[str, Sound, bytes]]:
    built = []
    for stem, make, target in CUES:
        sound = make()
        band_limit(sound)
        normalise(sound, target)
        built.append((stem, sound, wav_pcm16(sound)))
    bed = music()
    band_limit(bed)
    normalise(bed, MUSIC_LOUDNESS)
    built.append(("music-home", bed, wav_mulaw(bed)))
    return built


def unmade(made: set[str]) -> list[str]:
    """The names the cue policy and the application's resources use that no file here has."""
    policy = (ROOT / "libs/core/src/feedback.cpp").read_text(encoding="utf-8")
    named = set()
    for takes_list in re.findall(r"_takes = \{([^}]*)\}", policy):
        named.update(re.findall(r'"([^"]+)"', takes_list))
    cmake = (ROOT / "apps/app/CMakeLists.txt").read_text(encoding="utf-8")
    embedded = re.search(r"set\(SNS_SOUND_NAMES([^)]*)\)", cmake)
    resources = set(embedded.group(1).split()) if embedded else set()
    problems = [f"the cue policy names {n}, which is not made" for n in sorted(named - made)]
    problems += [f"{n} is made but not embedded (apps/app/CMakeLists.txt)" for n in sorted(made - resources)]
    problems += [f"{n} is embedded but not made" for n in sorted(resources - made)]
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="write nothing; compare")
    parser.add_argument("--report", action="store_true", help="print length, peak and loudness")
    args = parser.parse_args()

    built = build()
    expected = {f"{stem}.wav" for stem, _, _ in built}

    if args.check:
        failures = 0
        for stem, _, data in built:
            path = OUT / f"{stem}.wav"
            if not path.is_file():
                print(f"MISSING {path}")
                failures += 1
            elif path.read_bytes() != data:
                print(f"DIFFERS {path} (regenerate with tools/design/make_sounds.py)")
                failures += 1
        for path in sorted(OUT.glob("*.wav")):
            if path.name not in expected:
                print(f"UNKNOWN {path} (tools/design/make_sounds.py does not make it)")
                failures += 1
        for problem in unmade({stem for stem, _, _ in built}):
            print(problem)
            failures += 1
        if failures:
            print(f"FAILED: {failures} sound(s) are not what the generator writes.")
            return 1
        print(f"OK: the {len(built)} sounds are what the generator writes.")
        return 0

    OUT.mkdir(parents=True, exist_ok=True)
    total = 0
    for stem, sound, data in built:
        (OUT / f"{stem}.wav").write_bytes(data)
        total += len(data)
        if args.report:
            print(
                f"{stem:12} {len(sound.samples) / sound.rate:7.3f} s  {sound.rate:5} Hz  "
                f"{len(data):7} bytes  peak {peak_db(sound):6.1f} dBFS  {loudness(sound):6.1f} LUFS"
            )
    print(f"wrote {len(built)} files, {total} bytes, to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
