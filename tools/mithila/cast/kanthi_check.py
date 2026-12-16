"""Compare the front of the chain and the pendant against the final posed skin."""
from scan import *
from argparse import ArgumentParser


def sample(src,seq,m):
    skin=Skinned(src,'Skin')
    g=skin.mesh
    garment=Skinned(src,'Jewellery')
    p=garment.mesh.p
    ids=np.flatnonzero(p[:,1]<1.606)
    if len(ids)==0:raise ValueError('No necklace found')
    active=(g.p[:,1]>1.452)&(np.abs(g.p[:,0])<.136)
    keep=active[g.tri].all(1)
    idx,tri=np.unique(g.tri[keep],return_inverse=True)
    tri=tri.reshape(-1,3)
    q=p[ids]-[.0,1.565,-.005]
    q[:,1]=np.interp(p[ids,1],[1.496,1.528,1.557,1.578,1.59],[.113,.068,.033,.002,.0])
    outward=unit(q)
    result=[]
    for lo in range(0,len(seq),32):
        keys=seq[lo:lo+32]
        chain=garment.pose(m,keys,ids,False)
        body=skin.pose(m,keys,idx,False)
        axis=m.matrices(keys,['spine_03'])[:,0,:,:3]
        for v,b,rot in zip(chain,body,axis):
            n=unit(outward@rot.T)
            d=Tracer(b[tri]).first(v+.018*n,-n,.058)
            result.append((d-.018)*1000.)
    data=np.vstack(result)
    print('necklace vertices',len(ids),'poses',len(seq))
    for part,include in [('total',ids>=0),('pendant',p[ids,1]<1.515),('inner',p[ids,1]>1.579),
                         ('front',p[ids,2]>.009),('back',p[ids,2]<.0)]:
        if not np.any(include):continue
        gap=data[:,include].min(1)
        broken=data[:,include].min(0)<.0
        j=np.argmin(data[:,include].min(0))
        print(part,'overlap',np.sum(gap<0.),'affected',broken.sum(),'minimum mm',
              np.round(np.percentile(gap,[0.,5.,50.,95.,100.]),3),
              'at',np.round(p[ids[include][j]]*1000.,2))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('prefix')
    cli.add_argument('take')
    cli.add_argument('--stride',type=int,default=48)
    args=cli.parse_args()
    motion=Motion(args.take)
    for name,scene in [('videha','janaka'),('bride','wedding')]:
        src=Source(CACHE/(args.prefix+'-promise-'+name+'.glb'))
        seq=np.flatnonzero(motion.areas==scene)[::args.stride]
        print(name)
        sample(src,seq,motion)
