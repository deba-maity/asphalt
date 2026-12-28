"""Four chital, with an independent bind-pose adjustment for the fawn."""
from natural import *
from refine import *
def coat(M,r):
 key=r['name'];young=key=='Fawn';gold=key=='Maricha';stag=key=='Stag'
 ps=M.j['meshes'][0]['primitives']
 shades={'Maricha':('ffe7a4','fff3c8','fed39f'),'Stag':('c7a48f','967462','c4a696'),'Doe':('e4c4a9','d4bda8','d3b69d'),'Fawn':('f6e0c7','f5d4b9','f0cdb4')}
 skins=shades[key]
 def frame(a):
  data=np.array(a,dtype='f4')
  x,y,z=data.T
  z[:]+=.213*(np.minimum(.0,z-.109))
  if not young:
   y[:]-=np.clip((y-1.015)*.218,.0,.09)
  if young:
   # A short nape, deep chest and a short muzzle. All ear and jaw pivots
   # are remapped from the very same field as the skinned vertices.
   f=np.clip((y-1.127)/.248,0,1)
   z[:]=z*(.937+.063*f)-.042*f-.316*f*np.maximum(.0,z-.673)
   x[:]=x*(.984+.232*f)
   y[:]=np.interp(y,[-1.,.0,.43,.984,1.096,1.408,1.515,1.72],[-.94,.0,.417,.894,.965,1.112,1.231,1.461])
  if stag or gold:
   x[:]*=1.+(.082 if stag else .051)*np.clip((y-.25)/.448,0.,1.)*np.clip((1.584-y)/.211,0.,1.)
   if stag:
    amt=np.clip((y-1.616)/.412,0.,1.)
    x[:]*=1.+.284*amt;y[:]+=.032*amt
  return data
 def place(q):
  S=M.j['skins'][0];id=S['inverseBindMatrices']
  B=M.arr(id)
  centers=-B[:,12:15]
  revised=q(centers)
  B[:,12:15]=-revised;M.set(id,B)
  parents={k:i for i,p in enumerate(M.j['nodes']) for k in p.get('children',[])}
  for k,i in enumerate(S['joints']):
   offset=revised[k].copy()
   if parents[i] in S['joints']:offset-=revised[S['joints'].index(parents[i])]
   M.j['nodes'][i]['translation']=offset.tolist()
  done=set()
  for a in M.j["animations"]:
   for ch in a['channels']:
    if ch['target']['path']!='translation':continue
    idx=a["samplers"][ch['sampler']]['output']
    if idx not in done:
     displacement=M.arr(idx)-centers[0]
     M.set(idx,revised[0]+displacement*[.958,.965,.864]);done.add(idx)
 place(frame)
 for pr in ps:
  mat=M.j['materials'][pr['material']]
  label=mat['name']
  par=mat['pbrMetallicRoughness']
  if label in ('Coat','NeckFur','Limbs','Face','EarInner','Belly'):
   colour=skins[0] if label in ('Coat','Belly','Limbs') else skins[1] if label=='NeckFur' else skins[2]
   par.update(baseColorFactor=[*tint(colour),1.],roughnessFactor=.773)
  if label=='Antler':
   par.update(baseColorFactor=[*tint('f9b435' if gold else 'ad805d'),1.],metallicFactor=.568 if gold else .0,roughnessFactor=.284 if gold else .67)
  if label=='Tearline':par.update(baseColorFactor=[.141,.084,.058,1.])
  if label=='Nose':par.update(baseColorFactor=[.44,.328,.278,1.],roughnessFactor=.278)
  if label=='Hoof':par.update(roughnessFactor=.369)
  curved(M,pr,2 if label not in ('Eyes','Nose','Hoof') else 1,.786,.439)
  at=pr['attributes'];q=M.arr(at['POSITION']);n=M.arr(at['NORMAL']);x,y,z=q.T
  if label=='Limbs':
   # Muscular forearm tapers above the knee. Increase width of the
   # metapodials at both ends, keeping the split hoof and pastern free.
   thigh=np.clip((y-.46)/.23,0,1)*np.clip((.986-y)/.15,0,1)
   elbow=np.exp(-((y-.369)/.063)**2)
   foot=np.exp(-((y-.111)/.033)**2)
   band=np.clip((y-.046)/.053,0,1)*np.clip((1.011-y)/.161,0,1)
   thick=(.0049+.006*elbow+.0035*foot+thigh*(.007+.0038*np.sin(19.*y)))*band
   if stag:thick*=1.217
   q+=n*thick[:,None]*[.69,.18,1.]
   z+=np.where(z>.0,.003,-.009)*thigh
   high=np.clip((y-.713)/.167,0.,1.)
   q[:,0]-=np.sign(x)*high*(.012 if stag else .009)
  if label=='NeckFur':
   neck=np.clip((y-.94)/.24,0.,1.)*np.clip((1.49-y)/.126,0.,1.)
   q+=n*neck[:,None]*(.021 if stag else .003 if gold else -.004)
  if label=='Coat':
   q+=n*np.clip((.98-y)/.161,0.,1.)[:,None]*(.038 if young or stag else .039)
  if label=='EarInner':
   # Retain the ear root. Broaden the distal ends.
   amt=np.clip((abs(x)-.103)/.163,0.,1.)
   y+=amt*(.036 if young else .026 if not stag else .004)
  q[:]=frame(q)
  M.set(at['POSITION'],q)
  if label in ('NeckFur','Limbs','Face','Coat','EarInner','Antler','Belly','Nose'):
   at['TEXCOORD_1']=M.put(q[:,[2,1]])
 if gold or stag:
  ps[:]=[pr for pr in ps if M.j['materials'][pr['material']]['name']!='Antler']
  antlers(M,r,frame)
 ps[:]=[pr for pr in ps if M.j['materials'][pr['material']]['name']!='EarInner']
 ear_down(M,r,frame)
 detail(M,r,frame)
 if gold:maricha(M,frame)
 return M

