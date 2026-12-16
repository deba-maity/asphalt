"""Measure clearance under the veil from its actual moving frame."""
from scan import *
from argparse import ArgumentParser


def check(source,motion,stride,case):
    veil=Skinned(source,'WeddingVeil')
    g=veil.mesh
    cloth=Skinned(source,case)
    outer=cloth.mesh
    t=outer.tri
    if case in ['Choli','Drape','Jewellery']:
        t=t[outer.p[t,1].max(1)>1.203]
    ids,tri=np.unique(t,return_inverse=True)
    seq=np.flatnonzero(motion.areas=='wedding')[::stride]
    gap=[]
    labels=[]
    v=np.arange(len(g.p))
    for i in range(0,len(seq),12):
        frames=seq[i:i+12]
        pts,normal=veil.pose(motion,frames,v)
        obstacles=cloth.pose(motion,frames,ids,False)
        for j,(p,n,c) in enumerate(zip(pts,normal,obstacles)):
            tracer=Tracer(c[tri])
            d=tracer.first(p+.051*n,-n,.1)
            gap.append((d-.051)*1.e3)
            labels.append(motion.samples[frames[j]][1])
    gap=np.asarray(gap)
    print(case,'n',len(seq),'mm',np.round(np.percentile(gap,[0,.05,1,25]),2),
          'vertices with intrusion',np.sum(gap.min(0)<0.))
    for name in np.unique(labels):
        m=np.array(labels)==name
        data=gap[m]
        j,k=np.unravel_index(data.argmin(),data.shape)
        event=seq[m][j]
        region=g.p[k]
        print(name,'min',round(float(data.min()),2),'frame',event,'points',int((data<0.).sum(1).max()),
              'where',np.int32(region*1000.),'node',k//89,k%89)
    np.savez(CACHE/('veil-fit-'+case+'.npz'),gap=gap,seq=seq)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('source')
    cli.add_argument('take')
    cli.add_argument('parts')
    cli.add_argument('--stride',type=int,default=43)
    a=cli.parse_args()
    src=Source(CACHE/(a.source+'-promise-bride.glb'))
    for tag in a.parts.split(','):
        check(src,Motion(a.take),a.stride,tag)