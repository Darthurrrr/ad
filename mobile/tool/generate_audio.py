"""Generate original, local sound effects and a seamless ambient music loop."""
import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'audio'
TAU = 2 * math.pi

def write(name, samples):
    with wave.open(str(OUT / name), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, x)) * 32767)) for x in samples))

def bell(freq, seconds, volume=.18):
    result = []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        env = (1 - math.exp(-t * 35)) * math.exp(-t * 3.6)
        # Bell-like overtones, soft attack and a gentle tail.
        result.append(volume * env * (math.sin(TAU * freq * t) + .3 * math.sin(TAU * freq * 2.01 * t) + .12 * math.sin(TAU * freq * 3.98 * t)))
    return result

def mix(target, source, start):
    start = int(start * RATE)
    for i, v in enumerate(source):
        if start + i < len(target):
            target[start + i] += v

# Four eight-second chords with a short overlap. Fades at the loop boundary.
length = 32
samples = [0.0] * (length * RATE)
chords = [(130.81, 164.81, 196.00), (110.00, 130.81, 164.81),
          (87.31, 130.81, 174.61), (98.00, 123.47, 146.83)]
for n, chord in enumerate(chords):
    for i in range(8 * RATE):
        t = i / RATE
        env = min(1.0, t / 1.5, (8 - t) / 1.5)
        samples[n * 8 * RATE + i] += .034 * env * sum(
            math.sin(TAU * f * t) + .18 * math.sin(TAU * f * 2 * t) for f in chord)
melody = [523.25, 659.25, 783.99, 659.25, 440.00, 523.25, 659.25, 523.25,
          349.23, 440.00, 523.25, 440.00, 392.00, 493.88, 587.33, 493.88]
for i, freq in enumerate(melody):
    mix(samples, bell(freq, 1.6, .055), i * 2 + .3)
write('valley_music.wav', samples)
for name, notes in [('pet_cuddle.wav', (659.25, 783.99)), ('pet_happy.wav', (523.25, 659.25, 880.00)), ('soft_ui.wav', (783.99, 1046.50))]:
    result = [0.0] * int(RATE * 1.0)
    for i, f in enumerate(notes):
        mix(result, bell(f, .7, .12), i * .105)
    write(name, result)
