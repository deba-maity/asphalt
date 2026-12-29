"""Son of the wind. Human anatomy, a projecting muzzle and a live tail.
All linear dimensions are metres. The game and the GLB use the same bind axes.
"""
from portrait import add_head,Metalwork,norm,Model,actor,a,fit,tint,pi,np,sin,cos,add
from props import perform

def ramp(v,l,r):
 p=np.clip((v-l)/(r-l),0.,1.)
 return p*p*(3.-2.*p)
def bell(x,w):return np.exp(-np.square(x/w))
def smooth(p,f,reference):
 a,b,c=p[f].transpose(1,0,2)
 n=np.cross(b-a,c-a)
 q=np.zeros_like(p)
 for col in f.T:np.add.at(q,col,n)
 if (q*reference).sum()<0:q*=-1
 # Stitch vertices at UV boundaries, retaining the source normals at tiny folds.
 _,s=np.unique(np.round(p*100000).astype(int),axis=0,return_inverse=True)
 accum=np.zeros_like(p);np.add.at(accum,s,q)
 return norm(norm(accum[s.reshape(-1)])+.163*reference)
def joints(M,pr,j,w):
 order=add(M.j['accessors'],dict(bufferView=M.block(j.astype('<u2').tobytes()),componentType=5123,count=len(j),type='VEC4'))
 pr['attributes'].update(JOINTS_0=order,WEIGHTS_0=M.put(w))
 return pr
def refine(arr,tri,limit,distal=False):
 # Shared-edge bisection only on the upper torso and arms.
 q,ref,uv,j,w=arr
 edges,key=np.unique(np.sort(tri[:,[[0,1],[1,2],[2,0]]],axis=2).reshape(-1,2),axis=0,return_inverse=True)
 x,y=edges.T
 length=np.linalg.norm(q[x]-q[y],axis=1)
 if distal:
  select=(length>limit)&(np.maximum(abs(q[x,0]),abs(q[y,0]))>.686)
 else:
  select=(length>limit)&((np.maximum(q[x,1],q[y,1])>1.021)|(np.minimum(q[x,1],q[y,1])<.492))&(abs(q[x,0])<.707)
 table=np.full(len(edges),-1)
 table[select]=len(q)+np.arange(select.sum())
 ab,bc,ca=table[key.reshape(-1,3)].T
 a,b,c=tri.T
 faces=[]
 def face(mask,*ids):faces.append(np.stack(ids,1)[mask])
 face((ab<0)&(bc<0)&(ca<0),a,b,c)
 for _ in range(3):
  one=(ab>=0)&(bc<0)&(ca<0)
  face(one,a,ab,c);face(one,ab,b,c)
  two=(ab>=0)&(bc>=0)&(ca<0)
  face(two,a,ab,c);face(two,ab,bc,c);face(two,ab,b,bc)
  face((ab>=0)&(bc>=0)&(ca>=0),a,ab,ca)
  a,b,c=b,c,a
  ab,bc,ca=bc,ca,ab
 face((ab>=0)&(bc>=0)&(ca>=0),ab,bc,ca)
 x,y=edges[select].T
 u=np.concatenate([j[x],j[y]],axis=1)
 v=np.concatenate([w[x],w[y]],axis=1)*.5
 for k in range(7,0,-1):
  for l in range(k):
   match=u[:,l]==u[:,k];v[match,l]+=v[match,k];v[match,k]=0
 largest=np.argsort(-v,axis=1)[:,:4]
 j=np.vstack((j,np.take_along_axis(u,largest,axis=1)))
 v=np.take_along_axis(v,largest,axis=1)
 w=np.vstack((w,v/np.maximum(1.e-6,v.sum(1,keepdims=True))))
 arr=[np.vstack((data,(data[x]+data[y])/2))for data in [q,ref,uv]]
 return [*arr,j,w],np.vstack(faces)
