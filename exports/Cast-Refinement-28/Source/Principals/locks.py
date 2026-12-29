"""Sculpted locks with strand ribbons on the exposed planes."""
from action import *
def sample(keys,t):
 s=t*(len(keys)-1)
 k=np.minimum(s.astype(int),len(keys)-2)
 r=(s-k)[:,None]
 a,b,c,d=[keys[np.clip(k+i,0,len(keys)-1)] for i in [-1,0,1,2]]
 return b+.5*r*((c-a)+r*((2*a-5*b+4*c-d)+r*(-a+3*b-3*c+d)))
class Comb:
 def __init__(self,model):
  self.model=model
  self.pieces=defaultdict(list)
 def wire(self,material,points,width,sides):
  p=np.asarray(points)
  direction=norm(np.gradient(p,axis=0))
  # Parallel transport a frame down the spline. A split seam keeps fibre
  # coordinates continuous across every twist of a wavy lock.
  seed=xyz[abs(direction[0]).argmin()]
  u=norm(np.cross(direction[0],seed))
  across=[u]
  for d in direction[1:]:
   u=u-d*np.dot(d,u)
   u=u/max(1.e-7,float(np.sqrt(np.dot(u,u))))
   across.append(u)
  a=np.array(across)
  b=np.cross(direction,a)
  ts=np.arange(sides+1)/sides
  t=(2*pi*ts)[None,:,None]
  n=a[:,None,:]*np.cos(t)+b[:,None,:]*np.sin(t)
  pts=p[:,None,:]+n*width[:,None,None]
  k=np.arange((len(p)-1)*(sides+1)).reshape(-1,sides+1)[:,:-1].reshape(-1,1)
  tri=(k+[0,1,sides+1,1,sides+2,sides+1]).reshape(-1,3)
  uv=np.stack(np.meshgrid(ts,np.linspace(0,1,len(p))),-1).reshape(-1,2)
  # Encode a strand count using the integer part of the second coordinate.
  uv[:,1]+=(2 if width.max()>.005 else (4 if width.max()>.002 else 6))
  # Store axial direction with octahedral mapping. The viewer interpolates
  # the per-vertex flow so the reflection travels through the entire lock.
  m=direction/np.sum(np.abs(direction),axis=1)[:,None]
  octa=np.where(m[:,2:]<0,(1.-abs(m[:,[1,0]]))*np.sign(m[:,:2]+1e-13),m[:,:2])
  self.pieces[material].append((pts.reshape(-1,3),n.reshape(-1,3),uv,tri,np.repeat(octa,sides+1,axis=0)))
 def finish(self,parent,label):
  prims=[]
  for mat,layer in self.pieces.items():
   p,n,uv,i,flow=zip(*layer)
   start=np.cumsum([0]+[len(x)for x in p[:-1]])
   mesh=self.model.primitive(np.vstack(p),np.vstack(n),np.vstack([ind+offset for ind,offset in zip(i,start)]),mat)
   mesh['attributes']['TEXCOORD_0']=self.model.put(np.vstack(uv))
   mesh['extras']=dict(stage={'TEXCOORD_1':self.model.put(np.vstack(flow))})
   prims.append(mesh)
  self.model.node(label,prims,parent)