def detail(M,r,frame):
 gold=r['name']=='Maricha'
 stag=r['name']=='Stag'
 young=r['name']=='Fawn'
 g=Metalwork(M)
 amber=M.material("Deer | amber",tint("b46518" if gold else "6b3920"),.048,.208)
 pupil=M.material("Deer | pupil",tint("100a0a"),.071,.179)
 lid=M.material("Deer | lid",tint("2c100a"),.0,.57)
 hair=M.material("Deer | lash",tint("1b0d09"),.0,.684)
 highlight=M.material("Deer | tearline",tint("eedcd5"),.321,.09)
 pale=M.material("Deer | winter",tint("f6d9b1"),.007,.826)
 russet=M.material("Deer | tuft",tint("b98248" if gold else "61402a" if stag else "b56834"),.017,.71)
 rng=np.random.default_rng(13)
 for d in [-1,1]:
  e=np.array([.0906*d,1.54,.635])
  U=np.array([-.368*d,0.,.93]);N=np.array([.93*d,0.,.368]);V=np.array([0.,1.,0.])
  rr=.94 if young else .93
  g.oval(lid,e-N*.0017,rr*np.array([.014,.0159,.0228]),18,14)
  g.oval(amber,e+.0045*N,rr*np.array([.0109,.0144,.0161]),20,15)
  g.oval(pupil,e+.008*N,rr*np.array([.0094,.0118,.0141]),22,15)
  g.oval(highlight,e+N*.0151+V*.006+U*.003,.00247,9,6)
  g.oval(highlight,e+N*.0161+V*.003-U*.003,.00081,8,5)
  def edge(t):
   return e+(.0104+.002*sin(t))*N+U*(cos(t)*.0217)+V*(sin(t)*.0157-.003*cos(t))
  g.wire(lid,[edge(t) for t in np.linspace(0.,pi,27)],.00237,8)
  for t in np.linspace(.52,2.993,19):
   c=edge(t);arc=N*.007+V*.006-U*.009*np.sin(t)
   g.wire(hair,[c,c+.57*arc,c+arc+V*.0026],[.00084,.000459,.00007],5)
  for j in range(26):
   t=j/25;c=edge(.288+2.66*t)-N*.007+V*.006
   g.wire(russet,[c,c+N*.002+V*.006-U*.006,c+N*.003+V*.009-U*.016],[.0015,.00115,.00009],5)
  # Nasal aperture, wet rim and sparse pale whiskers.
  g.oval(lid,[.0214*d,1.454,.8338],[.0104,.0062,.0021],18,10)
  g.oval(pupil,[.0214*d,1.454,.8341],[.0081,.0048,.0022],18,10)
  for side in [-1.,1.]:
   points=[]
   for t in np.linspace(.0,pi,33):
    p=edge(t*side)
    p[1]+=.001*sin(t)*side
    points.append(p)
   g.wire(lid,points,.0039 if side==1 else .0031,9)
   g.wire(hair,np.asarray(points)+.00197*N,.0021,7)
  for j in range(11):
   p=np.array([.037*d,1.428,.795])+rng.normal(size=3)*[.002,.004,.007]
   f=np.array([d*.025,-.007,.017])*rng.uniform(.514,1.13)
   g.wire(pale,[p,p+.57*f,p+f-[0.,.006,.0]],[.00055,.00031,.00005],5)
 for mat,sets in g.geometry.items():
  g.geometry[mat]=[(frame(p),n,f)for p,n,f in sets]
 mount(M,g,3)

