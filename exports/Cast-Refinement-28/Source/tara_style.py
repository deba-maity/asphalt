"""The jasmine pin, loose lengths, and hanging bells of Tara."""

from math import pi, sin, cos
import numpy as np
from atelier import Metalwork


def hooks(M,g,frame,Q,stone):
    gold,sun,old,ruby,jade,pearl=M.metal[:6]
    for side,sign in (('r',-1.),('l',1.)):
        # Anchor the post to the distinct contours of the two ear lobes.
        near=np.array([sign*.076,.045,.028])
        lobe=Q[np.linalg.norm(Q-near,axis=1).argmin()]
        post=lobe+np.array([sign*.0059,.0004,.0086])
        root=post+[.0,-.0088,.0]
        g.oval(gold,lobe,[.0041,.0044,.0064],14,9)
        g.wire(gold,[lobe,post,root],.0021,9)
        g.oval(old,post,[.0084,.0088,.0048],21,12)
        g.oval(stone,post+[0.,0.,.005],[.0048,.0051,.0031],16,10)
        for j in range(10):
            t=pi*j/5.
            g.oval(gold,post+[.0072*sin(t),.0076*cos(t),.0031],.00244,9,5)
            g.oval(pearl,post+[.0072*sin(t),.0076*cos(t),.0044],.00169,8,6)
        bell=Metalwork(M)
        bell.oval(ruby,[.0,-.0021,.0],.0038,13,9)
        dome=np.array([.0,-.0156,.0])
        for j in range(14):
            t=j*pi/7.
            amp=np.array([sin(t),0.,cos(t)])
            arc=[dome+.0118*sin(a)*amp+[.0,.0104*cos(a),.0] for a in np.linspace(.0,1.74,15)]
            bell.wire(sun if j%2 else gold,arc,.00154,8)
            bell.oval(stone,dome+amp*.0099+[.0,.0044,.0],.0021,9,5)
            bell.oval(pearl,dome+amp*.0108+[.0,-.0061,.0],.00247,9,6)
        for v in (.0,-.0029):
            bell.wire(gold,[dome+[.0117*sin(t),v,.0117*cos(t)]for t in np.linspace(.0,2.*pi,37)],.0017,7)
        bell.oval(stone,dome+[.0,-.005,.0],[.0051,.0082,.0051],15,9)
        bell.oval(sun,dome+[.0,-.0133,.0],.00186,9,6)
        node=bell.finish(frame,'Kundala '+side)
        M.j['nodes'][node]['translation']=root.tolist()


def trailing(M,frame,hair):
    from locks import Comb
    rng=hair.seed
    for side,sign in (('r',-1.),('l',1.)):
        hair.g=Comb(M)
        root=np.array([sign*54.,86.,-38.])
        for j in range(31):
            u=j/30.
            phase=rng.uniform(-.41,.41)+sign*.93
            length=232.+119.*sin(1.62*u)+.71*j+rng.uniform(-19.,22.)
            path=[]
            for v in np.linspace(.0,1.,23):
                sweep=sin(pi*v)
                width=82.-23.*u+23.*sweep+12.*v*sin(8.*v+phase)
                x=sign*(width+7.8*sin(13.*v+phase+u)-9.*v)
                y=108.-36.*u-length*v
                z=5.-59.*u**.86-(165.+19.*u)*v**1.29
                z-=74.*sin(v*pi)+22.*sin(8.*v+3.*u)*v
                path.append([x,y,z])
            path[0]=root+[sign*4.,.0,-12.]
            scale=rng.uniform(1.6,5.4) if j%3 else rng.uniform(.351,.817)
            radius=np.array([.81,1.21,.94,.87,1.,.82,.46,.19,.009])*scale
            hair.lock(np.asarray(path)-root,radius,1 if j%3 else 0,49,
                      int(rng.choice([0,1,1,1,2])),7)
        # Free wisps overlap the smooth outer surface of the mane.
        for j in range(19):
            phase=rng.uniform(-.77,.72)+sign*.48
            height=rng.uniform(.65,1.15)
            path=[]
            for v in np.linspace(.0,1.,21):
                x=sign*(85.+7.*sin(10.*v+phase)+13.*v*sin(8.*v+phase))
                y=118.-247.*height*v
                z=8.-128.*v-58.*sin(v*pi)+14.*v*cos(15.*v+phase)
                path.append([x,y,z])
            path[0]=root
            hair.lock(np.asarray(path)-root,[.51,.61,.39,.28,.161,.02],0,46,j%4,5)
        tag='Trailing locks '+side
        hair.g.finish(frame,tag)
        M.j['nodes'][M.nameid(tag)]['translation']=(.001*root).tolist()


