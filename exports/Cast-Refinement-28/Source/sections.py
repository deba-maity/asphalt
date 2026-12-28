"""Fit a metal cuff to real closed cross-sections of a skinned limb."""
from atelier import *
def section(M,key,levels,off,rad,clearance=.0016,steps=64):
 # Project each triangle crossing a plane into an angular profile. Interpolate
 # between levels, preserving the elbow taper and changes in wrist aspect.
 sk=M.j['skins'][0]
 i=sk['joints'].index(M.nameid(key))
 center=np.linalg.inv(M.arr(sk['inverseBindMatrices'])[i].reshape(4,4).T)[:3,3]
 body=next(p for p in M.j['meshes'][0]['primitives'] if M.j['materials'][p['material']]['name']=='Skin')
 pts=M.arr(body['attributes']['POSITION'])-center
 side=1 if key.endswith('_l') else -1
 axis,one,two=pts.T if not key.startswith('calf') else pts[:,[1,0,2]].T
 if not key.startswith('calf'):axis=axis*side
 coord=np.column_stack([one,two])-off
 faces=M.arr(body['indices']).reshape(-1,3)
 local=(axis>=min(levels)-.09)&(axis<=max(levels)+.09)&(np.linalg.norm(coord,axis=1)<rad*1.72)
 faces=faces[local[faces].all(1)]
 tr=axis[faces]
 cuts=[]
 for level in levels:
  mask=(tr.min(1)<=level)&(tr.max(1)>level)
  tri=faces[mask]
  p=np.stack([tri,tri[:,[1,2,0]]],-1).reshape(-1,2)
  start,end=p.T
  crossing=(axis[start]>level)!=(axis[end]>level)
  start=start[crossing];end=end[crossing]
  frac=(level-axis[start])/(axis[end]-axis[start])
  pairs=(coord[start]+frac[:,None]*(coord[end]-coord[start])).reshape(-1,2,2)
  a,b=pairs.transpose(1,0,2);seg=b-a
  rays=np.arange(steps)*2*pi/steps
  dx,dy=np.cos(rays)[:,None],np.sin(rays)[:,None]
  den=dx*seg[:,1]-dy*seg[:,0]
  with np.errstate(divide='ignore',invalid='ignore'):
   r=(a[:,0]*seg[:,1]-a[:,1]*seg[:,0])/den
   u=(a[:,0]*dy-a[:,1]*dx)/den
  radii=np.max(np.where((u>=-.00001)&(u<=1.00001)&(r<rad*1.46),r,0.),1,initial=0.)
  ok=radii>rad*.47
  if ok.sum()<steps*.59:raise ValueError((key,level,int(ok.sum())))
  if not ok.all():
   radii=np.interp(rays,rays[ok],radii[ok],period=2*pi)
  for _ in range(3):radii=.5*radii+.25*(np.roll(radii,1)+np.roll(radii,-1))
  cuts.append(radii)
 cuts=np.array(cuts)
 def position(t,h,extra=.0):
  phase=(t/(2*pi))*steps
  j=int(np.floor(phase))
  f=phase-j
  extent=np.interp(h,levels,cuts[:,j%steps]*(1.-f)+cuts[:,(j+1)%steps]*f)
  dist=extent+clearance+extra
  x,y=off[0]+dist*cos(t),off[1]+dist*sin(t)
  return np.array([x,h,y] if key.startswith('calf') else [side*h,x,y])
 return position