def maricha(M,frame):
 # A narrow gold lattice at the burr. Tiny enamel blossoms turn in
 # opposite directions on the two antlers, like the shoots of a vine.
 g=Metalwork(M)
 seam=M.material('Antique gold',tint("94502b"),.41,.284)
 gold=M.material('Raised gold',tint("e39837"),.65,.238)
 rim=M.material('Sun facets',tint("ffda81"),.79,.177)
 stone=M.material('Sea glass',tint("128575"),.442,.159)
 moon=M.material('Pearl',tint("ffeeb9"),.168,.271)
 for d in [-1.,1.]:
  def base(t):
   return np.array([d*(.119*sin(t)),1.609-.035*cos(t),.571+.089*cos(t)])
  for h in [-.0045,.0045]:
   g.wire(gold,[base(t)+[0,h,.001]for t in np.linspace(-1.415,1.415,37)],.0021,7)
  for j in range(-7,8):
   if j*d<0:continue
   a=j*.192
   g.oval(moon if j%2 else rim,base(a),.0031,8,6)
  for k in range(3):
   a=np.linspace(0,2*pi,31)
   c=np.array([d*(.067+.0027*k),1.613+.0073*k,.573-.003*k])
   g.wire(rim if k!=1 else stone,c+np.stack([.0264*np.sin(a),np.sin(a)*.004*d,.031*np.cos(a)],1),.00241,8)
  c=[.087*d,1.641,.577]
  for j in range(7):
   a=j*.897
   g.oval(gold,np.array(c)+[.011*cos(a),.011*sin(a),.019],.0056,10,8)
  g.oval(seam,np.array(c)+[0,0,.019],.0114,14,9)
  g.oval(stone,np.array(c)+[0,0,.024],.0089,12,9)
 for j in range(10):
  theta=pi*.2*j
  c=np.array([.0,1.575,.662])
  outward=np.array([sin(theta),cos(theta),-.364*cos(theta)])
  g.oval(rim if j%2 else gold,c+outward*.014,.00476,8,6)
 g.oval(gold,c,.0136,17,10);g.oval(stone,c+[.0,.002,.008],.0097,17,10)
 g.oval(moon,[.0,1.552,.681],[.0039,.0064,.0046],9,7)
 for mat,sets in g.geometry.items():
  g.geometry[mat]=[(frame(p),n,f)for p,n,f in sets]
 mount(M,g,3)

def ear_down(M,r,frame):
 young=r['name']=='Fawn';stag=r['name']=='Stag'
 cream=M.material("Soft pinna",tint('9a6b45'),.03,.812)
 cocoa=M.material("Inner fur",tint('713e2b'),.0,.804)
 tan=M.material("Ear rim",tint("ba7a46" if not young else "de9f69"),.008,.724)
 rng=np.random.default_rng(299)
 for d,j in [(1.,6),(-1.,17)]:
  g=Metalwork(M)
  def base(t,u=.0):
   span=.043*max(0.,sin(pi*t))**.709
   a=.079+.193*t
   return np.array([(a-u*span*.57)*d,1.557+(.134 if young else .112 if stag else .119)*t+.008*sin(t*pi)+span*u,.573-.061*t+.033*sin(pi*t)+.008*abs(u)])
  a=np.arange(32)*pi/16.
  points=np.array([[base(t,cos(u))+[0,.0,(radius*sin(u)-.011)*sin(t*pi)] for u in a]for t in np.linspace(.003,.998,55)for radius in [.011]])
  N=norm(np.cross(np.gradient(points,axis=0),np.roll(points,-1,axis=1)-np.roll(points,1,axis=1)))
  if N[:,8,2].mean()<0:N=-N
  g.grid(cocoa,points,N)
  for side in [-1.,1.]:
   line=[base(t,side) for t in np.linspace(.0,1.,39)]
   g.wire(tan,line,.00317+np.sin(np.linspace(0.,pi,39))*.0011,7)
   for j0 in range(84):
    t=rng.uniform(.063,.885)
    pt=base(t,side*rng.uniform(.45,1.013))
    tip=base(min(1.,t+rng.uniform(.041,.197)),side*rng.uniform(-.283,.729))
    arc=(pt+tip)*.5+[0.,.0,rng.uniform(.001,.006)]
    g.wire(cream if j0%3 else cocoa,[pt,arc,tip],[.00094,.000443,.000063],5)
  for mat,sets in g.geometry.items():
   g.geometry[mat]=[(frame(p),n,f)for p,n,f in sets]
  mount(M,g,j)

