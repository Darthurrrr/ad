"""Create original pentatonic piano/chime notes and a seamless background loop."""
import math
import struct
import wave
from pathlib import Path
R = 22050
OUT = Path(__file__).resolve().parents[1] / 'assets/audio'
NOTES = [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33]

def save(name, values):
    peak=max(abs(v) for v in values) or 1
    gain=min(1, .8/peak)
    with wave.open(str(OUT/name),'wb') as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(R)
        f.writeframes(b''.join(struct.pack('<h',int(v*gain*32767)) for v in values))

def note(frequency,duration,sustain=False):
    out=[]
    for i in range(int(R*duration)):
        t=i/R
        if sustain:
            envelope=min(1,t/.12,(duration-t)/.12)*.18
        else:
            envelope=(1-math.exp(-t*35))*math.exp(-t*2.7)*.30
            envelope*=min(1,(duration-t)/.1)
        waveval=math.sin(2*math.pi*frequency*t)+.32*math.sin(2*math.pi*frequency*2*t)+.10*math.sin(2*math.pi*frequency*3*t)
        out.append(envelope*waveval)
    out[0]=0.0;out[-1]=0.0
    return out

for i,f in enumerate(NOTES):
    save(f'star_note_{i}.wav',note(f,1.6))
    # A long but finite tone, stopped when the player lifts their finger.
    save(f'star_comet_{i}.wav',note(f,5.0,True))
# 12-second loop: slow pads and quiet sparkling notes in C pentatonic.
duration=12
music=[0.0]*(R*duration)
for i in range(len(music)):
    t=i/R; envelope=min(1,t/1.5,(duration-t)/1.5)
    music[i]=envelope*.025*sum(math.sin(2*math.pi*f*t) for f in (130.81,164.81,196.0))
for k,f in enumerate([523.25,659.25,783.99,659.25,440,523.25,659.25,587.33]):
    n=note(f,1.8)
    start=int((.4+k*1.4)*R)
    for j,x in enumerate(n):
        if start+j<len(music):music[start+j]+=x*.12
fade=int(.3*R)
for i in range(fade): music[-1-i]*=i/fade
save('star_piano_music.wav',music)
