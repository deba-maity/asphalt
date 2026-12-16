"""Measure head acceleration, contact stability and sole height on the staged rigs."""
import argparse,json
from pathlib import Path
from collections import defaultdict
import numpy as np
BASE=Path(__file__).resolve().parents[3]/'tools/cache'

def percentile(arr, p=95):
    return round(float(np.percentile(arr,p)),3) if len(arr) else None

def stats(d):
    a=np.asarray([r[5:] for r in d],dtype=float)
    fps=1/(d[1][2]-d[0][2])
    feet=a[:,4:]
    soles=feet[:,:,1]
    low=soles.min(axis=1)
    crosses=np.linalg.norm(np.diff(feet[:,:,[0,2]],axis=0),axis=2)*fps
    supporting=(soles[:-1]<.012)&(soles[1:]<.012)
    good=np.min(np.where(supporting,crosses,np.inf),axis=1)
    good=good[np.isfinite(good)]
    body=a[:,0]
    v=np.gradient(body,axis=0)*fps
    arc=np.unwrap(np.array([r[4] for r in d]))
    yaw_rate=np.gradient(arc)*fps
    speed=np.linalg.norm(v,axis=1)
    return {'metres':round(float(speed.sum()/fps),2),'max_speed':percentile(speed,100),
        'max_deg_sec':percentile(np.abs(np.degrees(yaw_rate)),100),'contact_p95_cm_s':percentile(good*100),
        'contact_mean_cm_s':round(float(np.mean(good))*100,2),'foot_low_mm':percentile(low*1000,0),
        'foot_high_mm':percentile(low*1000,100),'max_head_speed':percentile(np.linalg.norm(np.gradient(a[:,1],axis=0)*fps,axis=1),100),
        'air_fraction':round(float((low>.013).mean()),3)}

def analyze(label):
    data=defaultdict(list)
    with (BASE/('kinetics-'+label+'.jsonl')).open() as f:
        for line in f:
            row=json.loads(line)
            data[row[0]+'-'+row[1]].append(row)
    out={key:stats(group) for key,group in data.items()}
    for s in ['fire','together']:
        def values(id):return np.array([r[5:] for r in data[s+'-'+id]])
        a=values('rama')
        b=values('sita')
        root=np.linalg.norm(a[:,0]-b[:,0],axis=1)
        distance=np.linalg.norm(a[:,3]-b[:,3],axis=1)
        shared=distance[round(.42*len(distance)):round(.62*len(distance))]
        out[s+'-pair']={'root_min':percentile(root,0),'root_max':percentile(root,100),'hand_gap_min_mm':percentile(distance*1000,0),
          'hand_mid_mm':percentile(shared*1000,95)}
    (BASE/('kinetics-'+label+'.json')).write_text(json.dumps(out,indent=2))
    return out

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('label')
    for name,v in analyze(p.parse_args().label).items():
        if name.startswith('fire-') or name.endswith('rama') or name.endswith('pair'):print(name,v)
