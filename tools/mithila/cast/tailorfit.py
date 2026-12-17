"""Balance the compressed shoulder panels across all performed postures."""
from scan import *
from deformation import Fit
from argparse import ArgumentParser


def fit(stem,take,label,piece,passes,costume='videha'):
    src=Source(CACHE/(stem+'-promise-'+costume+'.glb'))
    take=Motion(take)
    item=Skinned(src,piece)
    g=item.mesh
    seq=np.arange(0,len(take.samples),11)
    if piece=='Choli':
        seq=np.unique(np.r_[seq,np.flatnonzero((take.areas=='wedding')&(take.times>=18.35)&(take.times<=18.82))])
    select=np.ones(len(g.tri),bool)
    if piece=='Drape':select=g.tri.min(1)>=161*42
    report=orientation(item,take,select,seq,'garment-'+piece)
    data=np.load(CACHE/('garment-'+piece+'.npz'))
    ids=data['indices'][data['q'].min(0)<.002]
    bad_points=np.unique(g.tri[ids])
    full=np.zeros(len(g.p),bool)
    full[bad_points]=True
    extra=g.tri[full[g.tri].any(1)]
    full[np.unique(extra)]=True
    print(piece,'peak',report['peak'],'faces',len(ids),'points',len(bad_points))
    x,y,z=g.p.T
    collar=np.abs(x)<=.117
    used=np.zeros_like(full)
    for name,where in [('fold',collar),('shoulderR',x<-.117),('shoulderL',x>.117)]:
        if not (full&where).any():continue
        keep=full&where&~used
        key=piece+'-'+name
        kind='silk' if 'CuffRightRoll' in item.names else name
        job=Fit(item,take,kind,seq,keep)
        # A reference in motion space for the fitted cap. This costume
        # never plays the unposed T stand, including during loading.
        job.matrices[0]=job.matrices[1]
        job.frames[0]=job.frames[1]
        job.part=key
        if name.startswith('shoulder'):
            job.delta=9.2
            job.change=.22
            job.scale=66.
        else:
            job.delta=1.85
            job.change=.075
        result=job.train(passes)
        job.save(result,label)
        used|=keep


def corrected(layer,label,piece):
    f,tri=layer
    for name in ['fold','shoulderR','shoulderL']:
        path=CACHE/(label+'-sita-'+piece+'-'+name+'.npz')
        if not path.exists():continue
        d=np.load(path)
        ids=d['indices']
        assert np.max(abs(f['POSITION'][ids]-d['before']))<.000031
        for key,field in [('POSITION','points'),('JOINTS_0','joints'),('WEIGHTS_0','weights')]:
            f[key][ids]=d[field]
    return f,tri


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('stem')
    cli.add_argument('take')
    cli.add_argument('label')
    cli.add_argument('piece')
    cli.add_argument('--passes',type=int,default=6)
    a=cli.parse_args()
    fit(a.stem,a.take,a.label,a.piece,a.passes)