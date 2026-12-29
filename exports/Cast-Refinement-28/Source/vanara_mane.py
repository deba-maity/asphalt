"""Auburn, umber and copper hair for the three warriors of Kishkindha."""

import numpy as np
from math import pi, sin, cos
from coif import Curl
from portrait import Metalwork, tint
from resolve import down
from pavana import ease


def royal(M,r,frame,face):
    name = r['name']
    lion = name=='Vali'
    prince = name=='Angada'
    hair = Curl(M,r)
    rng = hair.seed
    palette = {
        'Vali': ('321911','4e2013','682813','8b401f'),
        'Sugriva': ('211519','2c1a17','40221d','5a3023'),
        'Angada': ('281413','422014','5a2a19','71391c')
    }[name]
    for mat,colour in zip(hair.mats,palette):
        m = M.j['materials'][mat]['pbrMetallicRoughness']
        m.update(baseColorFactor=[*tint(colour),1.],roughnessFactor=.674)

    # A compact dark foundation behind each ear and at the occiput keeps
    # the bright cheek and crown from showing between the moving locks.
    g = Metalwork(M)
    root = M.material('Dark roots',tint(palette[0]),0.,.913)
    g.oval(root,[0.,.106,-.035],[.091,.087,.107],36,24)
    g.oval(root,[0.,.068,-.084],[.089,.108,.095],34,21)
    g.oval(root,[0.,.162,-.008],[.073,.051,.115],30,22)
    for s in (-1.,1.):
        g.oval(root,[s*.078,.068,-.031],[.027,.064,.048],24,17)
    g.finish(frame,'Mane foundation')
    if prince:
        knot(hair,frame)
        # The hairline follows the receding forehead just above the diadem.
        # Continue all the way to the bound knot across the exposed centre.
        for j in range(-21,22):
            u = j/21
            a = abs(u)
            path = [[u*79.,143.-22.*a,111.-47.*u*u],
                    [u*85.,152.-21.*a,121.-51.*u*u],
                    [u*91.,168.-27.*a,119.-56.*u*u],
                    [u*96.,188.-28.*a,95.-56.*u*u],
                    [u*92.,204.-31.*a,53.-36.*u*u],
                    [u*68.,214.-21.*a,9.-19.*u*u],
                    [u*41.,218.-13.*a,-12.-23.*u*u]]
            hair.lock(path,[1.3,4.6,5.7,5.8,6.3,5.9,.06],3,27,int(rng.choice([0,1,1,1,2])),7)
    # Sweep up beneath the rim. The prince ties the sweep above a low diadem.
    for j in range(-22,23):
        u = j/22
        a = abs(u)
        jitter = 2.2*sin(j*1.31)
        top = 204.+(4. if prince else 0.)-46.*a*a
        path = [[u*81.,134.-26.*a,108.-68.*u*u],
                [u*89.,156.-29.*a+jitter,112.-74.*u*u],
                [u*95.,183.-34.*a+jitter,92.-64.*a],
                [u*96.,top+jitter,37.-47.*a],
                [u*93.,top+4.1,-28.-35.*a],
                [u*82.,top-19.,-93.-5.*a],
                [u*73.,132.,-137.+47.*a*a]]
        hair.lock(path,[3.2,6.2,8.5,10.1,11.2,10.,4.2],3,29,int(rng.choice([0,1,1,1,2])),7)
    # Curves from the upper crown to the nape with a second layer of loose
    # tips. Use a wider, longer mane for Vali and close the exposed centre.
    for j in range(-30,31):
        u = j/30
        spread = abs(u)
        fly = rng.uniform(-16.,17.)
        length = (185. if lion else 137. if not prince else 104.)+rng.uniform(-28.,38.)
        drop = 32.*np.sin(u*7.3)*spread
        wing = (156. if lion else 111. if not prince else 93.)*u
        path = [[u*43.,199.-29.*spread,-77.-13.*spread],
                [u*78.,184.-25.*spread,-122.+27.*spread**2],
                [u*92.,135.+6.*sin(1.91*j),-157.+64.*spread**2],
                [u*114.,76.-9.*spread,-173.+94.*spread**2],
                [u*123.+.31*fly,23.-17.*spread,-172.+101.*spread**2],
                [wing*.87+fly*.37,-length*.26,-183.+89.*spread**2],
                [wing+.57*fly,-length*.67+drop,-193.+79.*spread**2],
                [wing+fly,-length*.88+drop,-208.+75.*spread**2],
                [wing+.41*fly,-length+drop,-221.+71.*spread**2]]
        hair.lock(path,[3.3,9.,13.,14.,13.,11.,8.4,5.1,.07],3,36,int(rng.choice([0,0,1,1,1,2,3])),7)
    for s in (-1.,1.):
        # Short side locks pass behind the pierced lobe and continue into
        # the longer nape. This closes the exposed scalp in profile.
        for j in range(24):
            k = j/23.
            path = np.array([[71.+13.*k,156.,61.-119.*k],
                             [82.+8.*k,126.,53.-124.*k],
                             [93.+5.*k,105.,42.-119.*k],
                             [98.+6.*k,89.,32.-107.*k],
                             [90.+15.*k,62.,17.-88.*k],
                             [85.+25.*k,42.,6.-82.*k],
                             [78.+33.*k,24.,-12.-89.*k],
                             [72.+34.*k,9.,-19.-95.*k]])
            hair.lock(path*[s,1.,1.],[2.2,4.7,6.2,6.8,6.,5.4,3.3,.04],2,19,j%3,7)
        # Sweep along the lower edge of the ear, above the nape.
        for j in range(14):
            k = j/13.
            path = np.array([[88.+6.*k,84.,16.-42.*k],
                             [97.+9.*k,68.,8.-39.*k],
                             [103.+9.*k,47.,3.-38.*k],
                             [101.+6.*k,27.,2.-37.*k],
                             [94.+9.*k,11.,-2.-42.*k],
                             [82.+12.*k,-8.,-14.-44.*k],
                             [78.+14.*k,-23.,-23.-58.*k],
                             [72.+21.*k,-37.+13.*k,-33.-61.*k]])
            hair.lock(path*[s,1.,1.],[2.1,3.6,4.3,4.8,5.8,5.1,3.2,.043],2,18,(j+2)%3,6)
        for j in range(18):
            k = j/17.
            path = np.array([[69.+9.*k,137.,71.-66.*k],
                             [78.+9.*k,119.,68.-64.*k],
                             [82.+12.*k,103.-11.*k,58.-63.*k],
                             [86.+14.*k,83.-11.*k,48.-63.*k],
                             [87.+14.*k,66.-17.*k,48.-72.*k]])
            hair.lock(path*[s,1.,1.],[1.5,3.8,4.4,3.4,.06],2,18,j%3,7)
        for j in range(20):
            k = j/19.
            wave = rng.uniform(-15.,19.)
            w = 1.13 if lion else 1. if not prince else .923
            path = np.array([[69.+15.*k,146.,14.-62.*k],
                             [84.+12.*k,118.,-8.-61.*k],
                             [91.+14.*k,91.,-21.-58.*k],
                             [99.+17.*k,48.,-24.-63.*k],
                             [102.+17.*k,7.,-29.-49.*k],
                             [w*(113.+11.*k),-26.+wave,-42.-41.*k],
                             [w*(122.+wave),-61.+wave,-63.-36.*k],
                             [w*(127.+wave),-96.+wave,-99.-46.*k],
                             [w*(122.+wave),(-169. if lion else -116.)+wave,-141.-42.*k]])
            hair.lock(path*[s,1.,1.],[2.9,5.3,6.6,8.4,9.2,7.,6.,4.2,.07],3,29,int(rng.choice([0,1,1,1,2,3])),7)
    for j in range(-16,17):
        u = j/16
        a = abs(u)
        path = [[u*49,201.-9.*a,-53.-9.*a],
                [u*67,198.-17.*a,-79.-8.*a],
                [u*91,161.-24.*a,-131.+26.*a],
                [u*112,107.-7.*a,-165.+84.*a*a],
                [u*123,44.,-179.+98.*a*a],
                [u*134,1.,-186.+100.*a*a],
                [u*117,-62.+rng.uniform(-11.,27.),-181.+71.*a*a]]
        hair.lock(path,[2.1,7.,9.,11.,9.,5.,.04],3,26,j%3,7)
    if not prince:
        for j in range(-13,14):
            u = j/13
            a = abs(u)
            drop = rng.uniform(-5.,5.)
            path = [[u*37.,201.-11.*a,-43.],
                    [u*54.,211.-19.*a,-64.],
                    [u*77.,203.-28.*a,-97.+11.*a],
                    [u*88.,183.-29.*a,-127.+21.*a],
                    [u*96.,152.-29.*a,-159.+49.*a*a],
                    [u*119.,103.-12.*a,-174.+81.*a*a],
                    [u*126.+drop,31.,-181.+99.*a*a],
                    [u*139.+drop,-26.+drop,-186.+100.*a*a]]
            hair.lock(path,[2.,6.,8.,9.,10.,9.,5.,.04],2,23,j%3,7)
    beard(hair,face,lion,prince)
    down(hair,face,591 if prince else 813)
    hair.finish(frame)
    seat(M,name)


