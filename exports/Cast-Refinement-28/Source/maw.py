"""Two distinct bites, sea serpent and shadow catcher."""
import numpy as np
from math import sin, cos, pi
from abyss import spline, tooth, pipe, section, surface
from ravine import gesture


def hinge(m,joint,cobra,top):
    # Keep the near-hinge teeth short. The upper lip lifts first and the
    # lower jaw hangs for two beats after the head begins to withdraw.
    if cobra:
        angle=([9.,7.,5.,6.,11.,17.,18.,16.,11.,9.] if top
               else [17.,15.,14.,16.,21.,25.,35.,34.,25.,17.])
    else:
        angle=([8.,7.,12.,18.,15.,9.,7.,7.,9.,8.] if top
               else [16.,16.,23.,33.,36.,25.,18.,16.,16.,16.])
    gesture(m,joint,[(x*(-1 if top else 1),0.,0.) for x in angle])


def jaws(g,mats,k,cobra):
    skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
    width=1.179 if cobra else 1.375
    end=2.607 if cobra else 2.278
    def curve(t):
        # The ridge on the upper jaw of the shadow catcher pulls up over
        # the tusk, then cuts down towards the back of the mouth.
        a=abs(t)
        if cobra:
            y=.019+.053*sin(t)**2-.041*cos(t*3.-.246)
            z=.884+(end-.884)*cos(t)
        else:
            y=.147+.082*np.exp(-((a-.59)/.392)**2)-.311*np.exp(-((a-1.376)/.431)**2)
            y+=.043*sin(t*1.781-.27)
            z=.897+(end-.897)*cos(t)+.063*cos(t*4.3)
        return np.array([width*sin(t),y+k*.011,z])
    def outward(t):
        return np.array([sin(t),0.,cos(t)])
    g.oval(blood,[0.,k*.061,1.11],[width*.918,.149,end*.449],55,31)
    for i in range(11):
        t=i/11.
        v=.42+(end-.733)*t
        span=width*(.87-.385*t**4)
        spline(g,gum if k>0 else blood,
               [[-span,.096*k,v],[.0,-.081*k,v+.209],[span,.096*k,v]],
               [.012,.036,.019],35,9)
    ts=np.linspace(-1.979,1.979,143)
    arc=np.array([curve(t) for t in ts])
    ahead=np.array([outward(t) for t in ts])
    # Bridge the inner lip to the palate, following the curl of the lip
    # all the way round the jaw. Do not leave a window onto the sea.
    u=np.linspace(.0,1.,25)[:,None,None]
    inside=arc[None,:,:]*(1.-u)+np.array([.0,k*.089,.782])*u
    inside[:,:,1]+=k*.075*np.sin(pi*u[:,:,0])
    sheet(g,blood,inside)
    g.wire(blood,arc+[0,.079*k,.0]-.049*ahead,.151,19)
    g.wire(gum,arc+[0,.057*k,.0]+.009*ahead,.103,14)
    g.wire(skin,arc+[0,.203*k,.0]+.014*ahead,.169 if cobra else .214,23)
    g.wire(blood,arc+[0,.069*k,.0]+.077*ahead,.059,13)
    # Fit a second lip edge and connect the fold to the snout at the rear.
    if not cobra:
        g.wire(ridge,arc+[.0,.141*k,.0]+.138*ahead,.062,13)
        for h in (1.,2.):
            g.wire(skin,arc+[.0,(.213+.132*h)*k,.0]-(.076*h)*ahead,.154,19)
    for side in (-1,1):
        times=([.082,.229,.43,.623,.778,.929,1.056,1.185,1.313,1.447,1.584] if cobra
               else [.059,.196,.329,.538,.73,.861,1.032,1.206,1.387,1.541,1.713])
        for i,t in enumerate(times):
            tusk=i==(2 if cobra else 3) and k==1
            large=i in (1,5,8) and not cobra
            if k<0:t+=.092 if i==3 else .052 if i<4 else -.046
            w=(.133 if cobra else .154) if tusk else .091 if large else .065+.009*cos(4.23*i+side)
            if tusk:
                h=(.823 if cobra else .681)+side*.032
            else:
                h=(.373 if large else .226)+.031*sin(1.73*i+side)+.016*cos(.983*i)
                if k<0:h*=.881
                h*=1.-.437*np.clip((t-1.281)*2.2,.0,1.)
            t*=side
            axis=outward(t)
            p=curve(t)+axis*(.067 if k>0 else -.069)+[.0,.032*k,.0]
            g.oval(blood,p+[.0,.064*k,.0]-.027*axis,w*np.array([1.231,.991,1.028]),16,11)
            hook=np.array([-.112*side if tusk else -.233*side*w,-k*h,-h*(.32 if cobra else .281)])
            if k<0:hook-=axis*.069
            bow=.154 if tusk else .05
            tooth(g,ivory,p,p+hook,axis*bow+[.012*side,-k*.053*h,.0],w,tusk)
        if cobra:
            # The pale row is made from overlapping lip plates. The pits
            # sit in shallow sockets on the upper row.
            for i in range(12):
                a=side*(i+.51)*.15
                u=np.linspace(a-.083,a+.083,19)
                p=np.array([curve(t) for t in u])
                q=np.array([outward(t) for t in u])
                p+=.129*q+[.0,k*.212,.0]
                r=.118*(1.047-.429*np.abs(np.linspace(-1.,1.,19))**4)
                g.wire(pale if i in (0,3,8,9) else ridge,p,r,11)
                if k>0 and i in (1,3,4,6):
                    g.oval(ink,p[9]+.095*q[9],[.034,.037,.046],15,11)
    if k<0:
        width=.61 if cobra else .819
        pipe(g,gum,[[0,.076,.02,.19,.081],[0,.12,.351,width*.77,.18],
              [0,.19,.745,width,.225],[.032,.179,1.297,width*.858,.222],
              [.061,.136,1.653,width*.619,.193],[.032,.135,1.854,width*.367,.129],
              [.019,.093,1.982,.014,.015]],57,47)
        spline(g,blood,[[.0,.413,.721],[.026,.414,1.194],[.059,.321,1.614],[.046,.249,1.857]],
               [.011,.018,.011,.003])
        if cobra:fork(g.model,gum)


