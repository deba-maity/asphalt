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
 # Tara's shortened nose and wide, soft projecting jaw.
 gate=ramp(y,-51,-4)
 orbit=bell(u-32.,24.)*bell(y-88.,14.)*f
 x=x-side*(u-32.)*.12*orbit
 y=y-.079*(y-88.)*orbit
 return q+np.stack([x*.05*gate+side*(3.1*cheek+3.2*muzzle+3.5*lower+3.93*nose+12.9*ears),
  (y-48)*.029*gate-1.1*lower-1.9*muzzle+1.84*nose+(u-34.)*.083*brow,
  3.8*cheek+9.4*muzzle+2.1*lower-7.1*nose+1.68*brow+5.1*ears],1)*.001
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
  new=face_form(q,name)
  for target in pr['targets']:
   ref=target['POSITION']
   M.set(ref,face_form(q+M.arr(ref),name)-new)
  tri=M.arr(pr['indices']).reshape(-1,3)
  M.set(at['POSITION'],new)
  if not i:
   original=M.arr(at['NORMAL'])
   n=smooth(new,tri,original)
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
    nose=bell(y-53.,4.3)*bell(u-13.,6.8)*ramp(z,120.,136.)
    ink*=1.-.33*nose[:,None]
    ink*=1.-lips[:,None]*np.array([.12,.067,.056])
    if name=='Sugriva':ink*=1.+.103*shadow[:,None]
   M.set(at['COLOR_0'],np.clip(ink,0,1))
  elif name!='Tara':
   eye=M.j['materials'][pr['material']]['pbrMetallicRoughness']
   eye['roughnessFactor']=.296
   eye['baseColorFactor']=[.892,.869,.835,1.]
   # Recess the tear film slightly at closure to avoid a bright sliver
   # where the eyelids make contact. Keep the shared neutral accessor.
   target=pr['targets'][mesh['extras']['targetNames'].index('Blink')]
   delta=M.arr(target['POSITION']).copy()
   delta[:,2]-=.00138 if name=='Sugriva' else .00096
   target['POSITION']=M.put(delta)
 from seam import seal
 seal(M,mesh)
 if name!='Tara':
  from resolve import forehead
  forehead(M,mesh,name)
 return frame,M.arr(mesh['primitives'][0]['attributes']['POSITION'])