def seat(M,name):
    """Comb the crown sweep inside the rim. Let the back fall over the band."""
    king = name=='Sugriva'
    prince = name=='Angada'
    base = .153 if prince else .145
    height = .043 if prince else .094 if king else .106
    for mesh in M.j['meshes']:
        if mesh['name']=='Groomed strands':
            for pr in mesh['primitives']:
                attrs = pr['attributes']
                q = M.arr(attrs['POSITION']).copy()
                q[:,1] -= .025*ease(q[:,1],.132,.206)
                M.set(attrs['POSITION'],q)
            continue
        if mesh['name'] not in ('Mane foundation','Combed filaments'):
            continue
        for part in mesh['primitives']:
            ref = part['attributes']['POSITION']
            p = M.arr(ref).copy()
            x,y,z = p.T
            a = np.arctan2(x,z-.003)
            start = base-.023*np.abs(np.sin(a))-.018*(1.-np.cos(a))
            k = np.clip((y-start)/height,0.,.963 if not prince else .63)
            rx = .103-(.026 if king else .051)*k*k
            rz = (.111 if king else .126)-(.021 if king else .061)*k
            distance = np.hypot(x/rx,(z-.003)/rz)
            support = ease(y-start,-.011,.0)*ease(z,-.094,-.034)
            if prince:
                support *= 1.-ease(y-start,.022,.083)
            factor = 1.-support*(1.-1./np.maximum(1.,distance))
            p[:,0] *= factor
            p[:,2] = .003+(p[:,2]-.003)*factor
            M.set(ref,p)


