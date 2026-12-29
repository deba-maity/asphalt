"""Shape the soft finger and palm pads at a pressed-palm greeting."""
from atelier import *

def palms(rig,side,wrist,pole,pitch,spread=.0327,tilt=83.65):
 # Leave room for the thenar eminences at the heel of the palm. Aim the
 # fingers back towards the centre with the entire hand. Avoid folding
 # the thumb back over its root in order to clear the opposite thumb.
 from action import euler,rotate,grip
 sign=1. if side=='l' else -1.
 position=np.asarray(wrist,dtype=float)
 position[0]=sign*spread
 rig.arm(side,position,pole)
 axes=mul(euler(pitch,0.,0.),euler(0.,180.,sign*tilt))
 rig.orient('hand_'+side,mul(axes,rig.rest['hand_'+side][1]))
 grip(rig,side,.006)
 for i,pair in enumerate(((.046,-.0155,.043),(.073,-.0128,.054),(.099,-.0105,.059))):
  key=f'thumb_0{i+1}_{side}'
  end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
  rig.rot[key]=rig.orig[key]
  target=position+rotate(axes,np.array(pair)*[sign,1.,1.])
  rig.align(key,end,target)

def press(M,times=(3.994,1.566,5.91),heel=.691):
 from deformation import pose
 pr=M.j['meshes'][0]['primitives'][0]
 a=pr['attributes']
 p=M.arr(a['POSITION'])
 ids=np.where((abs(p[:,0])>heel)&(p[:,1]>1.32))[0]
 sides=np.sign(p[ids,0])
 joint=M.arr(a['JOINTS_0'])[ids]
 weight=M.arr(a['WEIGHTS_0'])[ids]
 # Sample the actual full bow as well as the lower greeting. Solve
 # compression in binding coordinates so it is carried through both poses.
 v=p[ids].astype(float)
 for t in times:
  mat=(pose(M,t)[joint]*weight[:,:,None,None]).sum(1)
  dist=sides*((mat[:,0,:3]*v).sum(1)+mat[:,0,3])
  overlap=np.maximum(.000135-dist,0.)
  pad=np.minimum(.00008,np.maximum(.0,.00113-dist)*.14)
  corr=sides*(overlap+pad)
  v+=mat[:,0,:3]*(corr/np.maximum(np.square(mat[:,0,:3]).sum(1),.19))[:,None]
 p[ids]=v
 M.set(a['POSITION'],p)
 if __package__:
  from .thenar import smooth_web
 else:
  from thenar import smooth_web
 smooth_web(M,pr,times[0],heel)
 p=M.arr(a['POSITION'])
 # Recompute on the compressed palms only. Keep the woven normals and
 # original detail on all other surfaces.
 tri=M.arr(pr['indices']).reshape(-1,3)
 q=M.arr(a['NORMAL'])
 i,j,k=tri.T
 face=np.cross(p[j]-p[i],p[k]-p[i])
 smooth=np.zeros_like(q)
 for key in [i,j,k]:np.add.at(smooth,key,face)
 old=q[ids]
 adjusted=norm(smooth[ids])
 flipped=(adjusted*old).sum(1)<0.
 adjusted[flipped]*=-1.
 q[ids]=norm(old*.34+adjusted*.66)
 M.set(a['NORMAL'],q)
