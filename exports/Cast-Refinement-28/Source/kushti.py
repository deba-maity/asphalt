"""Size a warrior's hands, girdle, ankle gathers and deeply folded fighting dhoti."""
from vayu import *
def hands(M,pr,gain):
 # Change each finger and the palm in bind space, with equivalent changes in
 # the skeleton and inverse binds. The wrist remains at the original socket.
 skin=M.j['skins'][0]
 inv=M.arr(skin['inverseBindMatrices']).copy()
 at=pr['attributes'];q=M.arr(at['POSITION']).copy()
 side_gain=.82*gain
 M.fist=1.+gain
 for side,s in [('l',1.),('r',-1.)]:
  joint=M.nameid('hand_'+side)
  hand=np.linalg.inv(inv[skin['joints'].index(joint)].reshape(4,4).T)[:3,3]
  x=q[:,0]*s
  zone=(x>.596)&(q[:,1]>1.264)
  delta=q[zone]-hand
  k=ramp(x[zone],.619,.735)
  scale=np.stack([gain*k,side_gain*k,side_gain*k],1)
  q[zone]+=delta*scale
  def stretch(j):
   data=M.j['nodes'][j]
   key=skin['joints'].index(j)
   translation=np.asarray(data['translation'])
   matrix=np.linalg.inv(inv[key].reshape(4,4).T)
   old=matrix[:3,3].copy()
   matrix[:3,3]+=(old-hand)*[gain,side_gain,side_gain]
   offset=matrix[:3,3]-old
   pending.append((j,matrix,offset,translation))
   for child in data.get('children',[]):
    if child in skin['joints']:stretch(child)
  pending=[]
  for child in M.j['nodes'][joint].get('children',[]):
   if child in skin['joints']:stretch(child)
  parents={i:k for k,n in enumerate(M.j['nodes'])for i in n.get('children',[])}
  changed={j:(matrix,delta) for j,matrix,delta,_ in pending}
  changed[joint]=np.linalg.inv(inv[skin['joints'].index(joint)].reshape(4,4).T),np.zeros(3)
  for j,mat,offset,translation in pending:
   par,delta=changed[parents[j]]
   M.j['nodes'][j]['translation']=(translation+par[:3,:3].T@(offset-delta)).tolist()
   inv[skin['joints'].index(j)]=np.linalg.inv(mat).T.flatten()
 M.set(skin['inverseBindMatrices'],inv)
 M.set(at['POSITION'],q)

