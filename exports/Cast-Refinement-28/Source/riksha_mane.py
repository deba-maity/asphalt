"""Feather the crown, beard and cheek ruff against the bare muzzle."""
from math import pi, sin, cos
import numpy as np

from coif import Curl
from vayu import bell


def comb(c):
    # Press the roots and shafts beneath the diadem. Do this after the strand
    # frames are generated so that even the finest filaments follow the rim.
    from vayu import ramp
    for part in c.g.pieces.values():
        for xyz,normal,uv,tri,flow in part:
            x,y,z = xyz.T
            a = np.arctan2(x,z-.001)
            curve = 1.-np.cos(a)
            h = .163-.029*abs(np.sin(a))-.026*curve
            k = ramp(y-h,-.014,.014)
            distance = np.hypot(x,z-.001)
            radius = .134-.006*k+(.011*curve-.002-.001*k)*np.cos(a)**2
            taper = 1.-ramp(abs(y-h),.018,.041)
            pressure = 1.-taper*np.maximum(.0,1.-(radius-.0045)/np.maximum(distance,.0001))
            xyz[:,0] *= pressure
            xyz[:,2] = .001+(z-.001)*pressure


def ears(g,fleece,side,ink,velvet,tawny):
    # Rotate the open bowl of the ear out and forward. A receding crescent
    # joins the rim to the inner surface, with asymmetrically worn tips.
    c = np.array([side*104.,165.+side*2.,-34.])
    x = np.array([side*.89,-.24,-.384])
    y = np.array([side*.197,.977,-.154])
    z = np.cross(x,y)*side
    a = np.linspace(.0,2.*pi,63)
    contour = np.column_stack([36.*np.cos(a),42.*np.sin(a),2.5*np.sin(2.*a)])
    contour[:,1] -= 4.8*bell(a-.856,.132)*(side>0.)
    rim = c+contour@np.vstack((x,y,z))
    g.oval(ink,c*.001,[.036,.039,.021],38,27)
    g.oval(velvet,(c+z*15.)*.001,[.026,.029,.012],32,21)
    g.wire(tawny,(rim+z*6.)*.001,.0073,9)
    rng = fleece.seed
    for k in range(153):
        t = rng.integers(0,len(rim)-2)
        p = rim[t]+rng.uniform(-4.,6.)*z
        v = (rim[t]-c)*rng.uniform(.064,.284)
        shift = (rim[t+1]-rim[t])*rng.uniform(.4,1.42)
        path = [p+z*4.,p+v*.51+z*7.,p+v+shift,p+v*.916+shift*2.-z*8.]
        fleece.lock(path,[.62,1.4,.97,.03],0,8,1 if k%4 else 0,5)


