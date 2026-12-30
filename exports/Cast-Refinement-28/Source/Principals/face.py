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
  # A quiet gaze. Keep the lid, moving cornea and lashes in one field.
  socket=region(29.,92.,23.,16.)
  nostril=region(12.,55.,6.,6.)
  root=region(3.,81.,8.,21.)
  tip=region(0.,61.,10.,10.)
  line=region(23.,36.,11.,10.)
  smile=region(17.,34.,24.,12.)
  philtrum=region(5.,45.,3.4,7.1)
  dx=s*(-1.35*jaw+1.73*cheek+1.34*region(11,34,19,16)-.55*nostril-.83*socket)
  dx-=x*.109*nose
  dx+=s*.093*(u-27)*socket
  dy=.079*(u-29.)*brow+1.024*chin+.34*lip+.6*cheek+1.6*nose+.084*(y-92)*socket
  dy+=.479*line-.117*(y-33.)*smile-.39*tip+1.5*region(42.,21.,25.,15.)
  dz=1.34*brow+1.76*cheek+1.19*chin-3.55*nose-.785*socket+.91*nostril+.47*tip
  dz+=.52*region(29.,81.,21.,7.)-.66*region(28.,85.,18.,3.1)+1.09*region(24,51,18,16)
  dz+=.882*root-3.31*region(6,32,24,14)+.69*philtrum
  dz-=1.28*region(43.,43.,16.,19.)+1.19*region(21.,38.,13.,14.)
  dz+=.196*region(36,67,23,14)-1.051*region(24.,32.,11.,7.)-1.24*region(1.,18.,17.,4.)
  dx+=s*(-2.69*region(15.,56.,7.,8.)-2.68*region(21.,34.,11.,10.)+1.34*region(42.,18.,19.,24.))
  dy+=.87*region(4.,57.,12.,9.)-1.28*region(18.,36.,13.,10.)+1.14*region(15.,108.,16.,10.)
  dy+=.64*region(27.,32.,8.,7.)+.296*region(29.,95.,16.,12.)
  dz+=1.51*region(16.,95.,11.,10.)+.96*region(33.,38.,16.,29.)+.84*region(25.,65.,18.,15.)
  dz-=1.78*region(21.,33.,9.,7.)+1.66*region(3.,57.,9.,11.)+1.26*region(13.,106.,18.,7.)
  # Soften the long nasal bridge where the inner brow meets the lid.
  dy+=1.413*region(1.,66.,12.,17.)+.786*region(16.,88.,9.,11.)-1.021*region(39.,109.,21.,8.)
  dx-=x*(.063*region(12.,59.,10.,12.)+.024*region(26.,113.,24.,12.))
  dz+=1.24*region(10.,89.,9.,16.)+.736*region(31.,46.,11.,21.)-1.047*region(4.,67.,9.,17.)
  dx-=s*1.83*region(47.,10.,18.,17.)
  dz+=.89*region(25.,29.,14.,11.)-.762*region(13.,108.,17.,8.)
  dy+=.947*region(23.,34.,9.,8.)+.614*region(36.,66.,26.,18.)
 elif name=='Lakshmana':
  dx=s*(-2.65*jaw+.75*cheek+1.74*region(30,52,22,19))-x*.094*nose
  dy=.12*(u-26)*brow+1.37*chin+1.34*lip+1.24*nose+.06*(y-93)*region(31,94,21,12)
  dz=1.16*brow+.87*cheek+2.18*chin-1.5*nose+1.88*region(26,53,15,15)+1.45*region(27,82,16,6)-.61*region(26,85,16,4)
  dx-=x*.082*region(11,57,10,10)+s*1.184*region(18,34,17,9)
  dy+=1.614*region(6,62,16,12)-1.49*region(16,38,18,10)+.675*region(28,94,19,15)
  dy-=1.783*region(41,112,12,11)
  dz+=1.22*region(13,92,10,11)-2.22*region(2,65,10,17)+.841*region(19,60,13,13)
  dz-=1.524*region(14.,35.,22.,13.)
  dx+=s*(1.35*jaw-.831*region(37.,54.,21.,24.))
  dy-=1.16*chin+.069*(y-34.)*lip+.975*region(21.,109.,21.,13.)
  dz+=1.23*brow+1.072*chin+.892*nose+.87*region(22.,84.,7.,5.)
  dx-=.099*x*region(9.,56.,12.,13.)+1.211*s*region(41.,18.,22.,17.)
  dx+=s*1.21*region(24.,34.,13.,9.)+.067*s*(u-29.)*region(29.,94.,22.,16.)
  dy+=1.624*region(16.,35.,17.,12.)+1.1*region(28.,37.,10.,8.)+1.24*chin+.711*region(48.,55.,23.,16.)
  dz-=1.82*region(7.,57.,16.,17.)+.63*region(27.,34.,12.,8.)-.746*region(35.,74.,18.,15.)
 elif name=='Ravana':
  dx=s*(6.67*jaw+3.21*cheek)+x*.081*nose
  dy=.096*(u-28)*brow-2.66*chin-.9*lip+.153*(y-91)*region(31,91,22,12)
  dz=3.58*brow+2.43*cheek+3.7*chin+1.74*nose
  # Keep the brow heavy and the gaze level. The orbit and lids move in
  # one field, with the cheek and beard line held still underneath.
  arch=np.clip((y-78.)/12.,0.,1.)
  arch=arch*arch*(3.-2.*arch)
  socket=region(31.,91.,22.,13.)
  inner=region(16.,108.,16.,10.)
  lid=region(33.,83.,20.,5.)
  corner=region(49.,95.,13.,7.)
  dx-=arch*s*1.355*inner
  dy+=arch*(-.143*(y-91.)*socket-1.76*inner+.816*corner+.38*s*brow+.36*lid)
  dz+=arch*(2.332*inner+1.679*lid-1.21*socket-.52*region(26.,88.,16.,2.)
            +1.21*region(5.,88.,13.,18.))
 else:
  dx=s*(-1.31*jaw+.91*cheek)-x*.027*nose-.062*x*region(13,35,19,12)
  dy=.076*(u-25)*brow+1.07*lip-.27*chin-.043*(y-94)*region(30,94,23,14)-.387*region(16,113,14,8)+.053*(u-28)*region(32,94,21,14)
  dz=.63*cheek+.478*chin-.79*nose-.393*region(3,34,31,15)+.436*region(28,82,19,7)
  # Sita. Shape the orbit, the nose and the mobile mouth as continuous
  # fields. The lid rim, lashes, eye and pearl pins share the deformation.
  socket=region(30.,95.,22.,14.)
  lid=region(32.,100.,23.,7.)
  line=region(25.,35.,10.,8.)
  vermilion=region(9.,34.,21.,12.)
  ala=region(12.,56.,7.5,7.)
  temple=region(58.,79.,20.,23.)
  dx+=s*(1.019*temple-1.65*jaw+.37*region(35.,60.,22.,19.))
  dx+=s*(.113*(u-30.)*socket-.42*socket-.9*ala-.69*region(13.,74.,10.,17.))
  dx+=s*(1.87*region(16.,34.,13.,10.)-.384*line-.72*region(14.,110.,19.,16.))
  dy+=.056*(y-94.)*socket-.031*(u-30.)*socket+.283*lid-.254*region(16.,92.,11.,7.)
  dy+=.037*(u-31.)*brow-.566*region(16.,111.,16.,8.)+.91*region(35.,111.,11.,9.)
  dy+=.83*region(3.,61.,13.,10.)+.48*ala+1.18*cheek+.793*jaw
  dy+=-.127*(y-33.)*vermilion-.71*line+.427*region(8.,39.,6.,4.)+.664*region(37.,43.,17.,19.)
  dz+=1.77*region(28.,71.,29.,17.)-.74*socket+.77*region(29.,81.,20.,5.)
  dz+=.83*region(7.,79.,9.,17.)-1.31*region(0.,64.,11.,10.)-1.13*ala
  dz+=.49*region(9.,46.,9.,9.)-.88*region(18.,39.,12.,13.)-.844*line
  dz-=.744*region(4.,19.,19.,6.)+1.09*region(39.,33.,22.,16.)
  dz+=1.027*region(13.,14.,22.,11.)+.67*region(47.,51.,22.,21.)
  # The frontal and three-quarter fitting. Match the arc of the jaw
  # through a small turn while softening the high edge of the cheek.
  def fall(a,b):
   t=np.clip((a-b[0])/(b[1]-b[0]),0,1)
   return t*t*(3.-2.*t)
  ridge=fall(z,(22,84))*fall(y,(-15,7))
  def arc(x,y0,w,h):return bell(u-x,w)*bell(y-y0,h)*ridge
  j=arc(48,30,28,27);c=arc(7,4,29,18)
  bone=arc(37,72,21,16);full=arc(38,57,29,28)
  n=arc(12,57,8,10);tip=arc(3,63,16,19);wing=arc(14,60,9,12)
  temple=arc(55,76,24,23);bridge=arc(1,80,10,22)
  outer=arc(25,36,11,11);smile=arc(5,34,34,16)
  eye=arc(29,94,20,12);arch=arc(35,115,22,10)
  sign=np.sign(x)*fall(u,(0.,12.))
  dx+=sign*(.55*(.046*(u-29.)*eye-1.4*n-1.8*outer-.64*temple)+1.04*(3.62*j+.92*c-2.31*bone-1.01*full)+.85*(2.47*outer+1.02*smile)+.84*(-1.1*temple+.6*eye+.77*arch))
  dy+=.55*(.38*arch+1.31*tip-.43*wing-.81*outer+.43*bone)+1.04*(1.07*bone-.36*c+1.27*n)+.85*(1.42*outer-.9*smile-.201*(y-34.)*smile)+.84*(1.61*arch-.041*(u-31.)*eye+.034*(y-94.)*eye)
  dz+=.55*(.94*j-1.25*wing-.97*bridge-1.72*tip-.47*smile)+1.04*(-1.863*full+1.87*c-1.24*temple)+.85*(-1.8*smile+.8*outer)+.84*(.76*eye+1.02*arch)
 blend=np.clip((y+11)/10.,0.,1.) if name in ('Rama','Lakshmana') else np.ones_like(y)
 pos=q+np.stack((dx,dy,dz),1)*.001*blend[:,None]
 if name in ('Rama','Lakshmana'):
  if src.name=='Principals':from surya import prince
  else:from Principals.surya import prince
  pos=prince(pos,name)
 return pos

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
 amount[counts==1]=0
 mid=(p[i]+p[j])*.5+offset*.109*amount[:,None]
 out=np.vstack([p,mid])
 normed=np.vstack([n,norm(n[i]+n[j])])
 for k,arr in fields.items():fields[k]=np.vstack([arr,.5*(arr[i]+arr[j])])
 return out,normed,index

