"""Tapered guard hairs bound to the underlying eight-joint sweep."""
from vayu import *
def bristles(M,base,density=5400,outward=False):
 attrs=base['attributes']
 pts,n,uv,j,w=[M.arr(attrs[key]) for key in ['POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0']]
 width=45
 count=len(pts)//width
 assert count==106
 centre=pts.reshape(-1,width,3)[:,:-1].mean(1)
 length=np.sum(np.linalg.norm(np.gradient(centre,axis=0),axis=1))
 rng=np.random.default_rng(844)
 u=rng.uniform(.0,1.,(density,1))
 y=rng.uniform(.018,.957,(density,1))
 arc=rng.uniform(.014,.055,(density,1))*(1.-.34*y)
 a=rng.uniform(.694,1.04,(density,1))
 strength=rng.uniform(.42,1.08,(density,1))
 offset=rng.uniform(.0,6.283,(density,1))
 radius=rng.uniform(.00043,.0021,(density,1))
 drift=.056*np.sin(u*4.*pi+y*34.)+.029*rng.normal(size=(density,1))
 t=np.linspace(0.,1.,6)[None,:]
 h=y+arc*t/length
 side=u+drift*t*(.61+.39*t)+.004*np.sin(offset+t*5.)
 rings=(count-1)*h
 pos=side*(width-1)
 x=np.floor(pos).astype(int)%(width-1)
 row=np.clip(rings.astype(int),0,count-2)
 k=row*width+x
 fy=(rings-row)[:,:,None]
 fx=(pos-np.floor(pos))[:,:,None]
 def interp(field):
  a=field[k]*(1-fx)+field[k+1]*fx
  b=field[k+width]*(1.-fx)+field[k+width+1]*fx
  return (1-fy)*a+fy*b
 normal=norm(interp(n))
 loft=(-.0027+strength*(.0058+.0021*(1.-y))*np.sin(1.975*t)+.00041*t)*(.849+.151*np.sin(u*4*pi))
 line=interp(pts)+normal*loft[:,:,None]
 tangent=norm(np.gradient(line,axis=1))
 cross=norm(np.cross(tangent,normal))
 edges=radius*(1.-t**1.27+.014)
 v=np.array([-.999,1.])[None,None,:,None]
 P=line[:,:,None,:]+cross[:,:,None,:]*edges[:,:,None,None]*v
 N=norm(normal[:,:,None,:]+.39*cross[:,:,None,:]*v)
 shade=np.repeat(a*(.961+.172*t),2,axis=1).reshape(-1,1)
 col=shade*np.array([.721,.491,.394])
 tx=np.repeat(np.stack([side,h],-1),2,axis=1).reshape(-1,2)
 anchors=(row*width).reshape(-1)
 f=fy.reshape(-1,1)
 pairs=np.column_stack([j[anchors],j[anchors+width]])
 contributions=np.column_stack([w[anchors]*(1.-f),w[anchors+width]*f])
 # Accumulate repeated influences before keeping the four largest weights.
 for i in range(7,0,-1):
  for b in range(i):
   select=pairs[:,i]==pairs[:,b]
   contributions[select,b]+=contributions[select,i];contributions[select,i]=0.
 chosen=np.argsort(-contributions,axis=1)[:,:4]
 ww=np.take_along_axis(contributions,chosen,axis=1)
 ww/=ww.sum(1,keepdims=True)
 jj=np.take_along_axis(pairs,chosen,axis=1)
 a0=(np.arange(density*6).reshape(-1,6)[:,:-1]*2).reshape(-1,1)
 tri=(a0+[0,2,1,1,2,3]).reshape(-1,3)
 # The width vector is tangent cross normal. Walk across the strand
 # first to keep its front facing the same way as the tail underneath.
 if outward:tri=tri[:,[0,2,1]]
 mat=M.material("Tawny guard hair",tint('69341b'),.024,.776)
 primitive=M.primitive(P.reshape(-1,3),N.reshape(-1,3),tri,mat,col)
 primitive['attributes']['TEXCOORD_0']=M.put(tx)
 return joints(M,primitive,np.repeat(jj,2,0),np.repeat(ww,2,0))

def lower(q,tri):
 # Round out the old low-poly calves. Retain the plantar arch and sole contact.
 x,y,z=q.T.copy()
 s=np.sign(x)
 mid=.183-.044*(y-.117)
 ankle=bell(y-.159,.077)
 bulk=bell(y-.338,.084)
 foot=(1.-ramp(y,.061,.149))*ramp(z,-.052,.021)
 q[:,0]+=s*(abs(x)-mid)*(.16*ankle+.193*bulk+.269*foot)
 q[:,2]+=(z+.05)*(.11*ankle+.207*bulk)
 calf=bell(y-.302,.081)
 localx=abs(x)-mid
 shin=bell(localx+.014,.023)*ramp(z,-.033,.006)
 q[:,2]+=calf*(.0046*shin-.019*(1.-ramp(z,-.075,-.027)))
 q[:,0]+=s*calf*(.152*localx-.0067*bell(y-.288,.042))
 q[:,2]-=.004*bell(y-.206,.048)*bell(localx-.036,.01)
 q[:,1]+=.0211*foot*bell(y-.077,.027)
 q[:,2]+=.024*foot*ramp(z,-.011,.178)
 # Share relaxation across the UV boundary as well as triangle boundaries.
 match,alias=np.unique(np.round(q*100000.).astype(int),axis=0,return_inverse=True)
 alias=alias.ravel()
 knots=alias[tri]
 edges=np.column_stack([knots.flatten(),np.roll(knots,1,axis=1).flatten()])
 v=match*.00001
 idx=edges[v[edges[:,0],1]<.581]
 dst,src=idx.T
 weight=ramp(v[:,1],.101,.19)*(1.-ramp(v[:,1],.409,.478))
 degree=np.maximum(1.,np.bincount(dst,minlength=len(v)))
 for _ in range(11):
  a=np.column_stack([np.bincount(dst,weights=axis[src],minlength=len(v))/degree for axis in v.T])
  v+=weight[:,None]*.53*(a-v)
 q[y<.50]=v[alias[y<.50]]
 return q
