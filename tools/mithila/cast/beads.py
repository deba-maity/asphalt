"""Fit Ketu's short necklace beneath the crossed strap and sash."""
from cord_fit import Fit
from cord import *
import sys

if __name__=='__main__':
    src=Source(CACHE/(sys.argv[1]+'-promise-ketu.glb'))
    c=Chain(src)
    m=Motion(sys.argv[2])
    n=int(sys.argv[4])
    f=np.linspace(0,len(m.samples)-1,n).round().astype(int)
    model=Fit(c,m,f,close=True)
    model.solve(sys.argv[3]+'-promise-ketu',int(sys.argv[5]))