def sweep(hair):
    rng=hair.seed
    for sign in (-1.,1.):
        # The side sweep overlaps the hairline above the helix, then
        # curls into the wave at the back where the long hair is tied.
        for j in range(10,38):
            u=j/37.
            lift=2.1*sin(u*pi*2.+sign*.84)-13.9*(1.-u)**2
            shake=2.9*sin(1.19*j)
            path=[[sign*(38.+25.*u),163.-38.*u,81.-49.*u],
                  [sign*(51.+25.*u),167.-63.*u+lift,68.-40.*u],
                  [sign*(53.+30.*u),173.-80.*u+lift,41.-44.*u],
                  [sign*(63.+24.*u),176.-90.*u+lift,-11.-27.*u],
                  [sign*(65.+23.*u),166.-94.*u+shake,-58.-23.*u],
                  [sign*(69.+12.*u),143.-87.*u,-91.-3.*u],
                  [sign*(47.+26.*u),126.-99.*u,-124.+13.*u],
                  [sign*38.,109.-128.*u,-139.+9.*u]]
            thickness=.68 if j%4 else .24
            hair.lock(path,np.array([.67,2.6,3.07,3.42,3.31,3.8,2.9,.08])*thickness,
                      1,31,0 if j%5==0 else j%3,7)
        # Low fine hairs break up the regular outline of the original part.
        for j in range(103):
            u=rng.uniform(.0,.93)
            x=sign*(.66+72.*u)
            y=147.+7.*sin(1.34*pi*u)-27.*u*u
            z=102.-40.*u*u
            drift=rng.uniform(-1.4,3.1)
            rise=rng.uniform(-6.,.0)
            path=[[x,y+rise,z-4.],[x+1.1*sign,y-2.,z+1.+drift],
                  [x+6.7*sign,y+8.,z+6.+drift],[x+10.*sign,y+15.,z+7.+drift],
                  [x+13.*sign,y+22.,z-3.2]]
            hair.lock(path,[.061,.32,.249,.19,.017],0,19,j%4,5)
        # A loose temple loop leaves the post and the lower cheek visible.
        for j in range(17):
            u=j/16.
            drift=rng.uniform(-1.7,1.7)
            end=39.+9.*u+6.*sign*cos(1.45*j)
            path=[[sign*52.,144.,71.],[sign*(61.+4.*u),128.,81.-6.*u],
                  [sign*(73.+drift),117.,68.-3.*u],[sign*(75.+drift),92.,62.+u],
                  [sign*(68.+drift),73.,63.+4.*u],[sign*64.,61.,64.+5.*u],
                  [sign*(63.+drift),end+7.,59.],[sign*59.,end,58.-4.*u]]
            scale=.5 if j%4 else .17
            hair.lock(path,np.array([.5,1.2,1.41,1.14,.84,.63,.31,.04])*scale,
                      0,33,j%4,5)


def pearl_stations(M):
    """Measure rigid beads on the two skinned loops above the bodice."""
    from vanara_mala import pieces
    parts=M.j['meshes'][0]['primitives']
    jewels=[p for p in parts if p.get('extras',{}).get('garment')=='Pearl collar']
    stations=[]
    for k,pr in enumerate(jewels):
        p=M.arr(pr['attributes']['POSITION'])
        for a,b in pieces(M,pr):
            if b-a!=63:
                continue
            centre=p[a:b].mean(0)
            if centre[1]>1.46 and abs(centre[0])>.047:
                radius=np.ptp(p[a:b],axis=0).max()*.5
                stations.append((k,a,b,centre,radius))
    return jewels,stations


