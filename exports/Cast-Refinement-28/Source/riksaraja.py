"""Jambavan. An elder bear with an ivory muzzle and a crescent of guard hairs."""
from vayu import *
from action import euler,mul,R_GRIP,rotate
from coif import Curl
from jewels import colours,signet
from locks import sample
from kushti import folds

def sculpt(M,F,r):
 old,gold,shine,gem,strap,inner=mats=colours(M,'b96918','292212')
 from riksha import Face,muzzle,regard,articulate
 from riksha_mane import mane
 def fur(name,colour):
  return M.material('Sloth bear | '+name,tint(colour),.016,.776)
 black=M.material('Coal',tint('100b0c'),.012,.574)
 pelt=fur('mask','392820')
 charcoal=fur('jet','1a1112')
 ash=fur('silver','9a846e')
 cream=fur('ivory','cab59c')
 ear=fur('inner ear','2c1717')
 face=Face()
 g=Metalwork(M)
 face.surface(g,pelt)
 regard(M,F,face,pelt,black)
 muzzle(M,g,face,black,cream,charcoal)
 mane(M,F,g,face,charcoal,pelt,ash,cream,ear)
 # A low embossed band with a fire opal centre.
 def circ(t,k,d=0.):
  curve=(1.-cos(t))
  return np.array([(.134-.006*k+d)*sin(t),.151+.024*k-.029*abs(sin(t))-.026*curve,.001+(.132-.007*k+d+.011*curve)*cos(t)])
 for row in np.linspace(.0,1.,7):
  g.wire(old,[circ(t,row)for t in np.linspace(0.,pi*2,81)],.004,6)
 for h in (.0,.139,.84,1.):
  g.wire(gold if h in (.0,1.) else shine,[circ(t,h,.003)for t in np.linspace(0,2*pi,81)],.00325,7)
 for i in range(-13,14):
  t=.233*i
  g.oval(shine,circ(t,.44,.006),.004,8,5)
  g.wire(gold,[circ(t+.11*cos(a),.5+.308*sin(a),.006) for a in np.linspace(0,2*pi,17)],.00197,6)
 signet(g,mats,circ(.0,.5,.009),.023,11)
 articulate(M,g,F,face)

def bear(r):
 from searchers import dress
 M=Model(actor/'hanuman.glb')
 M.idle('Watch')
 M.metal=palette(M)
 source=M.j['meshes'][0]['primitives']
 M.vanara_fit=.923
 from riksha_paws import shape
 skin,q=anatomy(M,.948)
 q=shape(M,skin)
 coat=M.material('Sloth bear | coat',tint('35271f'),.0,.74,actor/'vanara-fur.webp')
 skin['material']=coat
 breeches=folds(M,source[1])
 a=breeches['attributes']
 uv=M.arr(a['TEXCOORD_0'])
 y=M.arr(a['POSITION'])[:,1]
 # The narrow folded wrap at the waist carries a separate chart. Continue
 # the woven rows over it instead of compressing the hem into the knot.
 upper=ramp(y,.671,.849)
 uv[:,1]+=upper*((y-.397)*1.422-uv[:,1])
 M.set(a['TEXCOORD_0'],uv)
 dye=M.j['materials'][breeches['material']]['pbrMetallicRoughness']
 dye.update(baseColorFactor=[*tint('18504a'),1.],roughnessFactor=.711)
 M.j['meshes'][0]['primitives']=[skin,breeches]
 M.j['meshes'][0]['name']='Jambavan'
 M.j['nodes'][M.nameid('Hanuman')]['name']='Jambavan'
 sculpt(M,M.attach(),r)
 from ursine import fleece
 fleece(M,skin)
 dress(M,r,q)
 winter(M,r,q)
 perform(M,dict(r,mood=-.037),'RestRama',sample_count=65)
 from pavana import fit_joint_normals
 fit_joint_normals(M,skin)
 return M