def fork(m,gum):
    from atelier import Metalwork
    g=Metalwork(m)
    spline(g,gum,[[.0,.0,-.117],[.0,.027,.064],[.0,.117,.363],
                  [.0,.129,.693]],[.087,.089,.062,.048],41,13)
    for side in (-1.,1.):
        spline(g,gum,[[.0,.127,.621],[.057*side,.123,.781],[.161*side,.087,1.063],
                      [.302*side,-.03,1.394]],[.044,.038,.021,.001],33,12)
    joint=m.node('Fork',None,m.nameid('Jaw'),translation=[.032,.201,1.796])
    g.finish(joint,'Tongue tip')
    gesture(m,joint,[(.9,-2.7,1.),(2.,-7.,2.),(-1.,-5.,2.),(-5.,5.,-1.7),
                     (-1.,9.,-1.),(1.,4.,0.),(-7.,-8.,1.),(-2.,-6.,2.),
                     (-6.,2.,.0),(.9,-2.7,1.)])


def sheet(g,mat,p):
    """Open membrane. The two sides of the arch do not wrap to each other."""
    n=np.cross(np.gradient(p,axis=0),np.gradient(p,axis=1))
    n[-1]=n[-2]
    n=n/np.maximum(1e-12,np.linalg.norm(n,axis=2,keepdims=True))
    f=np.arange(p.shape[0]*p.shape[1]).reshape(p.shape[:2])[:-1,:-1].ravel()
    j=f+p.shape[1]
    faces=np.stack([f,j,f+1,j,j+1,f+1],1).reshape(-1,3)
    g.geometry[mat].append((p.reshape(-1,3),n.reshape(-1,3),faces))


def web(m,root,mats,cobra):
    """Fold in the cheek between the skull and the opening jaw.

    Three shape targets plus the rest pose interpolate the four extremes
    of the two hinges. The borders tuck under the gum line.
    """
    from atelier import Metalwork
    def hinge_samples(name):
        channel=next(c for c in m.motion['channels'] if c['target']['node']==m.nameid(name))
        track=m.motion['samplers'][channel['sampler']]
        q=m.arr(track['output'])
        angle=2.*np.arctan2(q[:,0],q[:,3])
        return angle,m.arr(track['input']).ravel()
    a,t=hinge_samples('Gaze')
    b,_=hinge_samples('Jaw')
    width=1.17 if cobra else 1.356
    def rotate(p,x):
        c,s=cos(x),sin(x)
        return p@np.array([[1.,0.,0.],[0.,c,s],[.0,-s,c]])
    def pose(upper,lower):
        g=Metalwork(m)
        v=np.linspace(.0,1.,43)
        u=np.linspace(.0,1.,38)[:,None,None]
        for side in (-1,1):
            y=(.04 if cobra else -.086)+.0*v
            z=.239+v*(.837 if cobra else .981)
            x=(width-.224*(1.-v)**2)*side
            top=rotate(np.column_stack([x,y+.096,z]),upper)
            bot=rotate(np.column_stack([x,y-.096,z]),lower)
            membrane=top[None,:,:]*(1.-u)+bot[None,:,:]*u
            fold=.252*np.sin(3.*pi*v[None,:]+.417)
            pleat=np.sin(pi*u[:,:,0])
            membrane[:,:,0]-=side*pleat*(.157+.031*np.sin(23.*u[:,:,0])+fold*.171)
            membrane[:,:,2]-=pleat*.207
            sheet(g,mats[11],membrane)
        (p,n,f),(r,w,h)=g.geometry[mats[11]]
        return np.vstack([p,r]),np.vstack([n,w]),np.vstack([f,h+len(p)])
    p,n,f=pose(a.min(),b.min())
    pr=m.primitive(p,n,f,mats[11])
    pr['targets']=[]
    for x,y in ((a.max(),b.min()),(a.min(),b.max()),(a.max(),b.max())):
        q,v,_=pose(x,y)
        pr['targets'].append(dict(POSITION=m.put(q-p),NORMAL=m.put(v-n)))
    i=m.node('Folding cheek',[pr],root)
    x=(a-a.min())/np.ptp(a)
    y=(b-b.min())/np.ptp(b)
    weights=np.column_stack([x*(1.-y),y*(1.-x),x*y])
    mesh=m.j['meshes'][m.j['nodes'][i]['mesh']]
    mesh.update(weights=weights[0].tolist(),extras={'targetNames':['Upper','Lower','Spread']})
    m.track(i,'weights',t,weights.ravel())
