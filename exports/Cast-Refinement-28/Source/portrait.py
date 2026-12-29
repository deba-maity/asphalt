from atelier import *

SOURCES={
 "rama":(a/'road-rama-v2-head.glb',a/'road-rama-v2-face.webp'),
 "lakshmana":(a/'lakshmana-portrait.glb',a/'lakshmana-pigment.webp'),
 "malini":(a/'malini-portrait.glb',a/'malini-face.webp'),
 "ketu":(a/'ketu-portrait.glb',actor/'bharata-face.webp'),
 "sita":(a/'sita-v2-portrait.glb',a/'sita-v2-pigment.webp'),
 "kaikeyi":(a/'sita-portrait.glb',a/'sita-pigment.webp'),
 "ravana":(actor/'ravana-head.glb',actor/'ravana-face.webp'),
 **{name:(a/(name+'-portrait.glb'),actor/(name+'-face.webp')) for name in ['janaka','vishvamitra','dasharatha']}}
def bell(x,width):return np.exp(-np.square(x/width))
def sculpt(xyz,features):
 # All changes are in object-space millimetres. Head anchors stay near their original sockets.
 q=xyz*1000
 x,y,z=q.T;u=np.abs(x)
 jaw,cheek,nose,brow,eyes,chin,lip,temple=features
 front=np.clip((z-28)/50,0,1)
 jawzone=bell(y-12,32)*bell(u-46,29)
 smile=bell(u-19,9)*bell(y-32,10)*front
 sclera=bell(y-86,18)*bell(u-30,19)*front
 dx=np.tanh(x/24)*(jaw*jawzone+cheek*bell(y-63,26)*bell(u-47,25)+eyes*sclera+temple*bell(y-118,35)*bell(u-54,32))
 dy=brow*bell(y-108,12)*bell(u-30,24)*front-chin*bell(y+6,26)*bell(u,50)+lip*smile+.20*cheek*sclera
 dz=front*(nose*bell(y-59,20)*bell(u,13)+.60*brow*bell(y-102,14)*bell(u-23,24)+.54*cheek*bell(y-64,20)*bell(u-41,21)+.7*chin*bell(y,24)*bell(u,34))
 return xyz+np.stack([dx,dy,dz],1)*.001
def normals(q,faces,original):
 t=q[faces]; v=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
 out=np.zeros_like(q)
 for i in range(3):np.add.at(out,faces[:,i],v)
 unit=norm(out)
 if (unit*original).sum()<0:unit=-unit
 return norm(.7*original+.3*unit)