def hair(M,frame):
 ink,brown,tip,black,dawn=[M.material('Hair | '+label,tint(c),.061,.42) for label,c in [('base','170e12'),('wave','261a1a'),('bronze','49302b'),('ink','0e0a0f'),('warm','392625')]]
 g=Comb(M)
 rng=np.random.default_rng(227)
 def curls(control,radius,count=6,peak=False,beard=False):
  t=np.linspace(0,1,51 if not beard else 26)
  keys=np.asarray(control,float)*.001
  pts=sample(keys,t)
  w=np.interp(t,np.linspace(0,1,len(radius)),radius)*.001
  df=norm(np.gradient(pts,axis=0))
  axis=np.eye(3)[np.abs(df).max(0).argmin()]
  x=norm(np.cross(df,axis));y=norm(np.cross(x,df))
  g.wire(black if beard else ink,pts,w,10 if peak else 8)
  for j in range(count):
   seed=rng.normal()
   u=2*pi*(j+.143*seed)/count+t*(.24*seed+.369)+.17*np.sin(t*10+seed)
   turn=x*np.sin(u[:,None])+y*np.cos(u[:,None])
   length=pts+turn*(w*(.89+.112*abs(seed)))[:,None]
   rate=rng.uniform(.049,.131)
   if peak:rate*=.68
   mat=rng.choice([brown,ink,dawn,black,tip],p=[.354,.342,.093,.167,.044])
   g.wire(int(mat),length,np.maximum(.000025,w*rate),5)
 short=g
 long=Comb(M)
 chin=Comb(M)
 curl={1:Comb(M),-1:Comb(M)}
 # Several interleaved sets of curves keep the outside contour broken.
 for s in [-1,1]:
  g=long
  for j in range(14):
   t=j/13
   angle=t*1.54
   x=89*cos(angle)
   z=-5-113*sin(angle)
   jitter=rng.normal(0,4,6)
   taper=rng.uniform(.93,1.08)
   # Comb the lower lengths over the collar, ending at irregular intervals
   # just clear of the upper folds. Keep the side curls in front of the cups.
   flank=1.-t
   h=(.98+.065*sin(j*2.714+s))*taper
   curve=[[x*.77,152,z*.681],[x,102,z],[x+3,66,z-9],[x*1.12+6,19,z-13],
          [x*1.23+10,-19,z-31],[x*1.23,-55,-181+103*flank**1.71],
          [x*1.18+11,-100,-198+42*flank**1.61],[x*1.25+10,-152,-209+32*flank**2],
          [x*1.18+7,-211*h,-217+14*flank**2],[x*1.14+12,-284*h,-229+10*flank**2]]
   curve=[[s*(v[0]+jitter[i%6]),v[1],v[2]+jitter[(i+4)%6]]for i,v in enumerate(curve)]
   curls(curve,[8,19,20,21,23,21,22,18,14,.91],9,True)
  g=short
  for j in range(8):
   arr=[[73,99,31],[78,63,-9],[91,20,-14],[97,-2,6],[119,-30,4],[111,-54,23],[129,-86,43],[146,-99,32],[148,-134,32]]
   curls([[s*(x+5*sin(i*1.293+j*.72)+j),y*(1.+.08*sin(j)),z-4*j+sin(j+i*.75)*6]for i,(x,y,z)in enumerate(arr)],[5,8,7,8,7,6,5,3,.15],9)
  for i in range(3):
   vals=[[62,138,61],[72,109,49],[81,92,32],[75,75,25],[77,59,27],[83,44,27],[77,38,32]]
   curls([[s*(x+1.47*i),y,z-3*i-6]for x,y,z in vals],[5,8,7,6,4,2,.17],5,False,True)
  # The long moustache sweeps out from the philtrum into a curled point.
  g=curl[s]
  for j in range(8):
   u=j/7
   arc=[[-.32,39+u*3,105],[7,40+4*u,108.4],[16,37+5*u,104.6],[25,33+4*u,100.3],[36,29+5*u,95.2],[46,28+3*u,90.2],[53,31+4*u,85.6],[57,39+3*u,82],[56,44+3*u,81.5],[53,46+3*u,83]]
   arc=[[s*(x+u*.76),y+1.105*u+.73*sin(i+s+j),z+1.23*u+.47*sin(j*2+i*.6)]for i,(x,y,z)in enumerate(arc)]
   curls(arc,[1.61,2.78,3.14,3.31,2.89,2.17,1.79,1.18,.62,.05],6,False,True)
  # Below the mouth the cut line lifts toward the ear.
  g=chin
  for i in range(53):
   t=(i+.25)/53
   x=65*t
   x1=x*.84
   a0=rng.uniform(-1.5,1.5)
   dz=105.2-18*t*t-39.4*t**5
   y0=9+15*t*t+19*t**4+3*cos(3*pi*t)+2*a0
   h=-30+18*t+27*t**3+1.26*a0
   arr=[[x,y0,dz-4.7],[x*1.034,y0-7,dz+1],[x*1.023,h+10,dz-2.8],[x*.979,h+2,dz-9],[x1,h-2+a0,dz-19]]
   curls([[s*(X+1.25*a0+.46*cos(.7*i+Y)),Y,Z+.91*a0]for X,Y,Z in arr],[1.00,2.54,3.12,2.21,.13],4,False,True)
  for i in range(11):
   t=i/10
   z=6+57*t
   x=71-13*t*t
   arr=[[x,68-t*37,z],[x+1,41-t*20,z+4],[x+1,21-t*11,z+9],[x-6,12-t*14,z+11],[x-13,8-t*17,z+17]]
   curls([[s*X,Y+.99*sin(i),Z]for X,Y,Z in arr],[1.93,4.28,4.11,2.19,.23],4,False,True)
 # A few much finer tips lift off the wave edge and the beard outline.
 for s in [-1,1]:
  g=short
  for k in range(38):
   t=k/38
   off=rng.normal(0.,2.4)
   curve=[[70,131,34],[79,113,22],[86,97,14],[90,64,8],[91,21,-5],[99,-7,6],[119,-34,19],[117,-55,37],[130,-82,49],[149,-104,39],[152,-126,27]]
   run=[[s*(x+off+5.7*sin(13*t+i*.874)),y+2.5*sin(14*t-i*.717),z-t*21+2.1*sin(6*t+i*1.47)]for i,(x,y,z) in enumerate(curve)]
   pts=sample(np.array(run)*.001,np.linspace(0,1,34))
   g.wire(int(rng.choice([brown,ink,black,dawn])),pts,np.linspace(.00053,.000063,len(pts)),4)
  g=chin
  for k in range(118):
   t=k/118
   drift=rng.normal(0.,.612)
   x=65*t+drift
   z=107-18*t*t-38.4*t**5
   y0=11+15*t*t+19*t**4+3*cos(3*pi*t)+2*drift
   h=-30+18*t+27*t**3+drift
   run=[[x,y0,z-2.9],[x*1.04,y0-9,z+3.4],[x*1.012,h+11,z+1.1],[x*.95,h+1.5,z-6.7],[x*.87,h-2,z-17]]
   pts=sample(np.array(run)*[s*.001,.001,.001],np.linspace(0,1,14))
   pts[:,0]+=.0007*np.sin(np.arange(len(pts))*.515+18*t)
   g.wire(int(rng.choice([brown,ink,black,dawn])),pts,np.linspace(.0005,.000075,len(pts)),4)
 # The fine transition from cheek to beard follows the actual face
 # surface. Use the skull mesh to find strand roots at 1mm resolution.
 face=next(m for m in M.j['meshes'] if m['name']=='Portrait')['primitives'][0]
 P=M.arr(face['attributes']['POSITION'])*1000
 tex=M.arr(face['extras']['stage']['TEXCOORD_0'])
 xi,yi,zi=P.T
 use=(tex[:,0]>=.0)&(zi>27.)&(yi<79.)&(yi>-12.)
 atlas=np.zeros((81,89))
 ii=np.rint(np.abs(xi[use])).astype(int).clip(0,80)
 jj=np.rint(yi[use]+10).astype(int).clip(0,88)
 np.maximum.at(atlas,(ii,jj),zi[use])
 for _ in range(5):
  smooth=np.zeros_like(atlas);w=np.zeros_like(atlas)
  for dx in [-1,0,1]:
   for dy in [-1,0,1]:
    patch=np.roll(atlas,[dx,dy],(0,1))
    smooth+=patch;w+=patch>.0
  atlas=np.where(atlas>.0,atlas,smooth/np.maximum(1,w))
 def jaw_depth(x,y):return atlas[min(78,round(abs(x))),min(88,max(0,round(y+10)))]
 for s in [-1,1]:
  g=chin
  for j in range(453):
   u=rng.uniform(.0,1.)
   x=u*67.
   y=10.+13.5*u*u+23.*u**4+2.27*cos(3*pi*u)+rng.normal(1.42,1.76)-3.81*np.exp(-np.square(u/.17))
   z=jaw_depth(x,y)
   if z<45:continue
   a=rng.uniform(3.,11.)
   d=rng.normal(.0,.83)
   reach=np.linspace(.0,1.,7)
   ang=u*.87+.143*np.sin(9*u)
   px=x+np.sin(ang)*reach*a*.47+.84*reach*d
   py=y-a*reach
   pz=z-.25+1.92*np.sin(reach*2.33)+reach*(1.91-7.63*u**6)
   pz+=d*reach*.61
   q=np.stack([s*px,py,pz],1)*.001
   mat=int(rng.choice([ink,brown,black,dawn],p=[.39,.23,.29,.09]))
   g.wire(mat,q,rng.uniform(.000081,.000217)*(1.-reach*.802),4)
  # Fine hairs follow the high side of the curled, waxed moustache.
  g=curl[s]
  for k in range(76):
   j=k/75.;seed=rng.normal(.0,.41)
   pts=[[1,43+j*2,109.5],[11,44+j*1.9,109.7],[23,39+j*2,104.3],[38,32+j*2.3,97.8],[52,31+j*2.96,90.1],[59,39+j*1.6,83.7],[58-j*1.2,48+j*1.9,82],[54-j,51+j*2.7,83.2]]
   arr=np.array(pts)+rng.normal(0.,.69,(len(pts),3))+np.array([0,seed+2.61*j-2.,seed])
   curve=sample(arr*np.array([s*.001,.001,.001]),np.linspace(0.,1.,29))
   g.wire(int(rng.choice([brown,black,dawn,ink])),curve,np.linspace(.00017,.000033,len(curve)),4)
 short.finish(frame,"Side curls")
 chin.finish(frame,"Beard")
 curl[1].finish(frame,"Left curl")
 curl[-1].finish(frame,"Right curl")
 long.finish(None,"Swept mantle hair")
 from maharaja import drape
 drape(M,'Swept mantle hair','Head','spine_03',-.074,.159)
