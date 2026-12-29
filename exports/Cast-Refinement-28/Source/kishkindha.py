"""Hair, movement and dress of the royal vanaras and search parties."""
from vayu import *
from coif import Curl
from action import grip,stance,euler,mul,blend,rotate
from locks import sample
from armour import arc

def mane(M,r,frame,Q,style,shade):
 # The skull is covered by a darker root volume and grooves combed from the
 # temples to the nape. Curved edge locks soften the outline in side light.
 name=r['name'];lion=style=='lion';queen=style=='garland'
 if name in ('Vali','Sugriva','Angada'):
  from vanara_mane import royal
  royal(M,r,frame,Q)
  return
 silver=style in ['silver','sage']
 youth=style in ['knot','rook','crest']
 seed=Curl(M,r)
 rng=seed.seed
 g=Metalwork(M)
 for i,mat in enumerate(seed.mats):
  rgb=np.array(tint(shade))*[.38,.756,1.17,1.75][i]
  M.j['materials'][mat]['pbrMetallicRoughness']['baseColorFactor']=[*np.clip(rgb,0.,1.),1.]
 dark,middle,light,tip=seed.mats
 h=.186 if queen else .201
 g.oval(dark,[0,.105,-.022],[.086 if queen else .096,h*.502,.112],38,24)
 g.oval(dark,[0,.059,-.069],[.085,.084,.080],31,17)
 if style in ['knot','sage','crest']:
  mass=.038 if youth else .043
  g.oval(dark,[.002,h-.006,-.05],[mass,.053,mass],32,16)
  for i in range(16):
   t=i*pi/8.
   seed.lock([[43*sin(t),194.,-51+46*cos(t)],[49*sin(t+.42),219.,-51+49*cos(t+.42)],[31*sin(t+.51),233.,-51+29*cos(t+.51)],[9*sin(t+.56),242.,-51+8*cos(t+.56)]],[4.,9.,12.,8.,1.],2,21,i%3,7)
   seed.lock([[(56-52*u**3)*sin(t+u*.796),173+u*70,-51+(54-48*u**3)*cos(t+u*.796)] for u in np.linspace(.0,1.,8)],[9,13,14,13,4],2,19,i%3,7)
 for d in (-1.,1.):
  if queen:
   for i in range(8):
    phi=i*pi/4
    seed.lock([[d*(13+9*i),148.-3*i,101.-6*i],[d*(16+8*i),183.-4*i,67.-6*i],[d*(18+7*i),196.-3*i,-6.-6*i],[d*(16+7*i),153.-2*i,-89.]], [4.,6.,8.,6.,1.],3,18,1+i%3,7)
  for j in range(19):
   u=j/18
   levels=7 if queen else 19
   a=2.4*sin(j*1.75)
   top=185+levels*(1.-u**2)
   path=[[d*(1.+u*78),145-u*38,107-u**2*62],[d*(27+66*u),169-u*47+a,97-67*u**2],
         [d*(39+56*u),top-48*u*u,34-48*u*u],[d*(40+56*u),top-63*u*u,-40-23*u],
         [d*(24+71*u),123+30*(1.-u),-125+69*u**3],[d*(14+74*u),79.,-134+94*u**3]]
   seed.lock(path,[2.1,8.,10,13,11,4],2,26,int(rng.choice([0,1,2,3],p=[.227,.443,.26,.07])),7)
  for j in range(23):
   u=j/22
   t=u*1.73
   wide=1.21 if lion else .87 if queen else .956
   length=371. if queen else 311. if lion else 201. if youth else 251.
   if style=='silver':length=245.
   path=[]
   for v in np.linspace(.0,1.,10):
    depth=85.+43.*sin(pi*v)+14.*v
    widen=102.+43.*v if lion else 88.+12.*v
    if queen:widen-=12*v
    x=widen*sin(t)*wide+sin(8.*v+t*4)*7*v
    z=-31-depth*cos(t)-v**1.18*(91 if queen else 125 if lion else 47)+7.*cos(8.*t+6.*v)
    y=128.-v*length*(.94+.143*sin(t*6.))+.977*j*v
    path.append([d*x,y,z])
   seed.lock(path,[7.,13.,17.,15.,12.,8.,.17] if lion else [7.,12.,13.,11.,9.,6.,.086],3,25,int(rng.choice([0,1,2,3],p=[.3,.28,.29,.13])),7)
 g.finish(frame,'Vanara mane')
 whiskers(seed,Q,queen,lion,youth,silver)
 if not queen:
  from resolve import down
  down(seed,Q,531 if name in ['Sugriva','Vali','Angada','Nila','Sushena','Nala'] else 357)
 seed.finish(frame)
