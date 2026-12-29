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

from deformation import blend, models, rotate, skin, pose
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


def armoured(b):
    """Measure the overlapping shoulder shells and the underlying breastplate.

    Use the unembellished waist wall. Ignore projecting spikes, chains and
    studs. The skin inside the armour is compressed to prevent intersections.
    """
    m = b.model
    def material(pr):
        return m.j['materials'][pr['material']]['name']
    plate = next((p for p in m.j['meshes'][0]['primitives'] if
                  p.get('extras',{}).get('garment')=='Cuirass' and
                  material(p)=='Forge | black'),None)
    if plate is None:
        return
    cap = []
    nodes = m.j['nodes']
    for side in 'rl':
        key = 'upperarm_'+side
        joint = b.names.index(key)
        index = next((i for j in nodes[m.nameid(key)].get('children',[])
                      if nodes[j]['name']==key+'Fitting'
                      for i in nodes[j].get('children',[])
                      if nodes[i]['name']=='Overlapping arm plates'),None)
        if index is None:
            return
        parts = m.j['meshes'][nodes[index]['mesh']]['primitives']
        shell = np.vstack([m.arr(p['attributes']['POSITION']) for p in parts
                           if material(p) in ('Forge | plate','Forge | black')])
        clip = m.j['animations'][0]
        channel = next((ch for ch in clip['channels'] if ch['target']['node']==index
                        and ch['target']['path']=='rotation'),None)
        track = None
        if channel:
            sampler = clip['samplers'][channel['sampler']]
            track = m.arr(sampler['input']).ravel(),m.arr(sampler['output'])
        cap.append((joint,shell,track))
    tri = m.arr(plate['indices']).reshape(-1,3)
    edges = np.vstack([tri[:,i] for i in ([0,1],[1,2],[2,0])])
    def measure(tr,time):
        pieces = []
        for j,q,track in cap:
            if track is not None:
                times,values = track
                i = np.clip(np.searchsorted(times,time)-1,0,len(times)-2)
                f = np.clip((time-times[i])/(times[i+1]-times[i]),0.,1.)
                rot = blend(values[i],values[i+1],f)
                q = q@np.stack([rotate(rot,e) for e in np.eye(3)])
            pieces.append((q+b.bind[j,:3,3])@tr[j,:,:3].T+tr[j,:,3])
        points = np.concatenate(pieces)
        q = skin(m,plate,tr)
        return 1000*np.ptp(points[:,0]),section(edges,q,1.302),section(edges,q,1.134)
    return measure


def inspect(path,times,clothed=False):
    b = Body(path)
    pr,cap,edges = channels(b)
    armour = armoured(b) if clothed else None
    out = []
    for time in times:
        tr = pose(b.model,time,'spine_03')
        joints = dict(zip(b.names,(tr@b.bind)[:,:3,3]))
        q = skin(b.model,pr,tr)
        span = 1000*np.ptp(q[cap,0])
        pivots = 1000*np.linalg.norm(joints['upperarm_l']-joints['upperarm_r'])
        waist = section(edges,q,1.134)
        ribs = section(edges,q,1.302)
        if armour is not None:
            span,ribs,waist = armour(tr,time)
        wrists = []
        for side in 'rl':
            e,h,f = [joints[key+'_'+side] for key in ('lowerarm','hand','middle_01')]
            wrists.append(angle(h-e,f-h))
        out.append((time,pivots,span,ribs,waist,span/waist if waist else None,*wrists))
    return 'cuirass' if armour is not None else ('blouse' if pr is not b.prim else 'skin'),out


def survey(folder,dest,only,clothed=False):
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
            material,data = inspect(src,[view['time'] for view in shots[name]],clothed)
            for i,row in enumerate(data):
                writer.writerow([name,role.get('body',name),material,i+1,
                                 *['' if value is None else round(float(value),3) for value in row]])
            f.flush()


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('names',nargs='*')
    parser.add_argument('--library',type=Path,default=models)
    parser.add_argument('--write',type=Path,required=True)
    parser.add_argument('--armour',action='store_true',help='Measure fitted cuirasses where available')
    args = parser.parse_args()
    survey(args.library,args.write,args.names,args.armour)
