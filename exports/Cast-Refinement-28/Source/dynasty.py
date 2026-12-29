"""Kishkindha's royal family. Keep the story's hand, foot and tail sockets.
The three warriors share the human rig. Their crowns, faces and outfits use
individual patterns. Tara has a skirt, blouse and a separate right shoulder.
"""
from vayu import *
from face import tangents
from pathlib import Path
from atelier import get
names=dict(Vali=('lakshmana',.826,'Auburn','ffb33b','8e2113','c21c0e'),Sugriva=('ketu',.634,'Umber','be812f','134c64','25928f'),Angada=('lakshmana',.247,'Copper','c86524','164283','3682bc'),Tara=('kaikeyi',0.,'Ebony','f6b851','0e767a','349a95'))
def palace_skin(M,r):
 name=r['name']
 info=names[name]
 base=Model(a/'promise-malini.glb')
 pieces=base.j['meshes'][0]['primitives']
 layers=[]
 for idx in [0,1,2]:
  p=pieces[idx];at=p['attributes']
  q,n,uv,j,w=[base.arr(at[k]) for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']]
  tri=base.arr(p['indices']).reshape(-1,3)
  for src,dst in [(69,8),(70,9),(71,10),(72,32),(73,33),(74,34),(96,32),(97,32),(98,8),(99,8)]:
   j[j==src]=dst
  if idx==1:
   # The original blouse used two auxiliary cuff joints on each side.
   # Blend into the clavicles, then into the animated upper arms.
   for sign,collar,upper in [(1.,7,8),(-1.,31,32)]:
    edge=(q[:,0]*sign>.135)&(q[:,1]>1.316)
    gain=ramp(abs(q[edge,0]),.145,.253)
    j[edge]=[4,collar,upper,0]
    w[edge]=np.column_stack([(1-gain)*.24,(1-gain)*.76,gain,gain*0])
  # Lower folds follow both legs with the transition at centre front.
  hem=(j>=80).any(1)
  xl=ramp(q[hem,0],-.16,.16)
  calf=1.-ramp(q[hem,1],.24,.643)
  pelvis=ramp(q[hem,1],.628,.931)
  j[hem]=[55,60,56,61]
  w[hem]=np.column_stack((xl*(1.-calf),(1.-xl)*(1.-calf),xl*calf,(1.-xl)*calf))
  if np.any(pelvis):
   r0=np.nonzero(hem)[0][pelvis>0]
   j[r0,2]=1;w[r0]*=1.-pelvis[pelvis>0,None];w[r0,2]=pelvis[pelvis>0]
  assert j[w>.0001].max()<65
  if idx==0:
   mat=M.material('Wind | skin',[.921,.759,.659],0.,.671,a/'sita-complexion.webp')
   M.j['materials'][mat]['normalTexture']=dict(index=M.texture(a/'sita-relief.webp'),scale=.168)
   tone=np.tile([.932,.781,.72],(len(q),1))
  else:
   dye=tint('aa3132' if idx==1 else info[4])
   mat=M.material('Madder' if idx==1 else 'River sari',dye,0,.54,fit/('silk-'+('seed' if idx==1 else 'bloom')+'.webp'))
   # Rich woven edges along the hem.
   tone=np.ones((len(q),3));h=q[:,1]
   if idx==2:
    shade=bell(h-.145,.022)+bell(h-.205,.006)
    tone*=1.-.54*shade[:,None]
  pr=M.primitive(q,n,tri,mat,tone)
  pr['attributes']['TEXCOORD_0']=M.put(uv)
  layers.append(joints(M,pr,j,w))
 return layers

def face_form(q,name):
 x,y,z=(q*1000).T
 u=abs(x)
 f=ramp(z,23,84)
 cheek=bell(u-51,21)*bell(y-59,28)*f
 muzzle=bell(y-26,45)*np.exp(-(x/50)**4)*f
 lower=bell(y-1,29)*f*bell(x,48)
 nose=bell(y-53,14)*bell(x,17)*f
 ears=ramp(u,62.,85.)*bell(y-64.,37.)*(1.-ramp(z,24.,59.))
 brow=bell(y-105.,14.)*bell(u-36.,24.)*f
 side=np.tanh(x/14)
 if name=='Vali':
  # Stark brow above a broad, flattened feline muzzle and square jaw.
  p=simian(q)*1000
  lips=bell(y-23.,15.)*bell(u-17.,23.)*f
  nostril=bell(y-52.,6.8)*bell(u-13.,6.)*f
  p[:,0]+=side*(7.2*cheek+5.8*muzzle+4.1*lower+5.*ears)
  p[:,1]+=-4.91*lower+1.4*brow+(u-32.)*.078*brow-1.9*nostril-.132*(y-21.)*lips
  p[:,2]+=4.3*brow+3.*muzzle-3.1*nose+4.7*cheek-2.51*lips-1.6*nostril
  return p*.001
 if name=='Sugriva':
  # Shorter, heavier lower face and a lower arch of the brow.
  orbit=bell(y-88.,11.)*bell(u-31.,18.)*f
  tip=bell(y-54.,13.)*bell(x,13.)*f
  arch=bell(y-72.,14.)*bell(x,18.)*f
  # Unite the lobes of the source neck just below the ears while turning.
  edge=np.exp(-((y+9.6)/14.1)**4-((z+18.)/18.3)**4)*ramp(u,37.,47.)
  outer=1.091*u+5.2*cheek+7.4*muzzle+7.2*lower+5.6*nose+17.5*ears
  rounded=58.94-.0128*(z+13.4)**2+.092*(y+11.)
  return np.stack([1.091*x+side*(outer-1.091*u+edge*(rounded-outer)),
   y*1.042-7.44*lower-4.4*muzzle+.2*brow+1.16*nose+.166*orbit*(y-88.),
   z+8.87*cheek+29.1*muzzle+5.5*lower-12.1*nose+4.1*brow+9.1*ears-2.2*tip-6.2*arch],1)*.001
 if name=='Angada':
  p=(simian(q)*.846+q*.154)*1000
  orbit=bell(y-88.,12.)*bell(u-31.,19.)*f
  p[:,0]+=side*(3.3*cheek+3.2*muzzle+6.*ears)
  p[:,1]+=2.6*lower+1.1*brow-.124*orbit*(y-88.)
  p[:,2]+=-1.3*brow+2.04*muzzle-2.6*nose+3.*ears
  return p*.001
 from tara import portrait
 return portrait(q)
def portrait_kin(M,r):
 name=r['name']
 frame=M.attach()
 base=names[name][0]
 warm={'Tara':.128,'Angada':-.081,'Vali':-.31,'Sugriva':.03}[name]
 add_head(M,frame,dict(r,face=base,shape=[0]*8,shade=1.,mood=warm,crest='royal',var=1 if name in ('Tara','Angada') else 3),base)
 mesh=next(k for k in M.j['meshes'] if k['name']==name+' expression mesh')
 for i,pr in enumerate(mesh['primitives']):
  at=pr['attributes']
  q=M.arr(at['POSITION'])
  if name=='Tara':sculpt=face_form
  else:
   from rajya import face as sculpt
  new=sculpt(q,name)
  for target in pr['targets']:
   ref=target['POSITION']
   M.set(ref,sculpt(q+M.arr(ref),name)-new)
  tri=M.arr(pr['indices']).reshape(-1,3)
  M.set(at['POSITION'],new)
  if not i:
   original=M.arr(at['NORMAL'])
   n=smooth(new,tri,original)
   if name=='Sugriva':
    x,y,z=(new*1000.).T
    edge=ramp(z,36.,53.)*bell(y+34.,8.)*bell(x,18.)*ramp(z,76.,65.)
    n=norm(n+.67*edge[:,None]*(np.array([.0,-.171,.985])-n))
   if name=='Tara':
    from tara import lip_line
    n=lip_line(new,n,M.arr(at['TEXCOORD_0']))
    M.set(at['POSITION'],new)
   M.set(at['NORMAL'],n)
   M.set(at['TANGENT'],tangents(new,n,M.arr(at['TEXCOORD_0']),tri))
   x,y,z=new.T*1000
   u=abs(x)
   muzzle=ramp(z,90,119)*(1.-ramp(y,30.,75.))*(1.-ramp(u,35,58))
   shadow=bell(y-90.,11.)*bell(u-33,23)*ramp(z,72.,108.)
   lips=bell(y-13.,9.5)*bell(u,37)*ramp(z,107,131)
   lowlight=ramp(u,53,72)*bell(y-24,53)*ramp(z,-9,40)
   cols=M.arr(at['COLOR_0'])
   palette={'Vali':[.883,.50,.321],'Angada':[1.,.679,.445],'Sugriva':[.747,.48,.323],'Tara':[.986,.786,.639]}[name]
   ink=cols*palette*(1.-.18*shadow-.46*lowlight)[:,None]
   ink+=muzzle[:,None]*np.array([.095,.287,.255])*(1.-lips[:,None])
   if name!='Tara':
    from vanara_mane import growth
    growth_mask=growth(new*1000.,n,name)
    ink*=1.-growth_mask[:,None]*np.array([.41,.46,.46])
    nose=bell(y-53.,4.3)*bell(u-13.,6.8)*ramp(z,120.,136.)
    ink*=1.-.33*nose[:,None]
    ink*=1.-lips[:,None]*np.array([.12,.067,.056])
    if name=='Sugriva':ink*=1.+.103*shadow[:,None]
   M.set(at['COLOR_0'],np.clip(ink,0,1))
  else:
   eye=M.j['materials'][pr['material']]['pbrMetallicRoughness']
   eye['roughnessFactor']=.296
   eye['baseColorFactor']=[.892,.869,.835,1.]
   # Recess the tear film slightly at closure to avoid a bright sliver
   # where the eyelids make contact. Keep the shared neutral accessor.
   target=pr['targets'][mesh['extras']['targetNames'].index('Blink')]
   delta=M.arr(target['POSITION']).copy()
   delta[:,2]-={'Sugriva':.00138,'Tara':.00181}.get(name,.00096)
   target['POSITION']=M.put(delta)
 from seam import seal
 seal(M,mesh)
 if name!='Tara':
  from resolve import forehead
  forehead(M,mesh,name)
 return frame,M.arr(mesh['primitives'][0]['attributes']['POSITION'])

def crest(M,r,frame,Q):
 from kirita import crown,piercing
 from vanara_mane import royal,uncover
 name=r['name']
 royal(M,r,frame,Q)
 uncover(M,name)
 gem=M.material('Family stone',tint(names[name][5]),.224,.192)
 g=Metalwork(M)
 for side in (-1.,1.):piercing(M,g,frame,side,name,gem)
 crown(M,g,name,gem)
 g.finish(frame,'Kishkindha coronet')

def mantle(M,r,Q):
 name=r['name']
 g=Metalwork(M)
 gold,sun,old,ruby,jade,pearl,jet,sable,copper,clay,red,seed=M.metal
 jewel=M.material('Jade clasp',tint(names[name][5]),.22,.199)
 def depth(x,y):
  near=(abs(Q[:,0]-x)<.013)&(abs(Q[:,1]-y)<.011)
  xx,yy,z=Q[near].T
  return (z-.28*np.hypot(xx-x,yy-y)).max(initial=.045)
 for row in range(3):
  count=63
  a=np.linspace(-1.,1.,count)
  y=1.49-.042*row
  x=(.074+.01*row)*a
  v=y+(1.548-y)*a**2
  neck=np.array([[u,h-1.35,depth(u,h)+.012+row*.004] for u,h in zip(x,v)])
  neck[:,2]=np.maximum(.033,neck[:,2]-.008-.003*a*a)
  # Carry the strand over the neck instead of terminating on the chest.
  for ix,d in [(0,-1.),(-1,1.)]:
   pt=neck[ix]
   high=.203+.002*row
   span=abs(pt[0])
   def shoulder(u):
    return np.array([d*(span+.008*sin(pi*u)),pt[1]+(high-pt[1])*sin(pi*u)-.024*u,pt[2]-(pt[2]+.106)*u])
   g.wire(gold,[shoulder(t)for t in np.linspace(0.,1.,29)],.0029,7)
   for t in np.linspace(.071,.991,14):g.oval(pearl if row%2 else gold,shoulder(t),.0047,9,6)
  for k in range(10):
   neck[1:-1,2]=(neck[2:,2]+neck[:-2,2]+2.*neck[1:-1,2])*.25
  g.wire(gold,neck,.0033,6)
  for j,p in enumerate(neck):
   if j%2==0:g.oval(pearl,p,.0065,8,5)
  center=neck[count//2]
  scale=.013
  g.oval(gold,center+[.0,-scale*.63,.004],[scale,1.39*scale,.009])
  g.oval(jewel,center+[.0,-scale*.63,.011],[scale*.68,scale,.007])
  g.oval(pearl,center+[.0,-scale*2.25,.011],.006)
 g.finish(M.attach('spine_03'),'Royal mantle')
 for label,side in [('l',1.),('r',-1.)]:
  g=Metalwork(M)
  for i in range(8):
   radius=.04+i*.00164
   g.wire(gold if i%3==0 else jewel if i%3==1 else pearl,[[side*(.173-.008*i),radius*cos(a),radius*sin(a)]for a in np.linspace(0,2*pi,30)],.0041)
  g.finish(M.attach('lowerarm_'+label),'Wrists '+label)
def dynasty(r):
 from vayu import costume
 name=r['name']
 if name=='Tara':
  from kishkindha import queen_body
  from tara import drape
  M=queen_body(r)
  drape(M)
 else:
  M=Model(actor/'hanuman.glb')
  from royal_pose import fit as royal_fit
  royal_fit(M,name)
  M.idle('Watch')
  M.metal=palette(M)
  source=M.j['meshes'][0]['primitives']
  tailpiece=tail(M,source[4])
  if name=='Angada':
   # A lighter tail while keeping both the root and the ferrule seated.
   attrs=tailpiece['attributes']
   pts=M.arr(attrs['POSITION']).reshape(106,45,3)
   centre=pts[:,:-1].mean(1,keepdims=True)
   v=np.linspace(0.,1.,len(pts))
   scale=1.-.139*ramp(v,.021,.27)*(1.-ramp(v,.837,.985))
   M.set(attrs['POSITION'],(centre+(pts-centre)*scale[:,None,None]).reshape(-1,3))
  from rajya import train,clothes,finish
  skin,Q=anatomy(M,names[name][1])
  Q=train(M,skin)
  from kushti import folds
  cloth=folds(M,source[1])
  dye=M.j['materials'][cloth['material']]['pbrMetallicRoughness']
  dye.update(baseColorFactor=[*tint(names[name][4]),1.],roughnessFactor=.567,baseColorTexture=dict(index=M.texture(fit/'silk-seed.webp')))
  tone=M.j['materials'][skin['material']]['pbrMetallicRoughness']
  tone['baseColorFactor']={'Vali':[.616,.376,.246,1.],'Angada':[.691,.456,.271,1.],'Sugriva':[.556,.373,.236,1.]}[name]
  body=[skin,cloth]
  from tailcoat import bristles
  M.j['meshes'][0]['primitives']=body+[tailpiece,bristles(M,tailpiece,6410)]
  M.j['nodes'][M.nameid('Hanuman')]['name']=name
 M.j['meshes'][0]['name']=name
 frame,head=portrait_kin(M,r)
 if name!='Tara':
  crest(M,r,frame,head)
  # The belt and both cuffs use the fitted body and twist controls.
  from vanara_silk import dress
  costume(M,Q,name,names[name][1])
  stone=dress(M,name,*names[name][4:])
  clothes(M)
  perform(M,dict(r,mood=.05),'RestRama',sample_count=81)
  from royal_pose import expression
  expression(M,name)
  from kirita import hang
  hang(M)
  finish(M,skin,cloth,stone)
 else:
  from tara import pearls, coronet, expression, neckline, jasmine, limbs
  neckline(M)
  coronet(M,r,frame,head)
  pearls(M)
  perform(M,dict(r,mood=.02),'RestSita',sample_count=65)
  limbs(M)
  expression(M)
  jasmine(M)
 tail_pose(M)
 return M
