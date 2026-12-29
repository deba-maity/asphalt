"""Shoulder and shin protection in the local spaces of the four moving limbs."""
from action import *
from armour import arc,badge
from couture import open_sheet
from stature import factors
def guard_arms(M,r,mats,pads,token,plate,dark,hide,horn):
 old,gold,light,gem,thread,trim=mats
 female=r['sex']=='F'
 bun=r['name']=='Kumbhakarna'
 from archers import CHARACTERS
 from battle import FIGHTERS
 field=r['name'] in CHARACTERS or r['name'] in FIGHTERS or r['name'] in ('SiegeDrummer','LankaDriver')
 radius=factors(r)[0]
 bulk=(.783 if female else .896)*max(.96,radius**.74)
 for side,hand in ((-1,'r'),(1,'l')):
  if side==1 and pads=='asymmetric':continue
  g=Metalwork(M)
  style={'lion':1.,'fin':1.,'ring':.836,'low':.79,'asymmetric':.966,'cape':.874}[pads]
  count=3 if pads in ('lion','fin') and not bun else 2
  if field:
   count=2
   style=.913 if pads=='low' else .977
  # A domed cap turning into lames, each overlapping the one below it.
  def cap(t,x,k=0.):
   f=min(1.,max(0.,(x+.139)/.155))
   dome=np.sqrt(max(.02,1.-(1.-f)**2))
   rad=(.12-.035*max(x,0.)/.19)*dome
   scallop=.0045*cos(t*6)*max(.0,x/.174)
   if field:
    v=np.clip((x+.015)/.148,.0,1.)
    radius=(.096-.019*v)*dome*max(1.,bulk)
    if r['name']=='LankaDriver':
     radius+=.009*(1.-v)*dome
    return np.array([side*x,(radius+k+scallop)*cos(t)+.002,
                     (radius*1.043+k+scallop)*sin(t)-.008*v])
   return bulk*np.array([side*x,(rad+k+scallop)*cos(t)+.004,(rad*1.044+k+scallop)*sin(t)+.014])
  def band(t,v,h=.0):
   return cap(t,(-.135*(1.-v)+(.063+.014*cos(t))*v)*style,.008+.008*sin(pi*v)+h)
  ts=np.arange(56)*2*pi/56
  q=np.array([[band(t,v)for t in ts]for v in np.linspace(0.,1.,23)])
  g.grid(plate,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0)))*side)
  for v in (.268,.291,.829,.942,.995):
   g.wire(old if v in [.268,.829,.995]else gold,[band(t,v)for t in np.linspace(0,2*pi,57)],.0042 if v==.995 else .00215)
  for t in np.arange(16)*pi/8:
   g.oval(light,band(t,.887),.0034,8,6)
   arc(g,old,[band(t+.13*sin(3.14*u),.31+.506*u)for u in np.linspace(0,1,8)],[.001,.002,.004,.0011],7,12)
  for j in range(count):
   def step(t,u,h=0.):
    x=.04+.014*cos(t)+.032*j+.051*u+.012*sin(2.5*t)**2*u
    return cap(t,x*style,.001+.006*sin(u*pi*.68)+h)
   q=np.array([[step(t,u)for t in ts]for u in np.linspace(0.,1.,8)])
   g.grid(dark if j%2==0 else plate,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0)))*side)
   for u in (.775,1.):
    g.wire(old if u==1. else gold,[step(t,u)for t in np.linspace(0,2*pi,57)],.0039 if u==1. else .0019)
   for t in np.arange(16)*pi/8:
    g.oval(old if j%2 else light,step(t,.47,.0004),.00374,8,6)
  # Turn the last plate inward to meet the arm. The raised gold return
  # prevents a hollow tube from showing when the upper arm lifts.
  edge=np.array([step(t,1.) for t in ts])
  inset=edge.copy()
  inset[:,1:]=edge[:,1:]*(.414 if field else .642)
  inset[:,0]-=side*.008
  q=np.stack([edge,edge*.71+inset*.29+[side*.004,0.,0.],inset])
  g.grid(dark if field else hide,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0)))*side)
  g.wire(old,np.vstack([q[1],q[1,0]]),.0036)
  if field:
   # Gather the leather into the return, with two raised seams. The
   # last row sits under the biceps even when it turns against the plate.
   layers=[]
   for t in np.linspace(0,1,11):
    line=edge.copy()
    line[:,0]+=side*(.002+.014*sin(t*pi)+.004*t+.0016*np.cos(ts*14)*sin(t*pi))
    line[:,1:]*=.944-.342*t
    line[:,2]-=.003*t
    layers.append(line)
   p=np.stack(layers)
   g.grid(hide,p,norm(np.cross(np.roll(p,-1,axis=1)-p,np.gradient(p,axis=0)))*side)
   for j in [2,6]:
    g.wire(old if j==6 else gold,np.vstack([p[j],p[j,0]]),.00151)
  # Hold the badge on the forward plane of each shoulder.
  p=band(1.57,.724 if field else .601,.004)
  g.oval(old,p,[.033,.033,.012],19,9)
  badge(g,mats,p+[0,0,.012],.03 if not female else .022,token)
  if pads=='fin' and not (field and hand=='r'):
   for j in range(3):
    t=(j-1)*.45
    start=band(t,.397)
    shift=np.array([-side*.044,.043,.012-.019*j])*style*(.76 if field else 1.)
    if r['name']=='SpearGuard':
     # A socket on the moving plate carries the open base of each fin.
     # Run its shank through the plate and seat two lips around the root.
     axis=norm(shift)
     across=norm(np.cross(axis,[0.,0.,1.]))
     front=np.cross(axis,across)
     arc(g,dark,[start+axis*x for x in (-.023,-.004,.006,.011)],
         [.014,.022,.019,.014],16,10)
     for x,rad,rim in [(-.001,.021,.0031),(.009,.016,.0023)]:
      g.wire(gold,[start+axis*x+rad*(cos(a)*across+sin(a)*front)
                   for a in np.linspace(0.,2*pi,30)],rim)
    arc(g,old if token!='fang' else horn,[start,start+.56*shift,start+shift+[side*.012,.023,-.012],start+1.16*shift+[side*.021,.047-.012*j,-.026]],[.016,.013,.009,.00025],11)
  if bun:
   for k in range(5):
    t=(k-2)*.594
    p=band(t,.39)
    shift=np.array([-side,.92*cos(t),.59*sin(t)])
    g.oval(dark,p,.025)
    arc(g,horn,[p,p+.042*shift,p+(.086-.009*abs(k-2))*shift],[.02,.011,.0001])
  g.finish(M.attach('upperarm_'+hand),'Overlapping arm plates')
