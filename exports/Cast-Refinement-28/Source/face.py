from atelier import *

FACES={
 'Rama':('road-rama-v2-head','road-rama-v2-face','portrait-skin-normal','amber'),
 'Sita':('sita-v2-portrait','sita-v2-pigment','sita-normal','ebony'),
 'Lakshmana':('lakshmana-portrait','lakshmana-pigment','portrait-skin-normal','ebony'),
 'Ravana':('ravana-head','ravana-face','ravana-normal','copper')}
def bell(x,width):return np.exp(-np.square(x/width))

def study(q,name):
 x,y,z=(q*1000).T;u=np.abs(x);s=np.tanh(x/25)
 front=np.clip((z-26)/56,0,1)
 def region(U,Y,W,H):return bell(u-U,W)*bell(y-Y,H)*front
 brow,cheek,jaw,nose,chin,lip=region(32,110,26,10),region(41,67,25,21),region(48,19,25,32),region(0,61,17,19),region(0,3,29,19),region(17,33,10,9)
 if name=='Rama':
  # Raised cheek support, compact bridge and an angled supraorbital rim.
  socket=region(29,92,24,13)
  dx=s*(-.763*jaw+1.31*cheek+.765*region(16,28,16,13))-x*.168*nose
  dy=.128*(u-34)*brow-.29*chin+.684*lip+.238*lip*np.sign(x)+1.136*cheek+2.541*nose+.118*(y-93)*socket
  dz=2.13*brow+1.67*cheek+1.87*chin-4.91*nose-.49*socket
  dz+=1.77*region(29,80,19,5.8)-1.31*region(29,85,17,3.1)+1.09*region(24,51,18,16)
  dz+=.67*region(1,71,5,18)-2.09*region(6,32,19,14)
  # Lower the inflated centre of the top lip slightly and let the corners
  # sit higher than its first arch. Ease the cheek into a firmer jawline.
  dy+=2.38*region(28,33.5,9.6,12.6)-.090*(y-33.5)*region(12,35.,19.,14.)
  dz-=1.02*region(42,43.,12.,15.)+.62*region(14,41,13,11)
  dz+=.785*region(36,67,23,14)
 elif name=='Lakshmana':
  dx=s*(-2.65*jaw+.75*cheek+1.74*region(30,52,22,19))-x*.094*nose
  dy=.12*(u-26)*brow+1.37*chin+1.34*lip+1.24*nose+.06*(y-93)*region(31,94,21,12)
  dz=1.16*brow+.87*cheek+2.18*chin-1.5*nose+1.88*region(26,53,15,15)+1.45*region(27,82,16,6)-.61*region(26,85,16,4)
 elif name=='Ravana':
  dx=s*(6.67*jaw+3.21*cheek)+x*.081*nose
  dy=.096*(u-28)*brow-2.66*chin-.9*lip+.153*(y-91)*region(31,91,22,12)
  dz=3.58*brow+2.43*cheek+3.7*chin+1.74*nose
 else:
  dx=s*(-1.31*jaw+.91*cheek)-x*.027*nose-.062*x*region(13,35,19,12)
  dy=.076*(u-25)*brow+1.07*lip-.27*chin-.043*(y-94)*region(30,94,23,14)-.387*region(16,113,14,8)+.053*(u-28)*region(32,94,21,14)
  dz=.63*cheek+.478*chin-.79*nose-.393*region(3,34,31,15)+.436*region(28,82,19,7)
 blend=np.clip((y+11)/10.,0.,1.) if name in ('Rama','Lakshmana') else np.ones_like(y)
 return q+np.stack((dx,dy,dz),1)*.001*blend[:,None]

