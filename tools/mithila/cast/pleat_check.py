"""Find fabric crossing the lower piping of the travelling belt in motion."""
from scan import *
from argparse import ArgumentParser


def gaps(src,motion,stride,limit):
    cloth=Skinned(src,'RoadSaffron')
    belt=Skinned(src,'RoadJourneyBrocade')
    g=belt.mesh
    ids=np.arange(81*(limit+1))
    mid=g.p[ids].copy()
    mid[:,1]=0.
    mid[:,2]-=.012
    g.n[ids]=unit(mid)
    rest=cloth.mesh
    trio=rest.tri[np.max(rest.p[rest.tri,1],axis=1)>.877]
    ix,t=np.unique(trio,return_inverse=True)
    t=t.reshape(-1,3)
    seq=np.flatnonzero(motion.areas=='road')[::stride]
    rows=[]
    for lo in range(0,len(seq),36):
        frames=seq[lo:lo+36]
        p,n=belt.pose(motion,frames,ids)
        xyz=cloth.pose(motion,frames,ix,False)[:,t]
        for a,b,c in zip(p,n,xyz):
            a=a.reshape(-1,81,3)
            b=b.reshape(-1,81,3)
            points=np.stack([a[:,:-1],.5*(a[:,:-1]+a[:,1:])],axis=2).reshape(-1,3)
            normals=unit(np.stack([b[:,:-1],.5*(b[:,:-1]+b[:,1:])],axis=2).reshape(-1,3))
            depth=Tracer(c).first(points+.078*normals,-normals,.16)
            rows.append(((depth-.078)*1000.).reshape(-1,80,2))
    gap=np.array(rows)
    print('tested',len(seq),'road poses. Peak overlap per sector (mm)')
    lose=gap.min((0,1,3))
    print('all',int((lose<0.).sum()),'negative. Worst areas',
          [(int(k),int(round(lose[k]))) for k in np.argsort(lose)[:6]])
    print('rear',np.rint(lose[21:60]).astype(int))
    return gap


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('source')
    cli.add_argument('role')
    cli.add_argument('--stride',type=int,default=37)
    cli.add_argument('--rows',type=int,default=5)
    a=cli.parse_args()
    src=Source(CACHE/(a.source+'-promise-'+a.role+'.glb'))
    gap=gaps(src,Motion('lakshmana-step5' if a.role=='lakshmana' else 'rama-ease3'),a.stride,a.rows)
    np.save(CACHE/(a.source+'-over-'+a.role+'.npy'),gap)