def boots(M,r,mats,plate,dark,hide,token,shell):
 from safar import sandals
 sandals(M,hide)
 old,gold,light,gem,thread,trim=mats
 for s,hand in [(-1,'r'),(1,'l')]:
  g=Metalwork(M)
  def shellpoint(t,u,extra=.0):
   rr=.051+.016*u+.013*max(.0,sin(pi*u))**1.5
   if r['name']=='Kumbhakarna':rr+=.009*(1.-u)+.005
   x=s*(.004-.024*u)+(rr+extra)*sin(t)
   h=-.377+.279*u+.033*(cos(t)*.5+.5)**6*u**2
   z=-.046+.032*u+(rr+.012+extra)*cos(t)
   return np.array([x,h,z])
  ts=np.arange(40)*pi/20
  q=np.array([[shellpoint(t,u)for t in ts]for u in np.linspace(.0,.997,21)])
  g.grid(hide,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
  for v in [.015,.089,.671,.89,.997]:
   g.wire(old if v!=.671 else dark,[shellpoint(t,v,.002) for t in np.linspace(0,pi*2,55)],.0062,9)
  for j in range(2):
   for t in np.linspace(-1.16,1.16,11):
    g.oval(gold,shellpoint(t,.049+.889*j,.003),.0038)
  if shell in ('harness','gorget') and r['name']!='Viradha':
   for side in [-1,1]:
    g.wire(dark,[shellpoint(t*side*11.01,t,.004)for t in np.linspace(.086,.9,81)],.0062)
  else:
   def guard(x,v):
    u=.092+v*.783+.092*(1-abs(x))*v-.069*(1.-v)*(1-abs(x))
    return shellpoint(x*(.771+.32*v),u,.008+.018*(1.-abs(x)**.61))
   open_sheet(g,plate,[[guard(x,v)for x in np.linspace(-1.,1.,25)] for v in np.linspace(0,1,26)])
   for v in (.0,1.):
    g.wire(old,[guard(x,v) for x in np.linspace(-1,1,27)],.004)
   for x in (-1.,-.91,.0,.91,1.):
    g.wire(gold if abs(x)<.96 else old,[guard(x,u)for u in np.linspace(0,1,26)],.0022 if x!=0. else .0033)
   for d in [-1.,1.]:
    for j in range(3):
     arc(g,old,[guard(d*u*.85,.791-j*.147+u*.122)for u in np.linspace(0.,1.,9)],[.001,.004,.0014],6,16)
   badge(g,mats,guard(0.,.744),.021,token,False)
  if r['name']=='Kumbhakarna':
   for bandu in [.007,.106,.211,.312]:
    path=np.linspace(-pi,pi,71)
    g.wire(dark,[shellpoint(v,bandu,.009) for v in path],.014,12)
    for offset in [-.033,.033]:
     g.wire(old,[shellpoint(v,bandu+offset,.02)for v in path],.00291,8)
    for k in range(16):
     t=k*pi/8.+.191*(bandu>.18)
     g.oval(gold,shellpoint(t,bandu,.022),.0047,9,7)
   for side in [-1,1]:
    for k in range(2):
     path=[shellpoint(side*(.16+1.651*v),.36+.241*k+.141*v,.006+.025*(1.-v)**2)for v in np.linspace(0.,1.,51)]
     g.wire(old,path,.0078,9)
     g.wire(gold,[x+[0,.003,.0048]for x in path],.0037,9)
   badge(g,mats,shellpoint(0.,.532,.051),.039,'lion',False)
   g.oval(dark,shellpoint(.0,.527,.012),[.037,.079,.033],22,16)
  g.finish(M.attach('calf_'+hand),'Greaves and bindings')