def anatomy(M,strength=1.):
 source=Model(a/'promise-rama.glb')
 p=source.j['meshes'][0]['primitives'][0]
 d=p['attributes']
 q,ref,uv,j,w=[source.arr(d[k]) for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']]
 for src,dst in [(69,8),(70,9),(71,10),(72,32),(73,33),(74,34)]:
  name=source.j['nodes'][source.j['skins'][0]['joints'][src]]['name'].replace('Bend_','')
  dst=M.j['skins'][0]['joints'].index(M.nameid(name))
  j[j==src]=dst
 assert j[w>.00001].max()<65
 tri=source.arr(p['indices']).reshape(-1,3)
 # Keep the road hand chart during subdivision. The fingertips and
 # webbing use the identical edge splits as the body and base paint.
 charted=hasattr(M,'royal_name') or getattr(M,'is_vayu',False)
 if charted:
  uv=np.column_stack([uv,source.arr(d['TEXCOORD_1']),source.arr(d['COLOR_0'])[:,:2]])
 arr=[q.astype(float),ref,uv,j,w]
 fit_amount=getattr(M,'vanara_fit',0.)
 detailed=bool(fit_amount or getattr(M,'is_vayu',False))
 for l in ([.024,.012,.008] if strength==1. or fit_amount else [.025,.013]):arr,tri=refine(arr,tri,l)
 if detailed:
  for limit in (.012,.006,.0039):
   arr,tri=refine(arr,tri,limit,distal=True)
 q,ref,uv,j,w=arr
 x,y,z=(q*1000.).T
 u=abs(x)
 front=ramp(z,7.,105.)
 thorax=ramp(y,999,1328)*(1-ramp(y,1475,1581))
 torso=1.-ramp(u,163,244)
 arm=ramp(u,185,280)*(1.-ramp(u,657,728))*ramp(y,1198,1356)
 neck=(1.-ramp(u,75,146))*ramp(y,1516,1600)
 # Rounding of the deltoid, arms, brachioradialis and forearm.
 cap=bell(u-277,72)*bell(y-1455,97)
 upper=bell(u-405,72)
 fore=bell(u-584,72)
 size=(.124+.119*upper+.139*fore-.11*bell(u-505,25))*arm+.084*cap
 x1=x*(1.+.087*thorax*torso+.046*bell(u-234,98)*thorax+.142*neck)
 y1=y+(y-1445)*size+8*cap+10*bell(y-1545,38)*bell(u-104,71)
 z1=z+(z-3.)*(size+.132*thorax*torso+.135*neck)
 # Low pectoral shelf, central separation, serratus and obliques.
 shelf=1331+18*(u/135.)**2
 chest=np.exp(-((u-102.)/94.)**4-((y-1402.)/78.)**4)*ramp(u,0,40)
 groove=bell(y-shelf,9.)*bell(u-102,96)
 cleft=bell(x,9.)*bell(y-1389.,83.)
 belly=np.zeros_like(u)
 for level,width,high in [(1300,59,36),(1236,55,34),(1179,50,34),(1116,49,43)]:
  belly+=np.exp(-((u-width*.86)/width)**2-((y-level+u*.076)/high)**4)
 oblique=bell(u-(113+.167*(y-1170)),26)*bell(y-1205,107)
 ribs=sum(bell(y-i-.67*(u-137),16)*bell(u-144,35)for i in [1296,1267,1238])
 hollow=bell(y-1137,7.4)*bell(x,6.4)
 line=bell(x,6.)*bell(y-1190.,144.)
 tendon=bell(u-(43.-(1595-y)*.34),10)*bell(y-1550,53)
 z1+=front*(32.*chest-5.1*groove-3.4*cleft+17.2*belly+8.*oblique+6.*ribs-7*hollow-3*line+6*tendon)
 z1-=ramp(-z,3,72)*(9.*thorax*bell(u-95,67)+15*cap)
 q=q*(1.-strength)+np.stack([x1,y1,z1],1)*(.001*strength)
 tone=(1.+front*(.17*chest-.31*groove-.20*cleft-.09*line-.44*hollow+.098*belly)-.104*bell(y-1086,50)-.13*neck)
 areola=bell(u-129,9.5)*bell(y-1372,8)*front
 tone*=1.-.53*areola
 q[:,2]+=.003*areola**2
 from myology import sculpt
 q,j,w=sculpt(M,q,ref,j,w,tri,strength)
 if strength==1.:
  from tailcoat import lower
  q=lower(q,tri)
 if getattr(M,'is_vayu',False):
  from pavana import musculature,plant_soles
  q=plant_soles(musculature(q))
  from pavanputra import shape
  shape(q,tri,tone)
 elif fit_amount:
  from pavana import musculature,plant_soles
  from tailcoat import lower
  q=plant_soles(musculature(lower(q,tri),fit_amount))
  # Reconstruct the sternum from the pectoral profile. A shallow groove
  # across the front blends into each of the clavicles on the way up.
  from pavana import sternum
  sternum(q,tone)
 if charted:
  # A shallow linea alba catches a broad highlight beside each muscle.
  # The original V-shaped channel reflected a thin vertical glint.
  cx,cy,cz=q.T.copy()
  line=bell(cx,.0112)*bell(cy-1.202,.052)*ramp(cz,.079,.136)
  q[:,2]+=.0058*line
 mat=M.material('Wind | skin',[.648,.571,.517],0,.617,a/'road-rama-complexion.webp')
 tone=tone[:,None]*np.array([.918,.909,.897])
 if detailed:
  from pavana import muscle_tone
  tone*=muscle_tone(q)
  M.j['materials'][mat]['pbrMetallicRoughness']['roughnessFactor']=.667
 M.j['materials'][mat]['normalTexture']=dict(index=M.texture(a/'road-rama-complexion-normal.webp'),scale=.203)
 pr=M.primitive(q,smooth(q,tri,ref),tri,mat,tone)
 pr['attributes']['TEXCOORD_0']=M.put(uv[:,:2])
 if charted:
  # Keep the visible GLB vertex colours intact. The review material
  # carries the two hand masks in RG and the original blue and red in BA.
  packed=np.column_stack([uv[:,4:6],np.clip(tone[:,[2,0]],0.,1.)])
  pr['extras']=dict(stage=dict(TEXCOORD_1=M.put(uv[:,2:4]),COLOR_0=M.put(packed)))
 joints(M,pr,j,w)
 from myology import olecranon
 olecranon(M,pr)
 if detailed:
  from pavana import shoulder_weights,elbow_surface
  shoulder_weights(M,pr)
  elbow_surface(M,pr)
 from kushti import hands
 hands(M,pr,.107+.142*strength)
 from pavana import wrist_weights
 wrist_weights(M,pr)
 if detailed:
  from pavana import hand_surface
  hand_surface(M,pr)
 if getattr(M,'is_vayu',False):
  from pavanputra import bind
  bind(M,pr)
 return pr,q

def tail(M,part):
 from plume import brush
 return brush(M,part)
def tail_pose(M):
 from atelier import quat,mul
 i=M.nameid('Tail00')
 bias=quat([0.,.95941,-.28203],-.965)
 seen=False
 for ch in M.motion['channels']:
  if ch['target']['node']==i and ch['target']['path']=='rotation':
   ref=M.motion['samplers'][ch['sampler']]['output']
   values=norm(np.array([mul(bias,a)for a in M.arr(ref)]))
   M.set(ref,values)
   M.j['nodes'][i]['rotation']=values[0].tolist()
   seen=True
 assert seen
def simian(P):
 x,y,z=(P*1000).T;u=abs(x);side=np.tanh(x/11.)
 front=ramp(z,24.,87.)
 # Increase the distance between the philtrum and the upper lip. Narrow
 # nasal bridge, broad alae, forward jaw and the flat heart of the muzzle.
 mask=front*np.exp(-((u/42.)**4)-((y-23.)/38.)**4)
 bridge=bell(y-69,22.)*bell(u,16.)*front
 socket=bell(y-89.,14.)*bell(u-29.,26.)*front
 mouth=front*bell(y-25,14)*bell(u,40)
 nose=bell(y-54,15)*bell(u-14.,11)*front
 chin=bell(y-2,26)*front*bell(u,38)
 jaw=bell(y-19,32)*bell(u-49,25)*ramp(z,-13,65)
 ridge=bell(y-105.,11.)*front*bell(u-27.,24.)
 ear=ramp(u,64,84)*bell(y-64.,43.)*(1-ramp(z,31,67))
 xx=x*1.095+side*(6.4*nose+3.1*mouth+4.8*jaw+1.27*socket+11.*ear)
 yy=1.071*y-1.86-10.3*chin-8.6*mouth+2.6*nose+2.2*bell(y-48.,13.)*bell(x,12.)*front+(u-35.)*.083*ridge+1.4*socket+3.6*ear
 zz=z+mask*(31.+.27*(114.-z))-17.*bridge+3.5*ridge-2.4*socket+4.1*jaw+3.3*chin+8.6*ear
 zz-=6.01*bell(x,13.4)*bell(y-51,14.)*front
 zz+=3.1*bell(y-61,11.)*bell(u-16.,9.)*front
 # A fuller chin, marked nasolabial roll, and a hollow just below the zygomatic arch.
 cheek=bell(u-51.,23.)*bell(y-62.,19.)*front
 line=bell(u-(18.+.514*(56.-y)),4.)*bell(y-39.,18.)*front
 temple=bell(u-62.,31.)*bell(y-103.,58.)
 xx+=side*(2.3*temple+4.1*cheek+2.4*chin+1.5*mouth+4.6*ear)
 yy+=.8*cheek+2.6*bell(u-27,8)*mouth-4.6*ridge*bell(u,29.)+.125*(y-90)*socket
 zz+=5.5*cheek-1.5*line+1.8*chin+3.2*ridge-2.8*socket
 from resolve import jaw as expression
 return expression(np.stack([xx,yy,zz],1)*.001)
def portrait(M,r):
 frame=M.attach()
 shape=dict(r,face='rama',shape=[0]*8,shade=.942,crest='royal',mood=.086,var=1)
 add_head(M,frame,shape,'rama')
 mesh=next(k for k in M.j['meshes'] if k['name']=='Hanuman expression mesh')
 for ii,pr in enumerate(mesh['primitives']):
  at=pr['attributes']
  q=M.arr(at['POSITION'])
  from pavanputra import expression
  new=expression(q)
  for pose in pr['targets']:
   src=pose['POSITION']
   M.set(src,expression(q+M.arr(src))-new)
  faces=M.arr(pr['indices']).reshape(-1,3)
  M.set(at['POSITION'],new)
  if not ii:
   ref=M.arr(at['NORMAL'])
   n=smooth(new,faces,ref)
   # The turn under the lid is thinner than the tear film. Keep its
   # grazing normal out of the opposing rim while the eyelid closes.
   x,y,z=(new*1000.).T
   hood=ramp(z,98.,105.)*ramp(abs(x),16.,24.)*ramp(abs(x),56.,44.)
   hood*=bell(y-101.1+.022*(abs(x)-36.)**2,3.4)
   n=norm(n+.757*hood[:,None]*(np.array([.0,-.18,.984])-n))
   M.set(at['NORMAL'],n)
   from face import tangents
   M.set(at['TANGENT'],tangents(new,n,M.arr(at['TEXCOORD_0']),faces))
   x,y,z=new.T*1000
   u=abs(x)
   cheek=ramp(z,94,130)*(1.-ramp(y,28.,75.))*(1.-ramp(u,32,56))
   shadow=bell(y-92,14.)*bell(u-33,23)*ramp(z,72.,108.)
   lips=bell(y-12,11)*bell(u,37)*ramp(z,118,141)
   lowlight=ramp(u,51,66)*bell(y-29,47)*ramp(z,-7,43)
   cols=M.arr(at['COLOR_0'])
   ink=cols*np.array([1.,.921,.882])*(1.-.109*shadow-.55*lowlight)[:,None]
   # Keep a distinct, warm muzzle against the umber beard.
   ink+=cheek[:,None]*np.array([.037,.208,.226])*(1.-lips[:,None])
   from vanara_mane import growth
   ink*=1.-growth(new*1000.,n,'Hanuman')[:,None]*np.array([.37,.38,.41])
   M.set(at['COLOR_0'],np.clip(ink,0,1))
  else:
   eye=M.j['materials'][pr['material']]['pbrMetallicRoughness']
   eye['baseColorFactor']=[.875,.86,.814,1.]
   eye['roughnessFactor']=.27
 from seam import seal
 seal(M,mesh)
 from resolve import forehead
 forehead(M,mesh)
 crown(M,frame,M.arr(mesh['primitives'][0]['attributes']['POSITION']))
def palette(M):
 return [M.material(label,tint(hex),metal,rough)for label,hex,metal,rough in [
  ('Temple gold','da8933',.59,.354),('High gold','ffd478',.55,.281),('Dark gold','8c4422',.53,.466),('Lac ruby','a6102b',.31,.196),('River jade','04827c',.35,.2),('Moon pearl','fff3cd',.154,.244),('Onyx lock','1e1111',0.,.547),('Sable','341d17',0.,.594),('Burnished wisp','512e1b',0.,.548),('Sandal','fff5de',0.,.855),('Sindoor','cb2318',0.,.663),('Sacred seed','752911',0.,.566)]]
def crown(M,frame,Q):
 gold,sun,old,ruby,jade,pearl,jet,sable,copper,clay,red,seed=M.metal
 g=Metalwork(M)
 g.oval(jet,[0,.107,-.024],[.076,.093,.099],42,24)
 from maruti import locks
 locks(M,frame,Q)
 from kirita import piercing
 for side in (-1.,1.):
  piercing(M,g,frame,side,'Hanuman',ruby)
 # Raised filigree with a sunburst and a three-leaf crest.
 def rim(t,level=.0,bloat=0.):
  # The front band rests above the temples. Its narrowed ends disappear
  # beneath the back comb before the last of the swept locks.
  turn=abs((t+pi)%(2.*pi)-pi)
  bloat+=.0121*ramp(turn,.997,1.652)-.024*ramp(turn,1.962,2.179)
  return np.array([(.099+bloat)*sin(t),.126+level+.020*cos(t)-.015*abs(sin(t)),.003+(.131+bloat)*cos(t)])
 for h,rad,tint1 in [(0.,.0053,sun),(.008,.008,old),(.019,.009,gold),(.027,.0037,sun)]:
  g.wire(tint1,[rim(t,h)for t in np.linspace(0,2*pi,99)],rad,10)
 for i in range(65):
  t=2*pi*i/65.
  g.oval(pearl if i%2 else sun,rim(t,.006,.008),.00227,7,5)
 for i in range(-10,11):
  t=i*.185
  h=.018+.035*max(0.,cos(t))**3
  g.oval(gold,rim(t,.022,.002),[.011,.012,.009])
  g.oval(ruby if i%3 else jade,rim(t,.019,.011),[.004,.006,.004])
  center=rim(t,.027,-.002)
  for s in [-1,1]:
   arc=[rim(t+s*.092*sin(pi*x),.028+h*x,-.001-.011*x*x)for x in np.linspace(0,1,10)]
   g.wire(sun if s==1 else gold,arc,.00238,7)
  g.oval(gold,center+[0,.51*h,-.003],[.007,h*.51,.005],10,7)
  g.oval(sun,center+[0,h,-.010],.0035,8,6)
 g.oval(old,[0,.173,.139],[.026,.032,.006])
 for j in range(14):
  t=2*pi*j/14
  g.oval(sun,[.022*sin(t),.175+.029*cos(t),.143],[.005,.006,.004],9,6)
 g.oval(gold,[0,.174,.145],[.018,.023,.005],18,12)
 g.oval(ruby,[0,.174,.148],[.012,.017,.006],18,12)
 g.oval(pearl,[-.004,.181,.154],.00185)
 g.oval(pearl,[0,.14,.139],.0047)
 g.finish(frame,'Crest of the dawn')

def wind(r):
 M=Model(actor/'hanuman.glb')
 M.is_vayu=True
 M.idle('Watch')
 M.metal=palette(M)
 pr=M.j['meshes'][0]['primitives']
 cloth=pr[1]
 textile=M.j['materials'][cloth['material']]['pbrMetallicRoughness']
 textile.update(baseColorFactor=[*tint('c14414'),1.],roughnessFactor=.59,baseColorTexture=dict(index=M.texture(fit/'silk-seed.webp')))
 skin,q=anatomy(M)
 from kushti import folds
 cloth=folds(M,cloth)
 from tailcoat import bristles
 sweep=tail(M,pr[4])
 M.j['meshes'][0]['primitives']=[skin,cloth,sweep,bristles(M,sweep)]
 portrait(M,r)
 costume(M,q)
 from rajya import girdle
 girdle(M,'Hanuman')
 from maruti import vestments
 trims=vestments(M,r,q)
 perform(M,dict(r,mood=.15),'RestRama',sample_count=81)
 from vanara_feet import settle
 settle(M,skin,ground=True)
 from maruti import anklets
 anklets(M,skin,trims)
 from pavana import nail_beds
 from vanara_grip import pads
 pads(M,skin)
 nail_beds(M,feet=True)
 from vanara_palm import nail_margin
 nail_margin(M,skin,M.j['meshes'][0]['primitives'][-1])
 from ankle_silk import hem
 hem(M,cloth)
 from resolve import performance
 performance(M)
 from kirita import hang
 hang(M)
 tail_pose(M)
 from pavana import fit_joint_normals
 from pavanputra import relax,breeze,elbow,webs,crease
 breeze(M)
 relax(M,skin)
 elbow(M,skin)
 fit_joint_normals(M,skin)
 crease(M,skin)
 webs(M,skin)
 from vanara_mala import place
 place(M)
 return M

def costume(M,Q,who="Hanuman",muscle=1.):
 gold,sun,old,ruby,jade,pearl,jet,sable,copper,clay,red,seed=M.metal
 fitted=bool(getattr(M,'vanara_fit',False))
 if fitted:
  shade,stone,crest,length_scale=M.wardrobe
  ruby=M.material('Belt | stone',tint(stone),.168,.22)
  jade=M.material('Torque | stone',tint(crest),.161,.235)
  red=M.material('Gather | lining',tint(shade),.011,.625)
 def jewel(g,origin,radius,colour):
  p=np.array(origin);r=radius
  g.oval(old,p,[r,r,.25*r],24,9)
  for j in range(12):
   a=j*pi/6
   center=p+np.array([.803*sin(a),.803*cos(a),.21])*r
   g.oval(gold,center,r*.223,8,5)
   g.oval(sun,center+[0,0,.143*r],r*.127,8,5)
  g.oval(sun,p+[0,0,.24*r],[.64*r,.64*r,.213*r],16,8)
  g.oval(colour,p+[0,0,.35*r],[.51*r,.51*r,.216*r],13,8)
  g.oval(pearl,p+[-r*.16,r*.209,.56*r],r*.069,7,6)
 from plume import tuft
 tuft(M,who)
 if who=='Tara':return
 # Inscribed upper-arm torques and wrist armour.
 for d,side in [(1,'l'),(-1,'r')]:
  for shoulder in [True,False]:
   g=Metalwork(M)
   if shoulder:
    bone='upperarm_'+side;offset=.245;length=.058;center=.389;rh=.094;rz=.115
   else:
    bone='lowerarm_'+side;offset=.515;length=.107;center=.639;rh=.055;rz=.064
   if who=='Hanuman':
    center += -.0201 if shoulder else .003
    length *= .871 if shoulder else .887
   else:
    rh*=.72+.283*muscle
    rz*=.735+.265*muscle
    length*=.60 if who=='Angada' else .878
   def coord(t,h,extra=.0):
    if not shoulder:
     ry=.0487-.0154*h
     top_z=.0519-.0147*h
     return np.array([(center-offset+h*length*.5)*d,(ry+extra)*cos(t)+(.0 if d>0 else -.0009),(top_z+extra)*sin(t)-.0006+.0018*h])
    y=.013-.007*h+(.003 if d<0 else 0.)
    z=-.002+.002*h
    return np.array([(center-offset+h*length*.5)*d,(.086-h*.006+extra)*cos(t)+y,(.111-h*.004+extra)*sin(t)+z])
   if who!='Hanuman' and not fitted:
    from kushti import armband
    coord=armband(Q,d,shoulder,center-offset,length*.5)
   else:
    from pavana import arm_section
    coord=arm_section(M,d,shoulder,center-offset+(-.0015 if shoulder else .0004),length*(.381 if shoulder else .411))
   ring=lambda h,b=0.:[coord(t,h,b)for t in np.linspace(0,2*pi,48)]
   if (who=='Hanuman' or fitted) and not shoulder:
    for h in [-1.,1.]:
     for t in [.0,.004,-.004,-.008,-.011]:
      g.wire(old if t>-.006 else seed,ring(h,t),.0036,8)
    for i in range(3):
     g.wire(seed,ring(.983+.022*i,-.003-i*.00164),.0029,7)
   for h in np.linspace(-1.,1.,10 if shoulder else 15):
    g.wire(old if shoulder else seed,ring(h),.005,7)
   for h in [-1.,-.77,.77,1.]:
    g.wire(gold if abs(h)==1. else sun,ring(h,.005),.0056 if abs(h)==1. else .0028,7)
   for i in range(16):
    t=2*pi*i/16
    angles=[t,t+.199,t+.393,t+.199,t]
    g.wire(sun if i%2 else gold,[coord(a,h,.006)for a,h in zip(angles,[.0,.68,.0,-.68,.0])],.0029,6)
    g.oval(gold if i%2 else ruby,coord(t+.196,0.,.008),.0075,8,5)
   if shoulder:
    if who=='Hanuman':
     from pavanputra import torque
     torque(g,coord,jewel,jade)
    else:
     jewel(g,coord(pi/2-(.156 if fitted else 0.),.0,.009),.036*(.69+.31*muscle if fitted else 1.),jade)
    if who=='Hanuman' or fitted:
     for h in [-1.,1.]:
      for gap in np.arange(-.002,-.017,-.004):
       g.wire(old,ring(h,gap),.00344,9)
   if not shoulder and hasattr(M,'wrist_roll'):
    bone='Forearm3_'+side
   g.finish(M.attach(bone),'Sun torque '+side if shoulder else 'Wrists '+side)
 # A deep gold belt over the folded crimson kachcha.
 g=Metalwork(M)
 def band(t,h,pad=0.):
  return np.array([(.204-.013*h+pad)*sin(t),.056+.041*h-.021*cos(t)**5,.019+(.179-.051*ramp(-cos(t),.05,.87)-.014*h*ramp(-cos(t),.1,.82)+pad)*cos(t)])
 # The blouse-free waist has several folded layers tucked into the rim.
 for j in range(10):
  v=j/9.
  def gather(t):
   p=band(t,.87+.48*v,-.009)
   p[0]*=(1.-.14*v)
   p[2]=p[2]*(1.-.45*v)+.018*v
   p[1]+=.007*sin(t*3.+v*.6)+.009*v
   return p
  g.wire(red if j%4 else seed,[gather(a)for a in np.linspace(.0,2*pi,71)],.0096,7)
 for j in range(15):
  h=j/7.-1.
  g.wire(old if j%2 else gold,[band(a,h)for a in np.linspace(.0,2*pi,82)],.0058,6)
 for h in [-1.,-.772,.772,1.]:
  g.wire(sun,[band(a,h,.005)for a in np.linspace(0,2*pi,81)],.0041,7)
 for i in range(34):
  t=2*pi*i/34
  g.wire(sun,[band(t+.088*cos(a),.61*sin(a),.005)for a in np.linspace(0,2*pi,17)],.0029,6)
  g.oval(ruby if i%2 else gold,band(t,.0,.007),[.009,.015,.009],9,6)
  g.oval(pearl,band(t,-.968,.005),.0054,7,5)
 jewel(g,[0.,.038,.216],.064,ruby)
 for side in [-1.,1.]:
  for k in range(2):
   trail=[band(side*(.089+t*1.21),-.51-(.81+k*.59)*sin(pi*t),.005+.021*t)for t in np.linspace(0.,1.,39)]
   g.wire(gold,trail,.0031,7)
   for p in trail[::2]:g.oval(sun,p,.00545,6,4)
 # Pleated front fall and small woven sun motifs below the girdle.
 silk=(M.material('Royal sash',tint(shade),.056,.592) if fitted
       else M.material('Pomegranate',tint('d53c1e'),.077,.53,fit/'silk-sun.webp') if who=='Hanuman'
       else M.material('Pomegranate',tint('ae2416'),.086,.566))
 def flap(u,v):
  if fitted:
   return [(.106-.038*v)*u+.008*v*sin(3.4*v),.022-length_scale*(.426+.049*cos(u*pi/2.))*v,
           .208-.054*v+(.01-.007*v)*cos(4*pi*u+.67*v)+.025*sin(pi*v)]
  return [( .104-.049*v)*u,.023-(.428+.058*cos(u*pi/2.))*v,.208-.043*v+.011*(1.-v)*cos(4*pi*u)+.024*sin(pi*v)]
 for i in range(5):
  p=np.array([[flap(x,v)for x in np.linspace(-1.,1.,49)] for v in np.linspace(0.,1.,38)])
  if i==0:
   # Close the return on the back to avoid a line across all the folds.
   grid=np.concatenate([p,p[:,::-1,:]-[.0,.0,.004]],1)
   g.grid(silk,grid,norm(np.cross(np.gradient(grid,axis=0),np.gradient(grid,axis=1))))
  if i in [1,2]:
   for s in [-1.,1.]:
    g.wire(sun if i==1 else gold,[flap(s*(1.-.108*(i-1)),x) for x in np.linspace(.02,1. if who=='Hanuman' else .978,34)],.0025 if i==1 else .0036)
  if i>=3:g.wire(gold if i==3 else sun,[flap(x,1.-.071*(i-3))for x in np.linspace(-1.,1.,42)],.0051 if i==3 else .0029)
 for i in range(5):
  place=np.asarray(flap(0.,.203+.152*i))
  for j in range(8):
   angle=pi*.25*j
   g.oval(gold,place+[.012*sin(angle),.012*cos(angle),.0],.003,7,4)
  g.oval(sun,place,.005,7,4)
 girdle=g.finish(M.attach('pelvis'),'Golden cincture')
 if who!='Hanuman':return
 from ankle_silk import panel
 panel(M,girdle,silk)
 from plume import chain
 chain(M,jewel)