def seat(M):
    from vanara_mala import pieces,contact
    from vayu import ramp
    jewels,stations=pearl_stations(M)
    parts=M.j['meshes'][0]['primitives']
    centres=np.array([c for _,_,_,c,_ in stations])
    # Share displacement along a strand without tugging on its neighbour.
    move=contact(M,jewels,stations,parts[0],parts[1:4])
    move*=ramp(centres[:,1],1.467,1.503)[:,None]
    sizes=np.array([r for *_,r in stations])
    distance=np.linalg.norm(centres[:,None]-centres,axis=2)
    weights=np.exp(-(distance/.0087)**2)*(abs(sizes[:,None]-sizes)<.00016)
    move=.59*move+.41*(weights@move)/weights.sum(1)[:,None]
    for pr in jewels:
        attr=pr['attributes']['POSITION']
        p=M.arr(attr)
        for a,b in pieces(M,pr):
            local=p[a:b] if b-a>1000 else p[a:b].mean(0,keepdims=True)
            d=np.linalg.norm(local[:,None]-centres,axis=2)
            pressure=ramp(-d.min(1),-.018,-.007)
            weight=1./(.004**4+d**4)
            p[a:b]+=(weight@move)*(pressure/weight.sum(1))[:,None]
        M.set(attr,p)


def finesse(p,normal,j,w,band,frames):
    """Solve a small signed-area constraint for each pose of the nape.

    The head ring stays fixed. Move only the soft tissue adjacent to it.
    Weight the area correction by each vertex's own blend matrix so the
    same rest mesh can close under the turn and the bow.
    """
    from atelier import norm
    h=band.refs
    f=band.faces
    v=p[h].astype(float)
    xf=[(T[j[h]]*w[h,:,None,None]).sum(1) for T in frames]
    normals=[]
    for transform in xf:
        n=(transform[:,:,:3]@normal[h,:,None])[:,:,0]
        normals.append(norm(n[f].mean(1)))
    for _ in range(26):
        repaired=0
        for xx,nn in zip(xf,normals):
            local=(xx[:,:,:3]@v[:,:,None])[:,:,0]+xx[:,:,3]
            a,b,c=local[f].transpose(1,0,2)
            area=(np.cross(b-a,c-a)*nn).sum(1)
            scale=np.sum((b-a)**2+(c-b)**2+(a-c)**2,1)
            take=np.flatnonzero(area<.014*scale)
            if not len(take):
                continue
            repaired+=len(take)
            ix=f[take]
            g=np.stack([np.cross(edge[take],nn[take]) for edge in (b-c,c-a,a-b)],1)
            d=(g[:,:,None,:]@xx[ix,:,:3])[:,:,0,:]*band.active[ix,None]
            target=(.022*scale[take]-area[take])/np.maximum((d*d).sum((1,2)),1.e-12)
            np.add.at(v,ix.ravel(),(.692*d*target[:,None,None]).reshape(-1,3))
        if not repaired:
            break
    return v


def nape(M):
    from atelier import norm
    from deformation import pose
    from seam import border
    from tara_hand import Surface
    from vayu import ramp,smooth
    body=M.j['meshes'][0]['primitives'][0]
    a=body['attributes']
    p,n,j,w=[M.arr(a[k])for k in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0')]
    f=M.arr(body['indices']).reshape(-1,3)
    alias,ring,_,_=border(M,body,False)
    held=np.isin(alias,ring)
    band=Surface(p,f,(p[:,1]>1.533)&(abs(p[:,0])<.098)&(~held))
    h=band.refs
    fade=band.active*ramp(p[h,1],1.533,1.558)
    xf=(pose(M,2.2)[j[h]]*w[h,:,None,None]).sum(1)
    R=xf[:,:,:3]
    q=(R@p[h,:,None])[:,:,0]+xf[:,:,3]
    mask=(.441+.193*ramp(-p[h,2],.016,.039))*fade
    target=band.relax(q,mask,8)
    correction=np.linalg.solve(R,(target-q)[:,:,None])[:,:,0]
    correction*=np.minimum(1.,.0036/np.maximum(1.e-8,np.linalg.norm(correction,axis=1)))[:,None]
    p[band.ids]+=correction[band.alias]
    nn=smooth(p,f,n)
    n[band.ids]=norm(n[h]+.57*fade[:,None]*(nn[h]-n[h]))[band.alias]
    v=finesse(p,n,j,w,band,[pose(M,t) for t in (.0,1.3,2.6,3.9)])
    p[band.ids]+=(v-p[h])[band.alias]
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)
