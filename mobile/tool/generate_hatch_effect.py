"""Generate an original magical rise, impact and chime for egg hatching."""
import math
import random
import struct
import wave
from pathlib import Path

rate = 22050
duration = 3.2
rng = random.Random(723)
frames = []
for i in range(int(rate * duration)):
    t = i / rate
    # A soft rising shimmer, followed by an airy impact and an arpeggio.
    rise = max(0.0, min(1.0, t / .75)) * max(0.0, min(1.0, (1.02-t)/.2))
    phase = 2 * math.pi * (280*t + 310*t*t)
    value = .07 * rise * (math.sin(phase) + .35 * math.sin(phase*1.5))
    if .8 <= t < 1.25:
        x = t - .8
        value += .12 * math.exp(-x*10) * (rng.random()*2-1)
        value += .15 * math.exp(-x*6) * math.sin(2*math.pi*(140*x-32*x*x))
    for start, freq, amplitude in [(0.83,523.25,.11),(.98,659.25,.10),(1.13,783.99,.10),(1.30,1046.5,.09),(1.55,1318.51,.065)]:
        x=t-start
        if x>0:
            envelope=(1-math.exp(-x*32))*math.exp(-x*2.2)
            value += amplitude*envelope*(math.sin(2*math.pi*freq*x)+.28*math.sin(2*math.pi*freq*2.01*x))
    frames.append(struct.pack('<h',int(max(-1,min(1,value))*32767)))
path=Path(__file__).resolve().parents[1]/'assets/audio/egg_hatch.wav'
with wave.open(str(path),'wb') as out:
    out.setparams((1,2,rate,0,'NONE','not compressed'))
    out.writeframes(b''.join(frames))
