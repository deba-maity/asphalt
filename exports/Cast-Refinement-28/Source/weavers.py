"""Folded lengths, a loose border with tassels, and a cinched, tied cloth bundle."""
from atelier import *
from couture import open_sheet
from armour import arc
from locks import sample
def bolts(M,g,r,trim,muted):
 spec={
 'Dyer':['243351','6c2343','2a696b','e88c29'],
 'Anasuya':['b78449','ddba76','f1deb3','98462c'],
 'IslandDyer':['7b2334','c37025','e4ad55','214865']}[r['name']]
 mats=[M.material('Dyed thread '+str(i),tint(x),.031,.64)for i,x in enumerate(spec)]
 rng=np.random.default_rng(r['var'])
 # Each long fold turns back on itself. Give every corner a soft crease.
 for j in range(4):
  h=-.048+.0273*j
  w=.165-.002*j
  def vert(u,v):
   x=w*u+.011*sin(2.36*j)
   z=.089*np.tanh(4.9*np.sin(v))*1.081
   y=h+.0162*np.tanh(2.66*np.cos(v))
   z+=.0051*sin(5.2*u+j)-.0037*cos(13.*u-.59*j)
   y+=.024*u*u+.0038*sin(7.42*u-.21*j)+.0027*sin(14.*u+.6*v)
   z+=.005*cos(6.*v+.496*j)
   y-=.086*z*z
   return np.array([x,y,z])
  theta=np.arange(36)*pi/18
  grid=np.array([[vert(u,v)for v in theta]for u in np.linspace(-1.,1.,47)])
  n=norm(np.cross(np.gradient(grid,axis=0),np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1)))
  if n[len(grid)//2,0,1]<0:n=-n
  g.grid(mats[j],grid,n)
  for s in [-1.,1.]:
   for p in [.841,.901,.99]:
    g.wire(trim if p!=.901 else muted,[vert(s*p,v)for v in np.linspace(0,2*pi,56)],.0016,6)
   cap=grid[0 if s<0 else -1]
   g.oval(mats[(j+1)%4],cap.mean(0),[.002,.014,.098],24,9)
 # Draped end folds forward over the armful of cloth. Horizontal tension
 # relaxes toward the hem and resolves into twisted pairs of tassels.
 post=np.array([[-.047,.077],[.037,.071],[.082,.068],[.109,.052],[.124,.001],[.117,-.061],[.132,-.105],[.133,-.149]])
 guide=sample(post,np.linspace(.0,1.,47))
 def hem(t,i):
  f=i/46.
  z,y=guide[i]
  x=.015+.101*t-.041*f*f
  z+=.006*cos(3.*pi*t+.66*f)+.008*sin(12*t+f)*f+.008*t
  y+=.014*t*t-.011*t*f+.006*sin(t*pi*2.+.91*f)*f
  return np.array([x,y,z])
 grid=[[hem(t,i) for t in np.linspace(-1.,1.,41)]for i in range(47)]
 open_sheet(g,mats[3],grid)
 for d in (-1.,1.):
  for u in [1.,.957,.87]:
   g.wire(trim if u==1. else muted,[hem(u*d,i) for i in range(47)],.0022 if u==1. else .0013,6)
 for k in (37,38,41,44,46):
  g.wire(trim if k%2 else muted,[hem(t,k)for t in np.linspace(-1,1,63)],.0018,6)
 for j in range(21):
  t=j*.1-1.
  p=hem(t,46)
  m=muted if j%2 else trim
  g.oval(m,p+[0,-.004,0],[.0034,.0043,.0034],8,5)
  h=rng.uniform(.023,.039)
  for d in [-1,0,1]:
   g.wire(mats[3] if d!=0 else m,[p,p+[.001*d,-.014,.004],p+[.003*d+.004*sin(j),-h,.003*cos(j)]],[.0014,.0022,.00023],5)
def satchel(M,g,r,trim,linen):
 rng=np.random.default_rng(279 if r['name']=='Refugee' else 672)
 base=M.material('Dyed thread bag',tint('783933' if r['name']=='Refugee' else '2c4757'),0.,.759)
 tie=M.material('Dyed thread cord',tint('97613d'),.046,.717)
 surface=np.array([[-.108,.017],[-.104,.098],[-.089,.132],[-.063,.157],[-.008,.161],[.051,.142],[.09,.102],[.127,.032],[.148,.029],[.169,.051],[.192,.052]])
 levels=sample(surface,np.linspace(.0,1.,47))
 def stitch(j,t):
  y,rad=levels[j]
  f=j/46.
  rip=sin(11.*t+2.4*f)+.51*sin(16.*t-.7*f)+.41*cos(21.*t+4.*f)
  rad+=.0061*rip*(.43+f)+.007*sin(5.*t+2.*y)
  return [.009+.033*f*f+rad*sin(t),y+.0047*rip+.023*sin(t*3)*f**7+.007*cos(2.*t),rad*.89*cos(t)+.014*sin(pi*f)]
 grid=np.array([[stitch(i,t)for t in np.arange(99)*2*pi/99]for i in range(47)])
 g.grid(base,grid,norm(np.cross(np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1),np.gradient(grid,axis=0))))
 for j in [-1.,1.]:
  for k in (0,.09,.137):
   g.wire(linen if k!=.09 else tie,[stitch(i,j*1.1+k+.43*(i/46.)**2) for i in range(44)],.0019,6)
 for i in [42,45,46]:
  g.wire(linen if i!=42 else trim,[stitch(i,t)for t in np.linspace(.0,2*pi,101)],.0023,6)
 g.wire(tie,[[.027+.044*sin(t),.127+.031*t/(6*pi),.008+.044*cos(t)]for t in np.linspace(0,6*pi,100)],.0063,9)
 for d in [-1,1]:
  arc(g,linen,[[.028,.143,.044],[.025+.076*d,.164,.056],[.028+.058*d,.13,.071],[.029,.133,.058],[.046*d,.105,.106],[.064*d,.049,.145]],[.0054,.006,.0059,.005,.004,.0023],8,32)
  g.oval(tie,[.036+d*.004,.142,.06],[.014,.009,.01],13,9)

def clasp(rig,hand,d,key,origin,tilt):
 from action import rotate
 sack=key=='Bundle'
 if sack:
  targets=[
   [(136,-59,103),(122,-36,123),(102,-11,134)],
   [(121,-73,97),(105,-48,125),(76,-29,148)],
   [(111,-91,82),(90,-72,114),(64,-52,133)],
   [(97,-112,52),(72,-105,85),(53,-91,111)],
   [(186,-37,39),(179,-6,56),(166,16,69)]]
 else:
  targets=[
   [(161,-50,111),(136,-28,118),(115,-2,113)],
   [(144,-65,106),(116,-43,123),(99,-6,122)],
   [(122,-78,93),(102,-64,117),(92,-34,138)],
   [(116,-84,77),(93,-78,87),(79,-65,105)],
   [(188,-19,42),(177,11,57),(173,39,69)]]
 for digit,goals in zip(['index','middle','ring','pinky','thumb'],targets):
  for k,p in enumerate(goals):
   start=digit+'_0'+str(k+1)+'_'+hand
   end=digit+'_0'+str(k+2)+('_leaf' if k==2 else '')+'_'+hand
   rig.align(start,end,origin+rotate(tilt,np.array(p)*[d*.001,.001,.001]))
