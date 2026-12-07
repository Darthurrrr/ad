"""Generate two original, gently rising evolution cues (no external samples)."""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio'


def generate(stage):
    duration = 2.2 if stage == 1 else 2.7
    samples = [0.0] * int(RATE * duration)
    notes = ([523.25, 659.25, 783.99, 1046.5] if stage == 1 else
             [392.0, 523.25, 659.25, 783.99, 1046.5, 1318.51])
    for n, freq in enumerate(notes):
        start = int((.12 + n * (.19 if stage == 1 else .17)) * RATE)
        for i in range(start, len(samples)):
            t = (i - start) / RATE
            envelope = (1 - math.exp(-t * 22)) * math.exp(-t * 2.7)
            samples[i] += .105 * envelope * (math.sin(2*math.pi*freq*t) +
                          .25*math.sin(2*math.pi*freq*2.01*t))
    # A soft low shimmer gives the final form a richer, more ceremonial cue.
    if stage == 2:
        for i in range(len(samples)):
            t = i / RATE
            env = min(1, t / .4) * math.exp(-t * 1.7)
            samples[i] += .035 * env * math.sin(2*math.pi*196*t)
    fade = int(.12 * RATE)
    for i in range(len(samples)-fade, len(samples)):
        samples[i] *= (len(samples)-1-i)/fade
    peak = max(abs(x) for x in samples)
    scale = min(1, .8 / peak)
    path = OUT / f'evolution_stage{stage}.wav'
    with wave.open(str(path), 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(b''.join(struct.pack('<h', int(x*scale*32767)) for x in samples))


if __name__ == '__main__':
    for stage in (1, 2):
        generate(stage)
