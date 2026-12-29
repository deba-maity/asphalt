"""Arm jewellery measured on the archer's bind pose, in metres."""
from atelier import *
from sections import section
def cleanup(M):
 # Replace the old placeholders at both wrists and ears. Retain the plait,
 # the shoulder beads, waist jewellery and the parting on the forehead.
 source=M.j['meshes'][0]
 keep=[]
 for p in source['primitives']:
  mat=M.j['materials'][p['material']]['name']
  if mat=='BraidedBindings':continue
  if mat in ('MalaThread','KnotBinding','Rudraksha'):
   v=M.arr(p['attributes']['POSITION']);tri=M.arr(p['indices']).reshape(-1,3)
   x,y,z=v[tri].mean(1).T
   exc=(abs(x)>.24)&(y>1.32)
   if mat=='KnotBinding':
    exc|=(y>1.63)&(y<1.717)&(abs(x)>.063)
    exc|=(y>1.273)&(y<1.602)
   p['indices']=M.put(tri[~exc].ravel(),True)
  keep.append(p)
 source['primitives']=keep
def keyura(M,mats,side,blue):
 old,gold,pale,stone,hide,red=mats
 s=1 if side=='l' else -1
 # Repousse ornaments sit on a contoured upper arm. A double strand of
 # twisted wire follows the edge and returns under a central flower.
 g=Metalwork(M)
 band=section(M,'upperarm_'+side,np.linspace(.096,.143,9),[.007,.003],.075,.00137)
 def upper(t,x=.0,r=.0):return band(t,.12+x,r)
 for width in [-1,1]:
  theta=np.linspace(.0,2*pi,83)
  g.wire(gold,[upper(t,width*.0132) for t in theta],.00318,9)
  g.wire(pale,[upper(t,width*.0166) for t in theta],.00133,7)
  g.wire(hide,[upper(t,width*.0064,-.00063)for t in theta],.00597,8)
 for j in range(22):
  a=j*pi/11
  for offset in [-1,1]:
   g.wire(old,[upper(t,.0098*offset*cos((t-a)*11),.0038)for t in np.linspace(a,a+pi/11,9)],.0017,6)
  g.oval(pale if j%2 else gold,upper(a+.145,0,.0051),.0033,7,5)
 for t in [1.19,-1.11]:
  g.oval(old,upper(t,0,.004),[.022,.0184,.012],16,10)
  for k in range(12):
   angle=k*pi/6
   edge=upper(t+.228*cos(angle),.020*sin(angle),.006)
   g.wire(gold,[upper(t,0,.012),edge],[.00498,.002],7)
   g.oval(pale,edge,.0025,8,5)
  g.oval(gold,upper(t,0,.012),.0121,12,8)
  g.oval(stone,upper(t,0,.015),.0107,12,8)
 g.finish(M.attach('upperarm_'+side),'Sunflower armlet '+side)
 # Articulated bracers. Use the smaller guard on the string hand.
 short=blue and side=='r'
 g=Metalwork(M)
 extension=getattr(M,'radius_gain',0.)
 cuff=section(M,'lowerarm_'+side,np.linspace(.036,.169+extension,16),[0.,.005],.046,.00197)
 def wrist(t,u,r=0.):
  level=.036+.127*u if not short else .086+.082*u
  # Keep the rolled edge past the elbow flexion zone even at full guard.
  lift=(.032 if not short and extension else 0.)*(1.-u)
  return cuff(t,level+extension*(.52+.48*u)+lift,r+(.0016*(1.-u)**3 if extension else 0.))
 steps=np.linspace(0,1,15);ts=np.arange(48)*2*pi/48
 mat=np.array([[wrist(t,u)for t in ts]for u in steps])
 g.grid(hide,mat,norm(np.array([[[.164*s,cos(t),sin(t)]for t in ts]for u in steps])))
 for h in [0.,1.]:
  inward=1-2*h
  for space,m,r in [(0.,old,.0043),(.04,pale,.00142),(.071,gold,.0022),(.113,old,.00134)]:
   g.wire(m,[wrist(t,h+space*inward,.0009)for t in np.linspace(0,2*pi,49)],r,7)
 for i in range(10):
  t=i*pi/5
  for j in [-1,1]:
   path=np.linspace(.0,1.,12)
   g.wire(gold,[wrist(t+j*.266*sin(pi*x),.13+x*.74,.00104)for x in path],.0011+.00056*np.sin(pi*path),6)
  for u in [.131,.862]:g.oval(pale,wrist(t,u,.0024),.00228,7,5)
  g.oval(old,wrist(t,.487,.0016),[.0114,.0065,.0065],10,7)
  g.oval(stone if i%2==0 else gold,wrist(t,.487,.00349),[.0091,.0056,.0056],10,7)
 mount='Radius2_'+side if hasattr(M,'pronation') else 'lowerarm_'+side
 g.finish(M.attach(mount),'Archers guard '+side)
 # Narrow anklet. Use the shin joint, leaving ankle flexion unrestricted.
 g=Metalwork(M)
 lower=section(M,'calf_'+side,np.linspace(-.374,-.349,7),[s*.011,-.051],.044,.00184)
 def step(t,h,r=0.):return lower(t,-.36+h+.004*cos(t),r)
 for h,mat in [(-.006,old),(.0,gold),(.0034,pale)]:
  g.wire(mat,[step(t,h)for t in np.linspace(.0,2*pi,46)],.00342 if h<.002 else .0016,7)
 for j in range(16):
  g.oval(gold if j%2 else pale,step(j*pi/8,-.011),.00351,8,5)
 g.finish(M.attach('calf_'+side),'Gilt anklet '+side)
