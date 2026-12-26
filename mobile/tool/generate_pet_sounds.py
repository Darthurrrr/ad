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

# Individual short, synthetic cues. Each profile has its own rhythm, pitch and
# timbre; these are game sounds, not recordings of the corresponding animal.
# (start, duration, start frequency, end frequency, volume)
INDIVIDUAL = {
    'shadow_cat': ([(0,.19,410,690,.24),(.15,.23,690,370,.23)], .40, 5.5),
    'velvet_cat': ([(0,.12,620,840,.19),(.14,.26,760,450,.21)], .20, 7.0),
    'sun_lion': ([(0,.28,260,420,.23),(.20,.22,400,245,.19)], .65, 3.5),
    'cloud_fox': ([(0,.10,900,1180,.18),(.13,.18,1050,760,.19)], .22, 6.5),
    'kitsune': ([(0,.13,700,1060,.20),(.17,.12,1130,820,.19),(.30,.15,940,570,.16)], .43, 5.0),
    'fosmerin': ([(0,.16,640,430,.20),(.15,.10,1050,680,.16),(.27,.18,800,490,.17)], .14, 4.0),
    'moss_turtle': ([(0,.27,260,370,.22),(.24,.18,310,230,.17)], .50, 2.5),
    'wood_mouse': ([(0,.09,1420,1880,.17),(.11,.10,1700,1250,.16),(.24,.09,1510,1750,.14)], .12, 7.5),
    'forest_raccoon': ([(0,.14,470,680,.19),(.16,.16,610,390,.19),(.34,.11,530,720,.14)], .48, 5.0),
    'paf': ([(0,.18,350,510,.22),(.20,.14,480,310,.18),(.37,.10,410,340,.14)], .32, 4.0),
    'river_otter': ([(0,.10,820,1120,.19),(.12,.10,1030,1340,.17),(.24,.18,1160,760,.19)], .30, 8.0),
    'tide_axolotl': ([(0,.12,690,300,.20),(.13,.12,920,420,.18),(.27,.15,770,310,.16)], .10, 4.5),
    'water_drop': ([(0,.12,1150,380,.20),(.15,.11,950,320,.16)], .08, 3.0),
    'tide_wisp': ([(0,.14,850,440,.17),(.10,.20,1260,680,.13),(.25,.15,1040,520,.15)], .28, 5.0),
    'neri': ([(0,.20,480,800,.17),(.12,.19,720,1080,.14),(.26,.18,900,620,.14)], .18, 4.0),
    'moss_wisp': ([(0,.30,520,600,.17),(.13,.26,780,900,.12),(.28,.20,1040,1100,.08)], .32, 2.0),
    'daffnia': ([(0,.32,430,650,.17),(.11,.30,860,1100,.11),(.26,.23,1290,1320,.08)], .08, 3.0),
    'ember_wisp': ([(0,.14,420,750,.18),(.12,.12,690,980,.14),(.27,.20,540,870,.15)], .48, 7.0),
    'aurora_owl': ([(0,.20,610,480,.19),(.22,.18,710,550,.17),(.42,.19,930,680,.12)], .25, 3.0),
    'flamme': ([(0,.24,310,610,.20),(.08,.22,640,890,.13),(.24,.17,820,560,.12)], .55, 4.5),
}
for pet, (notes, harmonic, vibrato) in INDIVIDUAL.items():
    duration = max(start + length for start, length, *_ in notes) + .035
    samples = []
    for i in range(int(duration * RATE)):
        t = i / RATE
        value = 0.0
        for start, length, f0, f1, volume in notes:
            local = t - start
            if 0 <= local < length:
                fade = min(1, local / .015, (length - local) / .055)
                phase = 2 * math.pi * (f0 * local + (f1-f0) * local * local / (2 * length))
                phase += .22 * math.sin(2 * math.pi * vibrato * local)
                tone = (math.sin(phase) + harmonic * math.sin(2 * phase)) / (1 + harmonic)
                value += volume * fade * tone
        samples.append(struct.pack('<h', int(max(-.9, min(.9, value)) * 32767)))
    with wave.open(str(ROOT / f'pet_{pet}.wav'), 'wb') as out:
        out.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        out.writeframes(b''.join(samples))
