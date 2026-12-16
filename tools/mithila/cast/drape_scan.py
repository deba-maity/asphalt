"""Measure placement of fine accessories on recorded poses in chest space.

For each frame cast rays from outside the character towards the moving skin
and wrapped silk. A negative clearance means the landmark has gone through
the costume. Treat the shoulder and the hanging arc as separate domains.
"""
import argparse
import time
from scan import Motion,Skinned
from surface import Source, ART, CACHE, Tracer, np, unit
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components


def connected(geometry):
    f=geometry.tri
    A=csr_matrix((np.ones(f.size),(f.ravel(),np.roll(f,1,axis=1).ravel())),
                 shape=(len(geometry.p),len(geometry.p)))
    _,component=connected_components(A,directed=False)
    return component


class Shell:
    def __init__(self,source,material):
        self.layer=Skinned(source,material)
        g=self.layer.mesh
        center=g.p[g.tri].mean(1)
        keep=(abs(center[:,0])<.223)&(center[:,1]>1.106)
        self.where,self.index=np.unique(g.tri[keep],return_inverse=True)
        self.index=self.index.reshape(-1,3)

    def poses(self,motion,batch):
        return self.layer.pose(motion,batch,self.where,False)[:,self.index]


class Marks:
    def __init__(self,source,name):
        self.name=name
        self.part=layer=Skinned(source,name)
        mesh=layer.mesh
        if name=='SweptHair':
            back=(mesh.p[:,1]<1.603)&(mesh.p[:,2]<-.044)
            self.ids=np.flatnonzero(back)[::6]
            self.p=mesh.p[self.ids]
            self.mean=None
        else:
            groups=connected(mesh)
            row,total=np.unique(groups,return_counts=True)
            if name=='Rudraksha':row=row[total==66]
            ids=groups[:,None]==row[None]
            self.ids=np.flatnonzero(ids.any(1))
            avg=csr_matrix(ids[self.ids].T.astype('f'))
            self.mean=csr_matrix(avg.multiply(1./np.asarray(avg.sum(1))))
            self.p=self.mean@mesh.p[self.ids]
        x,y,z=self.p.T
        # The lower curve is predominantly frontal. At the collar the cast
        # direction gradually becomes radial to follow the shoulder slope.
        frontal=np.column_stack([x*.96,np.zeros(len(x)),np.ones(len(x))])
        radial=unit(np.column_stack((x,y-1.46,z)))
        if name=='SweptHair':
            self.directions=unit(np.column_stack([.96*x,.21*np.ones(len(x)),-np.ones(len(x))]))
        else:
            w=np.clip((y-1.501)/.052,.0,1.)
            self.directions=unit(frontal+(radial-frontal)*w[:,None])

    def poses(self,motion,batch):
        xyz=self.part.pose(motion,batch,self.ids,False)
        if self.mean is None:return xyz
        shape=xyz.shape
        return (self.mean@xyz.transpose(1,0,2).reshape(shape[1],-1)).reshape(-1,len(batch),3).transpose(1,0,2)


def scan(motion,source,label,stride=1,names=('Rudraksha','SweptHair','TiedFlowers')):
    shell=[Shell(source,name) for name in ['Skin','RoadIndigo']]
    marks=[Marks(source,name) for name in names]
    seq=np.arange(0,len(motion.samples),stride)
    data={m.name:np.empty((len(seq),len(m.p)),dtype='f') for m in marks}
    t0=time.monotonic()
    for lo in range(0,len(seq),24):
        batch=seq[lo:lo+24]
        triangles=np.concatenate([layer.poses(motion,batch) for layer in shell],axis=1)
        points=[m.poses(motion,batch) for m in marks]
        basis=motion.matrices(batch,['spine_03'])[:,0,:,:3]
        for i,frame in enumerate(batch):
            ray=Tracer(triangles[i])
            for m,current in zip(marks,points):
                if m.name=='TiedFlowers' and motion.areas[frame]!='wedding':
                    data[m.name][lo+i]=np.nan
                    continue
                out=m.directions@basis[i].T
                distance=ray.first(current[i]+.14*out,-out,.31)
                good=distance<.3099
                data[m.name][lo+i]=np.where(good,(distance-.14)*1000.,np.nan)
        if lo%1200==0:print('sample',lo,'of',len(seq),round(time.monotonic()-t0,2),'s',flush=True)
    for m in marks:
        data[m.name+'-p']=m.p
        data[m.name+'-rays']=m.directions
        gap=data[m.name]
        if m.name!='SweptHair':gap=gap[:,(m.p[:,2]>.07)&(m.p[:,1]<1.52)]
        valid=np.isfinite(gap)
        print(m.name,'min p01 p05 median p95 max',np.round(np.percentile(gap[valid],[0,1,5,50,95,100]),2),
              'hidden %',round(100.*np.mean(gap[valid]<0.),3),'worst number',np.sum(gap<0,axis=1).max(),flush=True)
    np.savez(CACHE/(label+'.npz'),seq=seq,**data)
    print(round(time.monotonic()-t0,2),'seconds')


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('label')
    parser.add_argument('--stride',type=int,default=1)
    parser.add_argument('--source',default='promise-rama.glb')
    parser.add_argument('--only',default='Rudraksha,SweptHair,TiedFlowers')
    args=parser.parse_args()
    scan(Motion(args.motion),Source(ART/args.source),args.label,args.stride,args.only.split(','))