def whiskers(c,Q,queen,lion,youth,silver):
 rng=c.seed
 x,y,z=Q.T*1000.
 def surface(a,b):
  mask=(abs(a-x)<6.3)&(abs(b-y)<6.3)
  return (z[mask]-np.hypot(a-x[mask],b-y[mask])*.397).max(initial=14.)
 minimum=62 if queen else 36. if youth else 27. if lion else 33.
 for side in (-1.,1.):
  for j in range(47 if not queen else 31):
   u=j/(46. if not queen else 30.)
   xx=(78 if queen else 91 if lion else 86)*(1.-u**1.3)+minimum*u**1.3
   yy=104-(76 if queen else 115)*u**.862
   xx+=rng.uniform(-1.9,1.7);yy+=rng.uniform(-2.7,2.8)
   zz=surface(xx*side,yy)
   extent=27. if queen else 61. if lion else 42. if silver else 25. if youth else 36.
   h=extent*(.998-.267*u)+rng.uniform(-5,7)
   flare=(16 if lion else 10. if not queen else 5.)+rng.uniform(-4.,4.)
   path=[]
   for t in np.linspace(0,1,7):
    u1=xx+flare*t+2.*sin(t*6+j)*t
    v1=yy-t*h
    w1=max(zz-11*t*t,surface(u1*side,v1))
    path.append([side*u1,v1,w1+(5.2 if lion else 3.4)*sin(pi*t)])
   size=4.6 if lion else 3.7 if not queen else 2.93
   c.lock(path,[size*.31,size,size*1.16,size*.57,.04],2,17,1+j%3,7)
  for k in range(93 if not queen else 43):
   u=rng.uniform(0,1)
   xx=side*((78 if queen else 86)*(1.-u**1.3)+minimum*u**1.3+rng.uniform(-4.,5.))
   yy=96.-(65 if queen else 109)*u**.86+rng.uniform(-5.,6.)
   zz=surface(xx,yy)
   h=rng.uniform(11.,22. if queen or youth else 36.)
   c.lock([[xx,yy,zz-2],[xx+4*side,yy-h*.36,zz+3.8],[xx+7*side,yy-h*.74,zz+1.7],
       [xx+8*side,yy-h,zz-2]],[.58,.79,.42,.015],0,11,k%4,4)

