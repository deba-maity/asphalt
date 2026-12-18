"""A tile of surface slopes and crest heights for the rivers of Kosala.

Fourier synthesis makes the data periodic at every edge and avoids repeated
rows of identical waves. The renderer advects two rotated copies at
different speeds, so individual ripples build, scatter and decay.
"""
import numpy as np
from pathlib import Path
from PIL import Image

N=256
FOLDER=Path(__file__).resolve().parents[3]/'ramayana/mithila/space/art'


def ripple():
    rng=np.random.default_rng(89811)
    f=np.fft.fftfreq(N)*N
    x,z=np.meshgrid(f,f)
    energy=(.46*x*x+z*z+.018)
    radii=np.sqrt(energy)
    damp=np.exp(-38./energy-energy/2604.)
    power=damp/energy**1.87
    wind=(x*.29+z*.94)**2/(.01+x*x+z*z)
    gain=np.sqrt(power*(.256+.743*wind))
    phasor=np.fft.fft2(rng.standard_normal((N,N)))*gain
    phasor[0,0]=0.

    def from_spectrum(sig):
        a=np.fft.ifft2(sig).real
        return a/a.std()
    slope_x=from_spectrum(1j*x*phasor)
    slope_z=from_spectrum(1j*z*phasor)
    height=from_spectrum(phasor)
    crest=from_spectrum(phasor*radii)
    rgb=np.stack((slope_x*.148+.5,slope_z*.148+.5,.5+.091*height+.069*crest),axis=-1)
    image=Image.fromarray(np.rint(np.clip(rgb,0,1)*255).astype('uint8'))
    dest=FOLDER/'kosala-water-normal.webp'
    image.save(dest,lossless=True,method=6)
    print('Wavefield',dest.stat().st_size)

if __name__=='__main__':
    ripple()
