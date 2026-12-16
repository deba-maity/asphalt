"""Move local skin influences to keep small elbow and shoulder faces open.

Use a small domain around faces found by scan.py. Concatenate solved
regions in bind space, once, then run another scan on the assembled actor.
"""
from surface import *
from scan import Skinned,Motion
from deformation import Fit
from argparse import ArgumentParser


def domains(skin,measure,margin):
    g=skin.mesh
    bad=measure['indices'][measure['q'].min(0)<margin]
    weld=np.unique(np.round(g.p,5),axis=0,return_inverse=True)[1]
    xyz=g.p[g.tri[bad]].mean(1)
    x,y,z=xyz.T
    left=x>=0.
    side=np.where(left,'L','R')
    band=np.select([y<.34,y<1.21,abs(x)<.112,abs(x)<.362,abs(x)<.635],
                   ['arch','leg','chest','shoulder','elbow'],default='hand')
    keys=np.char.add(band,side)
    used=np.zeros(len(g.p),bool)
    for key in np.unique(keys):
        ids=bad[keys==key]
        hit=np.isin(weld,np.unique(weld[g.tri[ids]]))
        area=g.tri[hit[g.tri].any(1)]
        target=np.isin(weld,np.unique(weld[area]))
        target&=~used
        # The two fitted costumes share the whole skinned torso below the rim.
        upper=1.579 if 'BraidMiddle' in skin.names else 1.552
        target&=(g.p[:,1]>.019)&(g.p[:,1]<upper)
        if np.any(target):
            yield key,target
            used|=target


def solve(path,source,take,scan,label,passes,margin,skip):
    b=copy_scene(source)
    motion=Motion(take)
    skin=Skinned(source,'Skin')
    seq=np.arange(len(motion.samples))
    g=skin.mesh
    p,j,w=g.p.copy(),skin.joints.copy(),skin.weights.copy()
    for part,active in domains(skin,np.load(CACHE/(scan+'.npz')),margin):
        f=CACHE/(label+'-'+motion.name+'-'+part+'.npz')
        if not (skip and f.exists()):
            trial=Fit(skin,motion,part,seq,active)
            if part.startswith('arch'):
                trial.delta=2.26
                trial.change=.115
                trial.scale=24.
            if part.startswith('chest'):
                trial.delta=2.48
                trial.change=.106
            x=trial.train(passes)
            trial.save(x,prefix=label)
            validation=trial.check(x,np.arange(len(seq)+1))
            print('full scan',part,'min',validation.min(),'folds',np.sum(validation<0.),flush=True)
        data=np.load(f)
        which=data['indices']
        assert np.max(abs(p[which]-data['before']))<.00003
        p[which],j[which],w[which]=data['points'],data['joints'],data['weights']
    assert np.array_equal(p[g.p[:,1]<=.0189],g.p[g.p[:,1]<=.0189])
    assert np.max(abs(w.sum(1)-1.))<1.e-4
    print('peak adjustment',np.max(np.linalg.norm(g.p-p,axis=1))*1000.,'mm',flush=True)
    attr=dict(parts(reader(b)))['Skin']['attributes']
    attr['POSITION']=b.array(p)
    attr['JOINTS_0']=b.array(j,'VEC4',5123)
    attr['WEIGHTS_0']=b.array(w)
    save(b,path)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('source')
    cli.add_argument('take')
    cli.add_argument('label')
    cli.add_argument('--scan')
    cli.add_argument('--passes',type=int,default=7)
    cli.add_argument('--margin',type=float,default=.0135)
    cli.add_argument('--reuse',action='store_true')
    args=cli.parse_args()
    name='-promise-'+args.role+'.glb'
    solve(CACHE/(args.label+name),Source(CACHE/(args.source+name)),args.take,args.scan or args.take+'-scan',
          args.label,args.passes,args.margin,args.reuse)
