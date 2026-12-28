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
  self.lining=M.material('Dewlap',tint('aa663b' if self.calf else 'a1978b'),.0,.822)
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
  self.switch(torso)
  self.collar(torso)
  swing(m,torso,[.005,.004,.005],1.1,[1.,1.,1.],2,'scale')
  return m
 def face(self,torso):
  m=self.m; k=self.calf
  head=m.node('Gaze',None,torso,translation=[0,1.218 if k else 1.273,.919 if k else 1.051])
  swing(m,head,[8.63,-11.6,2.27],.39 if k else 2.81,[3.8 if k else 8.,-5 if k else 3.,-.67])
  g=Metalwork(m)
  length=.682 if k else 1.
  form=np.array([[0,.037,-.187,.028,.034],[0,.047,-.12,.136,.166],[0,.061,.003,.187,.184],
   [0,.053,.102,.181,.178],[0,.014,.189,.147,.168],[0,-.034,.243,.124,.136],
   [0,-.101,.306,.108,.118],[0,-.154,.376,.089,.098],[0,-.177,.427,.068,.053]])
  form[:,2]*=length
  if k:
   form[:,3]*=[1.03,1.04,1.042,1.039,1.124,1.186,1.178,1.252,1.62]
   form[5:,1]+=[.009,.02,.023,.036]
   form[:,1]+=.017
  pipe(g,self.hide,form,87,68)
  def mask(P,N):
   x,y,z=P.T
   m=grad(self.bay,self.cream,.288-y*1.334)
   orbit=np.exp(-((y-.077)/.049)**2-((abs(x)-.164)/.055)**2-((z-.12)/.079)**2)
   m=grad(m,'603620' if k else '433732',orbit*.729)
   bridge=.041+.031*np.cos(y*14.)+.009*np.sin(19*x-39*y)
   m=grad(m,self.cream,((bridge-abs(x))/.029)*np.clip(3.11*z+2.23*y+.23,.0,1.))
   return grad(m,self.cream,(z-.281*length)/.105)
  pigment(g,self.hide,mask,head,'Muzzle blaze')
  end=.443*length
  h=-.135 if k else -.187
  if k:g.oval(self.nose,[0,h,end],[.118,.067,.068],45,27)
  else:g.oval(self.nose,[0,h,end],[.102,.071,.079],45,27)
  mandible=[[0.,-.047,end-.38*length,.046,.087],[0.,-.104,end-.291*length,.113,.076],
   [.0,-.154,end-.203*length,.103,.067],[.0,h-.02,end-.114*length,.086,.056],
   [.0,h-.038,end-.04,.087,.048],[.0,h-.038,end+.018,.068,.038],[.0,h-.031,end+.045,.018,.012]]
  if k:
   for j,line in enumerate(mandible):
    line[1]+=[.038,.047,.048,.024,.014,.014,.012][j]
    line[3]*=1.119
    line[4]*=.917
   milk=m.material('Muzzle | honey',tint('c9925e'),0.,.78)
   pipe(g,milk,mandible,51,29)
  else:pipe(g,self.lining,mandible,46,27)
  g.wire(self.black,[[.091*sin(t),h-.034-.021*cos(t),end+.059*cos(t)] for t in np.linspace(-1.641,1.641,36)],.0037,7)
  for d in [-1,1]:
   centre=np.array([d*(.052 if k else .048),h+.007,end+(.055 if k else .064)])
   axis=np.array([.78*d,.0,-.593])
   up=np.array([.166*d,.925,.0])
   g.oval(self.black,centre,[.017,.018,.011],22,15)
   g.wire(self.nose,[centre+.019*cos(a)*axis+.019*sin(a)*up+[.0,.0,.001] for a in np.linspace(.0,2*pi,31)],.0049,8)
   for j in range(32):
    a=self.rng.uniform(-.78,.11)
    root=np.array([d*.083,h+.055*a,end-.039])+self.rng.uniform(-.012,.012,3)
    g.wire(self.milk,[root,root+[.034*d,-.009,.039]],np.array([.0005,.00009]),5)
   self.eye(g,d,length)
   self.ear(head,d)
   if not k:self.antler(head,d)
  for j in range(318 if k else 123):
   x=self.rng.uniform(-.095,.095)
   y=.238-.057*(x/.127)**2+(.016 if k else .0)
   p=np.array([x,y,.024])
   t=self.rng.uniform(.038,.111)
   path=np.array([p,p+[.018,t*.417,.062],p+[.046,-.008,.114],p+[.033,-t,.165]])
   if k:
    lift=self.rng.uniform(.017,.047)
    lean=self.rng.uniform(-.039,.017)
    p[1]-=.022
    path=np.array([p,p+[lean,lift,.043],p+[.75*lean-.013,.014,.085],p+[lean*.44+.009,-t*.33,.126],p+[lean,-t*.59-.028,.142]])
    g.wire(self.fawn if j%9 else self.milk,sample(path,np.linspace(0,1,16)),np.linspace(.0024,.00011,16),5)
   else:g.wire(self.fawn if j%5 else self.milk,sample(path,np.linspace(0,1,11)),np.linspace(.0036,.0003,11),5)
  g.finish(head,'Muzzle and forelock')

 def eye(self,g,d,length):
  m=self.m;k=self.calf
  h=.088+(.022 if k else .0)
  p=np.array([(.178 if k else .171)*d,h,.121*length])
  N=np.array([d*.901,.051,.419])
  A=np.array([-.413*d,.007,.913])
  U=np.array([.0,1.,.0])
  iris=m.material('Amber brown',tint("6b3021"),.083,.196)
  pupil=m.material('Wet iris',tint("100a0d"),.068,.179)
  lamp=m.material('Catchlight',tint('fffbe8'),.2,.119)
  g.oval(self.black,p,[.022,.032,.045],27,18)
  g.oval(iris,p+.008*N,[.021,.026,.037],26,18)
  g.oval(pupil,p+.017*N,[.015,.021,.027],28,19)
  g.oval(lamp,p+.029*N+U*.01+A*.006,.0046,10,8)
  g.oval(lamp,p+.031*N+U*.003-A*.008,.0017,9,6)
  def lid(t):
   return p+N*(.016-.011*cos(t)**2)+A*(.042*cos(t))+U*(.022*sin(t)-.003*cos(t))
  g.wire(self.hair,[lid(t)for t in np.linspace(0.,2*pi,43)],.005,10)
  g.wire(self.fawn,[lid(t)+[0,.0095,.0]for t in np.linspace(0.,pi,21)],.008,9)
  for t in np.linspace(.55,pi*1.061,37):
   x=lid(t)
   g.wire(self.hair,[x,x+N*.011+A*.001,x+N*.021-A*.008+U*.014],[.0014,.00083,.00006],5)
 def ear(self,head,d):
  m=self.m
  joint=m.node('Auricle '+str(d),None,head,translation=[d*.131,.124,-.023])
  swing(m,joint,[6.7,12.4*d,7.41*d],1.8*d,[.0,13.6*d,(-6. if self.calf else -27.)*d],3)
  g=Metalwork(m)
  u=np.linspace(.0,1.,43)[:,None]
  v=np.arange(32)*pi/16
  x=(.236 if self.calf else .304)*u+.0*v
  b=np.maximum(.012,np.sin(u**1.179*pi)**.75)
  y=(-.022*u*u+.057*np.sin(u*pi)+.076*b*np.cos(v))
  z=-.055*u+.042*u*u+.021*b*np.sin(v)+.048*b*np.cos(v)**2
  p=np.stack([x*d,y,z],axis=2)
  n=norm(np.cross(np.gradient(p,axis=0),np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)))
  if n[:,8,2].mean()<0:n=-n
  g.grid(self.inside,p,n)
  for i in (0,16):
   g.wire(self.fawn if self.calf else self.milk,p[:,i],.003+.005*b[:,0],8)
   for j in range(54):
    ix=self.rng.integers(2,40)
    start=p[ix,i]
    end=p[min(ix+5,42),8]+[0.,.0,.009]
    g.wire(self.milk,[start,start*.41+end*.59+[0.,.0,.009],end],[.0009,.00068,.00006],5)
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
  m=self.m
  for d in [-1,1]:
   for rear in [False,True]:
    g=Metalwork(m)
    z0=-.646 if rear else .458
    if self.calf:z0*=.91
    a=np.array([[.138,.982,-.016,.125,.159],[.156,.876,.018,.154,.174],[.176,.706,.022,.139,.154],
      [.188,.568,.023,.089,.092],[.211,.468,-.009,.066,.068],[.214,.417,-.011,.051,.042],
      [.211,.279,.01,.038,.041],[.208,.166,.018,.042,.046],[.201,.119,.038,.039,.039],[.197,.064,.071,.051,.042]])
    if rear:
     a[:,2]+=[.0,.023,.046,.063,-.006,-.077,-.087,-.073,-.059,-.068]
     a[:4,3:]*=1.051
    if self.calf:
     a[:,3:]*=.889
     if rear:
      a[:4,3:]*=1.108
      a[:,2]+=np.array([-.026,-.032,-.034,-.038,-.006,.026,.018,.009,0,0])
    a[:,2]+=z0+.064*d*np.linspace(0.,1.,len(a))*(-1 if rear else 1)
    a[:,0]*=d
    p,no=pipe(g,self.hide,a,81,39)
    def leg(pos,no):
     x,y,z=pos.T
     c=grad(self.bay,self.cream,(.773-y)*2.63+.183*np.cos(7*x))
     if not self.calf:c=grad(c,'8f8178',np.clip((y-.43)/.346,.0,1.)*.536 if not rear else .14)
     return grad(c,'806453' if self.calf else '504038',(.18-y)*8.5)
    pigment(g,self.hide,leg,torso,'Hock' if rear else 'Knee')
    for i in [-1.,1.]:
     x,y,z=a[-1,:3]
     pipe(g,self.hoof,[[x+.018*i,.113,z-.006,.008,.017],[x+.017*i,.089,z-.011,.029,.052],[x+.024*i,.042,z+.009,.032,.069],[x+.026*i,.009,z+.019,.034,.082],[x+.029*i,.003,z+.018,.023,.061]],26,21)
    g.finish(torso,'Split hoof')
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
  swing(m,p,[5.671,2.3,5.16],2.71,[.0,0,3.11],3)
  g=Metalwork(m)
  g.wire(deep,[[.019*cos(t),-.009+.027*sin(t),.003]for t in np.linspace(0.,2.*pi,28)],.006,9)
  pipe(g,gold,[[0.,-.032,.004,.011,.011],[0.,-.043,.004,.032,.032],[0.,-.077,.004,.039,.039],[0.,-.095,.004,.057,.057],[0.,-.101,.004,.058,.058]],32,30)
  for y,size in [(-.044,.032),(-.084,.046),(-.098,.057)]:
   g.wire(shine,[[size*cos(t),y,.004+size*sin(t)] for t in np.linspace(0,2*pi,29)],.003,7)
  g.oval(deep,[.0,-.109,.004],.019)
  g.finish(p,'Bronze bell')