def expression_delta(M,field,entries):
 # glTF sparse attributes store only the part of the face affected by
 # a control. A hundred controls do not need a hundred copies of the skull.
 a=np.asarray(entries,dtype='<f4')
 keep=np.nonzero(np.any(abs(a)>(1.e-8 if field=='POSITION' else 1.e-6),axis=1))[0]
 if len(keep)>.75*len(a) or len(a)>65535:return M.put(a)
 if not len(keep):keep=np.array([0],dtype=int)
 data=a[keep]
 sparse=dict(count=len(keep),indices=dict(bufferView=M.block(keep.astype('<u2').tobytes()),componentType=5123),values=dict(bufferView=M.block(data.tobytes())))
 value=dict(componentType=5126,count=len(a),type='VEC3',sparse=sparse)
 if field=='POSITION':
  value['min']=np.minimum(data.min(0),0.).tolist()
  value['max']=np.maximum(data.max(0),0.).tolist()
 return add(M.j['accessors'],value)

def expression(M,name,frame,profile=None):
 surface=profile or study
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
 pos=surface(q,name)
 n=norm(pull(A["NORMAL"]))
 # Inverse transpose of the continuous sculpt, preserving painted seams.
 jac=np.stack([(surface(q+ax*.00005,name)-surface(q-ax*.00005,name))/.0001 for ax in np.eye(3)],1)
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
 if name in FACES:
  attributes={i:pull(i)for target in inp['targets']for i in target.values()}
  attributes.update(uv=uv,attrs=attrs,cols=cols)
  if name in ('Rama','Lakshmana'):
   if src.name=='Principals':from surya import firepolish
   else:from Principals.surya import firepolish
   pos,n=firepolish(pos,n,uv,tri)
  if name in ('Rama','Lakshmana','Sita','Ravana'):
   for target in inp['targets']:
    if 'POSITION' in target:
     v=target['POSITION']
     # For large mobile edges (blink, lip seal and jaw openings) integrate
     # the whole arc, since the local tangent frame at rest overstates travel.
     if name in ('Sita','Ravana') and np.abs(attributes[v]).max()>.0036:
      selection=np.any(attributes[v]!=0.,axis=1)
      end=q[selection]+attributes[v][selection]
      attributes[v][selection]=surface(end,name)-pos[selection]
      if 'NORMAL' in target:
       d=target['NORMAL']
       tn=norm(pull(A['NORMAL'])[selection]+attributes[d][selection])
       ej=np.stack([(surface(end+ax*.00005,name)-surface(end-ax*.00005,name))/.0001 for ax in np.eye(3)],1)
       attributes[d][selection]=norm(np.linalg.solve(ej,tn[:,:,None])[:,:,0])-n[selection]
     else:attributes[v]=((attributes[v][:,None,:]@jac)[:,0]).astype(np.float32)
  for level in range(2 if name=='Ravana' else 1):pos,n,tri=split_surface(pos,n,tri,attributes)
  uv,attrs,cols=attributes['uv'],attributes['attrs'],attributes['cols']
  iris=(abs(uv[:,0]-.26355)<.05641)&(abs(uv[:,1]-.9324)<.05725)
  ocular=iris[tri].all(axis=1)
  pull=lambda i:attributes[i]
 prims=[]
 for orb,group in enumerate([tri[~ocular],tri[ocular]]):
  if not len(group):continue
  if name=='Sita' and not orb:
   # Remove the old moving wire, including all subdivided descendants.
   group=group[~(np.abs(uv[group,0]+.735)<.015).any(1)]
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
   if src.name=='Principals':
    from nath import hoop
   else:
    from Principals.nath import hoop
   anchor=np.argmin(np.where(uv[:,0]>=0.,np.linalg.norm(pos-[.0094,.062,.111],axis=1),np.inf))
   beads=hoop(M) if getattr(M,'edition','') not in ('SitaForest','FalseSita') else {}
   for code,sets in beads.items():
    loc,direction,cells=zip(*sets)
    offsets=np.cumsum([0]+[len(t)for t in loc[:-1]])
    po=np.vstack(loc);no=np.vstack(direction);tr=np.vstack([f+k for f,k in zip(cells,offsets)])
    ind=np.r_[ind.ravel(),tr.ravel()+len(p_xyz)]
    p_xyz=np.vstack([p_xyz,po]);p_n=np.vstack([p_n,no])
    charts=np.vstack([charts,np.tile([-.876,float(code)],(len(po),1))])
    standard=np.vstack([standard,np.tile([.472,.299],(len(po),1))])
    p_col=np.vstack([p_col,np.tile(([1.,.716,.25],[1.,1.,1.],[.61,.007,.016])[code],(len(po),1))])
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
    layers[key]=expression_delta(M,key,values)
   part['targets'].append(layers)
  prims.append(part)
 if name=='Ravana':
  from defiance import sculpt
  sculpt(M,prims)
  mesh['extras']['targetNames'].extend(['WrySmile','JawTension'])
 idx=M.node("Portrait",prims,frame)
 M.j['meshes'][-1]['extras']=mesh['extras']
 return idx