def crest(M,r,frame,Q):
 g=Metalwork(M)
 name=r['name']
 vali,sug,prince,queen=[name==x for x in ['Vali','Sugriva','Angada','Tara']]
 gold,sun,old,ruby,jade,pearl,jet,sable,copper,clay,red,seed=M.metal
 gem=M.material('Family stone',tint(names[name][5]),.224,.192)
 fur,tip=[M.material('Mane '+str(i),tint(shade),.0,.659) for i,shade in enumerate(dict(Tara=['221620','402828'],Vali=['6c2c12','bd5d23'],Angada=['783718','a95827'],Sugriva=['43211b','6b3224'])[name])]
 from kishkindha import mane
 mane(M,r,frame,Q,dict(Vali='lion',Sugriva='king',Angada='knot',Tara='garland')[name],
  dict(Vali='943802',Sugriva='56211c',Angada='883a1c',Tara='34181d')[name])
 def z_at(x,y):
  u,v,z=Q.T
  area=(abs(x-u)<.007)&(abs(y-v)<.008)
  return (z[area]-.38*np.hypot(x-u[area],y-v[area])).max(initial=.025)
 for s in [-1.,1.]:
  lobe=.104 if not queen else .094
  if not queen:
   # A pierced post over the actual lobe and a short articulated link.
   shell=np.array([s*(.091 if not sug else .096),.058,.013 if not sug else -.004])
   g.oval(gold,shell,[.0065,.0063,.0053],12,8)
   g.wire(sun,[shell,[s*.101,.056,.016],[s*lobe,.049,.026]],.00283,8)
  g.oval(gold,[s*lobe,.049,.026],.010)
  g.oval(gem,[s*lobe,.05,.033],.0054)
  if queen:
   for i in range(3):
    g.oval(sun,[s*lobe,.039-i*.008,.025],[.007+i*.003,.006,.007+i*.003])
   for j in range(7):
    a=j*2*pi/7
    g.oval(pearl,[s*lobe+.01*cos(a),.012,.024+.01*sin(a)],.0043)
  else:
   g.wire(sun,[[s*lobe+.009*sin(t),.033+.017*cos(t),.024+.014*sin(t)]for t in np.linspace(0,2*pi,30)],.0032,8)
 if queen:
  for i in range(17):
   t=pi*(i-8)/9
   p=[.098*sin(t),.145-.038*abs(sin(t)),.009+(.116 if cos(t)>0 else .145)*cos(t)]
   for j in range(6):
    a=j*pi/3
    g.oval(pearl,np.array(p)+[.008*cos(a)*cos(t),.008*sin(a),-.008*cos(a)*sin(t)],.006,9,6)
   g.oval(gold,p,.0065)
  g.oval(ruby,[0,.111,z_at(0,.111)+.001],.0052)
  v=np.linspace(0,1,16)
  g.wire(gold,[[.0,.158+.039*sin(a*pi),.129-.229*a]for a in v],.0029)
  g.oval(gold,[0,.143,.137],[.012,.019,.005])
  g.oval(gem,[0,.141,.142],[.007,.012,.005])
  g.oval(pearl,[0,.123,.141],.004)
 else:
  # Brothers carry the same embossed vine, in opposing metals.
  base=.153 if prince else .145
  high=.043 if prince else .094 if sug else .106
  offset=.116 if sug else .131
  def rim(t,k,rise=0.):
   rr=.108-(.026 if sug else .051)*k*k+rise
   depth=.123 if cos(t)<0 else offset
   return np.array([rr*sin(t),base+k*high-.023*abs(sin(t))-.018*(1-cos(t)),.003+(depth-(.021 if sug else .061)*k+rise)*cos(t)])
  shell=np.array([[rim(t,k,-.003)for t in np.linspace(.0,2*pi,92,endpoint=False)]for k in np.linspace(.0,.59 if prince else .845,13)])
  g.grid(old,shell,norm(np.cross(np.gradient(shell,axis=1),np.gradient(shell,axis=0))))
  for k in np.linspace(.0,.82 if not prince else .59,9):
   g.wire(old if vali or prince else gold,[rim(t,k)for t in np.linspace(0,2*pi,62)],.0064,7)
  for k in [0.,.19,.53]+([.82] if not prince else []):
   g.wire(sun,[rim(t,k,.002)for t in np.linspace(0,2*pi,70)],.0042,9)
  for j in range(-7,8):
   t=j*.235
   g.oval(gem if j%2 else sun,rim(t,.337,.008),[.007,.009,.007],9,7)
   g.oval(pearl if prince else gold,rim(t,.065,.009),.0039,8,6)
   if not prince:
    g.wire(gold if sug else sun,[rim(t+.083*sin(pi*k),.52+.42*k,.005) for k in np.linspace(0.,1.,8)],.0038,7)
    g.oval(gold,rim(t,.864,.006),[.009,.018,.011])
  if vali:
   for j in range(5):
    p=[0,.221+.014*j,-.015]
    g.oval(gold if j%2 else sun,p,[.058-.01*j,.019,.059-.01*j],24,10)
   g.oval(ruby,[.0,.292,-.015],.012)
  g.oval(old,[.0,base+.009,offset+.003],[.021,.024,.008],25,14)
  for j in range(16):
   angle=j*pi/8.
   stone=[.017*sin(angle),base+.009+.02*cos(angle),offset+.009]
   g.oval(gold,stone,.00384,10,7)
   if not j%2:g.oval(pearl,np.array(stone)+[0.,0.,.0029],.00223,8,5)
  g.oval(sun,[.0,base+.009,offset+.008],[.014,.018,.005],22,13)
  g.oval(gem,[.0,base+.009,offset+.012],[.0117,.0157,.0049],24,13)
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
  M=queen_body(r)
  Q=np.vstack([M.arr(piece['attributes']['POSITION'])for piece in M.j['meshes'][0]['primitives'][:3]])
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
  skin,Q=anatomy(M,names[name][1])
  from kushti import folds
  cloth=folds(M,source[1])
  dye=M.j['materials'][cloth['material']]['pbrMetallicRoughness']
  dye.update(baseColorFactor=[*tint(names[name][4]),1.],roughnessFactor=.567,baseColorTexture=dict(index=M.texture(fit/'silk-seed.webp')))
  tone=M.j['materials'][skin['material']]['pbrMetallicRoughness']
  tone['baseColorFactor']={'Vali':[.616,.376,.246,1.],'Angada':[.691,.456,.271,1.],'Sugriva':[.556,.373,.236,1.]}[name]
  body=[skin,cloth]
  from tailcoat import bristles
  M.j['meshes'][0]['primitives']=body+[tailpiece,bristles(M,tailpiece,3460)]
  M.j['nodes'][M.nameid('Hanuman')]['name']=name
 M.j['meshes'][0]['name']=name
 frame,head=portrait_kin(M,r)
 crest(M,r,frame,head)
 if name!='Tara':
  from pavana import nail_beds,fit_joint_normals
  from vanara_silk import dress
  costume(M,Q,name,names[name][1])
  dress(M,name,*names[name][4:])
  nail_beds(M)
  perform(M,dict(r,mood=.05),'RestRama',sample_count=65)
  from royal_pose import expression
  expression(M,name)
  fit_joint_normals(M,skin)
 else:
  mantle(M,r,Q)
  perform(M,dict(r,mood=.05),'RestSita')
 tail_pose(M)
 return M
