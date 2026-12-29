"""Inspect body proportions at the actual shot times, without rendering or assigning art scores.

The available skin stops under the blouse. Measure its fabric for those
models. Values are in unscaled rig millimetres in the upper spine frame.
Shoulder span includes the top of each upper arm. The cross sections use
the complete triangle edges even on garments with few vertices.
"""
import argparse
import csv
import json
from pathlib import Path
import numpy as np

from deformation import models, skin, pose
from posecheck import Body, angle


def section(edges,p,y):
    a,b = edges.T
    below = p[:,1]<y
    select = below[a]!=below[b]
    if not select.any():
        return None
    lo,hi = p[a[select]],p[b[select]]
    t = (y-lo[:,1])/(hi[:,1]-lo[:,1])
    q = lo+(hi-lo)*t[:,None]
    return 1000*np.ptp(q[:,0])


def channels(b):
    m = b.model
    torso = next((pr for pr in m.j['meshes'][0]['primitives']
                  if m.j['materials'][pr['material']]['name'] in ('Choli','Loom Choli')),b.prim)
    a = torso['attributes']
    face = m.arr(torso['indices']).reshape(-1,3)
    xyz = m.arr(a['POSITION'])
    pivot = abs(b.bind[b.names.index('upperarm_l'),0,3])
    cap = (abs(xyz[:,0])<pivot+.089)&(xyz[:,1]>1.31)&(xyz[:,1]<1.56)
    use = (abs(xyz[:,0])<.25)&(xyz[:,1]>1.)&(xyz[:,1]<1.41)
    f = face[use[face].all(1)]
    edges = np.vstack((f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]))
    return torso,cap,edges


def inspect(path,times):
    b = Body(path)
    pr,cap,edges = channels(b)
    out = []
    for time in times:
        tr = pose(b.model,time,'spine_03')
        joints = dict(zip(b.names,(tr@b.bind)[:,:3,3]))
        q = skin(b.model,pr,tr)
        span = 1000*np.ptp(q[cap,0])
        pivots = 1000*np.linalg.norm(joints['upperarm_l']-joints['upperarm_r'])
        waist = section(edges,q,1.134)
        ribs = section(edges,q,1.302)
        wrists = []
        for side in 'rl':
            e,h,f = [joints[key+'_'+side] for key in ('lowerarm','hand','middle_01')]
            wrists.append(angle(h-e,f-h))
        out.append((time,pivots,span,ribs,waist,span/waist if waist else None,*wrists))
    return 'blouse' if pr is not b.prim else 'skin',out


def survey(folder,dest,only):
    roster = json.loads((models.parent/'Cast.json').read_text(encoding='utf8'))
    shots = json.loads((models.parent/'Shots.json').read_text(encoding='utf8'))
    with dest.open('w',encoding='utf8',newline='') as f:
        writer = csv.writer(f)
        writer.writerow(['name','body','material','view','time','pivots','upper','ribs','waist','ratio','rightWrist','leftWrist'])
        for role in roster:
            name = role['name']
            if only and name not in only:
                continue
            if role['kind'] not in ('principal','person'):
                continue
            src = folder/(name+'.glb')
            material,data = inspect(src,[view['time'] for view in shots[name]])
            for i,row in enumerate(data):
                writer.writerow([name,role.get('body',name),material,i+1,
                                 *['' if value is None else round(float(value),3) for value in row]])
            f.flush()


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('names',nargs='*')
    parser.add_argument('--library',type=Path,default=models)
    parser.add_argument('--write',type=Path,required=True)
    args = parser.parse_args()
    survey(args.library,args.write,args.names)