def mane(M,F,g,face,black,pelt,ash,cream,ear):
    c = Curl(M,dict(var=617,grey=.41))
    c.mats = [black,pelt,ash,cream]
    brows = Curl(M,dict(var=704,grey=.52))
    brows.mats = c.mats
    rng = c.seed
    for s in (-1.,1.):
        ears(g,c,s,black,ear,pelt)
        # Grey locks spread from under the cheekbones, turn at the jaw,
        # and fade out to silver along their exposed edge.
        for j in range(139):
            u = rng.uniform(.0,1.)
            x = 52.+59.*u
            y = rng.uniform(4.,46.)+u*36.
            z = face.front(x,y)
            h = rng.uniform(42.,97.)+u*35.
            dx = rng.uniform(14.,29.)
            bend = 12.*u+rng.uniform(3.,18.)
            sign = rng.uniform(-1.,1.)
            path = []
            for t in np.linspace(.0,1.,8):
                xx = x+dx*t+bend*sin(t*pi)+sign*4.*sin(2.*pi*t)
                yy = y-h*t+.09*h*sin(t*2.*pi)
                zz = z-4.+11.*sin(pi*t)+4.*t-42.*t*t
                path.append([s*xx,yy,zz])
            dye = int(rng.choice(4,p=[.37,.42,.17,.04] if u>.65 else [.16,.34,.39,.11]))
            c.lock(path,[.6,4.1,4.9,3.6,1.7,.032],2,21,dye,7)
        # Short sideburns overlap long dark follicles behind the ears.
        for j in range(43):
            x = rng.uniform(46.,84.)
            y = rng.uniform(-17.,14.)
            z = face.front(x,y)
            h = rng.uniform(43.,98.)
            dx = rng.uniform(12.,27.)
            path = [[s*x,y,z-11.],[s*(x+.43*dx),y-.15*h,z+2.],
                    [s*(x+dx),y-.36*h,z+4.],[s*(x+.89*dx),y-.74*h,z-16.],
                    [s*(x+.69*dx),y-h,z-54.]]
            c.lock(path,[1.91,3.41,4.29,2.86,.017],1,15,j%3,6)
        for j in range(127):
            t = rng.uniform(1.11,pi)
            y = rng.uniform(81.,146.)
            radius,front,back = face.section(y)
            x = s*(radius-9.)*sin(t)
            z = .5*(front+back+(front-back-21.)*cos(t))
            h = rng.uniform(112.,197.)
            path = []
            for v in np.linspace(.0,1.,7):
                wave = 24.*sin(pi*v)+6.*sin(7.*v+t)
                path.append([x+s*(wave+v*24.)*sin(t),y-h*v,
                             z+(wave+v*17.)*cos(t)-23.*v*v])
            c.lock(path,[1.1,7.,10.,8.,4.,.04],2,19,j%2 if j%7 else 2,7)
        for j in range(271):
            t = rng.uniform(.91,pi)
            y = rng.uniform(42.,142.)
            radius,front,back = face.section(y)
            x = s*radius*sin(t)
            z = .5*(front+back+(front-back)*cos(t))
            h = rng.uniform(68.,159.)
            drift = rng.uniform(.0,.49)
            path = []
            for u in np.linspace(.0,1.,7):
                a = t+drift*u
                wave = 28.*sin(pi*u)+7.*sin(6.*u+t)
                path.append([x+s*(wave+u*25.)*sin(a),y-h*u,
                             z+(wave+u*21.)*cos(a)-31.*u*u])
            c.lock(path,[.59,2.8,3.2,1.61,.024],0,15,0 if j%3 else 2,6)
        # Beard follows the lower lip, with a soft central part.
        for j in range(95):
            x = rng.uniform(.0,59.)
            y = rng.uniform(-25.,-7.)-.003*x*x
            z = face.front(x,y)
            h = rng.uniform(46.,87.)+21.*bell(x-18.,25.)
            dx = rng.uniform(-2.,19.)
            path = [[s*x,y,z-4.],[s*(x+3.),y-.14*h,z+5.],
                    [s*(x+dx*.7),y-.42*h,z+rng.uniform(.0,9.)],
                    [s*(x+dx),y-.72*h,z-11.],
                    [s*(x+dx-5.),y-h,z-rng.uniform(24.,43.)]]
            c.lock(path,[1.6,3.4,4.7,2.9,.016],2,18,int(rng.choice(4,p=[.06,.24,.43,.27])),6)
        # Interleave fine wisps with the thick masses at the chin.
        for j in range(267):
            x = rng.uniform(.0,59.)
            y = face.seam(x)-rng.uniform(3.3,19.)
            z = face.front(x,y)
            h = rng.uniform(14.,67.)
            dx = rng.uniform(-7.,11.)+x*.12
            path = []
            for t in np.linspace(.0,1.,7):
                xx = x+dx*t+1.9*sin(t*5.4)
                yy = y-h*t
                zz = max(z+17.*t-15.*t*t,face.front(xx,yy)+2.3*sin(pi*t))-2.1+5.*sin(2.*t)
                path.append([s*xx,yy,zz])
            c.lock(path,[.21,.92,.83,.49,.021],0,10,int(rng.choice(4,p=[.13,.13,.46,.28])),5)
        # Stroke of silver from brow root up and outward. The lower edge
        # clears the ocular surface even at full closure.
        for j in range(53):
            x = rng.uniform(18.,64.)
            y = 116.+7.2*sin((x-19.)*.059)+rng.uniform(-3.,2.)
            length = rng.uniform(18.,28.)
            path = []
            for t in np.linspace(.0,1.,6):
                xx = x+t*length
                yy = y+5.7*sin(t*pi)-3.*t*t
                zz = face.front(xx,yy)-.61+8.2*sin(pi*t*.73)+13.*t*t
                path.append([s*xx,yy,zz])
            brows.lock(path,[.6,1.59,1.74,.92,.028],2,12,j%4 if j%5 else 2,6)
        # Fine contour hairs below the orbit. They grow lengthwise down the
        # bridge, then diverge laterally along the cheek rather than hanging.
        for j in range(523):
            x = rng.uniform(13.,111.)
            y = rng.uniform(9.,84.)+.101*(x-52.)
            if x<41. and y<32.:continue
            if (x-47.)**2+(y-101.)**2<544.:continue
            dx = rng.uniform(4.,12.)+5.*bell(y-71.,17.)
            h = rng.uniform(6.,31.)*(1.-.67*bell(x-26.,22.))
            path = []
            for t in (.0,.31,.62,1.):
                xx = x+dx*t
                yy = y-h*t*t
                zz = face.front(xx,yy)-2.4+4.61*sin(t*2.49)+rng.uniform(-.5,.5)
                path.append([s*xx,yy,zz])
            dye = int(rng.choice(4,p=[.12,.29,.41,.18] if x<68. else [.28,.498,.202,.02]))
            c.lock(path,[.16,.45,.31,.016],0,7,dye,4)
        # Small, wind-swept tufts above the broad metal circlet.
        for j in range(118):
            x = rng.uniform(.0,87.)
            y = rng.uniform(157.,201.-x*.201)
            z = face.front(x,y)
            reach = rng.uniform(9.,21.)
            path = [[s*x,y,z-6.],[s*(x+3.),y+6.,z+1.],
                    [s*(x+8.),y+reach*.7,z-6.],[s*(x+19.),y+reach,z-27.]]
            c.lock(path,[1.9,3.8,2.13,.034],1,11,int(rng.choice(3,p=[.49,.42,.09])),5)
    comb(c)
    c.finish(F)
    # The elder's near brow lifts a breath before the advising hand. Keep
    # the outer tips pinned among the other temple hairs.
    from riksha import animate
    brows.finish(F)
    node = len(M.j['nodes'])-1
    def listen(mat,p,n):
        d = bell(abs(p[:,0])-.038,.029)
        q = p.copy()
        q[:,1] += d*np.where(p[:,0]>0.,.0058,.0032)
        q[:,2] += d*.00214
        return q,n
    times = np.linspace(.0,5.2,49)
    shift = .5-.5*np.cos(pi*(times+.22)/2.6)
    animate(M,node,[listen],['Attend'],times,[shift])
