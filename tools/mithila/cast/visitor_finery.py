"""Small-scale handwoven head cloths and fitted personal ornaments for the square."""
import numpy as np
from surface import PIVOT, unit, Tracer
from scipy.ndimage import gaussian_filter1d

GOLD=(.96,.766,.397)
WOOD=(.369,.162,.057)
IVORY=(.976,.883,.686)
ROSE=(.708,.183,.194)
TWO_PI=np.pi*2


def lattice(rows,columns,wrap=True):
    grid=np.arange(rows*columns).reshape(rows,columns)
    a=grid[:-1]
    d=grid[1:]
    b=np.roll(a,-1,axis=1)
    c=np.roll(d,-1,axis=1)
    if not wrap:a,b,c,d=(x[:,:-1] for x in (a,b,c,d))
    return np.stack([a,b,c,c,d,a],axis=-1).reshape(-1,3)


def sphere(center,radius,angles=7):
    t,h=np.meshgrid(np.arange(angles)*TWO_PI/angles,np.linspace(-1.47,1.47,5))
    n=np.stack([np.cos(h)*np.sin(t),np.sin(h),np.cos(h)*np.cos(t)],-1).reshape(-1,3)
    p=np.array(center)+n*radius
    return p,unit(n/radius),lattice(5,angles)


def strand(p,radius,sides=6):
    # p is a closed path with four animated samples. Construct an orthogonal
    # frame about the path tangent so the strand follows posture and breathing.
    curve=np.concatenate([p,p[:,:1]],axis=1)
    tangent=unit(np.roll(p,-1,axis=1)-np.roll(p,1,axis=1))
    side=unit(np.cross([0,1,0],tangent))
    side=np.concatenate([side,side[:,:1]],axis=1)
    normal=np.cross(np.concatenate([tangent,tangent[:,:1]],axis=1),side)
    a=(np.arange(sides)*TWO_PI/sides)[None,None,:,None]
    n=side[:,:,None]*np.cos(a)+normal[:,:,None]*np.sin(a)
    mesh=(curve[:,:,None]+n*radius).reshape(4,-1,3)
    return mesh,n.reshape(4,-1,3),lattice(curve.shape[1],sides)


def headcloth(kind,lod):
    # Long folded bands rise diagonally to the temple, crossing above the ear.
    steps=18 if lod else 35
    saffron=kind==1
    field=np.array([.746,.248,.102] if saffron else [.834,.738,.547])
    count=4 if saffron else 3
    width=.098 if saffron else .092
    for j in range(count):
        a,h=np.meshgrid(np.arange(steps)*TWO_PI/steps,np.linspace(0.,1.,3 if lod else 5))
        t=(j+h)/count
        peak=np.sin(h*np.pi)
        y=1.766+t*.085+.024*np.cos(a)+(.023 if saffron else -.018)*np.sin(a+.3)*(1.-1.25*t)
        y+=.0037*np.sin(3.*a+t*5.)+.0045*peak
        r=width+.011*np.sin(np.pi*t)-.006*t+.006*peak
        x=r*np.sin(a)
        z=(r+.011)*np.cos(a)-.010
        p=np.column_stack((x.ravel(),y.ravel(),z.ravel()))
        roll=np.cos(h*np.pi)
        n=unit(np.stack([np.sin(a),.12-.45*roll,np.cos(a)],-1).reshape(-1,3))
        color=field[None,:]*(.785+.215*peak.ravel()[:,None])
        if j==1:
            color[h.ravel()>.91]=IVORY if saffron else ROSE
        yield p,n,lattice(*a.shape),color,3
    # A pleated soft crown closes the top of the last turn.
    a,h=np.meshgrid(np.arange(steps)*TWO_PI/steps,np.linspace(.0,1.56,4 if lod else 7))
    w=.002*np.sin(a*11.+h*2.6)
    x=(width-.003+w)*np.cos(h)*np.sin(a)
    z=(width+.011+w)*np.cos(h)*np.cos(a)-.010
    y=1.848+np.sin(h)*.046+.024*np.cos(a)*np.cos(h)+w
    n=unit(np.stack([np.cos(h)*np.sin(a),np.sin(h)*2.,np.cos(h)*np.cos(a)],-1).reshape(-1,3))
    yield np.column_stack([x.ravel(),y.ravel(),z.ravel()]),n,lattice(*a.shape),field*.91,3


