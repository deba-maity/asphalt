"""A continuous detail field over both the open and closed features."""
from atelier import *
def prince(q,name):
 x,y,z=(q*1000).T
 u=abs(x);s=np.tanh(x/16.)
 front=np.clip((z-36.)/52.,0.,1.)
 front=front**2*(3.-2.*front)
 def spot(a,b,c,d):return np.exp(-((u-a)/c)**2-((y-b)/d)**2)
 upper=spot(25.,108.,17.,9.)
 tip=spot(1.,51.,12.,10.)
 alar=spot(14.,52.,6.,6.)
 nostril=spot(11.,51.,7.,5.)
 root=spot(3.,91.,13.,9.)
 orbit=spot(28.,91.,21.,15.)
 lips=spot(11.,32.,21.,11.)
 corners=spot(20.,32.,8.,6.)
 jaw=spot(43.,17.,26.,22.)
 cheek=spot(42.,65.,24.,24.)
 chin=spot(9.,7.,22.,13.)
 if name=='Rama':
  dx=1.179*alar-.584*tip+.261*nostril+1.46*cheek+.886*jaw+1.43*corners-.44*orbit
  dx-=.762*spot(9.,63.,6.,11.)
  dy=.72*cheek+.36*orbit+.041*(y-91.)*orbit+.697*chin+.066*(y-33.)*lips-.651*corners
  dy+=3.44*tip+1.96*alar+1.063*spot(2.,66.,17.,14.)+.808*spot(4.,42.,13.,7.)
  dy+=.86*spot(36.,113.,17.,7.)-.942*upper+.84*spot(40.,94.,11.,8.)
  dz=1.53*alar+.292*nostril+1.72*tip+1.013*lips+1.143*corners+.751*chin-.818*upper
  dz+=1.57*spot(10.,84.,5.,9.)-.96*spot(4.,74.,9.,14.)-.442*jaw+.618*cheek
  dz-=2.08*spot(8.,46.,6.,4.)
 else:
  dx=.631*alar+.601*tip+.863*cheek+1.369*jaw+1.226*corners+.179*orbit
  dy=.396*cheek+.466*orbit+.053*(y-91.)*orbit+.736*chin+.039*(y-33.)*lips+.592*corners
  dy+=2.116*tip+1.229*alar+.56*spot(23.,113.,16.,10.)
  dz=.721*alar+.982*nostril-.89*tip+.836*lips+.469*corners-.737*chin+.219*upper+.85*jaw+.446*cheek
  dz+=1.118*spot(11.,84.,6.,13.)-.361*root
 return q+.001*np.stack((dx*s,dy,dz),1)*front[:,None]

def firepolish(q,n,uv,faces):
 # Preserve aperture and lip borders. Smooth nasal planes and the
 # transition to the maxilla on joined UV points, then refit normals.
 x,ids,alias=np.unique(np.round(q*100000.),axis=0,return_index=True,return_inverse=True)
 alias=alias.ravel()
 t=alias[faces]
 links=t[:,[[0,1],[1,2],[2,0]]].reshape(-1,2)
 a,b=np.unique(np.vstack([links,links[:,::-1]]),axis=0).T
 base=q[ids].copy()
 norm0=n[ids].copy()
 x,y,z=(base*1000).T;u=abs(x)
 def disk(a,b,c,d):
  return np.exp(-((u-a)/c)**2-((y-b)/d)**2)
 area=(uv[ids,0]>0)&(uv[ids,1]<.61)&(z>86.)
 weight=np.maximum.reduce([disk(9.,57.,10.,14.),disk(4.,79.,8.,19.),.45*disk(27.,36.,9.,12.),.441*disk(37.,57.,25.,17.)])*area
 count=np.maximum(1,np.bincount(a,minlength=len(ids)))[:,None]
 def smooth(data,t,n):
  for i in range(n):
   x=np.zeros_like(data)
   np.add.at(x,a,data[b])
   data+=t[:,None]*(x/count-data)
 smooth(base,weight*.43,5)
 smooth(norm0,weight*.667,8)
 amount=weight[alias,None]
 return q+(base[alias]-q)*np.minimum(1.,amount*2.26),norm(n+amount*(norm0[alias]-n))
