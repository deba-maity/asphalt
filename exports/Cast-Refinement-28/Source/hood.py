"""Continuous scute coordinates over the turns, throat and shield of a cobra."""
from natural import *
def shield(M,parent,label,mat,p,ax,scales,rows,uv=None):
 n=surface(p,ax)
 h,w=p.shape[:2]
 if uv is None:
  uv=np.stack(np.meshgrid(np.arange(w+1)*scales/w,np.linspace(0.,rows,h)),axis=-1)
 else:
  uv=np.concatenate([uv,uv[:,:1,:]],1)
 def split(v):return np.concatenate([v,v[:,:1,:]],1).reshape(-1,3)
 i=np.arange((h-1)*(w+1)).reshape(h-1,w+1)[:,:w].reshape(-1,1)
 tri=(i+[0,1,w+1,1,w+2,w+1]).reshape(-1,3)
 a=split(p);b=split(n);q=a[tri]
 if np.sum(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])*b[tri[:,0]])<0:tri=tri[:,::-1]
 prim=M.primitive(a,b,tri,mat)
 prim['attributes']['TEXCOORD_0']=M.put(uv.reshape(-1,2))
 return M.node(label,[prim],parent)

def adder(M,r):
 belly,headmat,jawmat=[M.material("Naga | "+k,tint(v),.147,.364) for k,v in [('throat','263829'),('crown','36482d'),('jaw','af875c')]]
 red=M.material('Tongue',tint('7e2633'),.073,.34)
 from refine import joint_data
 from coils import wind
 pivot,center,p,v=wind()
 start=shield(M,None,'Serpent mantle',belly,p,v,34,385)
 mesh=M.j['nodes'][start]
 prim=M.j['meshes'][mesh['mesh']]['primitives'][0]
 # The coils also bind two reclining warriors. Keep this as a second
 # shape so a single skinned serpent covers both performances.
 anchor,_,wrap,axis=wind(True)
 def split(a):return np.concatenate([a,a[:,:1,:]],1).reshape(-1,3)
 prim['targets']=[dict(POSITION=M.put(split(wrap-p)),NORMAL=M.put(split(surface(wrap,axis)-surface(p,v))))]
 M.j['meshes'][mesh['mesh']].update(weights=[0.],extras=dict(targetNames=['Binding']))
 M.node('Binding origin',None,M.base,translation=(anchor-pivot).tolist())
 neck=M.node('Spread hood',None,M.base,translation=pivot.tolist())
 swing(M,neck,[2.9,6.1,4.3],.23,[0,-16.,0])
 joints=[M.base,neck]
 B=np.tile(np.eye(4),(2,1,1))
 B[0,3,:3]=pivot
 buf=M.block(B.astype('<f4').tobytes())
 inv=add(M.j['accessors'],dict(bufferView=buf,componentType=5126,count=len(B),type='MAT4'))
 mesh['skin']=add(M.j.setdefault('skins',[]),dict(joints=joints,inverseBindMatrices=inv,skeleton=M.base,name='Naga'))
 f=np.repeat(np.clip((center[:,1]-.047)/.278,.0,1.),85)
 j=np.zeros((len(f),4),dtype='<u2');j[:,1]=1
 w=np.zeros((len(f),4));w[:,1]=f*f*(3.-2.*f);w[:,0]=1.-w[:,1]
 prim['attributes'].update(JOINTS_0=joint_data(M,j),WEIGHTS_0=M.put(w))
 head=M.node('Gaze',None,neck,translation=[-.117,.61,.096])
 swing(M,head,[3.4,18.5,-2.07],.27,[-2,16.,-3],2)
 from naga import head as crown
 crown(M,head,headmat,jawmat,shield)
 joint=M.node("Probe",None,head,translation=[0,-.032,.217])
 swing(M,joint,[-13.,7.,0.],1.3,[7.,3.,0.],7)
 ts=np.linspace(0.,5.2,91)
 ext=.183+.838*(.5+.5*np.cos(ts*6*pi/5.2-.61))**2
 M.track(joint,'scale',ts,np.stack([np.ones_like(ext),np.ones_like(ext),ext],1))
 g=Metalwork(M)
 pipe(g,red,[[0,0,0,.0052,.004],[0,-.009,.029,.004,.003],[0,-.012,.063,.003,.0026]],17,17)
 for s in [-1,1]:
  pipe(g,red,[[0,-.012,.061,.0028,.0026],[s*.007,-.009,.081,.0021,.0021],[s*.021,.004,.112,.0003,.0003]],22,12)
 g.finish(joint,'Forked tongue')
 return M
