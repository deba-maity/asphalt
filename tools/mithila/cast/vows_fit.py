"""Measure the wedding hand-off in millimetres, using meshes in actor space.
Use a local approximation of signed distance to the closest face for the
vertices in the shared volume. Report minimum distances away from contact.
"""
from scan import *
from scipy.spatial import cKDTree
import argparse


def edge(p,a,b):
    t=b-a
    f=dot(p-a,t)/np.maximum(1e-8,dot(t,t))
    return a+t*np.clip(f,0.,1.)[...,None]


def witness(points,tri,normal,count=12):
    # The closest point is inside the triangle or on one of its edges.
    k=cKDTree(tri.mean(1)).query(points,k=count)[1]
    a,b,c=tri[k].transpose(2,0,1,3)
    n=unit(np.cross(b-a,c-a))
    p=points[:,None,:]
    x=dot(n,np.cross(b-a,p-a))
    y=dot(n,np.cross(c-b,p-b))
    z=dot(n,np.cross(a-c,p-c))
    inside=(np.minimum(np.minimum(x,y),z)>=-1.e-5)
    projected=p-n*dot(p-a,n)[...,None]
    options=np.stack([edge(p,a,b),edge(p,b,c),edge(p,c,a),projected],2)
    v=p[:,:,None]-options
    sq=dot(v,v)
    sq[:,:,3]+=np.where(inside,.0,1.e12)
    best=np.argmin(sq.reshape(len(k),-1),axis=1)
    ident=np.arange(len(k))
    index=k[ident,best//4]
    point=options[ident,best//4,best%4]
    delta=points-point
    return np.linalg.norm(delta,axis=1)*np.sign(dot(delta,normal[index]))


class Arm:
    def __init__(self,role):
        mesh=Source(ART/('promise-'+role+'.glb'))
        self.arm=Skinned(mesh,'Skin')
        g=self.arm.mesh
        which=g.p[g.tri,0].max(1)<-.685
        self.rows,self.tri=np.unique(g.tri[which],return_inverse=True)
        self.tri=self.tri.reshape(-1,3)
        self.sample=np.unique(np.round(g.p[self.rows],6),axis=0,return_index=True)[1]

    def pose(self,m,seq):
        p,n=self.arm.pose(m,seq,self.rows)
        return p*1000.,n


def pair(motion,output,stride):
    seq=np.flatnonzero((motion.areas=='rama')&(motion.times>=1.08))[::stride]
    groom,bride=Arm('rama'),Arm('bride')
    readings=[]
    for lo in range(0,len(seq),24):
        batch=seq[lo:lo+24]
        r,rn=groom.pose(motion,batch)
        s,sn=bride.pose(motion,batch+1)
        for j,frame in enumerate(batch):
            p=r[j,groom.sample]
            q=s[j,bride.tri]
            n=unit(sn[j,bride.tri].mean(1))
            idx=np.flatnonzero(((p>q.min((0,1))-4.)&(p<q.max((0,1))+4.)).all(1))
            if len(idx):
                gaps=witness(p[idx],q,n)
                on=idx[gaps.argmin()]
                tags=groom.arm.mesh.p[groom.rows[groom.sample[on]]]
                readings.append([gaps.min(),(gaps<-.3).sum(),(abs(gaps)<1.5).sum(),*tags])
            else:readings.append([50.,0.,0.,.0,.0,.0])
    data=np.array(readings)
    np.savez(CACHE/(output+'.npz'),seq=seq,data=data)
    report(motion,seq,data)


def report(motion,seq,data):
    t=motion.times[seq]
    gap=data[:,0]
    for a,b in [(1.08,1.32),(1.32,1.80),(1.80,2.6),(2.6,3.8),(3.8,5.5),(5.5,6.25)]:
        pick=np.where((t>=a)&(t<b))[0]
        if not len(pick):continue
        i=pick[gap[pick].argmin()]
        print(a,b,'mm',np.percentile(gap[pick],[0,50,100]).round(2),'peak count',int(data[pick,1].max()),'at',round(t[i],3),'vertex',np.round(data[i,3:],3))


if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('name')
    args.add_argument('--stride',type=int,default=1)
    args.add_argument('--read',action='store_true')
    a=args.parse_args()
    m=Motion(a.name)
    label=a.name+'-touch'
    if a.read:
        data=np.load(CACHE/(label+'.npz'))
        report(m,data['seq'],data['data'])
    else:pair(m,label,a.stride)
