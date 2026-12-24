#!/usr/bin/env python3
# SPDX-License-Identifier: CC0-1.0
"""Generate the "Digital Alarm" sound.

make-digital-alarm.py digital-alarm.wav
flac --best digital-alarm.wav -o data/sounds/alarms/digital-alarm.flac
"""

import array
import math
import sys
import wave

RATE = 44100
# Soft mallet chime. The ear is most sensitive from 2 to 4 kHz, so the notes
# stay near 1 kHz and below, start gently and ring out.
NOTES = (523.25, 659.25, 783.99, 1046.5)  # C5 E5 G5 C6
PARTIALS = ((1, 1.0), (2, 0.2), (3, 0.05))
STEP = 0.18  # between note starts
NOTE = 0.9
GROUP = 2.0  # four notes plus pause
GROUPS = 5
ATTACK = 0.02
DECAY = 0.3  # time constant of the ring out
RELEASE = 0.05
PEAK = 10 ** (-9 / 20)


def note(freq):
    n = round(NOTE * RATE)
    tone = []
    for i in range(n):
        t = i / RATE
        envelope = min(1.0, t / ATTACK, (n - 1 - i) / (RELEASE * RATE))
        tone.append(
            envelope
            * math.exp(-t / DECAY)
            * sum(a * math.sin(2 * math.pi * freq * h * t) for h, a in PARTIALS)
        )
    return tone


mix = [0.0] * round(GROUPS * GROUP * RATE)
for index, freq in enumerate(NOTES):
    tone = note(freq)
    for group in range(GROUPS):
        start = round((group * GROUP + index * STEP) * RATE)
        for i, x in enumerate(tone):
            mix[start + i] += x

scale = PEAK * 32767 / max(map(abs, mix))
samples = array.array("h", (round(x * scale) for x in mix))

if sys.byteorder == "big":
    samples.byteswap()

with wave.open(sys.argv[1], "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(samples.tobytes())
