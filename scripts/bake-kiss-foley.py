"""Render original lip contact, fabric and close-microphone breath for Mercer Yard."""
from pathlib import Path
import subprocess

import imageio_ffmpeg
import numpy as np

RATE = 48000
OUT = Path(__file__).resolve().parents[1] / "src/cinematic"
rng = np.random.default_rng(42871)


def air(seconds, bands):
    n = round(seconds*RATE)
    freq = np.fft.rfftfreq(n, 1/RATE)
    response = np.zeros_like(freq)
    for centre, width, level in bands:
        response += level*np.exp(-.5*((freq-centre)/width)**2)
    wave = np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*response, n)
    return wave / max(.001,np.sqrt(np.mean(wave**2)))


def breath(seconds, outward=False):
    u = np.linspace(0,1,round(seconds*RATE))
    # Filtered air passes the lips more freely as the mouth opens. Keep the
    # breath unvoiced, with a slow onset and an irregular fall into the room.
    a = air(seconds,[(520,215,.74),(1250,340,.64),(2650,480,.21)])
    b = air(seconds,[(300,130,.52),(840,240,.68),(1870,370,.39),(6200,510,.14)])
    motion = np.sin(np.pi*u)**1.7 * (.82+.12*np.sin(9.5*u+.4)+.06*np.sin(26*u))
    return motion*(a*(u if outward else 1-u)+b*(1-u if outward else u))


def contact(release):
    seconds = .165 if release else .114
    t = np.arange(round(seconds*RATE))/RATE
    wave = np.zeros_like(t)
    # Air pressure releases in two soft pulses with very short cavity resonance.
    for lag, hz, amp in [(0,790,.40),(.006,1380,.24),(.016,460,.32),(.026,2050,.07)]:
        d = np.maximum(0,t-lag)
        env = (1-np.exp(-d*4600))*np.exp(-d*(77 if release else 115))*(t>=lag)
        phase = 2*np.pi*(hz*d+(47 if release else -38)*(1-np.exp(-120*d))/12)
        wave += amp*np.sin(phase)*env
    noise = air(seconds,[(1050,340,.7),(2250,380,1.),(4400,720,.21)])
    return wave + noise*(1-np.exp(-t*1900))*np.exp(-t*(68 if release else 105))*.21


def cloth(seconds):
    t=np.arange(round(seconds*RATE))/RATE
    env=np.sin(np.pi*t/seconds)**2
    return air(seconds,[(1350,520,.25),(3400,840,.65),(6050,1550,.45)])*env*(.56+.44*np.sin(2*np.pi*(42*t-13*t*t))**2)


def layer(mix, sound, start, level, pan):
    i=round(start*RATE)
    gain=np.sqrt([(1-pan)/2,(1+pan)/2])*level
    mix[i:i+len(sound)] += sound[:,None]*gain


def encode(name,mix):
    # A dry, close source with very short, quiet street reflections. The
    # production music and crowd remain independently duckable in the game.
    stereo=mix.copy()
    for ms,vol in [(12,.046),(23,.034),(41,.019)]:
        shift=round(RATE*ms/1000)
        stereo[shift:]+=mix[:-shift,::-1]*vol
    pcm=np.tanh(stereo*1.15).astype("<f4")
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),"-loglevel","error","-y","-f","f32le",
                    "-ar",str(RATE),"-ac","2","-i","pipe:0","-codec:a","libmp3lame","-b:a","128k",
                    str(OUT/(name+".mp3"))], input=pcm.tobytes(),check=True)


finish=np.zeros((round(3.04*RATE),2))
layer(finish,cloth(.33),.025,.022,-.38)
layer(finish,breath(.52),.15,.050,-.19)
layer(finish,contact(False),.697,.63,.03)
layer(finish,cloth(.29),1.16,.012,.20)
layer(finish,contact(True),1.835,.78,.09)
layer(finish,breath(.78,True),1.99,.067,.21)
layer(finish,cloth(.28),2.50,.016,-.20)
encode("victory-kiss",finish)

pit=np.zeros((round(.53*RATE),2))
layer(pit,cloth(.18),0,.021,-.16)
layer(pit,contact(True),.15,.61,.03)
layer(pit,breath(.17,True),.29,.027,.13)
encode("pit-kiss-contact",pit)