def add_head(model,frame,spec,base):
 name=spec['face'];path,pigment=SOURCES[name]
 if spec['name'] in ('Tumburu','Aksha'):
  # The clean complexion shares the UV layout of these independently
  # sculpted heads. It already contains a painted forehead mark.
  pigment=a/'lakshmana-pigment.webp'
 for dept in ['kosala','dandaka']:
  replacement=m/dept/(dept+'-'+spec['name'].lower()+'.webp')
  if name=='malini' and replacement.exists():pigment=replacement
 blob,raw=gl(path)
 source=blob['meshes'][0];inp=source['primitives'][0]
 def pull(i):return get(blob,raw,i).copy()
 attr=inp["attributes"];original=pull(attr['POSITION'])
 pos=sculpt(original,np.array(spec['shape'])*(.51 if name=="sita" else .79 if name=="kaikeyi" else 1))
 x,y,z=original.T*1000;u=np.abs(x);f=np.clip((z-48)/44,0,1)
 if spec['name']=='Shurpanakha':
  # An oblique eye axis, broad malar planes, dimple and a less protruding mouth.
  pos[:,1]+=(u-30)*bell(y-96,18)*bell(u-32,26)*f*.000024
  pos[:,0]+=np.tanh(x/21)*(2.7*bell(y-62,18)-2.6*bell(y-27,19))*f*.001
  pos[:,2]+=(1.98*bell(y-70,21)*bell(u-36,18)-3.14*bell(y-37,14)*bell(u,30))*f*.001
 if name=='kaikeyi':
  # A wider fissure and a softer rim while keeping lids, iris and lashes together.
  window=f*bell(u-30,24)*bell(y-94,19)
  pos[:,1]+=window*((y-94)*.249-(u-30)*.032+1.08)*.001
  pos[:,0]+=window*((u-30)*.108+.33)*np.sign(x)*.001
  pos[:,1]+=f*(2.15*bell(y-113,11)*bell(u-22,21)-1.4*bell(y-44,13)*bell(u,22))*.001
  pos[:,2]+=f*(2.38*bell(y-66,18)*bell(u-37,21)-1.57*bell(y-33,16)*bell(u,18)+1.06*bell(y-78,23)*bell(u,12))*.001
  pos[:,0]+=f*np.tanh(x/12.)*bell(y-54.,36.)*bell(u-49.,32.)*.002
 if spec['sex']=='F':
  royal=name=='malini'
  eye=83.5 if royal else 96.4
  socket=bell(y-eye,19)*bell(u-30,31)*f
  flare=np.clip(u/21,0,1)
  pos[:,1]+=(socket*((u-30)*(.045 if royal else .029)*flare+(y-eye)*(.065 if royal else -.014)))*.001
  pos[:,0]-=x*(bell(y-(48 if royal else 62),14)*bell(x,20)*.117+bell(y-(25 if royal else 31),13)*bell(x,41)*.093)*f*.001
  if royal:
   pos[:,1]+=(2.25*bell(u-25,19)*bell(y-25,15)+2.1*bell(y-101,10)*bell(u-45,16))*f*.001
   pos[:,2]+=1.6*bell(y-26,14)*bell(u-26,20)*f*.001
  else:
   pos[:,0]+=np.tanh(x/19)*bell(y-21,32)*bell(u-39,24)*f*.002
   pos[:,2]+=(1.7*bell(y-10,15)*bell(u,19)+-.08*bell(y-33,18)*bell(u-32,21))*f*.001
 if spec['name']=='Kumbhakarna':
  pos[:,0]+=np.tanh(x/23)*f*(4.2*bell(y-13,26)*bell(u-36,25)+3.*bell(y-53,21)*bell(u-14,14))*.001
  pos[:,1]+=(u-36)*bell(y-99,16)*bell(u-33,24)*f*.000109
  pos[:,2]+=(5.4*bell(y-111,17)*bell(u-28,28)+3.8*bell(y-34,22)*bell(u-26,19))*f*.001
  pos[:,1]+=f*(y-92.)*bell(y-92,12.)*bell(u-29.,27.)*.000127
  pos[:,1]+=f*np.tanh(x/16.)*(1.91*bell(y-109.,11.)*bell(u-33,21.)-.91*bell(y-24.,14.)*bell(u-25.,13.))*.001
 if name in ['rama','lakshmana']:
  pos[:,1]+=((u-30)*.094*bell(y-109,10)*bell(u-32,24)*f)*.001
  pos[:,2]-=bell(y-92,18)*bell(u-31,23)*f*.00148
  pos[:,2]+=bell(y-7,15)*bell(u,24)*f*.00165
  pos[:,0]-=x*bell(y-62,19)*bell(u,21)*f*.000066
 if spec['sex']=='F':
  from anatomy import female
  pos=female(pos,original,spec)
 # Keep the perimeter of the face on the same ring as the neck.
 join=np.clip((y+11.)/13.,0.,1.)
 pos=original+(pos-original)*join[:,None]
 if spec['sex']=='M':
  from traits import shape
  pos=shape(pos,original,spec)
  groove=bell(y-81,6)*bell(u-30,23)*f
  pos[:,2]+=groove*.00123+f*.0013*bell(y-62,19)*bell(u-37,18)
  pos[:,1]+=(u-31)*.062*bell(y-105,13)*bell(u-29,20)*f*.001
 if spec['grey']>.42:
  age=spec['grey']
  pos[:,1]-=age*f*.00289*bell(y-49,23)*bell(u-38,21)
  pos[:,2]+=age*f*.00167*bell(y-21,25)*bell(u-32,12)
 tri=pull(inp['indices']).reshape(-1,3)
 uv=pull(attr["TEXCOORD_0"]);old=pull(attr['NORMAL'])
 cols=np.ones((len(uv),3))
 if 'COLOR_0' in attr:
  mask=pull(attr['COLOR_0'])[:,:3];cols*=.75+.25*mask
 x=uv[:,0].copy()
 uv[x<0]=[.46,.285]
 cols[x<-.1]=[.041,.022,.018]
 cols[(x<-.4)&(x>-.61)]=[.41,.25,.20]
 cols[(x<-.61)&(x>-.90)]=[1.,.59,.17]
 cols[(x<-.90)&(x>-1.72)]=[1.,.98,.89]
 cols[x<-1.72]=[.23,.06,.05]
 d=spec['shade']
 cols[x>=0]*=np.array([min(1,d*1.06),min(1,d*.985),min(1,d*.94)])
 is_eye=(abs(uv[:,0]-.26355)<.05641)&(abs(uv[:,1]-.9324)<.05725)
 cols[is_eye]=1.
 material=model.material("Expression | "+spec['name'],[1,1,1],.0,.59,pigment)
 k=model.j['materials'][material];normalfile=actor/'portrait-skin-normal.webp'
 k['normalTexture']=dict(index=model.texture(normalfile),scale=.20)
 prim=model.primitive(pos,normals(pos,tri,old),tri,material,cols)
 from face import tangents
 prim['attributes']['TANGENT']=model.put(tangents(pos,normals(pos,tri,old),uv,tri))
 prim['attributes']['TEXCOORD_0']=model.put(uv)
 # Preserve the actor's expression set, including consonants and independent blink controls.
 prim['targets']=[]
 for target in inp['targets']:
  layers={k:model.put(pull(v)) for k,v in target.items()}
  prim['targets'].append(layers)
 eyes=tri[is_eye[tri].all(axis=1)]
 parts=[prim]
 if len(eyes):
  show=~is_eye[tri].all(axis=1)
  if (name=='kaikeyi' or (name=='sita' and spec['name'] not in ['Mandodari','Shurpanakha','Ruma'])):show&=~((x<-.65)&(x>-.90))[tri].all(axis=1)
  prim['indices']=model.put(tri[show].ravel(),True)
  ids,local=np.unique(eyes.ravel(),return_inverse=True)
  iris=fit/('iris-'+('amber' if spec['crest'] in ('war','storm','night','serpent','boar') else ['ebony','copper','ebony','hazel'][spec['var']%4])+'.webp')
  iris_mat=model.material('Iris and tear film',[.81,.795,.79],0,.44,iris)
  orb=model.primitive(pos[ids],old[ids],local,iris_mat)
  eyeuv=(uv[ids]-[.26355,.9324])/[.1255,.1324]+[.5,.5]
  if name in ('rama','lakshmana'):eyeuv[:,1]+=.016
  if spec['name']=='Shurpanakha':eyeuv[:,1]-=.012
  orb['attributes']['TEXCOORD_0']=model.put(eyeuv)
  orb['targets']=[{k:model.put(pull(v)[ids]) for k,v in t.items()} for t in inp["targets"]]
  parts.append(orb)
 idx=model.node(spec['name']+' expression mesh',parts,frame)
 g=model.j['meshes'][-1];g['extras']=source['extras']
 names=g['extras']['targetNames']
 w=np.zeros(len(names));w[names.index("Smile")]=max(0.,spec['mood'])*(.3 if name=="kaikeyi" else .58)
 if "Concern" in names:w[names.index('Concern')]=max(0.,-spec['mood'])*.36
 from traits import mood
 mood(w,names,spec)
 frames=[0.,.8,1.,1.085,1.24,2.6,3.55,3.66,3.83,4.6,5.2]
 weights=np.stack([w*(1+.4*sin(t*2*pi/5.2)) for t in frames])
 weights[[3,7],0]=1
 weights[:,names.index("Breath")]=np.array([.045+.04*sin(t*2*pi/5.2) for t in frames])
 from armour import KIT
 from archers import CHARACTERS,sight
 from ashrama import WRAPS
 from celestial import GAZE
 from village import VILLAGE
 if spec['name'] in CHARACTERS:
  frames,weights=sight(spec,names,w)
 elif spec['name'] in WRAPS:
  from ashrama import regard
  frames,weights=regard(spec,names,w)
 elif spec['name'] in GAZE:
  from celestial import regard
  frames,weights=regard(spec,names,w)
 elif spec['name'] in VILLAGE:
  from village import regard
  frames,weights=regard(spec,names,w)
 elif spec['name'] in KIT:
  from sentry import regard
  frames,weights=regard(spec,names,w)
 g['weights']=weights[0].tolist()
 model.track(idx,'weights',frames,weights.ravel())
 if spec['name'] in ('Brahma','Trishira'):
  # Auxiliary heads share topology but have independent eye and blink tracks.
  for side in ([-1,1,2] if spec['name']=='Brahma' else [-1,1]):
   turn=side*pi*.5 if spec['name']=='Brahma' else side*1.226
   offset=[sin(turn)*.153,-.026,.056*cos(turn)-.09]
   if spec['name']=='Brahma':offset=[sin(turn)*.134,-.018,.062*cos(turn)-.072]
   mount=model.node('Profile '+str(side),None,frame,rotation=quat([0,1,0],turn).tolist(),translation=offset,scale=[.88]*3)
   twin=model.node('Second visage '+str(side),None,mount,mesh=model.j['nodes'][idx]['mesh'])
   if spec['name']=='Trishira':
    from sentry import regard,three
    ft,wt=regard(spec,names,w,side)
    model.track(twin,'weights',ft,wt.ravel())
    three(model,mount,spec,side,turn,ft)
   else:
    from celestial import regard
    ft,wt=regard(spec,names,w,side)
    model.track(twin,'weights',ft,wt.ravel())
   hair=Metalwork(model)
   black=model.material('Side curls',tint('2b1818' if spec['name']=='Trishira' else '968374'),0,.61)
   gold=model.material('Side circlet',tint('e9a446'),.6,.31)
   hair.oval(black,[0,.089,-.042],[.091,.109,.092],22,16)
   for layer in (0,1,2):
    hair.wire(gold,[[.093*sin(t),.144+.009*layer,.111*cos(t)]for t in np.linspace(0,2*pi,45)],.0041)
   hair.finish(mount,'Profile crest')
   from raj import mukuta
   mk='lotus' if spec['name']=='Brahma' else 'tower'
   pal='905231' if mk=='lotus' else '444864'
   mukuta(model,mount,spec,(mk,.124,pal,spec['sash'],'sun','low',71,'bare'),True)
   if mk=='lotus':
    from whiskers import attendant
    attendant(model,mount,spec,side)
 if name in ['dasharatha','vishvamitra','janaka','ketu']:
  with (fit/(name+'.bin')).open('rb') as f:
   def block(n,dt='<f4'):
    count=struct.unpack('<I',f.read(4))[0];return np.frombuffer(f.read(count),dt).reshape(-1,n)
   q=block(3);n=block(3);uv=block(2);color=block(4);it=block(3,'<u4')
   from teachers import person,facepieces
   if person(spec):q,n,it,color=facepieces(q,n,it,color,person(spec))
   from armour import KIT
   from raj import court,PALACE
   from whiskers import FIELD
   if spec['name']=='Aksha':
    it=it[(q[:,1]>.065)[it].all(1)]
   if spec['name'] in court or spec['name'] in FIELD:
    edge=.071 if spec['name'] in court else .049
    it=it[(q[:,1]>edge)[it].all(1)]
   if spec['name'] in court or spec['name'] in ['Viradha','Kumbhakarna'] or spec['name'] in KIT and KIT[spec['name']][1]!='open':
    it=it[((q[:,1]<.128)&(q[:,2]>.002))[it].all(1)]
   if spec['name']=='Kumbhakarna':
    # The expression mesh has eyebrows. Keep only sideburns, jaw and chin
    # from the older groom below the new swept lip.
    it=it[((q[:,1]<.016)|((abs(q[:,0])>.049)&(q[:,1]<.086)))[it].all(1)]
   from traits import shape
   q=shape(sculpt(q,spec['shape']),q,spec)
   grey=spec['grey']
   dye=np.array([.026,.014,.011])*(1-grey)+np.array([.54,.49,.435])*grey
   paint=np.clip((.28+color[:,0:1]*.79)*dye,.002,1)
   if spec["name"]=="Kumbhakarna":paint*=.39
   mat=model.material("Temples and beard",[1,1,1],0,.83)
   model.node("Groomed strands",[model.primitive(q,n,it[:,::-1],mat,paint)],frame)
 return pos
