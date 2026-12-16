"""Measure tuck clearance at vertices and triangle centres across the walk and jog."""
from scan import *
from argparse import ArgumentParser


def test(source,motion,step):
    fabric=Skinned(source,'RoadIndigo')
    skin=Skinned(source,'Skin')
    g=fabric.mesh
    tri=g.tri
    eligible=(tri.max(1)<2147)&((tri%113).min(1)>=49)&((tri%113).max(1)<=69)
    ids,t=np.unique(tri[eligible],return_inverse=True)
    t=t.reshape(-1,3)
    i,j=np.divmod(ids,113)
    active=g.p[ids,1]>1.054
    samples=np.r_[g.p[ids],g.p[ids][t].mean(1)]
    active=samples[:,1]>1.054
    s=skin.mesh
    z=s.p[s.tri].mean(1)
    inside=(z[:,1]>.94)&(z[:,1]<1.36)&(z[:,0]<.147)&(z[:,0]>-.205)
    ind,sides=np.unique(s.tri[inside],return_inverse=True)
    sides=sides.reshape(-1,3)
    seq=np.flatnonzero(motion.areas=='road')[::step]
    print('front normals',orientation(fabric,motion,eligible,seq)['lower'])
    rows=[]
    for lo in range(0,len(seq),34):
        q=seq[lo:lo+34]
        p,n=fabric.pose(motion,q,ids)
        xyz=skin.pose(motion,q,ind,False)[:,sides]
        for a,b,c in zip(p,n,xyz):
            pts=np.r_[a,a[t].mean(1)]
            normals=unit(np.r_[b,b[t].mean(1)])
            distance=Tracer(c).first(pts+.041*normals,-normals,.102)
            rows.append(np.where(distance<.10199,(distance-.041)*1.e3,np.nan))
    minv=np.nanmin(rows,axis=0)
    worst=np.argsort(np.where(active,minv,99.))[:6]
    print('frames',len(seq),'overlap',np.sum(minv[active]<0.),'range mm',
          np.nanpercentile(minv[active],[0,1,10,50,90,99,100]).round(1))
    print('points',[((int(i[k]),int(j[k])) if k<len(ids) else ids[t[k-len(ids)]].tolist(), round(float(minv[k]),2)) for k in worst])


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('source')
    cli.add_argument('role')
    cli.add_argument('--stride',default=30,type=int)
    a=cli.parse_args()
    src=Source(CACHE/(a.source+'-promise-'+a.role+'.glb'))
    test(src,Motion('lakshmana-step5' if a.role=='lakshmana' else 'rama-ease3'),a.stride)
