"""Visible ear and cheek clearance for the swinging part of the bells."""
from regalia import *
from scan import Motion


def measure(src,motion,seq,test_hair=False):
    face=Source(ART/'sita-portrait.glb')
    probe=Surface.read(face,next(parts(face))[1])
    obstacle=[probe.cloud(PIVOT)]
    if test_hair:
        h=Skinned(src,'Hair')
        keep=h.mesh.p[h.mesh.tri,1].max(1)>1.613
        obstacle.append(h.mesh.cloud()[keep])
    trace=Tracer(np.vstack(obstacle))
    gold=Skinned(src,'Jewellery')
    for label,p in EAR.items():
        side=np.sign(p[0])
        which=gold.names.index(label)
        at=(gold.mesh.p-PIVOT)*1000.
        region=(gold.joints[:,0]==which)&(at[:,1]<(p[1]-9.91))
        ids=np.flatnonzero(region)
        result=[]
        where=[]
        for k in range(0,len(seq),148):
            frames=seq[k:k+148]
            matrices=motion.matrices(frames,['Head',label])
            parent=np.linalg.inv(matrices[:,0,:,:3])
            pose=matrices[:,1]
            transform=parent@pose[:,:,:3]
            shift=np.einsum('bij,bj->bi',parent,pose[:,:,3]-matrices[:,0,:,3])
            xyz=np.einsum('bij,nj->bni',transform,gold.mesh.p[ids])+shift[:,None,:]
            flat=xyz.reshape(-1,3)
            ray=np.zeros_like(flat)
            ray[:,0]=-side
            gap=trace.first(flat-.035*ray,ray,.096).reshape(len(frames),-1)-.035
            result.extend(gap.min(1))
            where.extend(xyz[np.arange(len(gap)),gap.argmin(1)])
        d=np.asarray(result)*1000.
        worst=np.argmin(d)
        print(label,len(ids),'points',len(d),'poses',np.sum(d<0.),'overlap',
              np.round(np.percentile(d,[0.,5.,50.,95.,100.]),2),'mm closest',
              np.round((where[worst]-PIVOT)*1000.,2),'at',motion.samples[seq[worst]][:3])


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('prefix')
    cli.add_argument('take')
    cli.add_argument('--stride',type=int,default=1)
    cli.add_argument('--hair',action='store_true')
    args=cli.parse_args()
    m=Motion(args.take)
    for name,scene in [('videha','janaka'),('bride','wedding')]:
        src=Source(CACHE/(args.prefix+'-promise-'+name+'.glb'))
        seq=np.flatnonzero(m.areas==scene)[::args.stride]
        print(scene)
        measure(src,m,seq,args.hair)
