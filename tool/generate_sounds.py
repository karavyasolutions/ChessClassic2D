#!/usr/bin/env python3
"""Generates the app's original sound effects by synthesis.

No recorded or third-party audio is used, so there is nothing to license.
Sounds are short 16-bit mono WAV files at 44.1 kHz.

Usage: python3 tool/generate_sounds.py [output_dir]
Default output: assets/sounds/
"""
import math
import os
import random
import struct
import sys
import wave

RATE = 44100


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def knock(freq, seconds, decay, noise=0.35, seed=1):
    """A wooden 'tock': a fast-decaying low tone with a short noise click."""
    rnd = random.Random(seed)
    out = []
    n = int(RATE * seconds)
    for i in range(n):
        t = i / RATE
        env = math.exp(-t * decay)
        # Pitch drops slightly, like a piece landing on a board.
        f = freq * (1 + 0.25 * math.exp(-t * 60))
        tone = math.sin(2 * math.pi * f * t) + 0.35 * math.sin(2 * math.pi * f * 2.6 * t)
        click = (rnd.random() * 2 - 1) * math.exp(-t * 400) * noise
        out.append((tone * env * 0.7) + click)
    return out


def bell(freq, seconds, decay=6.0):
    """A soft bell: fundamental plus inharmonic partials."""
    out = []
    n = int(RATE * seconds)
    partials = [(1.0, 1.0), (2.01, 0.45), (2.76, 0.25), (5.4, 0.08)]
    for i in range(n):
        t = i / RATE
        attack = min(1.0, t / 0.004)
        env = attack * math.exp(-t * decay)
        s = sum(a * math.sin(2 * math.pi * freq * k * t) for k, a in partials)
        out.append(s * env * 0.45)
    return out


def mix(*tracks):
    """Overlays (start_seconds, samples) tracks."""
    length = max(int(start * RATE) + len(s) for start, s in tracks)
    out = [0.0] * length
    for start, samples in tracks:
        offset = int(start * RATE)
        for i, v in enumerate(samples):
            out[offset + i] += v
    return out


def fade_out(samples, seconds=0.02):
    n = min(len(samples), int(RATE * seconds))
    for i in range(n):
        samples[-1 - i] *= i / n
    return samples


def normalise(samples, peak=0.8):
    top = max(abs(v) for v in samples) or 1
    return [v / top * peak for v in samples]


def note(name):
    """Frequency of a note like 'C5'."""
    names = {"C": -9, "D": -7, "Eb": -6, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    semis = names[name[:-1]] + (int(name[-1]) - 4) * 12
    return 440.0 * 2 ** (semis / 12)


SOUNDS = {
    # Piece placed on the board.
    "move": lambda: normalise(fade_out(knock(420, 0.12, 45)), 0.7),
    # Two quick knocks: the captured piece is knocked off.
    "capture": lambda: normalise(fade_out(mix(
        (0.0, knock(300, 0.14, 38, noise=0.5, seed=2)),
        (0.045, knock(520, 0.12, 50, noise=0.4, seed=3)),
    )), 0.85),
    # Rising two-note alert.
    "check": lambda: normalise(fade_out(mix(
        (0.0, bell(note("E5"), 0.3, 9)),
        (0.11, bell(note("A5"), 0.4, 8)),
    )), 0.75),
    # Rising major arpeggio.
    "win": lambda: normalise(fade_out(mix(
        (0.00, bell(note("C5"), 0.6)),
        (0.12, bell(note("E5"), 0.6)),
        (0.24, bell(note("G5"), 0.6)),
        (0.36, bell(note("C5") * 2, 0.9, 4.0)),
    )), 0.8),
    # Gentle falling minor figure.
    "lose": lambda: normalise(fade_out(mix(
        (0.00, bell(note("G4"), 0.5, 5)),
        (0.16, bell(note("Eb4"), 0.5, 5)),
        (0.32, bell(note("C4"), 0.9, 3.5)),
    )), 0.7),
    # Neutral open fifth.
    "draw": lambda: normalise(fade_out(mix(
        (0.00, bell(note("C5"), 0.8, 4.5)),
        (0.10, bell(note("G5"), 0.8, 4.5)),
    )), 0.7),
}


def write(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in samples))


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else os.path.join("assets", "sounds")
    os.makedirs(out_dir, exist_ok=True)
    for name, make in SOUNDS.items():
        samples = make() + silence(0.01)
        path = os.path.join(out_dir, f"{name}.wav")
        write(path, samples)
        print(f"{path}: {len(samples) / RATE:.2f} s")


if __name__ == "__main__":
    main()
