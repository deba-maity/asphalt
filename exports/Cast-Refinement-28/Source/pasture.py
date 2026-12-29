"""Zebu cow and young calf. Local lofts for the hide, dewlap, horns, ears and limbs."""
from natural import *
from jewels import colours,signet

class Zebu:
 def __init__(self,M,r):
  self.m=M
  self.calf=r['name']=='Calf'
  self.rng=np.random.default_rng(319)
  self.hide=M.material('Pasture | fur',[1.,1.,1.],.015,.773)
  self.milk=M.material('Ivory tuft',tint('efddbf' if self.calf else 'c4af99'),.008,.78)
  self.fawn=M.material('Brown tuft',tint('8e552c' if self.calf else '725746'),.0,.652)
  self.hair=M.material('Dark tip',tint('2d211d'),.0,.721)
  self.nose=M.material('Pasture | muzzle',tint("5f3f35" if self.calf else "413538"),.047,.37)
  self.black=M.material('Nostril',tint('180e12'),.0,.642)
  self.horn=M.material('Pasture | horn',[1.]*3,.046,.49)
  self.hoof=M.material('Pasture | hoof',tint('433438'),.02,.476)
  self.inside=M.material('Pinna',tint('a46248' if self.calf else '905449'),.0,.658)
  self.lining=M.material('Dewlap',tint('845539' if self.calf else '877468'),.0,.879)
  self.bay=tint("a36539" if self.calf else "c2bab3")
  self.cream=tint('eed7af' if self.calf else 'e9ddc9')
 def anatomy(self):
  m=self.m;k=self.calf
  torso=m.node('Torso',None,m.base)
  g=Metalwork(m)
  # The loin recedes between the ilium and the ribcage. A shorter hump
  # smooths out to a nearly level back in the calf.
  shape=np.array([[0,1.107,-.963,.036,.083],[0,1.014,-.918,.21,.233],[0,.973,-.819,.307,.323],
   [0,.958,-.656,.351,.381],[0,.964,-.436,.329,.323],[0,.931,-.234,.345,.369],
   [0,.941,-.029,.381,.403],[0,.977,.193,.352,.417],[0,1.015,.379,.329,.401],
   [0,1.076,.551,.307,.346],[0,1.114,.708,.247,.289],[0,1.17,.849,.207,.232],
   [0,1.252,.977,.156,.157],[0,1.296,1.1,.081,.091]])
  if k:
   shape[:,2]*=.902
   shape[:,1]=1.+(shape[:,1]-1.)*.838
   shape[:,3:]*=.901
  q,n=pipe(g,self.hide,shape,126,64)
  bump=np.exp(-((q[:,:,2]-(.436 if k else .511))/.181)**2)*np.clip((q[:,:,1]-1.19)/.167,0.,1.)
  q[:,:,1]+=(.036 if k else .114)*bump
  q[:,:,0]*=1.-.069*bump
  g.geometry[self.hide].clear()
  g.grid(self.hide,q,surface(q,n))
  def body(P,N):
   x,y,z=P.T
   a=grad(self.bay,self.cream,(.423-.323*y+.112*np.cos(7.*z)+.14*np.abs(x)))
   a=grad(a,self.cream,(1.22-y)*.963)
   if k:
    patch=.6*np.sin(7*z+4*y)+.213*np.cos(14*y-8*z)+.04*np.cos(72*y)+.176*np.cos(23*x)
    a=grad(a,self.cream,(patch-.334)*6.)
   else:
    a=grad(a,'85776f',np.exp(-((z-.64)/.36)**2)*(y-.67)*.899)
   return a
  pigment(g,self.hide,body,torso,'Chine and ribs')
  # Loose skin drapes from the throat towards the brisket in three folds.
  for j in range(-1,2):
   x=.028*j
   pl=np.array([[x,.751,.398,.009,.017],[x,.772,.611,.03,.094],[x,.852,.757,.024,.119],[x+.011,.981,.899,.032,.143],[.67*x,1.121,.983,.048,.159],[.0,1.226,1.011,.027,.066]])
   if k:
    pl[:,2]*=.87;pl[:,1]+=np.linspace(.128,.002,len(pl));pl[:,3:]*=.731
   pl[:,1]+=.04*j*j
   pipe(g,self.lining,pl,46,18)
  g.finish(torso,'Dewlap')
  self.face(torso)
  self.legs(torso)
  from gomukha import flank
  flank(m)
  self.switch(torso)
  self.collar(torso)
  swing(m,torso,[.0,.004,.0],1.1,[1.,1.,1.],2,'scale')
  return m
 def face(self,torso):
  m=self.m; k=self.calf
  head=m.node('Gaze',None,torso,translation=[0,1.218 if k else 1.273,.919 if k else 1.051])
  # Listen, pivot across the shoulder and settle after the blink.
  poses=([[4,-7,1],[7,-12,1.5],[6,-13,.5],[3,-10,-.2],[-2,2,-4],
          [-3,5,-6],[-2,5,-4],[3,3,-1],[11,-3,1],[4,-7,1]] if k else
         [[10,0,-.4],[7,4,-1],[7,5,-2],[12,10,-2],[13,12,-1],
          [10,11,-.2],[8,10,.6],[8,6,1.2],[12,1,.5],[10,0,-.4]])
  t=np.linspace(.0,1.,80)
  keys=np.asarray([poses[-2],*poses,poses[1]])
  look=sample(keys,(t*(len(poses)-1)+1)/(len(keys)-1))
  q=np.asarray([euler(*a) for a in look])
  q[-1]=q[0]
  m.j['nodes'][head]['rotation']=q[0].tolist()
  m.track(head,'rotation',t*5.2,q)
  from gomukha import face
  face(self,head)
  for d in (-1,1):
   self.ear(head,d)
   if not k:self.antler(head,d)

 def ear(self,head,d):
  m=self.m
  joint=m.node('Auricle '+str(d),None,head,translation=[d*.131,.124,-.023])
  swing(m,joint,[5.4,11.6*d,8.86*d],1.8*d,[4.,13.6*d,(-20. if self.calf else -32.)*d],3)
  g=Metalwork(m)
  u=np.linspace(.0,1.,65)[:,None]
  v=np.arange(48)*pi/24
  x=(.267 if self.calf else .318)*u+.0*v
  b=np.maximum(.012,np.sin(u**1.236*pi)**.687)
  y=(-.048*u*u+.034*np.sin(u*pi)+.082*b*np.cos(v))
  z=-.048*u+.084*u*u+.019*b*np.sin(v)+.036*b*np.cos(v)**2
  p=np.stack([x*d,y,z],axis=2)
  n=norm(np.cross(np.gradient(p,axis=0),np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)))
  if n[:,8,2].mean()<0:n=-n
  g.grid(self.hide,p,n)
  inside=grad(self.bay,'893e32' if self.calf else '96554c',np.sin(v)[None,:]*1.59+.04)
  inner=grad(inside,self.cream,.67*np.exp(-((u-.264)/.282)**2)*np.sin(v)[None,:]**2)
  edge=grad(self.bay,self.cream,.431*np.sin(pi*u))
  col=grad(inner,edge,(.649-np.sin(v)[None,:])*2.)
  col=grad(col,'753f2d' if self.calf else '544136',(u-.76)*3.2)
  pigment(g,self.hide,lambda q,n:col.reshape(-1,3),joint,'Ear leather')
  for i,sgn in ((0,1),(24,-1)):
   for j in range(63):
    ix=self.rng.integers(5,55)
    start=p[ix,i+sgn*self.rng.integers(1,5)]
    end=p[ix+self.rng.integers(2,9),i+sgn*self.rng.integers(6,14)]
    g.wire(self.fawn if j%5 else self.milk,[start,start*.47+end*.53+[0.,.0,.006],end],[.00062,.00043,.00006],5)
  g.finish(joint,'Pinna and down')
 def antler(self,head,d):
  m=self.m
  g=Metalwork(m)
  a=np.array([[.106,.16,-.061,.058,.055],[.157,.239,-.072,.049,.042],[.219,.336,-.109,.035,.031],[.243,.432,-.073,.022,.02],[.204,.52,.033,.006,.006],[.183,.538,.056,.00086,.00089]])
  a[:,0]*=d
  pipe(g,self.horn,a,75,31,xaxis=[0.,0.,1.])
  def tone(p,n):
   u=p[:,1]
   col=grad('d6b992','33221d',(u-.278)/.169)
   return col*(.96+.061*np.cos(471*u))[:,None]
  pigment(g,self.horn,tone,head,'Swept horn')
 def legs(self,torso):
  from gomukha import leg
  for d in (-1,1):
   for rear in (False,True):
    leg(self,torso,d,rear)
 def switch(self,torso):
  m=self.m
  root=m.node('Switch',None,torso,translation=[0.,1.212,-.802 if self.calf else -.884])
  swing(m,root,[4.2,.71,14.1],1.89,[.0,1.67,-7.665],2)
  g=Metalwork(m)
  path=sample(np.array([[0,0,0],[.06,-.125,-.139],[.09,-.281,-.159],[.115,-.507,-.143],[.111,-.698,-.198]]),np.linspace(.0,1.,51))
  g.wire(self.fawn if self.calf else self.milk,path,np.linspace(.031,.016,51),16)
  for i in range(97):
   amp=self.rng.uniform(.038,.127)
   pos=path[-3]+self.rng.normal(0.,.011,3)
   path1=np.array([pos,pos+[.029,-.11,-.017],pos+[amp,-.21,-amp],pos+[amp-.041,-.262,-.069]])
   g.wire(self.hair if i%6 else self.fawn,sample(path1,np.linspace(0,1,11)),np.linspace(.0062,.00019,11),5)
  g.finish(root,'Tail tuft')
 def collar(self,torso):
  m=self.m;k=self.calf
  g=Metalwork(m)
  mats=colours(m,"35796c" if k else "932f13","8c4020")
  deep,gold,shine,stone,hide,lining=mats
  # Fit the strap in an oblique cross-section around the hump and dewlap.
  points=np.vstack([m.arr(p['attributes']['POSITION']) for ms in m.j['meshes'] if ms["name"] in ['Dewlap','Chine and ribs'] for p in ms['primitives']])
  pivot=np.array([0.,1.12,.553 if k else .642])
  N=np.array([0.,.448,.894]);V=np.array([0.,-.894,.448])
  pitch=points-pivot
  x=pitch[:,0];v=pitch@V;plane=pitch@N
  radius=np.hypot(x,v)
  angle=np.arccos(v/np.maximum(.00001,radius))
  arc=np.linspace(0.,pi,37)
  width=np.array([radius[(abs(angle-t)<.137)&(abs(plane)<.041)].max() for t in arc])
  for _ in range(4):
   width[1:-1]=.25*width[:-2]+.5*width[1:-1]+.25*width[2:]
  def at(t,z=0.,w=0.):
   offset=np.interp(np.arccos(cos(t)),arc,width)+w+.006
   return pivot+np.array([offset*sin(t),0.,0.])+offset*cos(t)*V+z*N
  for dz in [-.013,.0,.013]:
   g.wire(hide,[at(t,dz) for t in np.linspace(-pi,pi,81)],.0111,10)
  for dz in [-.022,.022]:
   g.wire(deep,[at(t,dz,.003)for t in np.linspace(-pi,pi,81)],.005,8)
  for i in range(-18,19):
   t=i*.124
   g.oval(gold if i%4 else stone,at(t,.008,.018),.0093,10,7)
  g.finish(torso,'Plaited bell strap')
  p=m.node('Bell',None,torso,translation=at(.0,.015,.018).tolist())
  swing(m,p,[5.671,2.3,5.16] if k else [2.36,.74,2.17],1.461 if k else 2.71,[.0,0,3.11],3 if k else 2)
  g=Metalwork(m)
  g.wire(deep,[[.019*cos(t),-.009+.027*sin(t),.003]for t in np.linspace(0.,2.*pi,28)],.006,9)
  pipe(g,gold,[[0.,-.032,.004,.011,.011],[0.,-.043,.004,.032,.032],[0.,-.077,.004,.039,.039],[0.,-.095,.004,.057,.057],[0.,-.101,.004,.058,.058]],32,30)
  for y,size in [(-.044,.032),(-.084,.046),(-.098,.057)]:
   g.wire(shine,[[size*cos(t),y,.004+size*sin(t)] for t in np.linspace(0,2*pi,29)],.003,7)
  g.oval(deep,[.0,-.109,.004],.019)
  g.finish(p,'Bronze bell')