def brow_depth(xyz,x,y):
 a=(xyz[:,0]-x)**2+(xyz[:,1]-y)**2+.1*(np.minimum(0,xyz[:,2]-.07))**2
 i=np.argpartition(a,4)[:4];q=xyz[i];weights=1/(a[i]+.0000008)
 return float(np.average(q[:,2],weights=weights))
def regalia(model,frame,spec,head):
 from battle import FIGHTERS
 typ=spec['crest'];g=Metalwork(model);gem=spec['gem']
 gold=model.material("Hammered gold",tint('edb561'),.68,.27)
 paler=model.material("Pearl silk",tint('fff0c7'),.28,.29)
 enamel=model.material("Enamel",tint(gem),.39,.20)
 wine=model.material("Kumkum",tint('941e21'),0,.63)
 kohl=model.material("Kajal",tint('281929'),.06,.51)
 female=spec['sex']=='F'
 sacred=typ in ['sage','ash','pilgrim','lotus','ascetic']
 high=typ in ['prince','sun','regent','crescent','night','queen','dawn','flame','river','storm','tiger','moon','lotus','war','pearl','serpent','halo','wind','boar']
 j=spec['var']
 y0=.119 if spec['face']!='malini' else .109
 def forehead(x,y,h=.0015):
  if spec['name']=='Indrajit':h+=.0026
  return [x,y,brow_depth(head,x,y)+h]
 if female:
  if not typ in ('sage','ash'):g.oval(wine,forehead(0,y0),[.0039,.0044,.0021])
 elif spec['name'] not in ('Tumburu','Indra','Aksha') and not (spec['face']=='lakshmana' and spec['name'] in FIGHTERS):
  if typ in ('ash','sage','storm','war','night','tiger','boar','serpent'):
   for i in range(3):
    yy=y0+(i-1)*.0048
    g.wire(paler,[forehead(x,yy) for x in np.linspace(-.013,.013,18)],.0011)
   g.oval(wine,forehead(0,y0,.0028),[.0028,.006,.0017])
  else:
   g.wire(wine,[forehead(0,y) for y in np.linspace(y0-.006,y0+.016,13)],np.linspace(.0015,.0034,13))
   if typ!='pilgrim':
    for side in [-1,1]:
     g.wire(paler,[forehead(side*(.001+.006*sin(t*pi/2)),y0-.008+.021*t*t) for t in np.linspace(0,1,14)],.0013)
 from armour import KIT
 from raj import court
 closed=spec['name'] in court or spec['name'] in ('Kumbhakarna','Viradha') or spec['name'] in KIT and KIT[spec['name']][1]!='open'
 from court_regalia import DESIGNS
 if high and not closed and typ not in ('archer','pearl') and spec['name'] not in DESIGNS:
  # Flexible brow chains follow the measured skull instead of a flat circle.
  yb=y0+.023
  def circ(t,raiseby=0):
   z=(.101 if typ=="queen" else .106) if female else (.127 if spec['face'] in ('rama','lakshmana') else .111)
   radius=.089 if typ!='queen' else .083
   if spec['name']=='RivalPrince':
    z=.129+.17*raiseby
    radius=.098
   return np.array([radius*sin(t),yb+.012*sin(t)**2+raiseby,.001+z*cos(t)])
  ring=[circ(t) for t in np.linspace(-pi,pi,99)]
  g.wire(gold,ring,.00245)
  count=28+j%5*2
  for t in np.linspace(-1.53,1.53,count+1):
   g.oval(gold if not female else paler,circ(t),[.00255]*3,8,5)
  if typ in ('sun','night','queen','crescent','storm','prince','halo','regent','flame','moon','river','tiger','war'):
   ht={'queen':.035,'night':.064,'moon':.047,'storm':.067,'sun':.078,'crescent':.042,'regent':.052,'flame':.062,'prince':.037,'river':.029,'serpent':.044,'halo':.067,'boar':.071}.get(typ,.049)
   for i in range(-5,6):
    angle=i*.274
    rise=ht*(.96-.092*abs(i))*(1 if i%2==0 else .76)
    for side in [-1,1]:
     curve=[]
     for x in np.linspace(0,1,14):
      pt=circ(angle+side*.117*np.sin(pi*x)**.76,rise*x)
      pt[2]+=x*.006
      curve.append(pt)
     g.wire(gold,curve,.0022)
    center=circ(angle,rise*.46)
    g.oval(enamel if i%2==0 else gold,center,[.006,rise*.28,.004])
    g.oval(paler,circ(angle,rise)+np.array([0,0,.006]),.0028,8,5)
  for i in range(12):
   theta=i*pi/6
   g.oval(paler if i%2==0 else gold,circ(0)+np.array([.009*sin(theta),.011*cos(theta),.004]),.00225,8,5)
  g.oval(gold,circ(0)+[0,0,.002],[.008,.010,.004])
  g.oval(enamel,circ(0)+[0,0,.005],[.006,.008,.004])
 for side in [-1,1]:
  if not sacred and not female and spec['name'] not in court:
   pos=np.array([side*(.079 if female else .077),.046,.022])
   # The lobes vary with the skull. Place the pin through the fleshy rim of
   # the ear and link it to the ring with a cap and a small wire.
   if not female:
    o=head[(side*head[:,0]>.063)&(head[:,1]>.037)&(head[:,1]<.064)&(head[:,2]<.031)&(head[:,2]>-.022)]
    if len(o):
     foot=np.array([.074*side,.048,.014])
     root=o[np.argmin(np.linalg.norm(o-foot,axis=1))]
     pos=root+[.0037*side,-.0031,.006]
     g.wire(gold,[root-[.005*side,0,.006],root,pos],.0029)
     g.oval(gold,pos,[.005,.0059,.0043])
     g.oval(enamel,pos+[0,.0003,.003],[.003,.0036,.002])
   if female:
    g.oval(gold,pos,[.007,.008,.005])
    g.oval(enamel,pos+[0,0,.004],[.004,.005,.003])
    if j%3!=0:
     g.wire(gold,[pos+[0,-.008,0],pos+[0,-.019,.003]],.0015)
     for i in range(10):
      tt=2*pi*i/10
      g.oval(paler,pos+[.009*cos(tt),-.026,.010*sin(tt)],.00245,8,5)
     g.oval(gold,pos+[0,-.022,0],[.010,.007,.010])
     g.oval(enamel,pos+[0,-.031,.002],[.004,.006,.004])
   else:
    g.wire(gold,[pos+[.009*cos(t),-.012+.013*sin(t),0] for t in np.linspace(0,2*pi,23)],.00275)
    g.oval(enamel,pos+[0,-.024,.002],[.005,.006,.004])
  if not closed and typ in ('serpent','night','war','storm','tiger','boar'):
   g.wire(gold if typ=='serpent' else kohl,[[side*(.077+.061*sin(x*1.92)),.123+.113*x,.046-.103*x] for x in np.linspace(0,1,21)],np.linspace(.014,.0003,21),14)
   for x in [.19,.24,.27]:
    g.oval(gold,[side*(.077+.061*sin(x*1.92)),.123+.113*x,.046-.103*x],[.0105,.0095,.011])
 if typ=='halo' and spec['name'] not in court:
  g.wire(gold,[(.208*cos(t),.083+.208*sin(t),-.171) for t in np.linspace(0,2*pi,80)],.006)
 if typ in ('boar','storm','war') and not closed:
  for side in [-1,1]:
   def fang(t):
    return [side*(.026+.013*np.sin(t*2.65)),.008+.055*t,.097+.031*np.sin(t*1.95)]
   g.wire(paler,[fang(x) for x in np.linspace(0,1,23)],np.linspace(.009,.00015,23),14)
   g.oval(gold,fang(.18),[.009,.005,.01])
   if typ=='boar':
    g.wire(kohl,[[side*(.006+x*.048),.098+.015*x-.008*x**4,.101-.015*x*x] for x in np.linspace(0,1,15)],np.linspace(.005,.00029,15))
    g.wire(gold,[[side*(.004+.074*w),.154+.023*np.sin(3.1416*w),.111-.066*w*w] for w in np.linspace(0,1,20)],.0035)
 g.finish(frame,'Head ornaments')