def queen_body(r):
 from build import wardrobe
 from plume import tuft
 import copy
 M=Model(a/'promise-videha-v2.glb')
 M.idle('Watch')
 M.metal=palette(M)
 M.j['meshes'][0]['primitives']=M.j['meshes'][0]['primitives'][:4]
 M.queen_chart=M.arr(M.j['meshes'][0]['primitives'][0]['attributes']['COLOR_0'])[:,:2]
 wardrobe(M,dict(r,face='kaikeyi',sash='128383',skirt='9d2c1c'))
 A=Model(actor/'hanuman.glb')
 src=A.j['skins'][0]
 sk=M.j['skins'][0]
 start=len(sk['joints'])
 bind=M.arr(sk['inverseBindMatrices'])
 attach=M.nameid('pelvis')
 for i in src['joints'][65:73]:
  v=copy.deepcopy(A.j['nodes'][i]);v.pop('children',None)
  k=add(M.j['nodes'],v)
  M.j['nodes'][attach].setdefault('children',[]).append(k)
  attach=k
  sk['joints'].append(k)
 bind=np.vstack([bind,A.arr(src['inverseBindMatrices'])[65:73]])
 sk['inverseBindMatrices']=add(M.j['accessors'],dict(bufferView=M.block(bind.astype('<f4').tobytes()),componentType=5126,count=len(bind),type='MAT4'))
 pr=tail(A,A.j['meshes'][0]['primitives'][4]);at=pr['attributes']
 q,n,uv,j,w,c=[A.arr(at[k]).copy()for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0','COLOR_0']]
 j[j>=65]+=start-65
 mat=M.material('Tawny tail',[.43,.334,.241],0,.716,actor/'vanara-fur.webp')
 pr=M.primitive(q,n,A.arr(pr['indices']).reshape(-1,3),mat,c)
 pr['attributes']['TEXCOORD_0']=M.put(uv)
 M.j['meshes'][0]['primitives'].append(joints(M,pr,j,w))
 tuft(M,'Tara')
 return M

def bearing(rig,r,t):
 from action import R_GRIP,L_GRIP
 name=r['name']
 a=t*pi/2.6;lift=.5-.5*cos(a)
 style=r.get('action','')
 if name=='Tara':
  from tara import offering
  offering(rig,t)
  return
 if name in ['Jambavan','Hanuman']:return
 if getattr(rig.M,'expedition',False):
  from search_party import bearing
  bearing(rig,r,t)
  return
 pace=(r['var']%7)/6.
 face=1 if r['var']%2 else -1
 if name in ['Dvivida','Sharabha']:face=-1
 if name=='Mainda':face=1
 stance(rig,'Ravana' if r['w']>1.035 or style in ('rise','club','call') else 'Lakshmana',t)
 turn=face*(7.+pace*9.-8.*lift)
 pitch=3.-3.*sin(a)
 if style in ['stone','mix','map','rope']:
  pitch=1.5+lift*(19 if style=='map' else 9.)
  turn*=.41
 # The load projects ahead of the centre of mass. Pull the shoulders
 # back and lower the chin to watch the path at the feet.
 if style=='stone':
  h=1.-lift
  rig.worldturn('spine_01',euler(-5.6-2.1*h,3.4*face,1.9*face))
  rig.worldturn('spine_02',euler(-3.8-1.2*h,-2.8*face,1.4*sin(a)))
  for side,sg in [('l',1.),('r',-1.)]:
   rig.worldturn('clavicle_'+side,euler(0,-sg*8.,sg*(4.+2.*lift)))
  pitch=5.+6.2*h+1.96*sin(a)
  turn=(-4.7+8.7*sin(a)) if name=='Gandhamadana' else 12.6-9.8*h
 if name=='Dvivida':pitch=14.-7.7*lift;turn=-18.+8.*lift
 if name=='Mainda':pitch=-6.+4.1*lift;turn=14.+11.*lift
 if name=='Sharabha':turn=-19.-6.*sin(a);pitch=-4.+6.*lift
 if name=='VanaraScout':turn=16.+13.*sin(a);pitch=6.-11.*lift
 if name=='Vali':turn=-11.+lift*7.;pitch=2.8-3.2*lift
 if name=='Angada':turn=-8.+4.*lift;pitch=-2.*cos(a)
 if name=='Sugriva':turn=3.+14.*lift;pitch=5.*lift
 rig.worldturn('spine_03',euler(1.5 if style!='rise' else -3.,turn*.611,1.41*sin(a)))
 rig.orient('Head',mul(euler(pitch,turn,face*(-2.+1.38*cos(a))),rig.rest['Head'][1]))
 if name in ('Vali','Sugriva','Angada'):
  from royal_pose import bearing as royal_bearing
  royal_bearing(rig,name,t)
  return
 if style in ['stone','mix','map','rope']:return
 if style=='club':
  from kushti import hilt
  roll,angle,drop,pull={
   'Rishabha':(-8.,-18.,.061,-.024),
   'Rabhasa':(26.,-24.,.092,.017),
   'VanaraWarrior':(-47.,-22.,.138,.072)
  }[name]
  rot=euler(angle*.31+6.*lift,angle,roll+5.*sin(a))
  socket=mul(rot,R_GRIP)
  wrist=[-.405+pull,1.199-drop+.049*lift,.298+.031*cos(a)]-rotate(socket,hilt(rig.M))
  rig.arm('r',wrist,[-.592,1.037,-.111])
  rig.orient('hand_r',mul(socket,rig.rest['hand_r'][1]))
 for side,d in [('l',1.),('r',-1.)]:
  if d<0 and style=='club':continue
  palm=np.array([d*(.391+.028*pace),.982+.029*sin(a),.147+.016*cos(a)])
  angle=mul(euler(0,-d*13.,-d*(62.+8.*pace)),euler(-8.,-d*4.,0.))
  curl=.463+.128*lift
  if (style in ('scout','watch','rise','call') and d==face):
   palm=np.array([d*(.315+.078*lift),1.208+.083*lift,.46+.056*sin(a)])
   angle=mul(euler(-34.,-d*32.,d*11.),L_GRIP if d>0 else R_GRIP)
   curl=.287-.166*lift
   if style in ('watch','scout'):
    palm=np.array([d*(.239-.064*lift),1.418+.357*lift,.412-.214*lift])
    angle=mul(euler(3.,-d*(33.+lift*13),d*(19.-11*lift)),euler(0.,0.,d*(94.+74*lift)))
    curl=.161
  elif style=='twin' and d==-face:
   palm=np.array([d*(.192-.079*lift),1.203+.064*lift,.306+.041*lift])
   angle=mul(euler(0.,d*(-14.),d*151.),euler(88.*d,0.,0.))
   curl=.243-.131*lift
  elif d>0 and style=='club':
   palm=np.array([.398-.033*lift,1.037+.131*lift,.18+.164*lift])
   angle=mul(euler(-10.,-17.,18.),L_GRIP)
   curl=.884-.526*lift
  # Individual directions and finger articulation on the scouts and brothers.
  fan=0.
  if style in ('rise','call') and d==face:
   height=.079 if style=='call' else -.044
   palm=np.array([d*(.419-.071*lift),1.333+.103*lift+height,.387+.028*sin(a)])
   angle=mul(euler(0.,d*(28.-12.*lift),d*(64.+11.*lift)),euler(-85.,0.,0.))
   fan=.72+.23*lift;curl=.072+.026*lift
   if name=='Vinata':
    palm=np.array([d*(.315+.065*lift),1.216+.059*lift,.354+.062*sin(a)])
    angle=mul(euler(0.,-d*84.,d*(21.+17.*lift)),euler(-138.,0.,0.))
    curl=.31-.14*lift;fan=.41
  if name=='PramathiVanara' and d==face:
   palm=np.array([.233-.046*lift,1.289+.182*lift,.307+.04*sin(a)])
   angle=mul(euler(2.,-89.,12.+16.*lift),euler(-66.,0.,0.))
   fan=.108;curl=.816
  if name=='Sharabha' and d==face:
   palm=np.array([-.414,1.42+.077*lift,.338])
   angle=mul(euler(0.,81.,-19.*lift),euler(-13.,0.,0.))
   curl=.561
  if name=='VanaraScout' and d==face:
   palm=np.array([.211,1.541+.104*lift,.188+.109*(1.-lift)])
   angle=mul(euler(0.,12.,67.+28.*lift),euler(-104.,0.,0.))
   curl=.281;fan=.43
  if name=='Dvivida' and d==-face:
   palm=np.array([.209-.054*lift,1.178+.101*lift,.312])
   angle=mul(euler(0.,-112.,-18.),euler(-132.,0.,0.))
   curl=.266-.114*lift;fan=.47
  if name=='Mainda' and d==-face:
   palm=np.array([-.217+.018*lift,1.342+.049*lift,.229])
   angle=mul(euler(0.,-8.,-157.),euler(76.,0.,0.));curl=.147
  if style=='club' and d>0:
   palm=[.367-.036*lift,1.109+.04*lift,.202+.024*sin(a)]
   angle=mul(euler(0.,-111.,-18.),euler(-77.,0.,0.));curl=.855
   if name=='Rabhasa':
    palm=[.484,1.237+.122*lift,.291+.019*cos(a)]
    angle=mul(euler(0.,-74.,16.),euler(-48.,0.,0.));curl=.311;fan=.462
  rig.arm(side,palm,[d*.543,1.097,-.098])
  rig.orient('hand_'+side,mul(angle,rig.rest['hand_'+side][1]))
  grip(rig,side,curl)
  if name=='Sharabha' and d==face:
   for j in range(3):
    key='index_0'+str(j+1)+'_'+side
    rig.rot[key]=mul(rig.orig[key],euler(4.+1.9*sin(a),0.,0.))
  if fan>0.:
   for k,u in zip(['index','middle','ring','pinky'],[9.,2.,-4.,-11.]):
    rig.turn(k+'_01_'+side,euler(0,0,d*u*fan))
    rig.turn(k+'_02_'+side,euler(max(0.,1.72-u*.72)*fan,0,0))
