"""Deterministic, oscillator-only notification sounds. No sample inputs."""
import math as m
import struct
import wave
from pathlib import Path
RATE=44100
ROOT=Path(__file__).resolve().parents[1]
def render(path, high, beats, amplitudes, pitches):
    pitch_bend=21 if high else 16
    total=[0.] * round((beats[-1]+.110)*RATE)
    for j,(start,amp,f) in enumerate(zip(beats,amplitudes,pitches)):
        phase=.36+j*1.71
        width=(.00425 if high else .00542)*(1 if amp>.6 else .94)
        for n in range(round(.093*RATE)):
            t=n/RATE
            q=t/width
            env=(q*m.exp(1-q))**1.26
            freq=f+pitch_bend*(1-m.exp(-t/.010))-5*m.cos(m.tau*62*t)
            phase+=m.tau*freq/RATE
            direct=m.sin(phase)+.018*m.sin(2*phase+.7)*m.exp(-t/.013)+.008*m.sin(3.04*phase)
            ringing=.022*m.sin(m.tau*(f*.986)*t+j)*m.exp(-t/.023)*(1-m.exp(-t/.003))
            taper=.5+.5*m.cos(m.pi*max(0.,t-.074)/.019)
            total[round(start*RATE)+n]+=amp*(env*direct+ringing)*taper
    assert max(map(abs,total))<.95
    with wave.open(str(path),'wb') as w:
        w.setparams((1,2,RATE,0,'NONE','not compressed'))
        w.writeframes(struct.pack('<%dh'%len(total),*(round(32767*s) for s in total)))
if __name__=='__main__':
    render(ROOT/'cue_start.wav',True,[.010,.080,.149,.228],[.746,.366,.339,.742],[953,948,950,957])
    render(ROOT/'cue_end.wav',False,[.011,.104,.196],[.750,.391,.365],[720,715,713])