def throat(M,r):
 # Bridge the open base of an expression mesh in the neck joint's rest frame.
 is_f=r['sex']=='F'
 king=r['name'] in ('Ravana','Kumbhakarna')
 ape=r['face']=='ape'
 frame=M.attach('neck_01')
 g=Metalwork(M)
 gem=M.material('Cut stones',tint(r['gem']),.43,.19)
 gold=M.material('Burnished rims',tint('d99d4c' if not king else 'b77839'),.74,.28)
 light=M.material('Bright cut',tint('fbe2a2'),.63,.26)
 opaque=M.material('Velvet backing',tint(r['skirt'])*.53,.1,.65)
 pearl=M.material('River pearl',tint('f7e2ba'),.31,.31)
 seed=M.material('Tamarind',tint('652a18'),.05,.65)
 x0,z0=(.048,.047) if is_f else ((.089,.088) if ape else (.0595,.059))
 from rasika import use
 if not ape and not use(r):
  skin=M.material('Nape',([.389,.15,.073] if not is_f else [.48,.209,.114]),.0,.71)
  t=np.arange(56)[None,:]*(2*pi/56)
  level=np.array([-.034,-.013,.002,.016,.034,.053,.071,.087,.101])[:,None]
  width=np.array([.78,.93,.975,.99,.964,.960,.965,.87,.68])[:,None]
  y=level+0*t
  d=.010 if is_f else .007
  center=d+.006*np.clip(y/.069,0,1)
  xyz=np.stack([x0*width*np.sin(t),y,center+z0*width*np.cos(t)],2)
  g.grid(skin,xyz,norm(np.stack([np.sin(t)+0*y,np.clip((.019-y)*7,-.06,.37),np.cos(t)+0*y],2)))
 if is_f: X,Z,H,D=.0525,.052,.029,.011
 elif ape:X,Z,H,D=.099,.096,.017,.003
 elif king:X,Z,H,D=.068,.070,.037,.003
 else:X,Z,H,D=.064,.0635,.028,.004
 if is_f and not ape:
  from court_sari import FIT
  if r['name'] in FIT:
   X,Z,H,D=.0484,.0481,.026,.01
 if r['name']=='Kaikeyi':H+=.007
 from village import VILLAGE
 village=r['name'] in VILLAGE
 if village:
  H=.018
  X,Z,D=.063,.065,.0075
 def band(t,h=0,pad=0):
  return np.array([(X+pad)*sin(t),H+h-.006*cos(t),D+(Z+pad)*cos(t)])
 def line(mat,y,delta,radius):
  g.wire(mat,[band(t,y,delta) for t in np.linspace(-pi,pi,75)],radius)
 if r['name']=='Tataka':
  vine=M.material('Forge | strap',tint('412523'),.048,.59)
  tooth=M.material('Forge | bone',tint('ccb398'),.073,.438)
  for i in range(3):line(vine,.009*i-.009,.002,.0042)
  for j in range(35):
   a=pi*j/17.5
   g.oval(seed if j%3 else gold,band(a,.001,.006),[.0048,.008,.0047])
   if j%2:g.wire(tooth,[band(a,-.007,.006),band(a,-.014,.011),band(a,-.028-.004*cos(6*a),.014)],[.0044,.003,.00026],7)
  g.finish(frame,'Reed and shell')
  return
 chain=r['crest'] in ('sage','archer','prince','ash','pilgrim','ascetic','wind')
 if village and r['name'] not in ('Guha','LankaDriver','Guest03','Sumantra','Charioteer','SiegeDrummer'):
  # A pair of small working necklaces sits below the larynx. String the
  # heavier beads down the front instead of repeating the court choker.
  dark=M.material('Waxed thread',tint('30130c'),.037,.71)
  for j in range(2):
   def path(t):return band(t,.003-.008*j-(.001+.004*j)*(1.+cos(t)),.002+.004*j)
   g.wire(dark,[path(t) for t in np.linspace(-pi,pi,79)],.00172)
   count=(46,42)[j]
   for i in range(count):
    t=2*pi*i/count
    g.oval(seed if i%7 else gold,path(t),.0034+j*.0009,9,6)
  g.oval(gold,path(0.)+[0.,-.007,.0012],[.0048,.006,.004])
  g.oval(gem,path(0.)+[0.,-.008,.0049],[.0033,.0046,.002])
  g.finish(frame,'Throat and collar')
  return
 if chain:
  if r['crest'] in ('pilgrim','sage','ash','ascetic'):
   if r["name"]=="HanumanAscetic":
    for strand in (0,1):
     def mala(p):return band(p,.008-.0105*strand-(1+cos(p))*(.006+.008*strand),.004+.006*strand)
     linepts=[mala(p) for p in np.linspace(-pi,pi,80)]
     g.wire(seed,linepts,.0027)
     for j in range(48):
      g.oval(seed if j%8 else gold,mala(pi*j/24),[.00483,.0053,.00487],10,7)
    for j in (-1,0,1):
     p=mala(j*.144)
     g.oval(gem,p+[.0,-.007,.001],[.0028,.0043,.0027],11,8)
   g.finish(frame,'Throat')
   return
  line(gold,0,.001,.0019)
  count=54 if not ape else 74
  for k in range(count):
   p=2*pi*k/count
   g.oval(seed if k%3 else gold,band(p,0,.002),[.0039,.0042,.0039],9,7)
   if k%3==0:g.oval(light,band(p,0,.005),.0017,8,5)
  if not ape:line(light,-.005,.0015,.001)
 else:
  depth=.012 if is_f else (.019 if king else .0105)
  line(opaque,0,-depth+.0045,depth)
  for s in [-1,1]:
   line(gold,depth*s*.91,.0019,.00185)
   line(light,depth*s*.65,.0023,.00084)
  count=28 if is_f else 32
  for k in range(count):
   t=2*pi*k/count
   pos=band(t,0,.006)
   g.oval(gold,pos,[.0057,depth*.64,.0057],10,7)
   g.oval(gem if k%2==0 else (pearl if is_f else light),band(t,0,.008),[.00378,depth*.445,.00378],12,7)
   for s in [-1,1]:
    g.oval(pearl if is_f else gold,band(t+pi/count,depth*s*.45,.004),.002,8,5)
   if is_f:g.oval(pearl,band(t,-depth-.0022,.0025),.00215,9,6)
 # A central drop, wide enough for the camera to read the setting and its edge.
 centre=band(0,-(.012 if chain else (.016 if is_f else .024)),.008)
 if not chain and not is_f and not ape:
  from battle import CAPTAINS,GUARDS
  if village or r['name'] in CAPTAINS|GUARDS or r['name'] in (
     'SiegeDrummer','Durjaya','RakshasaArcher','Khara','Subahu','Devantaka','Jambumali','Mahodara','Indrajit'):
   # A bail under the centre bead, seen edge-on as the neck turns.
   socket=band(0,-.011,.0059)
   for d in (-1.,1.):
    g.wire(gold,[socket+[d*.002,.009,-.002],socket+[d*.003,.003,.001],
                 socket+[d*.002,-.002,.002],centre+[.0,.006,.0]],.00141)
   g.oval(light,socket+[0,0,.0033],.0027,9,7)
 g.oval(gold,centre,[.009,.011,.005])
 g.oval(gem,centre+[0,0,.004],[.006,.008,.004])
 for t in np.arange(10)*pi/5:
  g.oval(light if not is_f else pearl,centre+[.0085*sin(t),.010*cos(t),.003],.00176,8,6)
 if not chain:g.oval(pearl if is_f else gem,centre+[0,-.015,.003],[.0037,.005,.0037])
 g.finish(frame,'Throat and collar')
