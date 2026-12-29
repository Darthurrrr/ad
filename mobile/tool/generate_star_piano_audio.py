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
# A 21-second, 0.7-second-beat accompaniment aligned to the chart.
# Gentle chord changes and low arpeggios leave space for the player's notes.
duration=21.0
music=[0.0]*int(R*duration)
chords=[(130.81,164.81,196.00),(110.00,130.81,164.81),
        (87.31,130.81,174.61),(98.00,123.47,146.83),(130.81,164.81,196.00)]
for bar,chord in enumerate(chords):
    start=bar*4.2
    for i in range(int(R*4.2)):
        t=i/R; at=int(start*R)+i
        if at>=len(music): break
        envelope=min(1,t/1.0,(4.2-t)/1.0)
        music[at]+=.018*envelope*sum(math.sin(2*math.pi*f*t)+.16*math.sin(2*math.pi*f*2*t) for f in chord)
    for beat in range(6):
        freq=chord[[0,1,2,1,2,1][beat]]*2
        tone=note(freq,1.25)
        at=int((start+beat*.7)*R)
        for j,x in enumerate(tone):
            if at+j<len(music):music[at+j]+=x*.11
# Short fades at the loop boundary prevent clicks.
fade=int(.5*R)
for i in range(fade):
    music[i]*=i/fade
    music[-1-i]*=i/fade
save('star_piano_music.wav',music)
