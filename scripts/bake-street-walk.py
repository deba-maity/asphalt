"""Resample CMU take 02_01 by travelled distance, including the heel-to-toe roll."""
import json
from pathlib import Path
import sys
import numpy as np
from paired_markers import read_take, body_track

labels,raw,rate=read_take(Path(sys.argv[1]))
subject=labels[0].split(":")[0]
def marker(name):
    return raw[:,labels.index(subject+":"+name),:3]/1000

# Start and end during the same left-foot support. Choose the adjacent step
# with the closest velocity and limb pose; period varies between real strides.
frames=np.arange(len(raw))
body=body_track((labels,raw,rate),subject,frames/rate,face=True)
start,end=min(((a,b) for a in range(12,38) for b in range(a+124,a+143)),
              key=lambda ab:np.mean((body[ab[0],7:37]-body[ab[1],7:37])**2))
hip=body[start:end+1,:2]
axis=hip[-1]-hip[0];stride=np.linalg.norm(axis);axis/=stride
walk=(hip-hip[0])@axis
sway=(hip-hip[0])@np.array([-axis[1],axis[0]])
roll=[]
for side in ("L","R"):
    toe=marker(side+"TOE")-marker(side+"HEE")
    angle=np.arctan2(toe[:,2],np.linalg.norm(toe[:,:2],axis=1))
    roll.append(angle-np.percentile(angle,55))
cycle=np.column_stack([body[start:end+1],*(r[start:end+1] for r in roll)])
cycle[:,0]=sway-np.mean(sway);cycle[:,1]=0;cycle[:,2]-=np.arctan2(axis[0],axis[1])
cycle[:,3]-=np.mean(cycle[:,3])
# Set the floor separately for each shoe in this short portion of the capture.
for channel in (20,35):cycle[:,channel]-=np.percentile(cycle[:,channel],12)
for i in range(len(cycle)):
    u=i/(len(cycle)-1)
    cycle[i]+=u*u*(3-2*u)*(cycle[0]-cycle[-1]) if i<len(cycle)-1 else cycle[0]-cycle[-1]
positions=np.linspace(0,stride,49)
cooked=np.column_stack([np.interp(positions,walk,track) for track in cycle.T])
result={"stride":round(float(stride),4),"frames":np.rint(cooked*1000).astype(int).tolist()}
target=Path(__file__).resolve().parents[1]/"src/cinematic/sidewalk-stride.json"
target.write_text(json.dumps(result,separators=(",",":"))+"\n",encoding="utf-8")
print(f"CMU 02_01, support frames {start}–{end}, {stride:.3f} metre stride")
