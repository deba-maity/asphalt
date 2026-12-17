"""Check stationary and moving limits for the ornamental wheel and bank."""
from math import cos, sin, tau
from pathlib import Path
import sys
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import author_courtyard as art
import sluice
import river_plants


def parts(func):
    s=art.Set()
    func(s)
    return {k:np.array(v[0]) for k,v in s.zones[s.zone].items()}


if __name__=="__main__":
    wheel=parts(sluice.wheel)
    stand=parts(sluice.stand)
    p=np.concatenate(list(wheel.values()))
    radius=np.linalg.norm(p[:,:2],axis=1)
    spokes=p[radius>.33]
    basin=np.max(stand['water'][:,1])
    height=1.55-radius.max()
    assert .03<height<basin
    assert abs(spokes[:,2]).max()<.49
    assert max(np.linalg.norm(p[abs(p[:,2])>.6,:2],axis=1))<.201
    frame=np.concatenate([v for k,v in stand.items() if k!='water'])
    edge=min(abs(frame[frame[:,1]>.3,2]))
    assert edge>.49
    for angle in np.linspace(.0,tau,360,endpoint=False):
        y=p[:,0]*sin(angle)+p[:,1]*cos(angle)+1.55
        assert np.min(y)>0. and np.min(y)<basin
    print("Floor clearance mm",round(height*1000.),"water mm",round(basin*1000.))
    for fn in (river_plants.lotuses,river_plants.banks):
        v=parts(fn)['rushes']
        assert np.isfinite(v).all()
        print(fn.__name__,len(v)//3,"triangles",v.min(0).round(3),v.max(0).round(3))