def tangents(q,n,uv,tri):
 p=q[tri];t=uv[tri]
 d,e=p[:,1]-p[:,0],p[:,2]-p[:,0]
 f,g=t[:,1]-t[:,0],t[:,2]-t[:,0]
 r=f[:,0]*g[:,1]-f[:,1]*g[:,0]
 v=norm(d*g[:,1:2]-e*f[:,1:2])*np.sign(r[:,None])
 b=norm(e*f[:,:1]-d*g[:,:1])*np.sign(r[:,None])
 tan=np.zeros_like(q);other=tan.copy()
 for k in range(3):
  np.add.at(tan,tri[:,k],v);np.add.at(other,tri[:,k],b)
 tan-=n*np.sum(n*tan,1,keepdims=True)
 bad=np.linalg.norm(tan,axis=1)<.001
 tan[bad]=np.cross(n[bad],np.eye(3)[np.argmin(abs(n[bad]),axis=1)])
 side=np.where((np.cross(n,tan)*other).sum(1)>=0,1.,-1.)
 return np.column_stack([norm(tan),side])

def split_surface(p,n,tri,fields):
 # Place each new midpoint on an arc tangent to the source normals.
 # Preserve the UV seam and evaluate every expression on the same new edges.
 edge=np.stack([tri,tri[:,[1,2,0]]],axis=2).reshape(-1,2)
 links,order,counts=np.unique(np.sort(edge,axis=1),axis=0,return_inverse=True,return_counts=True)
 i,j=links.T
 a,b,c=tri.T;u,v,w=(order.reshape(-1,3)+len(p)).T
 index=np.vstack([np.stack(t,1) for t in [(a,u,w),(b,v,u),(c,w,v),(u,v,w)]])
 seg=p[j]-p[i]
 offset=n[j]*(n[j]*seg).sum(1)[:,None]-n[i]*(n[i]*seg).sum(1)[:,None]
 # No smoothing at sharp chart folds or along the edge of the open throat.
 amount=np.minimum(1.,.41+.59*np.clip(((p[i,1]+p[j,1])*.5)/.08,0,1))
 amount*=np.clip((n[i]*n[j]).sum(1)*1.8,0,1)
 # Open edges include the separate head joint and UV boundaries. Keep
 # them exactly collinear with the corresponding neighbouring surface.
 if p[:,1].max()>1.:amount[counts==1]=0
 mid=(p[i]+p[j])*.5+offset*.109*amount[:,None]
 out=np.vstack([p,mid])
 normed=np.vstack([n,norm(n[i]+n[j])])
 for k,arr in fields.items():fields[k]=np.vstack([arr,.5*(arr[i]+arr[j])])
 return out,normed,index

