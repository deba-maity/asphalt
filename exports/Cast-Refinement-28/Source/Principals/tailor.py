from atelier import *
from face import tangents,bell

def soften(M,prim):
 # Rebuild curved edges in bind space, merging duplicate bone references
 # before choosing the strongest four influences at each midpoint.
 from face import split_surface
 A=prim['attributes']
 p=M.arr(A['POSITION'])
 n=norm(M.arr(A['NORMAL']))
 tri=M.arr(prim['indices']).reshape(-1,3)
 j=M.arr(A['JOINTS_0']);w=M.arr(A['WEIGHTS_0'])
 fields={k:M.arr(v) for k,v in A.items() if k not in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']}
 edge=np.stack([tri,tri[:,[1,2,0]]],axis=2).reshape(-1,2)
 a,b=np.unique(np.sort(edge,axis=1),axis=0).T
 pairs=np.hstack([j[a],j[b]])
 influence=np.hstack([w[a],w[b]])*.5
 for k in range(1,8):
  for m in range(k):
   same=pairs[:,m]==pairs[:,k]
   influence[same,m]+=influence[same,k]
   influence[same,k]=0.
 best=np.argsort(-influence,axis=1)[:,:4]
 J=np.vstack([j,np.take_along_axis(pairs,best,axis=1)])
 W=np.vstack([w,np.take_along_axis(influence,best,axis=1)])
 W/=np.maximum(W.sum(axis=1,keepdims=True),1.e-7)
 p,n,tri=split_surface(p,n,tri,fields)
 fields.update(POSITION=p,NORMAL=n,WEIGHTS_0=W)
 for key,value in fields.items():A[key]=M.put(value)
 A['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(J.astype('<u2').tobytes()),componentType=5123,count=len(J),type='VEC4'))
 prim['indices']=M.put(tri.ravel(),True)

def cloth(M,name):
 if name=='Ravana':
  from mudra import hands
  hands(M,M.j["meshes"][0]["primitives"][0],.142)
  for mesh in M.j['meshes']:mesh['primitives']=[p for p in mesh['primitives'] if M.j['materials'][p['material']]['name'] not in ('Diadem','MalaThread','BraidedBindings','Rudraksha')]
 for nd in M.j['nodes']:
  if nd.get("name")=="WeddingFlowers":
   nd.pop('mesh',None);nd.pop('skin',None)
 for mesh in M.j['meshes']:
  for prim in mesh['primitives']:
   mat=M.j['materials'][prim['material']];typ=mat['name']
   A=prim['attributes'];base=mat.setdefault('pbrMetallicRoughness',{})
   if name=='Ravana':
    pts=M.arr(A['POSITION'])
    x,y,z=pts.T
    u=abs(x)
    if typ in ('Rudraksha','MalaThread'):
     # Retain only the pieces around the arms. A separate double chain
     # fits the gorget and the two new shoulder clasps in the torso frame.
     tri=M.arr(prim['indices']).reshape(-1,3)
     tri=tri[(u[tri]>.2).all(1)]
     prim['indices']=M.put(tri.ravel(),True)
    if typ=='Skin':
     # Increase the deltoid and arm mass, keep the wrist and knuckles fitted.
     w=np.clip((y-1.15)/.21,0.,1.)*np.clip((u-.14)/.124,0,1)*np.clip((.68-u)/.29,0,1)
     pts[:,1]+=(y-1.445)*w*.14
     pts[:,2]+=(z+.010)*w*.14
     trunk=np.clip((.227-u)/.09,0.,1.)*np.clip((y-1.05)/.239,0.,1.)*np.clip((1.617-y)/.092,0,1)
     pts[:,2]+=z*.079*trunk
     pts[:,2]-=.041*bell(y-1.187,.193)*np.clip(z/.164,0.,1.)*np.clip((.248-u)/.064,0,1)
     throat=np.clip((y-1.499)/.081,0,1)*np.clip((.16-u)/.058,0,1)
     pts[:,0]*=1.+.12*throat
     pts[:,1]+=.016*throat
     pts[:,2]*=1.+.066*throat
     base.update(baseColorFactor=[.632,.414,.277,1])
    if typ in ('RoadIndigo','RoadSaffron','RoadJourneyBrocade','Rudraksha','MalaThread'):
     w=np.clip((y-1.03)/.268,0,1)
     pts[:,2]+=z*.092*w
     if typ=='RoadIndigo':
      tri=M.arr(prim['indices']).reshape(-1,3)
      prim['indices']=M.put(tri[(y[tri]<1.042).all(1)].ravel(),True)
     if typ.startswith('Road'):
      base.update(baseColorFactor=[.73,.111,.176,1])
      pts[:,1]-=.12*np.clip((.946-y)/.55,0,1)
    M.set(A['POSITION'],pts)
   if name=='Sita' and typ in ['Skin','Jewelwork','Jewellery']:
    # Shape the base of the neck and the choker on one taper in rest space.
    pts=M.arr(A['POSITION']);x,y,z=pts.T;u=np.abs(x)
    rising=np.clip((y-1.544)/.048,0.,1.)
    rising=rising*rising*(3.-2.*rising)
    throat=rising*np.clip((.098-u)/.031,0.,1.)*np.clip((1.661-y)/.038,0.,1.)
    if typ=='Jewellery':throat*=np.clip((1.605-y)/.021,0.,1.)
    if typ=='Skin':
     # Round the supporting arm as it comes out from under the cuff.
     triceps=np.exp(-np.square((u-.401)/.061))*np.clip((y-1.31)/.078,0,1)
     fore=np.exp(-np.square((u-.494)/.068))*np.clip((y-1.31)/.078,0,1)
     pts[:,1]+=(y-1.46)*(.13*triceps+.048*fore)
     pts[:,2]+=(z+.015)*(.108*triceps+.048*fore)
    pts[:,0]-=x*throat*.094
    pts[:,2]-=(z-.003)*throat*.056
    if typ=='Jewellery':
     # Keep separate fittings rigid over each pearl. The hand, hair and
     # earrings occupy other pieces in the same material.
     high=(y>1.572)&(y<1.623)&(z>-.06)&(u<.082)
     rr=np.hypot(x,z-.004)
     theta=np.degrees(np.arctan2(u,z-.004))
     target=np.interp(theta,[0,15,30,45,60,75,90,105,120,150],[49.3,48.7,48.1,47.5,47.1,46.9,46.7,47.3,48.9,49.1])
     start=np.interp(theta,[0,15,30,45,60,75,90,105,120,150],[56.1,55.6,56.6,58.3,55.6,52.2,52.3,54.9,59.4,59.4])
     mult=(1.+(target-start)*.001/np.maximum(.001,rr))
     pts[high,0]*=mult[high]
     pts[high,2]=.004+(pts[high,2]-.004)*mult[high]
     pts[high,1]+=.0009
    if typ=='Jewelwork':
     pts[:,1]-=.0078*np.clip(z/.066,0,1)
     pts[:,1]+=.00189*np.clip((u-.037)/.015,0.,1.)*np.clip((.073-z)/.039,0.,1.)
     pts[:,0]+=x*.006
     pts[:,2]+=.00276*np.clip((.054-u)/.023,0.,1.)*np.clip(z/.046,0,1)
     terminal=np.clip((.043-u)/.033,0.,1.)*np.clip(z/.052,0.,1.)
     terminal=terminal**2*(3.-2.*terminal)
     pts[:,2]+=(.0054+.0082*np.clip((1.558-y)/.012,0,1))*terminal
     pts[:,1]+=.003*terminal
     # The upper arm bend bones should have no influence over the chain.
     # Fit four continuous weights along the full sweep including the drops.
     theta=np.degrees(np.arctan2(abs(x),z-.015))
     th=[0,15,30,48,64,79,95,109,124,151,180]
     throat=np.interp(theta,th,[.022,.045,.082,.209,.377,.519,.635,.657,.611,.54,.518])
     outer=np.interp(theta,th,[.158,.172,.20,.209,.217,.199,.154,.109,.079,.039,.0])
     split=np.clip((x+.045)/.09,0,1)
     split=split*split*(3.-2.*split)
     J=np.tile(np.array([4,5,7,31],dtype='<u2'),(len(pts),1))
     W=np.stack([1.-throat-outer,throat,outer*split,outer*(1.-split)],1)
     A['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(J.tobytes()),componentType=5123,count=len(J),type='VEC4'))
     A['WEIGHTS_0']=M.put(W)
     pts[:,2]-=.0031*np.clip(z/.079,0,1)
    M.set(A['POSITION'],pts)
   if name=='Lakshmana' and typ in ['SweptHair','KnotBinding']:
    hair=M.arr(A['POSITION'])
    x,y,z=hair.T
    w=np.clip((y-1.795)/.076,0,1)
    hair[:,0]*=1.-.062*w
    hair[:,2]-=.023*w
    hair[:,1]-=.018*w
    if typ=="SweptHair":
     m=bell(y-1.797,.029)*np.clip((z-.027)/.058,0.,1.)
     curl=bell(x+.03,.022)-bell(x-.008,.021)*.48
     hair[:,1]+=m*(.0061*curl-.0041*bell(x-.058,.017)-.0046*bell(x+.06,.012)+.0011*np.sin(x*144.))
     hair[:,2]+=m*(.0033*curl-.0018)
     hair[:,0]-=m*.0027
    M.set(A['POSITION'],hair)
   if name=='Sita' and typ=='ShoulderPearls':
    # The shoulder next to the pallu carries the three strings higher.
    beads=M.arr(A['POSITION'])
    x,y,z=beads.T
    rise=np.clip((y-1.435)/.063,0,1)
    over=np.interp(z,[-.069,-.032,-.004,.035,.088,.129,.153],[0.,.17,.77,1.,1.,.43,0.])
    fall=np.interp(z,[-.069,-.028,.0,.06,.098,.13,.15],[0.,-.004,.004,.007,.006,.003,.0])
    slope=np.clip((np.abs(x)-np.where(x<0.,.090,.103))/.019,-.26,1.)
    beads[:,1]-=rise*(np.where(x<0.,fall*.31+over*.003*slope,over*(.0009+.0018*slope)))
    beads[:,0]-=rise*over*np.sign(x)*.00195
    back=np.clip((-z-.006)/.048,0.,1.)
    beads[:,0]*=1.-.128*back
    beads[:,1]-=.0029*back
    beads[:,2]+=.0058*np.exp(-((y-1.473)/.041)**2)*np.clip((x+.098)/.017,0.,1.)*np.clip(-x/.048,0.,1.)*np.clip((z-.063)/.04,0,1)
    M.set(A['POSITION'],beads)
   if name=='Sita' and typ=='Drape':
    skirt=M.arr(A['POSITION'])
    x,y,z=skirt.T
    flare=np.clip((.778-y)/.72,0,1)
    w=flare*flare*(3.-2.*flare)
    # Let the hem open over the ankle instead of following the knee line.
    skirt[:,0]=x*(1.+.149*w)+.017*w*np.sin(z*15.+y*6.)
    skirt[:,2]=z*(1.+.08*w)
    skirt[:,1]=y+.003*w
    # The long pallu is on a second UV island. Feed the loose end
    # underneath the waist ornament, with a slight raised crease in the silk.
    uv=M.arr(A['TEXCOORD_0'])
    u,v=uv.T
    front=(v>.653)&(u<.141)
    hang=np.clip(1.-u/.141,0.,1.)*front
    ease=hang*hang*(3.-2.*hang)
    height=np.clip((y-.974)/.132,0.,1.)
    # The lower edge approaches the skirt at its tuck.
    h=(.982+.0035*np.cos(19.*v))
    newy=y-ease*np.maximum(y-h,0.)*(1.-.868*np.clip(u/.081,0.,1.))
    rise=np.clip((1.18-y)/.078,0.,1.)*front
    r=(.135+.023*np.clip((1.035-newy)/.076,0.,1.))
    skirt[:,0]=x-.022*ease
    envelope=r*np.sqrt(np.clip(1.-(skirt[:,0]/.178)**2,.06,1.))
    phase=68.*v+5.*u
    skirt[:,2]=z+rise*np.maximum(.0,envelope-z+.00191*np.sin(phase))-.013*ease**10
    skirt[:,1]=newy
    M.set(A['POSITION'],skirt)
   if typ in ('DawnVeil','Jewelwork','ShoulderPearls','Hair','Diadem','Rudraksha') and 'COLOR_0' in A:
    prim['extras']=dict(stage=dict(COLOR_0=A['COLOR_0']))
    packed=M.arr(A['COLOR_0'])
    code=packed[:,0]
    rgb=np.tile(tint('daa555'),(len(code),1))
    if typ in ('ShoulderPearls','Jewelwork','Diadem'):
     rgb[code>.2]=tint('fff4df')
     rgb[code>.46]=tint('bc0b27')
     rgb[code>.63]=tint('047658')
     base.update(baseColorFactor=[1,1,1,1],metallicFactor=.395,roughnessFactor=.283)
    if typ=='DawnVeil':
     uv=M.arr(A['TEXCOORD_0'])
     rgb=tint('b11b2c')*code[:,None]
     border=uv[:,1]<7.5
     rgb[border]=tint('fcd078')
     base.update(baseColorFactor=[1,1,1,1],metallicFactor=.068,roughnessFactor=.467)
    if typ=='Hair':rgb=np.tile([.443,.454,.488],(len(code),1))
    if typ=='Rudraksha':
     rgb=tint('682b12')*(.65+.66*code[:,None])
     rgb[packed[:,1]>.749]=tint('db9946')
     base.update(baseColorFactor=[1,1,1,1],metallicFactor=.13,roughnessFactor=.625)
    A['COLOR_0']=M.put(np.clip(rgb,0,1))
   if name in ('Rama','Lakshmana') and typ=='RoadSaffron':
    from fabric import pleats
    pleats(M,prim,name)
   if typ=='Fletching':
    base.update(baseColorFactor=[.71,.671,.59,1])
   if typ=='Leather':
    base.update(baseColorFactor=[.69,.51,.41,1])
   if typ=='Skin':
    if name in ["Rama","Lakshmana","Ravana","Sita"]:soften(M,prim)
    if 'COLOR_0' in A:prim['extras']=dict(stage=dict(COLOR_0=A.pop('COLOR_0')))
    if 'normalTexture' in mat:mat['normalTexture']['scale']=.23
    base.update(baseColorFactor=[.93,.83,.78,1],roughnessFactor=.67)
   if 'normalTexture' in mat and 'TANGENT' not in A:
    tri=M.arr(prim['indices']).reshape(-1,3)
    A['TANGENT']=M.put(tangents(M.arr(A['POSITION']),norm(M.arr(A['NORMAL'])),M.arr(A['TEXCOORD_0']),tri))
   if typ in ('Jewellery','KnotBinding','ChasedGold','WovenBorder','BraidedBindings','Diadem'):
    base.update(baseColorFactor=[1,.709,.303,1],metallicFactor=.61,roughnessFactor=.32)
def decorate(M,name,frame):
 if name=='Ravana':
  from lanka import lanka
  lanka(M,frame)
 if name=='Sita':
  from padma import padma
  from silhouette import belt,drapery
  from mallika import edging
  drapery(M)
  edging(M,frame)
  padma(M)
  belt(M)
 if name in ["Rama","Lakshmana"]:
  from jewels import princes
  princes(M,name,frame)
 if name=='Rama':
  from dhanush import dhanush
  dhanush(M,name)
 if name=='Lakshmana':
  from steel import sword
  sword(M)
