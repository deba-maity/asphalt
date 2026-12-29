"""Muscle pass for human-proportioned vanaras. Keep the original hand and neck sockets."""
from atelier import *
def sculpt(M,q,ref,indices,weights,tri,power):
 from vayu import bell,ramp
 x,y,z=q.T*1000.;u=abs(x)
 shaft=ramp(y,1302.,1429.)*ramp(u,154.,241.)*(1.-ramp(u,630.,716.))
 upper=bell(u-386,69.)*ramp(y,1328.,1362.)
 deltoid=bell(u-279,72.)*ramp(y,1339.,1409.)
 forearm=bell(u-589,58.)*ramp(y,1321.,1381.)
 front=ramp(z,-36.,88.)
 rear=1.-front
 neck=bell(u-97,59.)*bell(y-1554.,57.)
 trap=bell(u-124,53.)*bell(y-1536.,53.)
 shelf=bell(u-223,42.)*bell(y-1395.,72.)*front
 yscale=(y-1445.)/94.
 zscale=(z-2.)/114.
 # Emphasise the arc of the clavicles and the soft separation at the front of the shoulder.
 Q=q.copy()
 Q[:,0]+=np.tanh(x/21.)*(1.6*trap+4.7*deltoid+4.6*neck+8.*shelf)*.001*power
 Q[:,1]+=(neck*6.3-6.4*trap+deltoid*(3.+4.*yscale)+upper*(9.6*yscale+1.37)+forearm*5.7*yscale+.9*shelf)*.001*power
 Q[:,2]+=(.0096*deltoid*zscale+.0126*upper*zscale+.0069*forearm*zscale-.0057*shelf)*power
 # The old skin contains hard edges where the surface splits at a tangent or UV discontinuity.
 # Unite coincident vertices for relaxation and return to the original indexing after smoothing.
 seed,alias=np.unique(np.round(q*100000.).astype(int),axis=0,return_inverse=True)
 alias=alias.ravel()
 knots=alias[tri]
 edges=np.concatenate([knots[:,[0,1]],knots[:,[1,2]],knots[:,[2,0]]])
 to,src=edges.T
 n=len(seed)
 count=np.maximum(1.,np.bincount(to,minlength=n))
 copies=np.maximum(1.,np.bincount(alias,minlength=n))
 def merge(v):
  return np.column_stack([np.bincount(alias,weights=col,minlength=n)/copies for col in v.T])
 def lap(v):
  return np.column_stack([np.bincount(to,weights=col[src],minlength=n)/count for col in v.T])-v
 v=merge(Q)
 remesh=ramp(y,987,1141)*(1.-ramp(y,1577,1620))*(1.-ramp(u,634.,728.))
 mask=merge((.44*remesh+.2*shaft)[:,None])
 for _ in range(12):
  delta=lap(v)
  v+=delta*mask
  v-=lap(v)*mask*.262
 Q=v[alias]
 # Blend the influence of the deltoid over the clavicle curve. Do not let the neck pull
 # the outside of the shoulder or the hand controls drag skin across the chest.
 x,y,z=Q.T*1000;u=abs(x)
 area=ramp(u,64,160)*(1.-ramp(u,334,425))*ramp(y,1302,1385)
 sk=M.j['skins'][0]
 lookup={M.j['nodes'][v]['name']:k for k,v in enumerate(sk['joints'])}
 bones=np.zeros((len(q),len(sk['joints'])))
 np.add.at(bones,(np.arange(len(q))[:,None],indices),weights)
 for s,side in ((1,'l'),(-1,'r')):
  zone=(x*s>0)&(area>0)
  use=np.where(zone)[0]
  U,Y,Z=u[zone],y[zone],z[zone]
  top=ramp(Y,1433.,1533.)
  ph=ramp(U,164.+17.*top,312.+16.*top)
  cap=1.-ph
  clav=ramp(U,69.,189.)*(.53+.42*top)
  segment=bones[zone]*(1.-area[zone,None])
  alpha=area[zone]
  segment[:,lookup['upperarm_'+side]]+=ph*alpha
  segment[:,lookup['clavicle_'+side]]+=cap*clav*alpha
  segment[:,lookup['spine_03']]+=cap*(1.-clav)*alpha
  bones[use]=segment
 ids=np.argsort(-bones,axis=1)[:,:4]
 weights=np.take_along_axis(bones,ids,axis=1)
 weights/=np.maximum(1.e-9,weights.sum(1,keepdims=True))
 return Q,ids,weights

