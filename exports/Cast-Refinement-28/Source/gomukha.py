"""Bovine profile, split upper lip, recessed nostrils and articulated eyelids."""
import numpy as np
from math import pi
from natural import surface,grad,pigment
from atelier import Metalwork,norm,tint
from locks import sample,Comb
from equine_eye import eyes


def face(c,head):
    m=c.m
    young=c.calf
    g=Metalwork(m)
    # Loft in planes normal to the rostral axis. Rotating these rings
    # with the tangent would fold the calf's short bridge back on itself.
    end=.273 if young else .364
    level=-.096 if young else -.144
    # Frown, cheek and jaw converge on the nose pad as one sheet.
    y,z,w,h=sample(np.array([
        [.047,-.19,.009,.011],[.041,-.14,.125,.128],
        [.024,-.081,.165,.185],[.033,-.003,.195,.215],
        [.038,.104,.184,.211],[.002,.174,.174,.178],
        [-.047,.229,.148,.15],[-.092,.304,.122,.127],
        [-.13,.377,.119,.109],[-.141,.421,.114,.089],
        [-.144,.465,.061,.063],[-.144,.471,.003,.004],
    ]),np.linspace(0.,1.,123)).T[:,:,None]
    s=np.clip(z/.4,.0,1.)
    z*=end/.408
    if young:
        w*=1.+.122*s
        y+=.012+.036*s
        h*=1.+.032*s
    else:
        w*=1.+.068*s
        h*=1.+.079*s
    a=np.arange(99)[None,:]*2.*pi/99.
    ze=.079 if young else .092
    ye=.104 if young else .087
    center=.175 if young else .173
    x=w*np.cos(a)
    y=y+h*np.sin(a)
    z=z+.0*y
    orbit=np.sqrt(((z-ze)/.053)**2+((y-ye)/.045)**2)
    arc=.0142*np.exp(-((orbit-1.035)/.49)**2)-.013*np.exp(-(orbit/.81)**2)
    x+=np.clip(x/.074,-1.,1.)*arc
    p=np.stack([x,y,z],-1)
    n=surface(p,p-p.mean(1,keepdims=True))
    g.grid(c.hide,p,n)
    def mask(p,n):
        x,y,z=p.T
        cheek=grad(c.bay,c.cream,.28-y*1.261)
        mark=np.exp(-((y-ye)/.083)**2-((abs(x)-center)/.071)**2-((z-ze)/.092)**2)
        cheek=grad(cheek,'44261a' if young else '493f39',mark*(1.071 if young else .973))
        bridge=.032+.023*np.cos(y*12.)+.0073*np.sin(31*x+35*y)
        if young:bridge+=.012
        cheek=grad(cheek,c.cream,(bridge-abs(x))/.031*np.clip(z*4.+.132,.0,1.))
        return grad(cheek,c.cream,(z/end-.596)*1.966)
    pigment(g,c.hide,mask,head,'Muzzle blaze')
    nose(c,head,end,level)
    def socket(d):
        point=np.array([center*d,ye,ze])
        axis=norm(np.array([.933*d,.217,.398]))
        across=norm(np.array([.398*d,.0,-.933]))
        up=norm(d*np.cross(axis,across))
        return point,across*1.074,up*(1.505 if young else 1.388),axis*1.036
    def blink(m,node):
        steps=[0.]
        values=[0.]
        for time in ((1.213,3.166,3.636) if young else (1.016,3.821)):
            steps.extend(time+np.array([-.136,-.088,-.031,.0,.038,.111,.174,.253]))
            values.extend([.0,.245,.891,1.,.93,.426,.104,.0])
        m.track(node,'weights',steps+[5.2],values+[0.])
    eyes(m,head,'Royal' if young else 'Ivory',socket=socket,scale=1.052,label='Bovine eyes',animation=blink)
    forelock(c,head,p)


