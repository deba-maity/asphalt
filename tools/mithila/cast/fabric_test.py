"""Dense sweep of the hand surfaces across the final dialogue and walk.
Pack multiple poses into one ray query. A sparse product applies the
four-bone skin to each batch, including all seams of the moving garments.
"""
from hands_sita import *
from scipy.sparse import csr_matrix

def make_points(item,mask):
    indices=item.mesh.tri[mask[item.mesh.tri].any(1)]
    ids,tri=np.unique(indices,return_inverse=True)
    tri=tri.reshape(-1,3)
    p=item.mesh.p[ids]
    j=item.joints[ids]
    w=item.weights[ids]
    x=np.c_[p,np.ones(len(p),dtype='f')]
    values=w[:,:,None]*x[:,None,:]
    key=4*j[:,:,None]+np.arange(4)
    valid=values!=.0
    ix=np.broadcast_to(np.arange(len(p))[:,None,None],key.shape)
    m=csr_matrix((values[valid],(ix[valid],key[valid])),shape=(len(p),4*len(item.names)),dtype=np.float32)
    def pose(basis):
        return (m@basis).reshape(len(p),-1,3).transpose(1,0,2).copy()
    return pose,tri,edges(tri)

def batch_test(take,stride,count,source):
    m=Motion(take)
    seq=np.arange(0,len(m.samples),stride)
    if count:seq=seq[:count]
    src=Source(source or ART/('promise-'+m.name+'.glb'))
    skin=Skinned(src,'Skin')
    cloth=[]
    def panel(name,selector):
        material=Skinned(src,name)
        fields=make_points(material,selector(*material.mesh.p.T))
        assert material.names==skin.names
        cloth.append(fields[:2])
    def hand(side):
        return make_points(skin,side*skin.mesh.p[:,0]>.653)
    hands=hand(-1.),hand(1.)
    panel('Skin',lambda x,y,z:(abs(x)<.248)&(y>.667))
    panel('Rudraksha',lambda x,y,z:(y>1.205)&(abs(x)<.16))
    if m.name=='janaka':panel('CourtSilk',lambda x,y,z:y>.665)
    panel('RoadIndigo',lambda x,y,z:y>.668)
    panel('RoadJourneyBrocade',lambda x,y,z:y>.69)
    panel('RoadSaffron',lambda x,y,z:y>.686)
    pos=[f for f,t in cloth]
    tri=[t for f,t in cloth]
    start=time.monotonic()
    result=np.zeros((len(seq),3),int)
    batch=28
    off=np.arange(batch,dtype='f')
    grid=np.stack([2.*(off%6),2.*(off//6),.0*off],1)[:,None,:]
    for k in range(0,len(seq),batch):
        samples=seq[k:k+batch]
        b=m.matrices(samples,skin.names).transpose(1,3,0,2).reshape(len(skin.names)*4,-1)
        count=len(samples)
        pair=[f(b) for f,t,e in hands]
        positioned=[f(b) for f in pos]
        for side in [0,1]:
            exterior=pair[side]
            low=exterior.min(1)[:,None]
            high=exterior.max(1)[:,None]
            triangles=[]
            # Each pose occupies a separate cell, beyond the reach of all
            # rays for the adjacent pose. No change to component distances.
            for points,t in zip(positioned,tri):
                pts=(points>=low-.022)&(points<=high+.022)
                nearby=pts[:,:,0]&pts[:,:,1]&pts[:,:,2]
                intersects=nearby[:,t[:,0]]|nearby[:,t[:,1]]|nearby[:,t[:,2]]
                cells,faces=np.nonzero(intersects)
                if len(cells):
                    triangles.append(points[cells[:,None],t[faces]]+grid[cells])
            if triangles:
                mesh=Tracer(np.vstack(triangles))
                a,c=hands[side][2]
                q=exterior[:,a]
                ray=exterior[:,c]-q
                q+=grid[:count]
                dist=mesh.first(q.reshape(-1,3),ray.reshape(-1,3),1.).reshape(count,-1)
                result[k:k+count,side]=((dist>.00001)&(dist<.99999)).sum(1)
        for i in range(count):
            result[k+i,2]=touch(pair[0][i],pair[1][i],hands[0][2],hands[1][1])
        if k%(batch*60)==0:print(k,'of',len(seq),'elapsed',round(time.monotonic()-start,1),flush=True)
    print('total',len(seq),'hits',int(np.sum(result.sum(1)>0)), 'peaks',result.max(0))
    for i in np.where(result.sum(1)>0)[0][:15]:
        print(seq[i],m.samples[seq[i]][:3],result[i])
    np.savez(CACHE/(take+'-dense.npz'),seq=seq,counts=result)

if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('take')
    p.add_argument('--source')
    p.add_argument('--stride',type=int,default=1)
    p.add_argument('--count',type=int)
    a=p.parse_args()
    batch_test(a.take,a.stride,a.count,a.source)
