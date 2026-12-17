"""Short hair at the transition from skin to the swept waves of the crown."""
from study import ART, Source, Surface, PIVOT, np, unit, mix, smooth, parts, head_name, shape_quality
from surface import Tracer
from drape_scan import connected


def sweep(arrays, role, count=436):
    # Read the head from the same pose used for the lashes and brow. Use
    # the brow shell itself as a guide, excluding the eyes and the new brows.
    head=Source(ART/head_name(role))
    face=Surface.read(head,next(parts(head))[1])
    part=connected(face)
    shell=part==np.bincount(part).argmax()
    surface=Tracer((face.p+PIVOT)[face.tri[shell[face.tri].all(1)]])
    def grid(attr,rim,start):
        line=arrays[attr][0][193*rim:193*(rim+1)]
        pos=start%192.
        i=np.floor(pos).astype(int)
        return mix(line[i],line[i+1],pos-i)
    # The meridian index on each crown follows the direction of the part.
    # Form irregular bunches, with smaller gaps and more variation along
    # the temple than the forehead.
    rng=np.random.default_rng(1851 if role=='rama' else 2205)
    lead=-.22 if role=='rama' else .28
    a=np.linspace(-39.,39.,count)+rng.uniform(-.162,.162,count)
    a+=.119*np.sin(2.37*a+lead)+.046*np.sin(5.71*a)
    outer=smooth(np.abs(a),14.,29.)
    sign=np.tanh(.16*a)
    base=grid('POSITION',0,a)
    direction=unit((base-PIVOT+[0.,0.,.012])*[1.,0.,1.])
    start=1.59+.44*np.sin(a*.89+lead)+.19*np.cos(a*2.3)+.21*outer
    start+=rng.uniform(-.59,.79,count)
    width=rng.uniform(.18,.389,count)
    fine=rng.random(count)<.176
    start[fine]+=rng.uniform(.5,1.63,fine.sum())
    width[fine]*=.622
    length=rng.uniform(.85,1.19,count)
    turn=sign*(.43+.84*outer)+lead+.42*np.sin(a*.577+lead)
    turn+=rng.uniform(-.43,.48,count)
    scalp=arrays['POSITION'][0][:40*193].reshape(40,193,3)
    panels=scalp[:7,:-1];opposite=scalp[1:8,1:]
    crown=Tracer(np.concatenate([np.stack([panels,scalp[:7,1:],opposite],2),
                                 np.stack([panels,opposite,scalp[1:8,:-1]],2)]).reshape(-1,3,3))
    # Find where the swept hair first covers the forehead. The wave and
    # its return are both curved and the seam is higher at the temples.
    dy=np.linspace(-.006,.012,91)
    point=base[:,None]+direction[:,None]*.08+dy[None,:,None]*np.array([0.,1.,0.])
    ray=np.broadcast_to(-direction[:,None],point.shape).reshape(-1,3)
    visible=crown.first(point.reshape(-1,3),ray,.126)<surface.first(point.reshape(-1,3),ray,.126)
    found=visible.reshape(count,len(dy))
    if not found.any(1).all():raise ValueError('A guide has no hair above it')
    gap=dy[found.argmax(1)]
    middle=grid('POSITION',2,a+turn)
    finish=grid('POSITION',4,a+turn*1.06)
    # Cast inwards to root each hair. Follow the skin for the first
    # two millimetres before curving away into the combed locks.
    def trace(portion):
        at=grid('POSITION',0,a+turn*(portion-.72)*.18)
        origin=at+direction*.080
        origin[:,1]+=gap-.001*start*(1.-portion)
        dist=surface.first(origin,-direction,.135)
        if np.max(dist)>.134:
            raise ValueError('Missing a forehead root')
        return origin-direction*np.minimum(.088,dist)[:,None]
    p=trace(-.09)
    q=trace(.38)
    r=trace(.74)
    outward=.001*direction*length[:,None]
    upper=r+.71*(r-q)
    join=.61*upper+.39*middle
    route=np.stack((p-.12*outward,q+.69*outward,r+1.25*outward,
                    upper+1.31*outward,join+1.86*outward,
                    middle+.44*outward,finish-2.91*outward),1)
    n=route.shape[1]
    norm=grid('NORMAL',3,a+turn)
    variation=(.139*np.cos(a*2.315))[:,None,None]
    t=np.linspace(.0,1.,n)[None,:,None]
    coords=(1.-t)*grid('TEXCOORD_0',1,a)[:,None]+t*grid('TEXCOORD_0',4,a+turn)[:,None]
    weave=(1.-t)*grid('TEXCOORD_1',1,a)[:,None]+t*grid('TEXCOORD_1',4,a+turn)[:,None]
    return filaments(arrays,role,route,direction,norm,variation,width,coords,weave)


def filaments(arrays,role,route,direction,norm,variation,width,coords,weave,valid=None):
    count,n=route.shape[:2]
    t=np.linspace(.0,1.,n)[None,:,None]
    along=unit(np.gradient(route,axis=1))
    guide=unit(direction[:,None]*(1.-t)+norm[:,None]*t)
    tangent=unit(np.cross(along,guide))
    normal=unit(np.cross(tangent,along))
    wave=variation*np.sin(np.pi*t)
    route+=tangent*wave*.001
    scale=width[:,None,None]*.001*np.array([.25,.68,.94,1.,1.05,.84,.58])[None,:,None]
    pos=np.stack((route-scale*tangent,route+scale*tangent),2)
    def both(x):
        return np.repeat(x.reshape(count*n,-1),2,axis=0)
    def repeat(x):
        return np.repeat(x,2*n,axis=0)
    frame=np.c_[both(tangent),np.ones(2*n*count)]
    weave=both(weave)
    weave[::2,0]-=.004
    shade=np.broadcast_to(np.array([1.,.756,.41,.189,.073,.05,.0])[None,:],(count,n))
    color=both(np.stack([shade,np.zeros_like(shade),np.ones_like(shade),np.ones_like(shade)],-1))
    data=dict(POSITION=pos.reshape(-1,3),NORMAL=both(normal),TEXCOORD_0=both(coords),TANGENT=frame,
              TEXCOORD_1=weave,COLOR_0=color)
    for k in ['JOINTS_0','WEIGHTS_0']:
        data[k]=repeat(np.tile(arrays[k][0][0],(count,1)))
    def faces(rows):
        first=2*np.arange(n*rows).reshape(rows,n)[:,:-1].ravel()
        tri=first[:,None,None]+np.array([[0,1,2],[1,3,2]])[None,:,:]
        return tri.reshape(-1,3)
    # Some rays see the far side of the folded return. Reject the whole
    # guide if it doubles back or spans a gap over the temple.
    quality=shape_quality(data['POSITION'],data['NORMAL'],faces(count))
    keep=np.min(quality.reshape(count,-1),axis=1)>.001
    length=np.linalg.norm(np.diff(route,axis=1),axis=2)
    keep &= (length[:,:3].max(1)<.0057)&(length[:,3:5].max(1)<.0088)
    if valid is not None:keep &= valid
    for k,v in arrays.items():
        assert np.isfinite(data[k]).all() and data[k].shape==(2*n*count,v[0].shape[1])
        v.append(data[k][np.repeat(keep,2*n)])
    number=keep.sum()
    print(role,'hairline',number,'hairs',n,'rings')
    return faces(number),2*n*number