def nose(c,head,end,level):
    m=c.m
    g=Metalwork(m)
    width=.132 if c.calf else .139
    height=.078 if c.calf else .082
    a=np.arange(153)[None,:]*2.*pi/153.
    t=np.linspace(-pi/2+.002,pi/2-.002,104)[:,None]
    x=width*np.sin(a)*np.cos(t)
    y=height*np.sin(t)+x*x*.34
    z=.093*np.cos(a)*np.cos(t)
    dx=abs(x)-.066
    dy=y-.012-.317*dx
    r=np.sqrt((dx/.026)**2+(dy/.0172)**2)
    front=np.clip(z/.044,.0,1.)
    z-=front*(.026*np.exp(-(r/.727)**2)-.0049*np.exp(-((r-1.13)/.301)**2))
    z-=front*.004*np.exp(-(x/.0041)**2)*np.clip(-y/.026,.0,1.)
    p=np.stack([x,y+level,z+end],-1)
    n=surface(p,p-[0,level,end])
    g.grid(c.nose,p,n)
    def ink(pos,n):
        dark=(np.exp(-(r/.839)**4)*front).ravel()
        return grad(np.ones(3),np.full(3,.022),dark)
    pigment(g,c.nose,ink,head,'Nose leather')
    # The lip cleft follows the lower edge of the pad.
    a=np.linspace(-1.471,1.471,53)
    y=-.058-.007*np.cos(a)
    radius=np.sqrt(1.-(y/height)**2)
    lip=np.stack([width*np.sin(a)*radius,y+level,end+.094*np.cos(a)*radius],1)
    g.wire(c.black,lip,.0031,8)
    # Wrap the lower jaw into the pad, with a natural dark upper rim.
    chin=m.material("Velvet chin",tint('a07652' if c.calf else '91806c'),.0,.861)
    g.oval(chin,[0.,level-.069,end-.024],[.088,.032,.079],49,25)
    for d in (-1.,1.):
        for j in range(23):
            a=c.rng.uniform(-.93,.11)
            v=[d*width*.86,level+.059*a,end-.033]
            point=np.asarray(v)+c.rng.uniform(-.009,.009,3)
            g.wire(c.milk,[point,point+[.029*d,-.013,.047]],[.00041,.0001],5)
    g.finish(head,'Lip and whiskers')


def forelock(c,head,hide):
    m=c.m
    g=Comb(m)
    hairs=[m.material('Forelock '+str(i),tint(t),.0,.946) for i,t in enumerate(
        ['9b5a35','b86f40','c49465'] if c.calf else ['a28772','bda792','c6b69f'])]
    rng=c.rng
    for i in range(229):
        # Trace the forehead surface so the roots follow the skull in profile.
        row=rng.integers(24,36)
        col=rng.uniform(18.,31.)
        u=np.linspace(.0,1.,6)
        arc=col+1.429*np.sin(u*4.65+.197*col)+rng.uniform(-1.97,.82)*u
        k=arc.astype(int)
        j=(row+rng.uniform(8,19)*u).astype(int)
        q=hide[j,k]+(arc-k)[:,None]*(hide[j,k+1]-hide[j,k])
        q[:,1]+=np.array([-.009,.003,.006,.009,.005,-.003])*rng.uniform(.41,1.67)
        q[:,2]+=.005*np.sin(pi*u)
        t=np.linspace(.0,1.,21)
        g.wire(hairs[rng.choice([0,0,1,1,2])],sample(q,t),rng.uniform(.0011,.0026)*(.981-.961*t**1.76),6)
    g.finish(head,'Soft forelock')


def leg(c,torso,d,rear):
    young=c.calf
    m=c.m
    base=(-.667 if rear else .457)*(.905 if young else 1.)
    zed=np.array([
        [.118,1.071,-.041,.088,.119],[.149,.974,-.019,.143,.153],
        [.171,.817,.024,.124,.149],[.182,.693,.031,.106,.13],
        [.192,.612,.026,.088,.096],[.198,.541,.004,.075,.083],
        [.201,.458,-.012,.063,.074],[.204,.401,-.014,.061,.065],
        [.201,.341,-.011,.047,.058],[.199,.237,-.005,.043,.049],
        [.199,.17,.0,.049,.059],[.201,.121,.008,.053,.058],
        [.202,.089,.03,.048,.058],[.201,.058,.038,.045,.052],
    ])
    if rear:
        zed[:,2]+=[-.01,.0,.046,.085,.056,.009,-.073,-.116,-.119,-.095,-.068,-.064,-.056,-.051]
        zed[:6,3:]*=[1.051,1.21]
    if young:
        zed[:6,3:]*=.932
        zed[6:,3:]*=[1.079,1.066]
        zed[:,0]-=.012
    zed[:,2]+=d*reach(young,rear)*np.linspace(.0,1.,len(zed))+base
    zed[:,0]*=d
    x,y,z,rx,rz=sample(zed,np.linspace(0.,1.,87)).T[:,:,None]
    a=2.*pi*np.arange(45)/45.
    p=np.stack([x+rx*np.cos(a),y+0.*a,z+rz*np.sin(a)],-1)
    g=Metalwork(m)
    g.grid(c.hide,p,surface(p,p-p.mean(1,keepdims=True)))
    def shade(pos,n):
        x,y,z=pos.T
        c1=grad(c.bay,c.cream,(.692-y)*2.143+.098*np.cos(7*x))
        if not young:c1=grad(c1,'82746a',np.clip((y-.49)/.38,.0,1.)*.465 if not rear else .14)
        return grad(c1,'866853' if young else '504038',(.19-y)*9.5)
    pigment(g,c.hide,shade,torso,'Hock' if rear else 'Knee')
    x,y,z=zed[-1,:3]
    for i in [-1.,1.]:
        # Horizontal rings leave a flat contact patch, including at the toe.
        rings=np.array([[0.,.031,.024,.0001,.0001],[0.,.033,.022,.031,.067],
                        [.008,.034,.023,.033,.074],[.023,.033,.019,.034,.072],
                        [.059,.031,.005,.031,.059],[.081,.025,-.003,.028,.051],
                        [.09,.023,-.008,.026,.043],[.097,.013,-.012,.012,.02],
                        [.1,.009,-.011,.001,.001]])
        h,dx,dz,rx,rz=rings.T[:,:,None]
        s=1.-.048*young
        p=np.stack([x+i*(dx+rx*np.cos(a))*s,h+.0*a,z+s*(dz+rz*np.sin(a))],-1)
        n=p-p.mean(1,keepdims=True)
        n[0:2,:,1]=-.043
        n[-2:,:,1]=.032
        g.grid(c.hoof,p,surface(p,n))
        g.oval(c.hoof,[x+.026*i,.123,z-.074],[.013,.02,.013])
    g.finish(torso,'Split hoof')


