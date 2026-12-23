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
FREQ = 2048
HARMONICS = ((1, 1.0), (3, 0.33), (5, 0.2))
BEEP = 0.1
STEP = 0.2  # beep plus gap
GROUP = 1.25  # four beeps plus pause
GROUPS = 8
FADE = 0.005
PEAK = 10 ** (-3 / 20)


def beep():
    n = round(BEEP * RATE)
    fade = round(FADE * RATE)
    tone = [
        min(1.0, i / fade, (n - 1 - i) / fade)
        * sum(a * math.sin(2 * math.pi * FREQ * h * i / RATE) for h, a in HARMONICS)
        for i in range(n)
    ]
    scale = PEAK * 32767 / max(map(abs, tone))
    return array.array("h", (round(x * scale) for x in tone))


samples = array.array("h", [0]) * round(GROUPS * GROUP * RATE)
tone = beep()
for group in range(GROUPS):
    for i in range(4):
        start = round((group * GROUP + i * STEP) * RATE)
        samples[start : start + len(tone)] = tone

if sys.byteorder == "big":
    samples.byteswap()

with wave.open(sys.argv[1], "wb") as out:
    out.setnchannels(1)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes(samples.tobytes())
