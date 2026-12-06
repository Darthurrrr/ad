"""Generate short, original tonal pet effects (mono 16 kHz PCM)."""
import math
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / 'assets/audio'
RATE = 16000
# Notes overlap softly; these are stylised cues, not recordings of animals.
SOUNDS = {
    'pet_cat': [(0, .18, 680, 940, .28), (.14, .20, 940, 610, .23)],
    'pet_fox': [(0, .12, 800, 1100, .24), (.13, .17, 1040, 720, .22)],
    'pet_soft': [(0, .23, 330, 500, .24), (.18, .18, 440, 310, .16)],
    'pet_water': [(0, .13, 780, 350, .22), (.12, .12, 1060, 470, .19), (.24, .14, 850, 400, .17)],
    'pet_chime': [(0, .3, 740, 740, .20), (.10, .27, 1108, 1108, .14), (.20, .2, 1480, 1480, .08)],
    'pet_magic': [(0, .3, 380, 760, .22), (.12, .25, 570, 950, .13)],
    'pet_bird': [(0, .12, 1200, 1650, .20), (.14, .16, 1500, 1100, .20)],
    'pet_moth': [(0, .25, 560, 810, .16), (.08, .25, 840, 1215, .1)],
    'pet_aurora': [(0, .27, 660, 990, .19), (.10, .26, 990, 1320, .13)],
    'pet_sakura': [(0, .18, 880, 660, .19), (.15, .26, 1108, 830, .15)],
    'pet_marta': [(0, .14, 650, 380, .22), (.13, .13, 890, 530, .19), (.27, .13, 780, 460, .16)],
    'pet_lunaria': [(0, .34, 740, 740, .18), (.12, .29, 1108, 1108, .14), (.22, .21, 1479, 1479, .08)],
    'pet_noctarrius': [(0, .21, 390, 240, .24), (.16, .17, 640, 350, .17), (.30, .14, 450, 290, .14)],
    'pet_leviathan': [(0, .37, 210, 330, .21), (.09, .30, 420, 660, .13), (.21, .23, 840, 660, .09)],
}
for name, notes in SOUNDS.items():
    duration = max(start + length for start, length, *_ in notes) + .035
    samples = []
    for i in range(int(duration * RATE)):
        t = i / RATE
        value = 0.0
        for start, length, f0, f1, volume in notes:
            local = t - start
            if 0 <= local < length:
                fade = min(1, local / .018, (length - local) / .06)
                phase = 2 * math.pi * (f0 * local + (f1-f0) * local * local / (2 * length))
                value += volume * fade * math.sin(phase)
        samples.append(struct.pack('<h', int(max(-.9, min(.9, value)) * 32767)))
    with wave.open(str(ROOT / f'{name}.wav'), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(b''.join(samples))