def winter(M,r,Q):
 g=Metalwork(M);frame=M.attach('spine_03')
 old,gold,shine,gem,strap,inner=mats=colours(M,'d08a58','34211b')
 c=Curl(M,dict(var=721,grey=.2));rng=c.seed
 c.mats=[M.material('Sloth bear | '+label,tint(h),.02,.798) for label,h in zip(['black','brown','silver','blaze'],['241819','442926','817067','b39874'])]
 g.oval(c.mats[0],[0,.199,-.031],[.139,.138,.135],34,24)
 # Three interleaving lengths with a centre break and sideward flow.
 for i in range(1330):
  a=i*2.39996+rng.uniform(-.095,.095)
  x=sin(a);z=cos(a)
  h=rng.uniform(79.,181.)
  span=rng.uniform(.54,.953)
  slope=rng.uniform(.48,.91)
  length=rng.uniform(66.,145.)*(.73+.41*abs(z))
  flow=sin(a)*(.069+.13*abs(z))+rng.uniform(-.124,.071)
  lift=rng.uniform(9.,24.)
  p=[]
  for t in np.linspace(0.,1.,7):
   bend=a+flow*t+.041*sin(t*4.+i)
   run=(.39+.61*span*t)
   xx=sin(bend)*(row:=run*312.)
   zz=cos(bend)*(121.+91.*span*(1.-(1.-t)**1.57))-16.
   yy=h+53.-row*abs(x)*.12-length*t*(slope+t*.337)
   p.append([xx,yy+lift*sin(pi*t),zz+z*lift*sin(pi*t)])
  scale=rng.uniform(.55,1.22) if i<438 else rng.uniform(.067,.29)
  c.lock(p,np.array([2.1,6.2,6.87,4.3,2.33,.046])*scale,1 if i<438 else 0,14 if i<438 else 9,int(rng.choice([0,1,2],p=[.34,.53,.13])),6 if i<438 else 4)
 for s in (-1.,1.):
  for i in range(139):
   u=i/138
   x=s*(1+147*u)+rng.uniform(-4.,4.)
   y=24+95.*u+rng.uniform(-6.,9.)+5.*sin(18*u)
   z=224.-31.*u**2+rng.uniform(-4.,4.)
   c.lock([[x,y+22,z-19],[x,y+19,z+7],[x-13*s,y,z+9],[x-21*s,y-rng.uniform(26.,58.),z+4]],
     [1.7,3.76,3.1,.027],2,13,3 if i%4 else 2,6)
  path=sample(np.asarray([[s*138,154,166],[s*153,119,217],[s*147,86,231],
       [s*121,35,228],[s*78,-18,228],[s*33,-48,239],[.0,-59,239]])*.001,np.linspace(.0,1.,115))
  length=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
  cord=np.column_stack([np.interp(np.linspace(0.,length[-1],19),length,p)for p in path.T])
  g.wire(old,cord,.0042)
  for j,pt in enumerate(cord[:-1]):
   g.oval(shine if j%3==1 else gold,pt,.0081,13,8)
   g.oval(old,(pt+cord[j+1])*.5,.00531,10,6)
  # The small bosses secure the cord in the mantle under the chin.
  g.oval(old,[s*.151,.114,.207],[.019,.019,.022],16,12)
  signet(g,mats,[s*.151,.114,.224],.017,7)
 signet(g,mats,[0.,-.067,.244],.041,10)
 c.finish(frame)
 g.finish(frame,'Crescent and chain')
 from riksha_paws import paws
 paws(M)

def counsel(rig,t):
 from kushti import hilt,tighten
 from pavana import settle_girdle,elbow_folds
 from royal_pose import hand,balance
 a=t*pi/2.6
 lift=.5-.5*cos(a)
 sway=sin(a)
 # Perform has already established the wide stance. Plant the two broad
 # soles 70 mm below their pivots and keep them fixed through the turn.
 for side in ('l','r'):
  current=rig.global_pose('foot_'+side)[0][1]
  rig.shift('calf_'+side,[0.,.148-current,0.])
 balance(rig,[-.009+.018*lift,-.008-.004*lift,.012*lift])
 settle_girdle(rig,.025,.003)
 rig.worldturn('spine_03',euler(2.1,6.4-12.*lift,.67))
 rig.orient('Head',mul(euler(3.4-3.9*lift+1.2*sway,14.-29.*lift+2.8*sway,-1.52*cos(a)),rig.rest['Head'][1]))
 q=mul(euler(1.1,-29.,1.),R_GRIP)
 palm=[-.517,1.2475,.232]
 rig.arm('r',palm-rotate(q,hilt(rig.M)),[-.547,1.079,-.061])
 rig.orient('hand_r',mul(q,rig.rest['hand_r'][1]))
 tighten(rig)
 hand(rig,'l',[.36-.065*lift,1.026+.246*lift,.162+.22*lift],
      [.498,1.081,-.047],[.236+.726*lift,.48-.277*lift,1.-.903*lift],
      .434-.27*lift,.32+.75*lift,1.+11.*lift,-5.+5.*lift)
 elbow_folds(rig)
