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
 ps[:]=[pr for pr in ps if M.j['materials'][pr['material']]['name'] in ('Face','Nose')]
 for pr in ps:
  mat=M.j['materials'][pr['material']]
  label=mat['name']
  par=mat['pbrMetallicRoughness']
  if label=='Face':
   par.update(baseColorFactor=[*tint(skins[2]),1.],roughnessFactor=.773)
  if label=='Nose':par.update(baseColorFactor=[.44,.328,.278,1.],roughnessFactor=.278)
  curved(M,pr,3 if label=='Nose' else 2,.786,.439)
  at=pr['attributes']
  q=M.arr(at['POSITION'])
  if label=='Face':
   x,y,z=q.T
   # Round the brow and indent the socket. Keep the eye just below the rim.
   d=((y-1.542)/.028)**2+((z-.64)/.036)**2
   delta=.0086*np.exp(-((d-.93)/.67)**2)-.008*np.exp(-d*1.82)
   q[:,0]+=np.clip(x/.068,-1.,1.)*delta
  if label=='Nose':
   # Cut angled alar openings in the leather. The shader reads the
   # undeformed frontal coordinates for the wet rim and philtrum.
   x,y,z=q.T
   ab=np.abs(x)-.022
   dy=y-1.454-.313*ab
   rho=np.sqrt((ab/.0106)**2+(dy/.0083)**2)
   falloff=np.clip((z-.812)/.013,0.,1.)
   q[:,2]+=falloff*(.0024*np.exp(-((rho-1.102)/.322)**2)-.0096*np.exp(-(rho/.671)**2))
   q[:,2]-=.00184*falloff*np.exp(-(x/.0022)**2)*np.clip((1.452-y)/.018,0.,1.)
   # Smooth the new contour with area-weighted normals.
   f=M.arr(pr['indices']).reshape(-1,3)
   u,v,w=q[f].transpose(1,0,2)
   cross=np.cross(v-u,w-u)
   n=np.zeros_like(q)
   for ids in f.T:np.add.at(n,ids,cross)
   if np.sum(n*M.arr(at['NORMAL']))<0:n=-n
   M.set(at['NORMAL'],norm(n))
   at['TEXCOORD_1']=M.put(q[:,:2])
  q=frame(q)
  M.set(at['POSITION'],q)
  if label!='Nose':at['TEXCOORD_1']=M.put(q[:,[2,1]])
 from chital_skin import pelt,feet,ears,brush
 pelt(M,r,frame)
 brush(M,r,frame)
 feet(M,r,frame)
 if gold or stag:antlers(M,r,frame)
 ears(M,r,frame)
 detail(M,r,frame)
 if gold:maricha(M,frame)
 from chital_step import settle
 settle(M)
 return M

def detail(M,r,frame):
 g=Metalwork(M)
 from chital_step import gaze
 gaze(M,frame,r['name'])
 pale=M.material("Deer | winter",tint("967355"),.007,.826)
 rng=np.random.default_rng(13)
 for d in [-1,1]:
  for j in range(8):
   p=np.array([.037*d,1.428,.795])+rng.normal(size=3)*[.002,.004,.007]
   f=np.array([d*.025,-.007,.017])*rng.uniform(.514,1.13)
   g.wire(pale,[p,p+.57*f,p+f-[0.,.006,.0]],[.00032,.00019,.00005],5)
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
 g.oval(moon,[.0,1.552,.681],[.0042,.0064,.0048],12,9)
 # Point of the setting rests between the eyes, just above the bridge.
 for d in (-1.,1.):
  t=np.linspace(.0,1.,19)
  line=sample(np.array([[.0,1.571,.673],[.012*d,1.551,.68],[.0,1.524,.699]]),t)
  g.wire(gold,line,.00193,7)
 g.oval(stone,[.0,1.542,.688],[.0067,.0091,.0054],14,9)
 for mat,sets in g.geometry.items():
  g.geometry[mat]=[(frame(p),n,f)for p,n,f in sets]
 mount(M,g,3)

def antlers(M,r,frame):
 g=Metalwork(M)
 gold=r['name']=='Maricha'
 bone=M.material("Tines",tint("eda83c" if gold else "765442"),.592 if gold else .0,.38 if gold else .683)
 edge=M.material("Raised gold" if gold else "Velvet",tint("ffcb50" if gold else "d6ac79"),.633 if gold else .026,.284 if gold else .68)
 tip=M.material("Antler tip",tint("ffe8aa" if gold else "e3bf8e"),.537 if gold else .084,.36)
 crown=M.material("Seagrass",tint("23604a"),.233,.327)
 for side in [-1,1]:
  def tine(keys):
   palette=bone
   path=sample(np.array(keys,float),np.linspace(0.,1.,len(keys)*14))
   q=path[:,:3];q[:,0]*=side
   q[:,1]+=np.maximum(q[:,1]-1.763,.0)*side*.044
   h=np.maximum(q[:,1]-1.684,.0)
   q[:,0]+=h*(.041*np.sin(34.*h+side)+.03)
   q[:,2]+=.074*h*np.sin(23.*h+.63*side)
   if gold:q[:,0]*=1.+np.clip((q[:,1]-1.61)/.24,0,1)*.146
   q=frame(q);radius=np.maximum(.0003,path[:,3])
   t=norm(np.gradient(q,axis=0));u=norm(np.cross(t,[.971,.04,.17]));v=np.cross(u,t)
   s=np.linspace(0,1,len(q))[:,None]
   a=np.arange(32)*pi/16.
   b=a+.417*s+.032*np.sin(5*pi*s)
   spokes=np.cos(b)[:,:,None]*u[:,None,:]+np.sin(b)[:,:,None]*v[:,None,:]
   veins=.069*np.sin(9*b+.196*np.cos(33*s))+.041*np.cos(6*b+2.11*s)
   ribs=1.+veins+.017*np.sin(161*s+.72*np.cos(3.*b))+.022*np.cos(67*s+3.*b)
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
   for i in [13,23,32,41]:
    p=stem[i]+[.009*side,.0,.017]
    g.oval(edge,p,.00678,11,8)
    g.oval(crown,p+[.0,.0,.003],.00572,10,7)
  for j in range(3):
   p=stem[4+2*j]
   g.wire(edge,[p+[.028*cos(t),.003*sin(t*7)+.007*cos(t),.031*sin(t)]for t in np.linspace(0,2*pi,81)],.0038,8)
 mount(M,g,3)
