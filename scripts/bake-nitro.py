"""Build the original stereo boost valve, pressure loop and blow-off in a single bank."""
from pathlib import Path
import subprocess
import sys

import numpy as np


rate = 44100
rng = np.random.default_rng(8306)
root = Path(__file__).resolve().parents[1]


def air(seconds, low, high):
    n = round(rate * seconds)
    bins = np.fft.rfftfreq(n, 1 / rate)
    response = (1 - np.exp(-(bins / low) ** 4)) * np.exp(-(bins / high) ** 3)
    signal = np.fft.irfft(np.fft.rfft(rng.normal(size=n)) * response, n)
    return signal / np.sqrt(np.mean(signal * signal))


def channel(side):
    # The join at 0.55 s leads into a periodic 1.5 s pressure bed. The release
    # lives at 2.05 s and can be triggered even if boost is tapped very briefly.
    a = np.arange(round(rate * .55)) / rate
    l = np.arange(round(rate * 1.5)) / rate
    r = np.arange(round(rate * .68)) / rate
    engine = np.sin(2*np.pi*(54*l + .08*np.sin(2*np.pi*4*l)))
    bed = (.11*engine + .095*air(1.5, 90, 760) + .049*air(1.5, 710, 3600)) * (1 + .11*np.cos(2*np.pi*6*l))
    strike = .29*np.exp(-a*55)*np.sin(2*np.pi*(440*a - 130*a*a))
    spool = np.sin(2*np.pi*(56*a+155*a*a))
    onset = strike + (.18*spool + .14*air(.55, 120, 1700)) * (1-np.exp(-a*38))*np.exp(-2*a)
    onset += .19*air(.55, 1000, 6800)*np.exp(-a*8)
    # Extend the same periodic sound through the end of the attack.
    blend = np.clip((a-.21)/.34, 0, 1)
    onset = onset*(1-blend) + bed[-len(a):]*blend
    vent = (.20*air(.68, 640, 5200) + .10*air(.68, 140, 1300)) * np.exp(-r*7.5)
    vent *= (1-np.exp(-r*120))*(.78+.22*np.cos(2*np.pi*(22*r-9*r*r)))
    vent += .09*np.sin(2*np.pi*(175*r-80*r*r))*np.exp(-r*14)
    return np.concatenate((onset,bed,vent)) * side


left = channel(1)
right = .45*left + .55*channel(.99)
samples = np.stack((left,right),axis=1)
samples = (samples * (.90/np.abs(samples).max())).astype('<f4')
subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'ffmpeg', '-hide_banner', '-loglevel','error',
                '-y','-f','f32le','-ar',str(rate),'-ac','2','-i','pipe:0',
                '-c:a','libmp3lame','-q:a','3','-write_xing','1',
                str(root/'src/cinematic/nitro-pressure.mp3')], input=samples.tobytes(),check=True)

# The latch spring snaps first. The panel and weather seal land a beat later.
t = np.arange(round(rate*.34))/rate
door = .3*np.exp(-t*140)*np.sin(2*np.pi*890*t) + .19*air(.34,1100,5900)*np.exp(-t*115)
age = np.maximum(0,t-.048)
door += (t>=.048)*(1-np.exp(-age*220))*(.68*np.sin(2*np.pi*(85*age-53*age*age))*np.exp(-age*24)
        + .19*air(.34,140,1600)*np.exp(-age*32))
subprocess.run([sys.argv[1] if len(sys.argv)>1 else 'ffmpeg','-hide_banner','-loglevel','error','-y',
                '-f','f32le','-ar',str(rate),'-ac','1','-i','pipe:0','-c:a','libmp3lame','-q:a','3',
                str(root/'src/cinematic/boarding-latch.mp3')],input=door.astype('<f4').tobytes(),check=True)
