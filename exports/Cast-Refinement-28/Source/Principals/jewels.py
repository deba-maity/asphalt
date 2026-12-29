from atelier import *
def colours(M,garnet,body):
 return [M.material(n,tint(c),m,r) for n,c,m,r in [
 ('Antique gold','b56a29',.56,.39),('Raised gold','f3be65',.48,.287),('Sun facets','ffe6a9',.46,.208),
 ('Cabochons',garnet,.32,.192),('Wrist hide',body,.07,.61),('Jewel lining','551819',.16,.392)]]
def signet(g,mats,center,r,teeth=12):
 antique,gold,shine,jewel,leather,lining=mats
 ring=np.array(center)
 g.oval(antique,ring,[r,r,r*.262],20,9)
 g.oval(lining,ring+[0,0,r*.189],[r*.83,r*.83,r*.18],24,8)
 for t in np.arange(teeth)*2*pi/teeth:
  x,y=sin(t),cos(t)
  tip=np.array([x,y,.19])*r
  g.wire(gold,[ring+.43*tip+[0,0,.19*r],ring+.824*tip+[0,0,.13*r],ring+tip*1.111],r*np.array([.088,.15,.051]),7)
  g.oval(shine,ring+tip*.94+[0,0,.153*r],r*.081,7,5)
 for w,z,k,m in [(.51,.315,.11,gold),(.427,.401,.048,shine),(.664,.317,.029,shine)]:
  g.wire(m,[ring+r*np.array([w*sin(t),w*cos(t),z]) for t in np.linspace(0,2*pi,27)],r*k,7)
 g.oval(jewel,ring+[0,0,r*.34],[r*.426,r*.426,r*.262],15,8)
 g.oval(shine,ring+r*np.array([-.129,.224,.548]),r*.043,6,5)
def princes(M,name,frame):
 blue=name=='Rama'
 mats=colours(M,'036666' if blue else 'a91e11','552119' if blue else '332329')
 old,gold,shine,stone,hide,lining=mats
 # Earrings use the existing helix socket. The centre follows the head.
 g=Metalwork(M)
 for side in [-1,1]:
  x=.0775*side
  loc=np.array([x,.051,.023])
  signet(g,mats,loc,.00854 if blue else .0076,9 if blue else 7)
  g.wire(old,[loc,loc+[.0043*side,-.012,.002],loc+[.0057*side,-.022,.003]],.00117)
  for j in [0,1]:
   origin=loc+[.004*side,-.012,.003]
   g.wire(shine if j else gold,[origin+[.0038*cos(t),.005*sin(t)-j*.006,j*.00084] for t in np.linspace(-pi,pi,17)],.00087,7)
  foot=np.array([side*.086,.024,.024])
  g.oval(old,foot,[.0048,.008,.003])
  g.oval(stone,foot+[0,0,.0016],[.0032,.006,.00292],11,8)
  for j in range(3):g.oval(shine,foot+[.0028*(j-1),-.0061-abs(j-1)*-.0015,.002],.00153,8,5)
 g.finish(frame,"Kundal")
 # A flexible looking, double strand. The central sun rests at the
 # suprasternal notch. Narrow spacers leave the larger forest beads visible.
 frame=M.attach("neck_01")
 g=Metalwork(M)
 def ring(t,d=0,h=0):
  a=np.degrees(np.arccos(cos(t)))
  r=np.interp(a,np.arange(0,181,15),[84.,85.,86.,87.,87.,86.,85.,83.,82.,80.,76.,70.,69.])
  rise=np.interp(a,np.arange(0,181,15),[-28.,-27.,-18.,-8.,2.,12.,17.,20.,19.,12.,5.,0.,-4.])
  x=(r*.001+d)*sin(t);z=.005+(r*.001+d)*cos(t)
  y=h+rise*.001-.0024*np.exp(-((a-95.)/32.)**2)
  return np.array([x,y,z])
 for j in [-1,1]:
  g.wire(old,[ring(t,.0,.0042*j) for t in np.linspace(-pi,pi,71)],.002,8)
  g.wire(shine,[ring(t,.0017,.0038*j) for t in np.linspace(-pi,pi,71)],.00077,6)
 for i in range(58):
  t=i*2*pi/58
  c=ring(t)
  g.oval(gold if i%4==0 else (old if i%2==0 else hide),c,[.0048,.0053,.0047],10,7)
  if i%2==0:g.oval(stone if blue or i%4 else shine,ring(t,.0041),.00259,8,6)
  g.oval(shine,ring(t+.053,.002,-.0048),.00157,8,5)
 if blue:
  signet(g,mats,ring(0.,.009,-.008),.0144,12)
 else:
  for i in range(3):
   x=i-1
   signet(g,mats,ring(.167*x,.007,-.005+.005*abs(x)),.0087-.0022*abs(x),7)
 M.j['meshes'][0]['primitives']=[item for item in M.j['meshes'][0]['primitives'] if M.j['materials'][item['material']]['name'] not in ('MalaThread','Rudraksha')]
 from torque import drape
 drape(M,g)
 from keyura import cleanup,keyura
 cleanup(M)
 for side in ('l','r'):keyura(M,mats,side,blue)
 from fabric import sash_pin
 if getattr(M,"edition","") not in ("RamaKing","RamaGroom"):sash_pin(M,frame,mats,blue)
 if not blue:
  g=Metalwork(M)
  for i in range(-4,5):
   ang=i*.241
   x=.067*sin(ang)
   pos=np.array([x,.1895-abs(i)*.0008,-.063+.071*cos(ang)])
   g.oval(gold,pos,.0068,11,6)
   g.oval(stone,pos+[0,.001,.0032],.0046,10,6)
  g.finish(M.attach("Head"),"Crest pin")

# The dark Lanka guard has its own finish and scale.
def guard(M,mats,side,royal):
 direction=1. if side=="l" else -1.
 if __package__:
  from .keyura import fitted,cabochon
 else:
  from keyura import fitted,cabochon
 from sections import section
 key="lowerarm_"+side
 # Sweep the rim from just below the elbow crease to the kankan.
 form=section(M,key,np.linspace(.061,.18,22),[.0,.004],.057,.0025)
 g=Metalwork(M)
 old,gold,shine,stone,hide,lining=mats
 def point(t,x,extra=0):
  return form(t,.061+x*.119,extra+.0021*(1.-x)**4)
 ts=np.arange(44)*2*pi/44
 vs=np.linspace(0,1,21)
 pos=np.asarray([[point(t,x) for t in ts] for x in vs])
 normal=direction*np.cross(np.roll(pos,-1,axis=1)-np.roll(pos,1,axis=1),np.gradient(pos,axis=0))
 g.grid(hide,pos,norm(normal))
 def ring(m,x,radius,extra=0):
  g.wire(m,[point(t,x,extra)for t in np.linspace(0,2*pi,41)],radius,8)
 for x in [0,.98]:
  delta=.045 if x==0 else -.045
  ring(old,x,.0044)
  ring(shine,x+delta,.00156,.001)
  ring(gold,x+2*delta,.0023)
 for i in range(12):
  t=i*pi/6
  for j in [-1,1]:
   g.wire(gold,[point(t+j*.196*sin(pi*x),.129+x*.724,.0017) for x in np.linspace(0,1,14)],.00139,7)
  for x in [.126,.852]:g.oval(shine,point(t,x,.0012),.00268,7,5)
  cabochon(g,point(t,.489,.0018),direction,t,(.011,.0059,.0043),
           stone if royal or i%3==0 else gold,old,shine)
 fitted(g,M,key,"Archers guard "+side)
