"""Small bracelets fitted to the wrist of the near festival figures.

Find the section on the full skin using surface coordinates. Those same
coordinates transfer the cuff into all four of the animated poses. The
rolled edge and inlay share their vertices and use the crowd material.
"""
from study import np, unit
from surface import Tracer
from visitor_finery import GOLD, ROSE, WOOD, IVORY, lattice
from scipy.ndimage import gaussian_filter1d


def cuff(kind,side,layer,rest,poses,tri):
    at=(.683 if kind in (0,3,6) else .669)-layer*.016
    if layer==2:at=.397
    width=(.0115,.0088)[layer] if kind in (0,3,6) else .016
    if layer==2:width=.032
    steps=22
    x,y,z=rest.T
    mask=(abs(x-side*at)<.088)&(y>1.29)
    skin=tri[mask[tri].any(1)]
    close=(abs(x-side*at)<.038)&(y>1.29)
    if not close.any():raise ValueError((kind,'no wrist'))
    axis=np.array([at*side,(y[close].max()+y[close].min())*.5,(z[close].max()+z[close].min())*.5])
    a=np.arange(steps)*(np.pi*2./steps)
    radial=np.stack([a*0.,np.sin(a),np.cos(a)],1)
    span=.119 if layer==2 else .09
    starts=axis+radial*span
    offsets=np.array([-.5,-.47,-.27,-.18,.18,.27,.47,.5])
    offsets*=width*side
    probe=(starts[None]+offsets[:,None,None]*np.array([1.,.0,.0])).reshape(-1,3)
    normals=np.ascontiguousarray(np.tile(radial,(len(offsets),1)),dtype='f')
    tracer=Tracer(rest[skin])
    ray=tracer.first(probe,-normals,span+.009)
    ix=tracer.scene.run(np.ascontiguousarray(probe,dtype='f'),-normals)
    if (ix<0).any() or ray.max()>span-.003:raise ValueError((kind,side,layer,'incomplete wrist',len(skin),ray.max(),np.sum(ix<0)))
    hits=skin[ix]
    centre=probe-ray[:,None]*normals
    a,b,c=rest[hits].transpose(1,0,2)
    coeff=(np.linalg.pinv(np.stack([b-a,c-a],2))@(centre-a)[:,:,None])[:,:,0]
    weights=np.c_[1.-coeff.sum(1),coeff]
    edges=np.einsum('tnki,nk->tni',poses[:,hits],weights).reshape(4,len(offsets),steps,3)
    edges=gaussian_filter1d(edges,.56,axis=2,mode='wrap')
    direction=unit(edges-edges.mean(2,keepdims=True))
    roll=np.array([2.87,4.04,4.66,3.82,3.82,4.66,4.04,2.87])*.001
    if kind==5 and side>0:
        # Inside the fold of this guest's bent wrist the square edge
        # of the old hand surface stands proud of the average radius.
        roll+=.00081
    final=edges+direction*roll[None,:,None,None]
    bend=np.gradient(final,axis=1)
    length=np.roll(final,-1,2)-np.roll(final,1,2)
    n=unit(np.cross(bend,length))*side
    shade=np.array([.73,.89,1.,.9,.9,1.,.89,.73])
    metal=np.asarray(GOLD)*(.96 if layer==0 else .85)
    tint=np.repeat((shade[:,None]*metal)[...,None,:],steps,axis=1)
    stone=(ROSE,WOOD,WOOD,IVORY,ROSE,WOOD,IVORY)[kind]
    tint[3:5]=np.array(stone)*.88 if not layer else .97*np.array(GOLD)
    idx=lattice(len(offsets),steps)
    if side<0:idx=idx[:,::-1]
    return centre,final.reshape(4,-1,3),n.reshape(4,-1,3),idx,tint.reshape(-1,3),4


def bracelets(kind,rest,p,tri,tags):
    use=tags==0
    skin=tri[use[tri].all(1)]
    for side in (-1,1):
        if kind==4:yield cuff(kind,side,2,rest,p,skin)
        for layer in range(2 if kind in (0,3,6) else 1):
            yield cuff(kind,side,layer,rest,p,skin)
