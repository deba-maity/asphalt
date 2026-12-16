"""Fit deforming toe and ankle creases to the animated bare foot.
Keep the planted sole and all leg animation fixed. No runtime IK required.
"""
import argparse
from scan import Motion, Skinned, orientation
from surface import np, CACHE, Source, ART, parts, copy_scene, save, reader
from deformation import Fit


def inspect(skin,motion,key):
    seq=np.arange(len(motion.samples))
    y=skin.mesh.p[skin.mesh.tri,1].mean(1)
    results=orientation(skin,motion,y<.278,seq,key)
    print(results['lower'],flush=True)


def improve(skin,motion,key,steps):
    sequence=np.arange(len(motion.samples))
    data=np.load(CACHE/(key+'.npz'))
    affected=data['indices'][data['q'].min(0)<.022]
    geo=skin.mesh
    _,weld=np.unique(np.round(geo.p,5),axis=0,return_inverse=True)
    touched=np.isin(weld,np.unique(weld[geo.tri[affected]]))
    active=geo.tri[touched[geo.tri].any(1)]
    region=np.isin(weld,np.unique(weld[active]))&(geo.p[:,1]>.019)
    for side,sign in [('L',1.),('R',-1.)]:
        selected=region&(geo.p[:,0]*sign>0.)
        if not selected.any():continue
        trial=Fit(skin,motion,'arch'+side,sequence,selected)
        trial.delta=2.41
        trial.change=.115
        trial.scale=24.
        x=trial.train(steps)
        trial.save(x,prefix=key)
        validation=trial.check(x,np.arange(len(sequence)+1))
        print('full scan',side,'min',validation.min(),'folds',np.sum(validation<0.),flush=True)


def apply(old,new,role,key):
    src=Source(old)
    body=Skinned(src,'Skin')
    p,j,w=body.mesh.p.copy(),body.joints.copy(),body.weights.copy()
    for side in ('L','R'):
        path=CACHE/(key+'-'+role+'-arch'+side+'.npz')
        if not path.is_file():continue
        data=np.load(path)
        which=data['indices']
        assert np.max(abs(p[which]-data['before']))<.00003
        assert p[which,1].min()>.0189
        p[which],j[which],w[which]=data['points'],data['joints'],data['weights']
    assert np.array_equal(p[body.mesh.p[:,1]<=.0189],body.mesh.p[body.mesh.p[:,1]<=.0189])
    assert np.max(abs(w.sum(1)-1.))<1.e-4
    b=copy_scene(src)
    attr=dict(parts(reader(b)))['Skin']['attributes']
    attr['POSITION']=b.array(p)
    attr['JOINTS_0']=b.array(j,'VEC4',5123)
    attr['WEIGHTS_0']=b.array(w)
    save(b,new)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('--scan',default='rama-legs')
    parser.add_argument('--steps',type=int,default=8)
    parser.add_argument('--rescan',action='store_true')
    args=parser.parse_args()
    motion=Motion(args.motion)
    source=CACHE/('clean-promise-'+motion.name+'.glb')
    garment=Skinned(Source(source),'Skin')
    if args.rescan:inspect(garment,motion,args.scan)
    improve(garment,motion,args.scan,args.steps)
    new=CACHE/('stride-promise-'+motion.name+'.glb')
    apply(source,new,motion.name,args.scan)
    inspect(Skinned(Source(new),'Skin'),motion,args.scan+'-polished')
