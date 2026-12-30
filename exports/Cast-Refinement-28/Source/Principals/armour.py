from lanka import *
def shell(M,frame,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 def rim(t,y,d=.0):
  # Lift the sides of the collar over the trapezius and narrow the back
  # under the beard. Each setting is seated clear of the moving shoulders.
  front=max(.0,cos(t))**2
  height=(.018-.063*front)*(1.-y)+(.069-.029*front)*y
  width=.151-.056*y
  length=.129-.05*y
  return np.array([(width+d)*sin(t),height,.002+(length+d)*cos(t)])
 band(g,black,rim,.0,1.,9,64)
 for y,w in [(.94,.011)]:
  ribbon(g,bronze,rim,y,w)
  ribbon(g,gold,rim,y+.092,w*.48)
 g.oval(black,[0,.038,0],[.089,.024,.077],48,8)
 for y,k,w in [(0,bronze,.005),(.09,gold,.0026),(.178,shine,.0018),(.484,old,.004),(.778,bronze,.004),(.85,shine,.002),(.956,gold,.0046)]:
  ribbon(g,k,rim,y,w)
 for i in range(32):
  t=i*2*pi/32
  for j in [-1,1]:
   g.wire(gold,[rim(t+.089*j*sin(pi*y),.183+.587*y,.003)for y in np.linspace(0.,1.,13)],.0021,6)
  g.oval(bronze,rim(t,.493,.003),[.0079,.0128,.0079],12,8)
  g.oval(red,rim(t,.493,.0069),[.0067,.011,.0067],14,8)
  g.oval(shine,rim(t,.842,.004),.0028,7,5)
 signet(g,mats[:6],[0,-.024,.131],.028,12)
 g.finish(M.attach("neck_01"),"Gorget")
 for side in ['r','l']:guard(M,mats[:6],side,False)
 from kavacha import plate
 plate(M,mats)
 from makara import wing
 for s in (-1,1):wing(M,s,mats)
 train(M,mats)
 regalia(M,mats)
 from ashva import shoes
 for side in ("l","r"):shoes(M,side,mats)
 torc(M,mats)

def train(M,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 def cloth(t,v):
  # Folds gathered at the gorget widen as they fall behind the greaves.
  x=.233+.321*v
  y=.195-1.331*v+(.016*cos(t*5.4)+.007*cos(18*t+.8))*v**5
  y-=.047*t*t*(1.-v)**5
  z=-.164-.318*v+.072*t*t
  z-=.033*np.sin(v*pi*1.31)**2
  # Compensate for the forward pitch of the thorax over the fixed hips.
  # Let the hem trail behind the feet instead of swinging in under them.
  z+=.081*np.exp(-((v-.484)/.232)**2)-.047*v**3
  y-=.023*sin(2*pi*v)
  z+=(.009+.029*(1.-(1.-v)**4))*cos(19*t+v+.424*sin(5*v+t*6))
  return [x*t+.081*v**1.62,y,z]
 def mesh(mat,low,high,steps=45,faces=96):
  pts=np.array([[cloth(t,v)for t in np.linspace(-1,1,faces)]for v in np.linspace(low,high,steps)])
  ns=norm(np.cross(np.gradient(pts,axis=0),np.gradient(pts,axis=1)))
  I=np.arange((steps-1)*faces).reshape(-1,faces)[:,:-1].reshape(-1,1)
  tri=(I+[0,faces,1,1,faces,faces+1]).reshape(-1,3)
  g.geometry[mat].append((pts.reshape(-1,3),ns.reshape(-1,3),tri))
 mesh(silk,0,.93)
 mesh(black,.93,1.,7)
 for d in [-1,1]:
  for r,k in [(1.,bronze),(.975,gold),(.964,old),(.902,bronze)]:
   g.wire(k,[cloth(d*r,u) for u in np.linspace(.0,1.,42)],.00551 if r==1 else .00289)
  for i in range(20):
   u=.109+i*.042
   g.oval(old,cloth(d*.938,u),.0072,7,5)
 for y,k,r in [(1.,gold,.004),(.99,shine,.0027),(.941,old,.0035),(.93,gold,.0055)]:
  g.wire(k,[cloth(u,y)for u in np.linspace(-1,1,102)],r)
 for i in range(35):
  t=-.968+i*.057
  g.wire(bronze,[cloth(t+sin(x*2*pi)*.018,.942+.056*x)for x in np.linspace(.0,1.,10)],.00235,5)
  g.oval(gold,cloth(t,.968),.0067,8,5)
 g.finish(None,"Royal mantle")
 from maharaja import drape
 drape(M,'Royal mantle','spine_03','pelvis',.135,.913)

def regalia(M,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 at=M.attach('pelvis')
 def belt(t,y):
  # The upper rim overlaps the cuirass. The folded sash needs extra
  # room on his right just below the central clasp.
  x,z=sin(t),cos(t)
  width=.223+.016*max(0.,-x)-(.019+.016*max(0.,-x))*y
  depth=(.175-.013*y)*z+(.022+.012*y)*max(0.,z)*x*x
  return np.array([width*x,-.053+.141*y,depth+.052+.006*y])
 band(g,dark,belt,.0,1.,8,66)
 for k,h,r in [(bronze,0,.009),(gold,.085,.004),(gold,.916,.006),(shine,.867,.002),(bronze,1.,.007)]:ribbon(g,k,belt,h,r)
 for i in range(28):
  t=i*pi/14
  for d in [-1,1]:g.wire(gold,[belt(t+d*.1*sin(y*pi),.1+.797*y)for y in np.linspace(0,1,13)],.0032)
  g.oval(red,belt(t,.5),[.01,.026,.009],10,6)
  g.oval(shine,belt(t,.124),.0068,8,6)
  g.oval(shine,belt(t,.829),.0058,8,6)
 signet(g,mats[:6],belt(.0,.5)+[0.,0.,.005],.065,12)
 g.finish(at,"Girdle")
 for k,s in [('l',1),('r',-1)]:
  g=Metalwork(M)
  def greave(t,y):
   # The calf sweeps away from the knee toward the heel. Offset the
   # centre line of both rims and allow more depth along the Achilles.
   width=.049+.008*y+.017*y*y
   depth=.067+.014*y+.004*y*y
   return np.array([s*(.016-.012*y)+width*sin(t),
                    -.427+.198*y+.021*y*max(.0,cos(t))**3,
                    depth*cos(t)-.051+.009*y])
  band(g,steel,greave,.0,1.,9,41)
  for h,u,r in [(0,bronze,.007),(.049,gold,.004),(.126,shine,.002),(.782,old,.003),(.906,gold,.005),(1.,bronze,.009)]:
   ribbon(g,u,greave,h,r)
  for t in np.arange(11)*2*pi/11:
   for i in [-1,1]:
    g.wire(gold,[greave(t+i*.236*sin(pi*x),x*.707+.142)for x in np.linspace(.0,1.,17)],.0025)
  signet(g,mats[:6],greave(0,.42)+[0.,0.,.002],.022,9)
  g.finish(M.attach('calf_'+k),"Greave "+k)

def torc(M,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 pearl=M.material("Moonstone",tint('d6b698'),.12,.27)
 g=Metalwork(M)
 # Two hanging arcs attached to the seals on the pauldrons.
 def link(t,row):
  x=.224*t
  y=.109-(.184-.062*row)*(1.-t*t)
  z=np.interp(abs(t),[0,.34,.51,.63,.84,1.],[.267+.012*row,.252+.009*row,.245+.004*row,.232,.202,.197])
  return np.array([x,y,z])
 for row in [0,1]:
  line=np.array([link(t,row) for t in np.linspace(-1,1,121)])
  g.wire(bronze,line,.00278 if row==0 else .0025,7)
  length=np.r_[0.,np.linalg.norm(np.diff(line,axis=0),axis=-1).cumsum()]
  count=38
  for i in range(count*2):
   t=np.interp(length[-1]*i/(count*2),length,np.linspace(-1,1,len(length)))
   if abs(t)>.847:continue
   pos=link(t,row)
   if i%2==0:
    g.oval((pearl if row==0 else dark) if i%10 else red,pos,.007 if row==0 else .0061,10,7)
   else:g.oval(gold,pos,.0032,7,4)
 for t in [-.842,.842]:
  p=link(t,0)
  gem(g,red,p,.012,.016,.007,0.)
 signet(g,mats[:6],link(0,0)+[0.,-.007,.003],.022,9)
 g.oval(red,link(0,0)+[.0,-.037,.006],[.006,.011,.006],12,7)
 g.finish(M.attach('spine_03'),'Royal chains')
