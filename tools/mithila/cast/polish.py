"""Refit only the local patches still compressed after the primary fit."""
from scan import Motion, Skinned, orientation
from deformation import Fit, farthest, zone, apply_fit
from surface import ART, Source, CACHE, np
from anatomy import smooth_normals
from scipy.optimize import minimize
from time import monotonic
from argparse import ArgumentParser


def repair(motion,skin,part,passes):
    start=monotonic()
    geo=skin.mesh
    seq=np.arange(len(motion.samples))
    mask=zone(geo.p,part)
    faces=mask[geo.tri].any(1)
    fname='local-evaluation-'+part
    summary=orientation(skin,motion,faces,seq,fname)
    stats=np.load(CACHE/(fname+'.npz'))
    all_q=stats['q']
    minimum=all_q.min(0)
    print(part,len(seq),'frames',int((all_q<0).sum()),'folds',float(minimum.min()),flush=True)
    ids=stats['indices'][minimum<.029]
    if not len(ids):return
    targets=np.unique(geo.tri[ids])
    _,weld=np.unique(geo.p.round(5),axis=0,return_inverse=True)
    # Include the next ring so the new weights ease into the unchanged skin.
    ring=np.isin(weld[geo.tri],weld[targets]).any(1)
    selected=mask&np.isin(weld,weld[geo.tri[ring]].ravel())
    p=Fit(skin,motion,part,seq,selected)
    if p.hand:p.delta=1.85
    elif p.upper:p.delta=2.7
    else:p.delta=1.55
    p.change=.125
    x=np.zeros(7*p.count)
    limits=np.full((p.count,3),p.delta)
    lo=np.hstack((-limits,np.maximum(-p.change,-p.w[:p.count])*p.scale))
    hi=np.hstack((limits,np.minimum(p.change,1.-p.w[:p.count])*p.scale))
    bounds=list(zip(lo.ravel(),hi.ravel()))
    valid=np.arange(len(p.frames))
    q=p.check(x,valid)
    examples=farthest(p.frames,24)
    best=np.inf
    for lap in range(passes):
        # Take the frame most compressing each still endangered triangle.
        k=np.unique(q[:,q.min(0)<.082].argmin(0))
        if len(k)>16:k=k[farthest(p.frames[k],16)]
        examples=np.unique(np.r_[examples,k])
        p.prepare(examples,x)
        p.margin.fill([.127,.095,.081,.063,.048,.037][min(lap,5)])
        settings=(max(.0,.18*(.42**lap)),1.,max(.00005,.088*(.29**lap)))
        sol=minimize(p.evaluate,x,args=(settings,),method='L-BFGS-B',jac=True,bounds=bounds,
                     options={'maxiter':230,'ftol':7.e-12,'gtol':1.e-8})
        x=sol.x
        q=p.check(x,valid)
        error=np.minimum(.0,q-.012)
        score=np.sum(error**2)+12.*np.max(error**2)
        d,w,z=p.unpack(x)
        print('local',lap,'area',p.count,'poses',len(examples),'energy',round(sol.fun,4),
              'folds',np.sum(q<0),'worst',round(q.min(),5),
              'move',round(np.linalg.norm(d,axis=1).max(),3),
              't',round(monotonic()-start,2),flush=True)
        if score<best:
            best=score
            p.save(x,prefix='local')
        if q.min()>.012:break


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('label')
    p.add_argument('--zones',default='shoulderR,shoulderL,elbowR,elbowL,handR,handL')
    p.add_argument('--passes',type=int,default=7)
    args=p.parse_args()
    motion=Motion(args.label)
    skin=Skinned(Source(CACHE/'fit-source.glb'),'Skin')
    g=skin.mesh
    prior=g.p.copy()
    apply_fit(g.p,skin.joints,skin.weights,'rama')
    active=(abs(prior[:,0])<.595)&(prior[:,1]>1.178)&(prior[:,1]<1.54)
    g.n=smooth_normals(g.p,g.tri,g.n,active)
    for z in args.zones.split(','):
        repair(motion,skin,z,args.passes)