def expression(M,name,frame):
 folder=actor if name=='Ravana' else a
 sculpt,pigment,relief,eye=FACES[name]
 j,raw=gl(folder/(sculpt+'.glb'))
 mesh=j['meshes'][0];inp=mesh['primitives'][0];A=inp['attributes']
 pull=lambda i:get(j,raw,i).copy()
 q=pull(A['POSITION'])
 if name=='Ravana':
  # Male neck socket. The supplied head ends in a narrow open cone.
  # Spread the nape into the torso and tuck the back hairline inside the mane.
  w=np.clip((-.004-q[:,1])/.052,0.,1.)
  w=w*w*(3.-2.*w)
  q[:,0]*=1.+w*.799
  q[:,2]+=w*(.003+.615*q[:,2])
  q[:,2]+=np.clip((-.04-q[:,2])/.045,0,1)*.046*np.clip((.057-q[:,1])/.11,0.,1.)
 pos=study(q,name)
 n=norm(pull(A["NORMAL"]))
 # Inverse transpose of the continuous sculpt, preserving painted seams.
 jac=np.stack([(study(q+ax*.00005,name)-study(q-ax*.00005,name))/.0001 for ax in np.eye(3)],1)
 n=norm(np.linalg.solve(jac,n[:,:,None])[:,:,0])
 uv=pull(A['TEXCOORD_0'])
 tri=pull(inp['indices']).reshape(-1,3)
 tex=M.material("Expression",[1,1,1],.0,.56,folder/(pigment+'.webp'))
 M.j['materials'][tex]['normalTexture']=dict(index=M.texture(actor/(relief+'.webp')),scale=.22)
 globe=M.material("Cornea",[1,1,1],.03,.21,fit/('iris-'+eye+'.webp'))
 attrs=pull(A['COLOR_0']) if 'COLOR_0' in A else np.ones((len(pos),4))
 cols=np.ones((len(pos),3))
 x=uv[:,0]
 cols[x<0]=[.024,.012,.011]
 cols[(x<-.40)&(x>-.61)]=[.52,.33,.28]
 cols[(x<-.61)&(x>-.90)]=[1.,.72,.24]
 cols[(x<-.90)&(x>-1.72)]=[1.,.98,.89]
 cols[x<-1.72]=[.31,.04,.05]
 iris=(abs(uv[:,0]-.26355)<.05641)&(abs(uv[:,1]-.9324)<.05725)
 ocular=iris[tri].all(axis=1)
 if name=="Ravana":
  attributes={i:pull(i)for target in inp['targets']for i in target.values()}
  attributes.update(uv=uv,attrs=attrs,cols=cols)
  for level in range(2):pos,n,tri=split_surface(pos,n,tri,attributes)
  uv,attrs,cols=attributes['uv'],attributes['attrs'],attributes['cols']
  iris=(abs(uv[:,0]-.26355)<.05641)&(abs(uv[:,1]-.9324)<.05725)
  ocular=iris[tri].all(axis=1)
  pull=lambda i:attributes[i]
 prims=[]
 for orb,group in enumerate([tri[~ocular],tri[ocular]]):
  if not len(group):continue
  ids,ind=np.unique(group.ravel(),return_inverse=True)
  standard=uv[ids].copy()
  if orb:standard=(standard-[.26355,.9324])/[.116,.118]+[.5,.5]
  else:standard[standard[:,0]<0]=[.46,.285]
  # Nacre in the nose ring shares the nearest moving socket. Every
  # expression has matching deltas, so the five pearls cannot lag the face.
  charts=uv[ids].copy()
  chart_col=attrs[ids].copy()
  p_xyz=pos[ids]
  p_n=n[ids]
  p_col=cols[ids]
  original_ids=ids.copy()
  if name=='Sita' and not orb:
   bed=np.array([[23.071,57.713,121.411],[22.956,53.386,121.388],[19.865,48.148,120.107],[16.144,45.859,118.539],[11.89,45.437,116.733]])*.001
   mask=(uv[:,0]<-.70)&(uv[:,0]>-.81)&(uv[:,1]>.56)
   for k,center in enumerate(bed):
    anchor=np.argmin(np.where(mask,np.linalg.norm(q-center,axis=1),np.inf))
    g=Metalwork(M)
    g.oval(0,center,.00126 if k==4 else .00159,12,8)
    po,no,tr=g.geometry[0][0]
    ind=np.r_[ind.ravel(),tr.ravel()+len(p_xyz)]
    p_xyz=np.vstack([p_xyz,po])
    p_n=np.vstack([p_n,no])
    charts=np.vstack([charts,np.tile([-.827,1.],(len(po),1))])
    standard=np.vstack([standard,np.tile([.472,.299],(len(po),1))])
    p_col=np.vstack([p_col,np.ones((len(po),3))])
    chart_col=np.vstack([chart_col,np.ones((len(po),4))])
    ids=np.r_[ids,np.full(len(po),anchor,int)]
  part=M.primitive(p_xyz,p_n,ind,globe if orb else tex,p_col)
  part['attributes'].update(TEXCOORD_0=M.put(standard),TANGENT=M.put(tangents(p_xyz,p_n,standard,ind.reshape(-1,3))))
  part['extras']=dict(stage=dict(COLOR_0=M.put(chart_col),TEXCOORD_0=M.put(charts)))
  part['targets']=[]
  for target in inp['targets']:
   layers={}
   for key,i in target.items():
    values=pull(i)[ids].copy()
    if key!='POSITION':values[len(original_ids):]=.0
    layers[key]=M.put(values)
   part['targets'].append(layers)
  prims.append(part)
 idx=M.node("Portrait",prims,frame)
 M.j['meshes'][-1]['extras']=mesh['extras']
 return idx