def antlers(M,r,frame):
 g=Metalwork(M)
 gold=r['name']=='Maricha'
 bone=M.material("Tines",tint("eea234" if gold else "936444"),.692 if gold else .0,.327 if gold else .683)
 edge=M.material("Raised gold" if gold else "Velvet",tint("ffcb50" if gold else "d6ac79"),.633 if gold else .026,.284 if gold else .68)
 tip=M.material("Antler tip",tint("ffe8aa" if gold else "e3bf8e"),.537 if gold else .084,.36)
 crown=M.material("Seagrass",tint("23604a"),.233,.327)
 for side in [-1,1]:
  def tine(keys):
   palette=bone
   path=sample(np.array(keys,float),np.linspace(0.,1.,len(keys)*8))
   q=path[:,:3];q[:,0]*=side
   q[:,1]+=np.maximum(q[:,1]-1.763,.0)*side*.044
   if gold:q[:,0]*=1.+np.clip((q[:,1]-1.61)/.24,0,1)*.146
   q=frame(q);radius=np.maximum(.0003,path[:,3])
   t=norm(np.gradient(q,axis=0));u=norm(np.cross(t,[.971,.04,.17]));v=np.cross(u,t)
   s=np.linspace(0,1,len(q))[:,None]
   a=np.arange(32)*pi/16.
   b=a+.417*s+.032*np.sin(5*pi*s)
   spokes=np.cos(b)[:,:,None]*u[:,None,:]+np.sin(b)[:,:,None]*v[:,None,:]
   ribs=1.+.067*np.sin(9*b+.064*np.cos(63*s))+.021*np.sin(132*s)
   P=q[:,None,:]+spokes*(ribs*radius[:,None])[:,:,None]
   N=surface(P,spokes)
   k=int(.868*len(P))
   g.grid(palette,P[:k+1],N[:k+1]);g.grid(tip,P[k:],N[k:])
   if len(keys)>4:
    for h in range(0,32,4):
     line=P[1:int(len(P)*.687),h]
     g.wire(edge,line,np.linspace(.00133,.00036,len(line)),6)
   return q
  stem=tine([[.061,1.578,.583,.026],[.072,1.646,.57,.025],[.108,1.727,.51,.022],[.159,1.801,.462,.0179],[.186,1.893,.427,.012],[.181,1.957,.457,.0071],[.159,2.016,.519,.0007]])
  tine([[.09,1.687,.538,.0184],[.122,1.729,.601,.013],[.14,1.798,.663,.008],[.133,1.858,.663,.0007]])
  tine([[.171,1.837,.445,.0136],[.224,1.875,.37,.0106],[.249,1.923,.354,.005],[.258,1.966,.375,.0006]])
  if gold:
   tine([[.128,1.759,.497,.017],[.196,1.822,.531,.012],[.224,1.878,.599,.0071],[.226,1.911,.617,.00062]])
   for i in [8,15,22,29]:
    p=stem[i]+[.009*side,.0,.017]
    g.oval(edge,p,.00678,11,8)
    g.oval(crown,p+[.0,.0,.003],.00572,10,7)
  for j in range(3):
   p=stem[j+2]
   g.wire(edge,[p+[.028*cos(t),.003*sin(t*7)+.007*cos(t),.031*sin(t)]for t in np.linspace(0,2*pi,81)],.0038,8)
 mount(M,g,3)