def folds(M,cloth):
 # Two longitudinal panels, gathered at the knee and hip. The overlap at the
 # centre front and the folded waistband share the pelvis weights at the top.
 at=cloth['attributes']
 p,n,uv,j,w=[M.arr(at[k]).copy()for k in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']]
 f=M.arr(cloth['indices']).reshape(-1,3)
 for _ in range(2):
  x=p.copy();x[:,1]+=1.
  (p,n,uv,j,w),f=refine([x,n,uv,j,w],f,.013)
  p[:,1]-=1.
 x,y,z=p.T.copy();u,v=uv.T
 zone=1.-ramp(y,.911,1.016)
 angle=2*pi*u
 phase=angle*7+v*5.+.82*np.sin(v*3.+angle*3.)
 flank=np.tanh(x/.031)
 fluting=.0058*np.sin(phase)+.003*np.cos(angle*13.-3.*v)
 tuck=bell(y-.467,.094)
 drape=np.sin(47.*v-4.*np.cos(angle)+3.*np.sin(2.*angle))*tuck
 raised=bell(y-.918,.141)
 folds=zone*(fluting*(.72+.28*raised)+.005*drape+.003*np.cos(angle*2.-35*v)*raised)
 pivot=.163-.082*(y-.45)
 local=x-flank*pivot
 width=np.maximum(.045,np.hypot(local,z+.016))
 p[:,0]+=local/width*folds
 p[:,2]+=(z+.016)/width*folds
 p[:,1]+=.0137*zone*np.sin(6.43*v+angle*2)*(.3+tuck)-.0073*drape
 if getattr(M,'is_vayu',False) or getattr(M,'vanara_fit',False):
  # Tension from the tied hem throws diagonal ridges towards the knee.
  crimp=bell(y-.503,.082)
  phi=y*135.+angle*3.21+.83*np.sin(angle*5.+y*28.)
  offset=.0041*crimp*np.sin(phi)+.0022*tuck*np.cos(y*96.-angle*4.+v)
  p[:,0]+=local/width*offset
  p[:,2]+=(z+.016)/width*offset
  p[:,1]+=.00163*crimp*np.sin(phi+1.571)
 # At the top, trim and bind the cloth to an elliptical aperture inside the belt.
 blend=ramp(y,.706,1.012)
 high=ramp(y,.985,1.109)
 rx=.214-.04*high;rz=.146-.033*high
 length=np.hypot(p[:,0]/rx,(p[:,2]-.005)/rz)
 scale=1.-blend*np.maximum(0.,1.-1./np.maximum(.01,length))
 p[:,0]*=scale
 p[:,2]=.005+(p[:,2]-.005)*scale
 p[:,1]-=.033*high
 for k in np.nonzero(blend>.001)[0]:
  hit=np.where(j[k]==1)[0]
  i=hit[0] if len(hit) else w[k].argmin()
  if not len(hit):w[k,i]=0.
  j[k,i]=1
  w[k]*=1.-blend[k]
  w[k,i]+=blend[k]
 w/=np.maximum(.00001,w.sum(1,keepdims=True))
 mat=cloth['material']
 c=M.primitive(p,smooth(p,f,n),f,mat)
 c['attributes']['TEXCOORD_0']=M.put(uv)
 return joints(M,c,j,w)

def hilt(M):
 if getattr(M,'is_vayu',False):return np.array([-.087,-.0545,-.006245])
 if getattr(M,'vanara_fit',False):return np.array([-.087,-.0545,-.006245])*(M.fist/1.249)
 return np.array([-.0715,-.0309,-.005])*M.fist
def tighten(rig):
 from action import rotate,inverse,mul,R_GRIP,grip
 from math import acos,atan2
 M=rig.M
 if not hasattr(M,'fist'):return
 origin,q=rig.global_pose('hand_r')
 rot=mul(q,inverse(rig.rest['hand_r'][1]))
 centre=origin+rotate(rot,hilt(M))
 axis=mul(rot,inverse(R_GRIP))
 grip(rig,'r',.69)
 for i,key in enumerate(['index','middle','ring','pinky']):
  for j in range(3):
   segment=key+'_0'+str(j+1)+'_r'
   end=key+'_0'+str(j+2)+('_leaf' if j==2 else '')+'_r'
   x,y,z=rotate(inverse(axis),rig.global_pose(segment)[0]-centre)
   length=np.linalg.norm(rig.lengths[end])
   dist=np.hypot(x,z)
   radius=.0342-.001*j-.00061*i
   if getattr(M,'is_vayu',False) or getattr(M,'vanara_fit',False):
    # Clear the solid shaft while pressing into the leather wrapping.
    radius=(.0447,.0395,.03725)[j]-(.00083 if i==3 else .00061)*i
    if getattr(M,'vanara_fit',False):radius=.023+(radius-.023)*(M.fist/1.249)
   theta=atan2(z,x)-acos(np.clip((dist*dist+radius*radius-length**2)/(2.*dist*radius),-1.,1.))
   goal=centre+rotate(axis,[radius*cos(theta),y,radius*sin(theta)])
   rig.align(segment,end,goal)
 thumb=[[.019,.044,-.046],[.031,.022,-.023],[.034,.004,.008]]
 if getattr(M,'is_vayu',False) or getattr(M,'vanara_fit',False):
  thumb=[[.018,.043,-.051],[.036,.023,-.026],[.038,.002,.006]]
 if getattr(M,'is_vayu',False) or getattr(M,'royal_name','')=='Vali':
  thumb=[[.014,.035,-.038],[.032,.033,-.024],[.037,.02,.013]]
 for k,point in enumerate(thumb):
  rig.align('thumb_0'+str(k+1)+'_r','thumb_0'+str(k+2)+('_leaf' if k==2 else '')+'_r',centre+rotate(axis,point))

def armband(Q,d,upper,centre,length):
 # Measure cross sections on the sculpted body along the bind axis. Fit a
 # slightly elliptical profile plus the asymmetry of triceps and flexors.
 axis=.245 if upper else .515
 circles=[]
 for h in np.linspace(-1.,1.,7):
  xx=centre+h*length
  nearby=(abs(Q[:,0]*d-(axis+xx))<.009)&(Q[:,1]>1.257)
  yz=Q[nearby,1:]-[1.445,-.01 if upper else -.015]
  lo=yz.min(0);hi=yz.max(0)
  centre_yz=(hi+lo)*.5
  size=(hi-lo)*.5
  outside=np.linalg.norm((yz-centre_yz)/size,axis=1)
  use=np.quantile(outside,.945)
  circles.append([*centre_yz,*(size*use+.001)])
 circles=np.array(circles)
 def profile(t,h,pad=0.):
  f=min(5.9999,max(.0,(h+1.)*3.))
  i=int(f)
  y,z,ry,rz=circles[i]+(f-i)*(circles[i+1]-circles[i])
  return np.array([d*(centre+length*h),y+(ry+pad)*cos(t),z+(rz+pad)*sin(t)])
 return profile
