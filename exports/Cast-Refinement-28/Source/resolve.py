"""Hanuman lifts his gaze before his hand rises. Lids, jaw and the release follow."""
from vayu import *
def performance(M):
 mesh=next(me for me in M.j['meshes'] if me['name']=='Hanuman expression mesh')
 names=mesh['extras']['targetNames']
 for ch in M.motion['channels']:
  if ch['target']['path']!='weights':continue
  sampler=M.motion['samplers'][ch['sampler']]
  keys=M.arr(sampler['input']).ravel()
  old=M.arr(sampler['output']).reshape(len(keys),-1)
  period=keys[-1]
  # The sparse original curve skipped one blink. Sample each closure and
  # recovery explicitly while preserving any unrelated expression channels.
  t=np.unique(np.r_[np.linspace(0.,period,81),keys,1.018,3.982].astype('<f4'))
  out=np.stack([np.interp(t,keys,v) for v in old.T],1)
  def cycle(lead):
   return .5-.5*np.cos(2*pi*(t+lead)/period)
  def setkey(key,values):
   out[:,names.index(key)]=np.clip(values,0.,1.)
  # A short visual lead, followed by a breath, a half-smile and the release.
  aware=cycle(.492)
  lift=cycle(.106)
  hold=cycle(-.089)
  breathe=cycle(.731)
  setkey('Focus',.37-.231*aware)
  setkey('Steady',.387-.34*aware)
  setkey('Notice',.142+.154*aware)
  setkey('Welcome',.025+.191*hold)
  setkey('Smile',.03+.057*hold)
  setkey('Breath',.014+.113*breathe**2)
  setkey('browInnerUp',.031+.148*lift)
  setkey('browOuterUpRight',.063+.094*aware)
  blink=np.exp(-((t-1.018)/.061)**2)+.968*np.exp(-((t-3.982)/.074)**2)
  setkey('eyeWideLeft',(.018+.038*aware)*(1.-blink))
  setkey('eyeWideRight',(.017+.038*aware)*(1.-blink))
  setkey('Squint',(.084+.041*hold)*(1.-blink))
  setkey('eyeSquintLeft',.064*hold*(1.-blink))
  setkey('eyeSquintRight',.053*hold*(1.-blink))
  setkey('cheekSquintLeft',.009+.093*hold)
  setkey('cheekSquintRight',.01+.076*hold)
  setkey('mouthClose',.018*hold)
  setkey('LookUp',.021+.081*aware)
  drift=.16-.281*aware+.044*np.sin(t*2*pi*3/period)
  setkey('LookLeft',drift)
  setkey('LookRight',-drift)
  setkey('Blink',blink)
  setkey('eyeBlinkLeft',.091*blink)
  setkey('eyeBlinkRight',.063*blink)
  out[-1]=out[0]
  sampler['input']=M.put(t)
  sampler['output']=M.put(out.ravel())