def knot(hair,frame):
    rng = hair.seed
    for j in range(32):
        t = j*pi/16.
        a = 1.4*sin(j*2.34)
        path = []
        for v in np.linspace(0.,1.,9):
            radius = 47.+7.*sin(pi*v)-43.*v**3
            angle = t+.86*v+.38*sin(pi*v)
            path.append([radius*sin(angle),192.+68.*v+a,-43.+radius*cos(angle)])
        hair.lock(path,[5.,8.8,9.,6.,3.8,.35],3,23,int(rng.choice([0,1,1,2])),7)
    g = Metalwork(hair.M)
    for v in (.0,.0048):
        g.wire(hair.M.metal[0],[[.055*cos(a),.22+v+.003*sin(5.*a),-.043+.055*sin(a)]
                               for a in np.linspace(0.,2.*pi,46)],.00253,7)
    g.finish(frame,'Prince hair tie')


def beard(hair,face,lion,prince):
    """Soft sideburns, a broken growth line and swept guard hairs."""
    rng = hair.seed
    x,y,z = face.T*1000.
    def depth(a,b,minimum=18.):
        sq = (x-a)**2+(y-b)**2
        select = sq<55.
        return max(minimum,(z[select]-.49*np.sqrt(sq[select])).max(initial=0.))
    for sign in (-1.,1.):
        for j in range(74):
            u = j/73.
            start = (84. if lion else 80.)-(47. if lion else 40.)*u**1.58
            xx = sign*(start+rng.uniform(-3.2,2.7))
            yy = 106.-117.*u**.865+rng.uniform(-2.3,2.8)
            zz = depth(xx,yy,29.)
            length = (38. if lion else 23. if prince else 32.)*(1.-.51*u)+rng.uniform(-5.,7.)
            width = (4.1 if lion else 2.83 if prince else 3.26)*(1.-.49*u)
            path = []
            for t in np.linspace(0.,1.,8):
                a = xx+sign*((9.1-4.*u)*t+2.1*sin(5.*t+j)*t)
                b = yy-t*length
                w = min(zz+4.,depth(a,b,zz-18.*t))
                c = zz*(1.-t)+w*t+(4.1-u)*sin(t*pi)-3.1*t**3-3.2*(1.-t)**3
                path.append([a,b,c])
            hair.lock(path,[.13*width,width,.729*width,.39*width,.021],3,19,int(rng.choice([0,1,1,1,2])),6)
        for _ in range(214):
            u = rng.uniform(0.,1.)
            a = sign*(78.-37.*u**1.74+rng.uniform(-4.5,4.1))
            b = 92.-102.*u**.794+rng.uniform(-5.1,5.9)
            c = depth(a,b,27.)
            length = rng.uniform(11.,31.)-6.8*u
            hair.lock([[a,b,c-2.36],[a+4*sign,b-6.,c+1.14],[a+6*sign,b-length*.721,c+.781],
                       [a+8*sign,b-length,c-1.24]],[.24,.523,.367,.014],0,13,int(rng.integers(0,4)),5)
