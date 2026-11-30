"""Synthesize the original engines, tire wash and cloth snap for the starting film."""
import math
import sys
import wave

import numpy as np

rate = 44100
seconds = 7.84
time = np.arange(round(seconds * rate)) / rate
rng = np.random.default_rng(491)
mix = np.zeros((len(time), 2))


def envelope(points):
    t, y = zip(*points)
    return np.interp(time, t, y)


def pan(sound, balance):
    mix[:, 0] += sound * math.sqrt((1 - balance) / 2)
    mix[:, 1] += sound * math.sqrt((1 + balance) / 2)


def engine(rpm_curve, firing, levels, balance, metallic):
    rpm = envelope(rpm_curve)
    freq = rpm * firing / 60
    phase = 2 * np.pi * np.cumsum(freq * (1 + .004 * np.sin(time*39))) / rate
    block = np.zeros_like(time)
    for i in range(1, 9):
        block += np.sin(phase * i + i * .18) / (i ** (1.25 - metallic * .28))
    block += .21 * np.sin(phase * .5) + .115 * np.sin(phase*1.5 + np.sin(time*21)*.13)
    pan(np.tanh(block*.87) * envelope(levels), balance)


engine([(0,1040),(1.35,1300),(1.9,1900),(2.58,4400),(2.86,4600),(3.42,1900),
        (4.30,1340),(5.9,1570),(6.78,2500),(7.18,3400),(7.83,5800)], 4,
       [(0,.09),(1.62,.13),(2.1,.26),(2.84,.36),(3.5,.12),(5,.08),(6.58,.14),(7.84,.37)], -.30, .25)
engine([(0,1300),(2.8,1800),(3.4,2700),(3.90,5900),(4.08,6800),(4.61,2700),(5,1450),
        (6.7,2000),(7.6,4500),(7.84,3200)], 2,
       [(0,.026),(3,.03),(3.53,.20),(4.10,.28),(4.7,.049),(6.8,.037),(7.84,.14)], .55, .91)
# Low crowd wash, two footfalls, flag snaps and tire noise.
noise = rng.normal(0, 1, len(time))
smooth = np.convolve(noise, np.ones(35)/35, mode="same")
pan(smooth * .10, -.12)
for when, balance in [(4.55,-.09),(5.15,.01)]:
    t = np.maximum(time-when, 0)
    heel = (time >= when) * np.exp(-t*32) * (1-np.exp(-t*250))
    pan(heel * (.080*np.sin(2*np.pi*(89*t-22*t*t)) + .17*smooth), balance)
for when, strength in [(5.84,.22),(6.64,.28)]:
    tau=np.maximum(0,time-when)
    burst=(time>=when)*np.exp(-tau*29)*(1-np.exp(-tau*220))
    pan(burst*(noise-.45*np.roll(noise,1))*strength,-.08)
pan(smooth * envelope([(0,0),(6.9,0),(7.4,.22),(7.84,.12)]), .22)
fade=envelope([(0,0),(.18,1),(7.58,1),(7.84,0)])
mix *= fade[:,None]
with wave.open(sys.argv[1], "wb") as output:
    output.setparams((2,2,rate,0,"NONE","not compressed"))
    output.writeframes((np.clip(mix,-1,1)*27700).astype("<i2").tobytes())
