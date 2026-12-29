"""Check the exported guardian birds at rest and the seams of their moving parts."""
import numpy as np
from atelier import Model, models
from pakshi import Ledge
from tara_check import crossing


def inspect(name):
    m = Model(models / (name+'.glb'))
    def geometry(label):
        nd = m.j['nodes'][m.nameid(label)]
        for pr in m.j['meshes'][nd['mesh']]['primitives']:
            v = m.arr(pr['attributes']['POSITION'])
            f = m.arr(pr['indices']).reshape(-1,3)
            yield m.j['materials'][pr['material']]['name'],v,f
    _,v,f = next(geometry('Weathered basalt'))
    rock = v[f]
    parts = {label:(v,f) for label,v,f in geometry('Grasp of stone')}
    ledge = Ledge(m)
    pads,tri = parts['Digital pads']
    if crossing(pads[tri],rock).size:
        raise ValueError(name+' has a pad crossing the ledge')
    feet = []
    for side in (-1,1):
        feet.append(min(y-ledge.top(x,z) for x,y,z in pads if side*x>0 and y<-.77))
    if min(feet)<0. or max(feet)>.001:
        raise ValueError(name+' has an unseated foot')
    horn,f = parts['Hook of horn']
    claws = np.split(horn[f],8)
    for i,claw in enumerate(claws):
        if crossing(claw,rock).size or any(crossing(claw,other).size for other in claws[:i]):
            raise ValueError(f'{name} has an overlapping claw {i}')
    motion = m.j['animations'][0]
    moving = set()
    for ch in motion['channels']:
        part = m.j['nodes'][ch['target']['node']]['name']
        moving.add(part)
        samp = motion['samplers'][ch['sampler']]
        q = m.arr(samp['output'])
        if not np.allclose(q[0],q[-1],atol=1.e-5):
            raise ValueError('Incomplete loop on '+part)
    required = {'West','East','Ruff','Mandible','Gaze','Flight -1','Flight 1','Nictation'}
    if moving!=required:
        raise ValueError(str(moving.symmetric_difference(required)))
    print(name,'pad gaps (mm)',np.round(np.array(feet)*1000,3),'eight claws clear, eight loops closed')


if __name__=='__main__':
    for bird in ('Jatayu','Sampati','Garuda'):
        inspect(bird)