def forehead(M,mesh,clan=None):
 # Transfer the two strokes to the moving face. The central stroke widens
 # just above its rounded end. Both follow the brow when the eyes close.
 face=mesh['primitives'][0]
 attr=face['attributes']
 p=M.arr(attr['POSITION'])
 f=M.arr(face['indices']).reshape(-1,3)
 region=(abs(p[:,0])<.036)&(p[:,1]>.086)&(p[:,1]<.167)&(p[:,2]>(.078 if clan else .098))
 tri=f[region[f].all(1)]
 a,b,c=p[tri].transpose(1,0,2)
 s,r=b-a,c-a
 det=s[:,0]*r[:,1]-s[:,1]*r[:,0]
 def mark(x,y,mat):
  count,stride=x.shape
  xy=np.stack([x,y],-1).reshape(-1,2)*.001
  z=xy[:,None]-a[None,:,:2]
  with np.errstate(invalid='ignore',divide='ignore'):
   u=(z[:,:,0]*r[:,1]-z[:,:,1]*r[:,0])/det
   v=(z[:,:,1]*s[:,0]-z[:,:,0]*s[:,1])/det
  inside=(u>=-1.e-6)&(v>=-1.e-6)&(u+v<=1.000001)
  h=np.where(inside,a[:,2]+u*s[:,2]+v*r[:,2],-np.inf)
  if np.any(~inside.any(1)):
   raise ValueError('Unmapped forehead mark',xy[~inside.any(1)][0])
  pick=np.argmax(h,1)
  use=np.arange(len(xy))
  sample=tri[pick]
  j,k=u[use,pick],v[use,pick]
  w=np.stack([1.-j-k,j,k],1)
  def transfer(values):
   return (values[sample]*w[:,:,None]).sum(1)
  grid=np.arange(count*stride).reshape(count,stride)[:-1,:-1].ravel()
  index=(grid[:,None]+[0,1,stride,1,stride+1,stride]).reshape(-1,3)
  normal=norm(transfer(M.arr(attr['NORMAL'])))
  pos=transfer(p)+.00034*normal
  corners=pos[index].transpose(1,0,2)
  if np.cross(corners[1]-corners[0],corners[2]-corners[0])[:,2].sum()<0.:
   index=index[:,::-1]
  part=M.primitive(pos,normal,index,mat)
  cache={}
  def channel(src):
   if src not in cache:cache[src]=M.put(transfer(M.arr(src)))
   return cache[src]
  part['targets']=[{key:channel(src) for key,src in shape.items() if key in ('POSITION','NORMAL')} for shape in face['targets']]
  mesh['primitives'].append(part)
 t=np.linspace(-1.,1.,49)[:,None]
 u=np.linspace(-1.,1.,7)[None,:]
 if clan:
  base={'Vali':105.4,'Sugriva':105.1,'Angada':106.7}[clan]
  shade=M.metal[10] if clan=='Vali' else M.metal[9]
  # A tapered clan mark, painted over the inner brow. Leave the crest
  # room at the top and keep the two arms joined through an expression.
  x=(15.7 if clan=='Vali' else 14.3)*t
  y=base+36.2*(np.sqrt(t*t+.007)-.084)
  dx,dy=np.gradient(x,axis=0),np.gradient(y,axis=0)
  width=(1.72+.87*abs(t)**.74)/np.hypot(dx,dy)
  mark(x+dy*width*u,y-dx*width*u,shade)
  v=np.linspace(0.,1.,19)[:,None]
  width=1.83+.62*np.exp(-((v-.116)/.17)**2)
  mark(width*u,base+9.4+22.1*v+1.63*(1.-v)**7*u*u,M.metal[9 if clan=='Vali' else 10])
  return
 x=12.*np.sin(t*pi*.5)+3.83*t
 y=107.7+39.7*(1.-np.cos(t*pi*.5))
 dx,dy=np.gradient(x,axis=0),np.gradient(y,axis=0)
 width=(2.35+.53*abs(t)**.9+.093*np.sin(t*27.))/np.hypot(dx,dy)
 mark(x+dy*width*u,y-dx*width*u,M.metal[9])
 v=np.linspace(0.,1.,26)[:,None]
 width=2.43+.71*np.exp(-((v-.113)/.133)**2)+.14*np.sin(v*pi)
 mark(width*u,113.1+32.2*v+2.57*(1.-v)**7*u*u,M.metal[10])
def jaw(Q):
 x,y,z=Q.T*1000
 s=np.tanh(x/6.)
 u=np.abs(x)
 soft=ramp(z,44.,119.)
 mouth=bell(y-16.,21.)*bell(u-26.,21.)*soft
 chin=bell(y+8.,26.)*bell(u,49.)*soft
 cheek=bell(y-58.,17.)*bell(u-51.,16.)*ramp(z,55.,97.)
 muzzle=bell(y-41.,18.)*bell(u,31.)*soft
 nose=bell(y-56.,11.)*bell(u-18.,8.)*soft
 ridge=bell(y-103.,7.)*bell(u-18.,12.)*soft
 line=bell(y-33.,19.)*bell(u-(31.+.266*(41.-y)),7.6)*soft
 pad=bell(y-64.,27.)*bell(u,22.)*soft
 return .001*np.column_stack([x+s*(3.9*chin+1.2*mouth+2.3*cheek+1.7*nose),y+.94*mouth-.77*chin+.86*cheek+1.37*ridge,z+1.56*cheek-1.64*line+1.97*chin+1.11*muzzle+1.55*nose-1.31*pad])
def down(hair,Q,count=893):
 # Roots are sampled from the moving cheek surface. A soft field of short hairs
 # breaks up the line between the face and the main swept locks.
 rng=hair.seed
 p=Q*1000.
 for s in [-1,1]:
  mask=(p[:,0]*s>21)&(p[:,2]>12)&(p[:,1]<107)&(p[:,1]>-32)
  v=p[mask]
  for i in range(count):
   u=rng.uniform(.01,1.)
   X=s*(75.-41.*u**1.799+rng.normal(0,4.))
   Y=86.-97.*u**.741+rng.normal(0,4.43)
   if Y<0 and abs(X)<37:continue
   sq=(v[:,0]-X)**2+(v[:,1]-Y)**2
   ids=np.argpartition(sq,4)[:4]
   w=1./(sq[ids]+.012)
   Z=np.average(v[ids,2],weights=w)
   if Z<31.:continue
   h=rng.uniform(5.,21.)
   d=s*rng.uniform(3.,9.)
   path=np.array([[X,Y,Z-1.86],[X+.37*d,Y-.306*h,Z+.566],[X+.87*d,Y-.74*h,Z+.528],[X+d,Y-h,Z-rng.uniform(.84,5.2)]])
   hair.lock(path,[.17,.31,.172,.012],0,8,rng.integers(0,4),4)