def reach(young,rear):
    return ((-.113 if rear else .104) if young else (-.124 if rear else .086))


def marks(r):
    young=r['name']=='Calf'
    feet=[]
    for d in (-1,1):
        for rear in (False,True):
            base=(-.667 if rear else .457)*(.905 if young else 1.)
            z=base+d*reach(young,rear)+.038-.051*rear+.022*(1.-.048*young)
            feet.append([(.201-.012*young)*d*r['w'],z*r['w']**.5])
    return feet


def flank(m):
    """Transfer the coat around each haunch and soften the inset of the knee.

    The two lofts share the breathing transform. Cross-sample normals and
    pigmentation near the join using a tangent-plane distance on the hide.
    """
    def skin(mesh):
        a=mesh['primitives'][0]['attributes']
        return [a]+[m.arr(a[x]) for x in ('POSITION','NORMAL','COLOR_0')]
    def shade(dst,src,mask):
        a,p,n,c=dst
        _,q,v,b=src
        low,hi=q.min(0)-.079,q.max(0)+.079
        for ix in np.array_split(np.where(mask & ((p>=low)&(p<=hi)).all(1))[0],19):
            if not len(ix):continue
            d=p[ix,None,:]-q
            dd=np.einsum('ijk,ijk->ij',d,d)
            k=np.argpartition(dd,4,axis=1)[:,:4]
            j=np.arange(len(ix))[:,None]
            w=1./(.000121+dd[j,k])
            w=(w/w.sum(1,keepdims=True))[:,:,None]
            normal=norm((v[k]*w).sum(1))
            plane=((p[ix]-(q[k]*w).sum(1))*normal).sum(1)
            t=np.clip(1.-np.abs(plane)/.081,.0,1.)
            t*=np.clip((.098-np.sqrt(dd[j,k].min(1)))/.033,.0,1.)
            # Avoid blending the return on the inside of the elbow.
            t*=np.clip(((normal*n[ix]).sum(1)+.62)/.39,.0,1.)
            wgt=.5*t*t*(3.-2.*t)
            n[ix]=norm(n[ix]+wgt[:,None]*(normal-n[ix]))
            c[ix]+=wgt[:,None]*((b[k]*w).sum(1)-c[ix])
    def save(dst):
        a,_,n,c=dst
        m.set(a['NORMAL'],n)
        m.set(a['COLOR_0'],c)
    meshes=m.j['meshes']
    trunk=skin(next(x for x in meshes if x['name']=='Chine and ribs'))
    ref=[trunk[0]]+[x.copy() for x in trunk[1:]]
    for mesh in meshes:
        if mesh['name'] not in ('Knee','Hock'):continue
        limb=skin(mesh)
        side=np.sign(limb[1][:,0].mean())
        same=side*ref[1][:,0]>.0
        flank=[ref[0]]+[x[same] for x in ref[1:]]
        shade(trunk,limb,same)
        shade(limb,flank,limb[1][:,1]>.461)
        save(limb)
    save(trunk)