def olecranon(M,pr,compact=False):
 def ramp(x,lo,hi):
  s=np.clip((x-lo)/(hi-lo),0.,1.)
  return s*s*(3.-2.*s)
 sk=M.j['skins'][0]
 parent=sk['joints']
 bind=M.arr(sk['inverseBindMatrices']).copy()
 d=pr['attributes'];p=M.arr(d['POSITION']);x,y,z=p.T
 J=M.arr(d['JOINTS_0']).copy()
 W=M.arr(d['WEIGHTS_0']).copy()
 for sign,side in ((1,'l'),(-1,'r')):
  lower='lowerarm_'+side;upper='upperarm_'+side
  n=M.nameid(lower)
  position=parent.index(n)
  data=M.j['nodes'][n]
  bend_index=next((j for j,k in enumerate(parent) if M.j['nodes'][k]['name']=='Bend_'+lower),len(parent))
  child=parent[bend_index] if bend_index<len(parent) else M.node('Bend_'+lower,None,M.nameid(upper),translation=data['translation'],rotation=data['rotation'])
  u=x*sign
  edge=np.flatnonzero((u>.372)&(u<.645)&(y>1.25))
  unit=np.linalg.inv(bind[position].reshape(4,4).T)
  pivot=sign*unit[0,3]
  pad=u[edge]-pivot
  # A lighter bare arm has less padding to hide the elbow's early bend.
  f=ramp(pad,-.067,.021) if compact else ramp(pad,-.097,.032)
  top=ramp(pad,-.021,.073) if compact else ramp(pad,-.026,.082)
  mid=(1.-f)*top+f*(1.-top)
  A=1.-ramp(abs(pad),.09,.119)
  v=np.stack([(1.-f)*(1.-top),mid,f*top],1)
  idx=[parent.index(M.nameid(upper)),bend_index,position]
  J[edge,:3]=idx;J[edge,3]=0
  W[edge,:3]=v;W[edge,3]=0
  if bend_index==len(parent):
   parent.append(child)
   bind=np.vstack([bind,bind[position]])
  # Don't transfer the full axial twist of the biceps into the deltoid.
  # A separate helper lifts the arm while preserving the shoulder volume.
  roll=M.nameid(upper)
  pivot_data=M.j['nodes'][roll]
  support=M.node('Mantle_'+upper,None,M.nameid('clavicle_'+side),translation=pivot_data['translation'],rotation=pivot_data['rotation'])
  clav=parent.index(M.nameid('clavicle_'+side))
  zone=np.flatnonzero((u>.135)&(u<.391)&(y>1.279))
  U,Y,Z=u[zone],y[zone],z[zone]
  top=ramp(Y,1.4,1.527)
  share=ramp(U,.137,.181)
  shoulder=ramp(U,.161+.033*top,.304+.015*top)
  rotate=ramp(U,.279,.391)
  shoulder+=.15*ramp(Z,.04,.145)*shoulder*(1.-shoulder)
  clavicle=ramp(U,.069,.189)*(.53+.42*top)
  # Dissolve into the existing rib-cage weights on the underside. A hard
  # switch here pulled the latissimus forward by four centimetres on a turn.
  alpha=share*ramp(Y,1.282,1.379)
  new=np.stack([(1.-shoulder)*(1.-clavicle),(1.-shoulder)*clavicle,shoulder*(1.-rotate),shoulder*rotate],1)
  indices=np.array([parent.index(M.nameid('spine_03')),clav,len(parent),parent.index(roll)])
  full=np.zeros((len(zone),len(parent)+1))
  np.add.at(full,(np.arange(len(zone))[:,None],J[zone]),W[zone]*(1.-alpha)[:,None])
  full[:,indices]+=new*alpha[:,None]
  order=np.argsort(-full,axis=1)[:,:4]
  active=np.take_along_axis(full,order,axis=1)
  J[zone]=order
  W[zone]=active/active.sum(1,keepdims=True)
  parent.append(support)
  bind=np.vstack([bind,bind[parent.index(roll)]])
 M.set(d['JOINTS_0'],J);M.set(d['WEIGHTS_0'],W)
 sk['inverseBindMatrices']=add(M.j['accessors'],dict(bufferView=M.block(bind.astype('<f4').tobytes()),componentType=5126,count=len(bind),type='MAT4'))