def veil(lod):
    # The flower seller's upper sari end runs from one temple over the
    # parting and down the other side. A light falling panel covers her
    # braid. It stays clear of the basket throughout the offer.
    width = 22 if lod else 44
    rings = 12 if lod else 22
    u,h = np.meshgrid(np.linspace(-1.,1.,width+1),np.linspace(.0,1.,rings))
    a = 2.27*u
    top = np.minimum(h*1.7,1.)*1.571
    fall = np.maximum(h-.57,.0)/.43
    puff = .005*np.sin(22.*a+h*2.8)*(.21+.79*h)
    x = np.sin(a)*((.106+puff)*np.sin(top)+.053*fall**2)
    y = 1.72+.131*np.cos(top)-.244*fall+.038*fall**3*np.cos(a)
    z = .044*np.cos(top)-.028-(.142+puff)*np.cos(a)*np.sin(top)-.045*fall
    v = np.stack([x,y,z],-1)
    n = unit(np.cross(np.gradient(v,axis=1),np.gradient(v,axis=0)))
    n *= np.where(np.sum(n*(v-[0.,1.69,-.036]),axis=-1,keepdims=True)<0.,-1.,1.)
    field = np.clip(.75+.136*np.sin(22.*a+h*2.8),.51,.951)
    dye = field[:,:,None]*np.array([.98,.91,.77])
    yield v.reshape(-1,3),n.reshape(-1,3),lattice(*u.shape,False),dye.reshape(-1,3),8
    for j in (0,-1):
        band = v[:,j]+n[:,j]*.001
        ribbon = np.stack((band-[.005,.0,.0],band+[.005,.0,.0]),1)
        normal = np.tile(n[:,j,None,:],(1,2,1))
        yield ribbon.reshape(-1,3),normal.reshape(-1,3),lattice(rings,2,False),GOLD,4


def forehead_band(kind,lod,head):
    # Follow the actual hairline, including its asymmetric parting.
    soldier = kind==4
    count = 32 if lod else 58
    center = np.array([.0,0.,-.008])
    def ring(a,y,inset):
        rays = np.column_stack([np.sin(a),np.zeros_like(a),np.cos(a)])
        origin = center+.173*rays
        origin[:,1]=y
        depth=.173-head.first(origin,-rays,.18)
        valid=(depth>.027)&(depth<.151)
        if not valid.all():
            depth=np.interp(a,a[valid],depth[valid],period=TWO_PI)
        radius=gaussian_filter1d(depth,.76,mode='wrap')
        r=np.maximum(depth-.001,radius)+inset
        return origin+(r-.173)[:,None]*rays
    a=np.arange(count)*TWO_PI/count
    heave=.009*np.cos(a)+.005*np.sin(a)
    for layer in ([0,1] if soldier else [0]):
        height=.019 if soldier and not layer else .005
        heights=1.766+heave-.004*layer
        section=np.linspace(.0,1.,5)
        pieces=np.stack([ring(a,heights+height*t,.0026+.001*np.sin(t*np.pi)) for t in section])
        n=unit(np.cross(np.roll(pieces,-1,axis=1)-np.roll(pieces,1,axis=1),np.gradient(pieces,axis=0)))
        shade = (.39,.093,.062) if soldier and not layer else GOLD
        yield pieces.reshape(-1,3),n.reshape(-1,3),lattice(len(section),count),shade,3 if soldier and not layer else 4
    if not soldier:
        for j,p in enumerate(pieces[2]):
            if j%2==0 and (j<.28*count or j>.72*count):
                yield *sphere(p,[.0043,.0049,.0044],4 if lod else 6),IVORY,4
        drop=pieces[2,0]+np.array([.0,-.012,.011])
        yield *sphere(drop,[.0085,.013,.006]),GOLD,4
        yield *sphere(drop+[0.,.0,.005],[.005,.008,.004]),ROSE,3


def accents(kind,lod,head):
    if kind==0:
        yield from veil(lod)
    if kind in (4,6):
        yield from forehead_band(kind,lod,head)
    if kind==3:
        yield *sphere([.0,1.716,-.125],[.068,.067,.059],7 if lod else 14),(.098,.067,.052),2
        for j in range(9 if lod else 16):
            angle = j*TWO_PI/(9 if lod else 16)
            p = [.066*np.sin(angle),1.712+.067*np.cos(angle),-.132]
            yield *sphere(p,[.013,.012,.012],4 if lod else 6),IVORY if j%2 else ROSE,3

    if kind in (1,2):
        yield from headcloth(kind,lod)
    if kind in (0,3,6):
        # Small jasmine buds and rose knots follow the braid at the nape.
        xscale={0:.082,3:.089,6:.078}[kind]
        for j,a in enumerate(np.linspace(-1.43,1.43,9 if lod else 21)):
            centre=np.array([np.sin(a)*xscale,1.724-.026*np.cos(a),-.027-.085*np.cos(a)])
            col=IVORY if (j+kind)%5<3 else ROSE
            yield *sphere(centre,[.0115,.014,.012],4 if lod else 6),col,3
        if lod:return
        for sign in (-1,1):
            width={0:.080,3:.089,6:.079}[kind]
            center=[sign*width,1.682,.006]
            yield *sphere(center,[.009,.011,.008],8),GOLD,4
            center=[sign*(width+.003),1.666,.008]
            yield *sphere(center,[.008,.012,.006]),ROSE,3
            center=[sign*(width+.005),1.653,.009]
            yield *sphere(center,[.006,.007,.006]),IVORY,4
    if kind==4 and not lod:
        for sign in [-1,1]:
            yield *sphere([sign*.084,1.675,.007],[.006,.008,.005]),GOLD,4


