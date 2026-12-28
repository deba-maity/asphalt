"""Hanuman lifts his gaze before his hand rises. Lids, jaw and the release follow."""
from vayu import *
def performance(M):
 mesh=next(me for me in M.j['meshes'] if me['name']=='Hanuman expression mesh')
 names=mesh['extras']['targetNames']
 for ch in M.motion['channels']:
  if ch['target']['path']!='weights':continue
  sampler=M.motion['samplers'][ch['sampler']]
  t=M.arr(sampler['input']).ravel()
  src=sampler['output']
  old=M.arr(src)
  out=old.reshape(len(t),-1).copy()
  period=t[-1]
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
  setkey('eyeWideLeft',.061+.051*aware)
  setkey('eyeWideRight',.06+.051*aware)
  setkey('cheekSquintLeft',.009+.093*hold)
  setkey('cheekSquintRight',.01+.076*hold)
  setkey('mouthClose',.018*hold)
  setkey('LookUp',.021+.081*aware)
  drift=.16-.281*aware+.044*np.sin(t*2*pi*3/period)
  setkey('LookLeft',drift)
  setkey('LookRight',-drift)
  setkey('Blink',np.exp(-((t-1.018)/.061)**2)+.917*np.exp(-((t-3.982)/.074)**2))
  out[-1]=out[0]
  M.set(src,out.reshape(old.shape))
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
