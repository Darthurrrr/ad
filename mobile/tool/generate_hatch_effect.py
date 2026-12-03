"""Create quiet shell rustles and a soft, airy reward sound locally.

The reward clip starts with a little shell rustle, then swells as the pet
appears (the reveal begins about 0.68 seconds after the last egg hit).
No sharp impulse, impact, or loud noise burst is used.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio'
TAU = math.tau


def write(name, samples):
    assert max(map(abs, samples), default=0) < 1
    with wave.open(str(OUT / name), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(b''.join(struct.pack('<h', round(value * 32767)) for value in samples))


def soft_env(t, start, end):
    """Smooth, zero-slope fade in and out between start and end."""
    if t <= start or t >= end:
        return 0.0
    return math.sin(math.pi * (t-start)/(end-start)) ** 2


def shell(tier, duration=.38):
    """Overlapping rounded, filtered rustles, rather than a sharp click."""
    rng = random.Random(831 + tier)
    slow = fast = 0.0
    samples = []
    # Spaced, short scrapes suggest small pieces of shell moving.
    grains = [(0.0, .10, 1.0), (.075, .19, .75), (.155, .29, .50)]
    for i in range(round(RATE*duration)):
        t = i/RATE
        white = rng.uniform(-1, 1)
        slow += .035*(white-slow)
        fast += .22*(white-fast)
        band = fast-slow
        envelope = sum(gain*soft_env(t, start, end) for start, end, gain in grains)
        samples.append(.38 * band * envelope)
    return samples


for stage in range(5):
    write(f'egg_tap_tier{stage}.wav', shell(stage))

# A longer, still soft rustle for the shell changing to the next tier.
base = shell(8, .6)
second = shell(11, .38)
for i, value in enumerate(second):
    j = i + round(RATE*.18)
    if j < len(base):
        base[j] += .55*value
write('egg_crack_upgrade.wav', base)

# One continuous rising breath followed by warm, slowly blooming overtones.
# This is intentionally different from the previous short bell arpeggio.
duration = 3.2
rng = random.Random(413)
filtered = 0.0
crack = shell(3)
hatch = []
for i in range(round(RATE*duration)):
    t = i/RATE
    filtered += .055*(rng.uniform(-1,1)-filtered)
    breath = .085*soft_env(t,.06,1.5)*filtered
    swell = soft_env(t,.35,2.85)
    # Low, mellow chord; each component has a rounded envelope and no transient.
    chord = sum(a*math.sin(TAU*f*t) for f,a in [(392.0,.050),(493.88,.037),(587.33,.035),(783.99,.025)])
    high = .035*soft_env(t,.72,2.35)*math.sin(TAU*(784*t+60*t*t))
    initial_crack = .6*crack[i] if i < len(crack) else 0.0
    hatch.append(initial_crack + breath + swell*chord + high)
write('egg_hatch.wav', hatch)
