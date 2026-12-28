"""Fitted dark red leather footwear for the king of Lanka."""
from lanka import *
def shoes(M,side,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 sign=1 if side=='l' else -1
 anchor=M.node('Sole frame '+side,None,M.attach('foot_'+side),rotation=euler(11.96,.0,.0).tolist())
 g=Metalwork(M)
 # Values in millimetres in the standing foot plane. The tongue rises behind
 # the front of the greave. The toe bends up gently beyond the last joint.
 marks=[-84,-78,-57,-29,0,25,53,81,112,153,188,214,245,262,278,292,302,305]
 rows=np.array([[0,0,0,3,4,4,4,5,4,3,2,1,-8,-10,-12,-14,-14,-14],
 [2,19,32,38,41,42,43,45,49,54,52,49,40,35,26,17,8,.59],
 [-29,1,36,49,55,52,31,11,-1,-9,-17,-24,-26,-22,-15,-4,12,23],
 [-62,-71,-73,-73,-73,-73,-73,-73,-73,-73,-73,-73,-72,-69,-61,-41,-3,19]])
 ts=np.arange(48)*pi/24
 zs=np.unique(np.r_[np.arange(-84,304,3),305.])
 def point(t,z,r=.0):
  c,w,h,base=[np.interp(z,marks,a) for a in rows]
  a=sin(t);b=cos(t)
  u=(.074+.926*abs(a))**.749*np.sign(a) if abs(a)>.095 else a*1.84
  u=abs(a)**.773*np.sign(a)
  v=abs(b)**.721*np.sign(b)
  y=.5*(h+base+v*(h-base))+r*b
  return np.array([(sign*c+u*(w+r)),y,z])*.001
 p=np.array([[point(t,z)for t in ts]for z in zs])
 ns=norm(np.cross(np.gradient(p,axis=0),np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)))
 g.grid(black,p,ns)
 # Dark sole with a sewn double welt.
 for material,top,height in [(dark,-73.,10.),(bronze,-74.,2.6),(gold,-77.,1.72)]:
  def rim(z,f):
   c,w,h,b=[np.interp(z,marks,a)for a in rows]
   return np.array([sign*c+f*w,top+max(0,b+73),z])*.001
  lane=np.r_[zs[zs<285],284.]
  edge=[rim(z,1.)for z in lane]+[rim(z,-1.)for z in lane[::-1]]
  edge.append(edge[0])
  if material==dark:
   sole=np.array([[v-[0,h*.001,0] for v in edge[:-1]] for h in [0.,height*.58,height]])
   n=norm(np.cross(np.roll(sole,-1,axis=1)-np.roll(sole,1,axis=1),np.gradient(sole,axis=0)))
   g.grid(material,sole,n)
   floor=sole[-1];center=floor.copy();center[:,0]=0
   g.grid(material,np.array([floor,center]),np.broadcast_to([0.,-1.,0.],(2,len(floor),3)))
  else:g.wire(material,edge,height*.001,6)
 # Segmented vamp, chased toe and instep strap.
 for side2 in [-1,1]:
  g.wire(gold,[point(side2*1.61,z,1.3)for z in zs],.00167,6)
  g.wire(bronze,[point(side2*.777,z,1.3)for z in zs if z>113],.00188,6)
 for start in [69,86,109,134]:
  for k,r,w in [(bronze,3.,.004),(gold,5.1,.00147)]:
   g.wire(k,[point(t,start+5*cos(t),r) for t in np.linspace(-1.675,1.675,25)],w,7)
 for z in [160,179,198,217,236]:
  for s in [-1,1]:
   g.wire(gold,[point(t,z+9*cos(t*3.),1.9)for t in np.linspace(.0,s*1.34,20)],.00156,7)
  g.oval(red,point(0.,z+9,2.6),[.0036,.0033,.0056],9,5)
 g.wire(old,[point(.0,z,2.4)for z in np.linspace(246,305,18)],.0024,6)
 g.oval(gold,point(0.,304,1.),.006,8,5)
 g.finish(anchor,'Gilt leather '+side)
