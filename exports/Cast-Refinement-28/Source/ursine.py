"""Short guard coat growing out of the skinned shoulders and arms."""
from vayu import *
def fleece(M,body):
 rng=np.random.default_rng(417)
 a=body['attributes']
 p,n,j,w=[M.arr(a[key]) for key in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']]
 f=M.arr(body['indices']).reshape(-1,3)
 x,y,z=p[f].mean(1).T
 select=(y>1.097)&(y<1.63)&(abs(x)<.818)
 f=f[select]
 i,b,c=p[f].transpose(1,0,2)
 area=np.linalg.norm(np.cross(b-i,c-i),axis=1)
 count=20500
 k=rng.choice(len(f),count,p=area/area.sum())
 ids=f[k]
 r=rng.uniform(0,1,(count,2))
 r[r.sum(1)>1]=1.-r[r.sum(1)>1]
 a=np.column_stack([r,1.-r.sum(1)])[:,:,None]
 root=np.sum(p[ids]*a,axis=1)
 N=norm(np.sum(n[ids]*a,axis=1))
 x,y,z=root.T
 u=abs(x)
 outward=np.tanh(x/.091)*ramp(u,.142,.272)
 axis=np.column_stack([outward+.219*rng.normal(size=count),-1.+.728*abs(outward),-.13+.137*rng.normal(size=count)])
 D=norm(axis-N*np.sum(axis*N,axis=1)[:,None])
 V=norm(np.cross(N,D))
 t=np.array([0.,.34,.73,1.])[None,:,None]
 h=rng.uniform(.010,.037,(count,1,1))*(1.-.58*ramp(u,.49,.73))[:,None,None]
 spread=rng.uniform(.00042,.00215,(count,1,1))
 height=rng.uniform(.0041,.015,(count,1,1))*(1.-.53*ramp(u,.442,.724))[:,None,None]
 off=rng.uniform(-.29,.33,(count,1,1))*h
 A=root[:,None]+t*h*D[:,None]+((1.-(1.-t)**2)*height-.0028)*N[:,None]+V[:,None]*off*t*t
 delta=V[:,None]*(1.-.961*t**1.74)*spread
 X=np.stack([A-delta,A+delta],axis=2).reshape(-1,3)
 NN=norm(np.stack([N-.35*V,N+.35*V],axis=1))
 U=np.arange(count*4).reshape(count,-1)[:,:3].reshape(-1,1)*2
 tri=(U+[0,2,1,1,2,3]).reshape(-1,3)
 label=M.material('Sloth bear | fleece',tint('3a2623'),.013,.79)
 pr=M.primitive(X,np.repeat(NN[:,None],4,axis=1).reshape(-1,3),tri,label)
 closest=ids[np.arange(count),np.argmax(a[:,:,0],axis=1)]
 joints(M,pr,np.repeat(j[closest],8,axis=0),np.repeat(w[closest],8,axis=0))
 M.j['meshes'][0]['primitives'].append(pr)