def necklace(kind,neck,p,names,tri,lod):
    # Sample the actual outer fabric at both collarbones for each pose,
    # including the upper edge of the shoulder wrap. Fit a continuous loop.
    count=26 if lod else 67
    theta=np.arange(count)*TWO_PI/count
    dy=(.104 if kind in (1,2,4,5) else .058)*np.maximum(.0,np.cos(theta))**1.61
    base=np.stack([np.sin(theta)*.093,1.555-dy,np.cos(theta)*.104-.007],1)
    # The neck is independent of the torso. Only the centre follows the
    # head and the shoulder height is measured relative to that centre.
    centres=neck[:,:,:3]@np.array([0.,1.565,-.008])+neck[:,:,3]
    points=base[None]+(centres-np.array([0.,1.565,-.008]))[:,None]
    radial=np.column_stack((np.sin(theta),theta*.0,np.cos(theta)))
    shell=(names[:,1]<1.618)&(abs(names[:,0])<.216)&(names[:,1]>1.302)
    faces=tri[shell[tri].all(axis=1)]
    for i in range(4):
        start=points[i]+radial*.079
        distance=Tracer(p[i,faces]).first(start,-radial,.173)
        depth=gaussian_filter1d(np.clip(.079-distance,-.023,.058),count*.019,mode='wrap')
        points[i]+=radial*(depth+.004)[:,None]
    yield *strand(points,.0033 if kind in [2,5] else .0038,4 if lod else 6),WOOD if kind in [2,5] else GOLD,4
    if not lod:
        for j in (range(-13,14,2) if kind in [2,5] else [-8,-5,-3,0,3,5,8]):
            centre=points[:,j]
            width=(.0108 if j==0 else .0052) if kind not in [2,5] else .0073
            v,n,t=sphere([0.,-.001,.002],[width,width*1.28,width*.87],6)
            color=WOOD if kind in [2,5] else (ROSE if j==0 else IVORY)
            yield centre[:,None]+v,np.broadcast_to(n,(4,*n.shape)),t,color,3


def ornaments(kind,lod,head,rest,p,tri,portrait):
    for vertex,n,faces,color,tag in accents(kind,lod,portrait):
        pose=np.einsum('bij,nj->bni',head[:,:,:3],vertex)+head[:,None,:,3]
        normal=unit(np.einsum('bij,nj->bni',head[:,:,:3],n))
        yield vertex,pose,normal,faces,color,tag
    for pose,normal,faces,color,tag in necklace(kind,head,p,rest,tri,lod):
        yield pose[0],pose,normal,faces,color,tag



def waistband(kind,lod,rest,p,tri):
    from scipy.ndimage import maximum_filter1d
    # Trace a set of horizontal contours against the posed waist and cloth.
    # The folded top edge closes in onto the torso above the tucked skirt.
    steps=27 if lod else 52
    a,h=np.meshgrid(np.linspace(.0,TWO_PI,steps+1),np.linspace(.0,1.,6 if lod else 11))
    radial=np.stack([np.sin(a),np.zeros_like(a),np.cos(a)],-1)
    height=(.867 if kind in (4,5) else .887)+(.133 if kind in (4,5) else .111)*h
    sari=kind in (0,3,6)
    if sari:
        # Tuck directly into the top pleat. The facing follows the hip
        # instead of standing out horizontally like the men's broad sash.
        height=.911+{0:.073,3:.064,6:.059}[kind]*h
    height+=.009*np.sin(a+.4*kind)+.004*np.sin(a*2.-h*.8)
    contour=(rest[:,1]>.715)&(rest[:,1]<1.291)&(abs(rest[:,0])<.342)
    body=tri[contour[tri].all(1)]
    curves=[]
    normals=[]
    for v in p:
        o=.325*radial
        o[:,:,1]=height
        dist=Tracer(v[body]).first(o.reshape(-1,3),-radial.reshape(-1,3),.325)
        depth=np.clip(.325-dist.reshape(a.shape),.113,.287)
        depth=maximum_filter1d(depth,3,axis=0,mode='nearest')
        depth=gaussian_filter1d(depth,.61,axis=1,mode='wrap')
        depth=gaussian_filter1d(depth,.55,axis=0,mode='nearest')
        if sari:
            depth+=.0064+.0018*np.sin(h*9.+2.*np.sin(a))
            depth[0]-=.009
            depth[-1]-=.015
        else:
            depth+=.014+.003*np.sin(h*14.+2.*np.sin(a))
            depth[0]-=.004
            depth[-1]-=.028
        depth[:,-1]=depth[:,0]
        q=radial*depth[:,:,None]
        q[:,:,1]=height
        n=unit(np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)))
        curves.append(q.reshape(-1,3))
        normals.append(n.reshape(-1,3))
    color=.74+.21*np.sin(h*8.)**2
    color[(h<.13)|(h>.84)]=.47
    uv=np.stack((a/TWO_PI,h),axis=-1).reshape(-1,2)
    rgb=color.reshape(-1,1)*np.array([[.99,.94,.78]])
    return np.array(curves),np.array(normals),lattice(*a.shape,wrap=False),uv,rgb
