"""Auburn, umber and copper hair for the three warriors of Kishkindha."""

import numpy as np
from math import pi, sin, cos
from coif import Curl
from portrait import Metalwork, tint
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
    g.oval(root,[0.,.106,-.035],[.084,.087,.101],36,24)
    g.oval(root,[0.,.076,-.084],[.089,.074,.095],34,21)
    g.oval(root,[0.,.162,-.008],[.073,.045 if prince else .051,.115],30,22)
    for s in (-1.,1.):
        g.oval(root,[s*.069,.076,-.043],[.018,.047,.043],24,17)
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
        path = [[u*81.,(142. if name=='Sugriva' else 134.)-26.*a+jitter,108.-68.*u*u],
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
    temple(hair,name)
    flyaways(hair,name)
    tuck(hair,name)
    sideburns(hair,face,name)
    hair.finish(frame)
    seat(M,name)
    trailing(hair,frame,name)


def seat(M,name):
    """Comb the crown sweep inside the rim. Let the back fall over the band."""
    king = name=='Sugriva'
    prince = name=='Angada'
    base = .153 if prince else .145
    height = .043 if prince else .094 if king else .106
    def brow(x,y,z):
        # Tuck the frontal locks behind the inner plate. Leave a soft
        # taper beside the outer corner of each eyebrow.
        a = np.arctan2(x,z-.003)
        yy = base-.0227*np.abs(np.sin(a))-.018*(1.-np.cos(a))
        return ease(abs(x),.073,.046)*ease(z,.063,.091)*ease(y,.11,.12)*ease(y-yy,.007,-.001)
    for mesh in M.j['meshes']:
        if mesh['name']=='Groomed strands':
            for pr in mesh['primitives']:
                attrs = pr['attributes']
                q = M.arr(attrs['POSITION']).copy()
                q[:,1] -= .025*ease(q[:,1],.132,.206)
                q[:,2] -= .0114*brow(*q.T)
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
            support = ease(y-start,-.033,.0)*ease(z,-.089,-.021)
            if prince:
                support *= 1.-ease(y-start,.022,.083)
            factor = 1.-support*(1.-1./np.maximum(1.,distance))
            fringe = brow(x,y,z)
            p[:,0] *= factor
            p[:,2] = .003+(p[:,2]-.003)*factor
            p[:,2] -= .0168*fringe
            M.set(ref,p)


def knot(hair,frame):
    rng = hair.seed
    for j in range(32):
        t = j*pi/16.
        a = 1.4*sin(j*2.34)
        path = []
        for v in np.linspace(0.,1.,9):
            radius = 46.+9.*sin(pi*v)-43.*v**3-1.95*np.exp(-((v-.47)/.126)**2)
            angle = t+.86*v+.38*sin(pi*v)
            path.append([radius*sin(angle),192.+73.*(v+.74*v**4*(1.-v))+a,-43.+radius*cos(angle)])
        hair.lock(path,[5.,8.8,9.,6.,3.8,.35],3,23,int(rng.choice([0,1,1,2])),7)
    g = Metalwork(hair.M)
    gold,sun,old,ruby,_,pearl = hair.M.metal[:6]
    def turn(a,v,r=.0608):
        return np.array([r*cos(a),.222+v+.0017*sin(4.*a),-.043+r*sin(a)])
    for v,metal in ((.0,gold),(.0037,old),(.0072,sun)):
        g.wire(metal,[turn(a,v) for a in np.linspace(0.,2.*pi,83)],.00271,8)
    for i,a in enumerate(np.linspace(.0,2.*pi,39,endpoint=False)):
        g.oval(gold,turn(a,.0037,.063),.00392,9,6)
        g.oval(ruby if i%3==0 else pearl,turn(a,.0037,.0658),.00224,8,5)
    g.finish(frame,'Prince hair tie')


def growth(p,n,name):
    """Feather the edges of the temple, cheek and jaw in millimetres."""
    x,y,z = p.T
    side = np.sign(x)
    u = abs(x)
    # Keep the moustache and the moving corner of the mouth clear.
    pad = {'Vali':4.3,'Angada':-1.2,'Sugriva':1.1,'Hanuman':.0}[name]
    width = 37.9+.438*np.maximum(y+2.,.0)+pad+.034*np.maximum(z-62.,.0)
    width += 1.8*np.sin(y*.171)+.91*np.sin(z*.333)
    margin = u-width
    jaw = {'Vali':-11.,'Angada':1.1,'Sugriva':-6.3,'Hanuman':-1.5}[name]
    y0 = jaw+.414*(u-42.)-.207*(z-97.)+.9*np.cos(z*.19)
    y0 -= 8.1*ease(z,39.,83.)+16.7*ease(z,117.,68.)*ease(u,74.,51.)
    # Let the sideburns meet the main locks below the lower eyelid.
    temple = ease(z,96.,43.)*ease(y,61.,97.)
    reach = ease(margin+14.7*temple,-7.8,4.7)*ease(y-y0,-4.,7.8)
    reach *= ease(n[:,0]*side,-.07,.523)*ease(u,91.,76.)
    reach *= ease(z,29.,55.)*ease(y,107.,85.)*ease(y,-25.,-8.)
    return reach


def sideburns(hair,face,name):
    """Grow short tapered groups from barycentric cheek and jaw roots."""
    from atelier import norm
    rng = hair.seed
    m = hair.M
    pr = next(me['primitives'][0] for me in m.j['meshes'] if me['name']==name+' expression mesh')
    tri = m.arr(pr['indices']).reshape(-1,3)
    normals = m.arr(pr['attributes']['NORMAL'])
    p = face*1.e3
    a,b,c = p[tri].transpose(1,0,2)
    mass = np.linalg.norm(np.cross(b-a,c-a),axis=1)
    mass *= growth((a+b+c)/3.,norm(normals[tri].mean(axis=1)),name)
    count = 4937
    faces = tri[rng.choice(len(tri),size=count,p=mass/mass.sum())]
    bary = rng.dirichlet(np.ones(3),count)
    roots = np.einsum('ij,ijk->ik',bary,p[faces])
    axis = norm(np.einsum('ij,ijk->ik',bary,normals[faces]))
    x,y,z = roots.T
    power = growth(roots,axis,name)
    # Sweep down from the temple and back from the edges of the muzzle.
    direction = np.column_stack([np.sign(x)*rng.uniform(.05,.39,count),
                    rng.uniform(-1.11,-.81,count),rng.uniform(-.72,-.37,count)-.54*ease(z,76.,126.)])
    track = norm(direction-(direction*axis).sum(1,keepdims=True)*axis)
    across = norm(np.cross(axis,track))
    length = {'Vali':21.7,'Sugriva':17.1,'Angada':12.3,'Hanuman':14.6}[name]
    length *= (.39+.61*power)*(.536+.464*ease(y,-16.,17.))*rng.uniform(.67,1.27,count)
    lift = (.68+.32*ease(y,-13.,18.))*(1.1+2.46*power)*rng.uniform(.73,1.31,count)
    curl = rng.normal(.0,1.017,count)
    thickness = (.171+.368*power)*rng.uniform(.7,1.21,count)
    if name=='Hanuman':
        # Break the straight edge at the muzzle into short tapered whiskers.
        length *= .66+.34*ease(power,.0,.92)
        thickness *= .42+.61*ease(power,.0,.92)
    level = rng.choice([0,1,2,3],p=[.266,.411,.237,.086],size=count)
    for k,root in enumerate(roots):
        if power[k]<.014:
            continue
        forward = length[k]*track[k]
        out = lift[k]*axis[k]
        split = curl[k]*across[k]
        path = [root-1.87*axis[k],
                root+.274*forward+.61*out+.39*split,
                root+.648*forward+out-.37*split,
                root+forward+.813*out-split]
        radius = np.array([.28,1.,.78,.44,.018])*thickness[k]
        strands = int(power[k]>.73 and k%16==0)
        hair.lock(path,radius,strands,9,int(level[k]),5 if strands else 4)


def temple(hair,name):
    """Sweep the locks behind the lower ear and soften the jaw transition."""
    rng = hair.seed
    for d in (-1.,1.):
        width = {'Vali':1.018,'Hanuman':.926,'Angada':.948,'Sugriva':.996}[name]
        for j in range(22):
            u = j/21
            phase = rng.uniform(-3.,3.)
            length = rng.uniform(34.,76.)
            x = (62.+39.*u)*width
            # Fine locks at the corner of the cheek thicken over dark roots
            # and turn in below the lobe to keep the hinge clear.
            path = np.array([[x-11.,97.,-23.-36.*u],
                             [x+1.,74.,-17.-27.*u],
                             [x+6.,53.,-9.-33.*u],
                             [x+5.,38.,-1.-13.*u],
                             [x+8.,25.,8.-12.*u],
                             [x+7.,13.,8.-15.*u],
                             [x+4.+phase,-4.,-3.-14.*u],
                             [x+2.+phase,-21.,-32.-27.*u],
                             [x-6.+phase,-length,-64.-37.*u]])
            hair.lock(path*[d,1.,1.],[1.2,3.8,4.4,4.92,4.63,4.1,4.,2.6,.027],
                      3,29,int(rng.choice([0,1,1,1,2])),7)
        for i in range(26):
            u = (i+rng.uniform(-.33,.33))/26.
            x = (89.+28.*u)*width
            wave = rng.uniform(-10.,8.)
            path = [[77.+11.*u,149.,39.-64.*u],
                    [84.+13.*u,118.,27.-61.*u],
                    [91.+13.*u,88.,13.-58.*u],
                    [x+4.,68.,-13.-32.*u],
                    [x+6.,41.,-17.-36.*u],
                    [x+7.,14.,-14.-41.*u],
                    [x+11.+wave,-13.,-19.-45.*u],
                    [x+14.+wave,-46.,-31.-63.*u],
                    [x+11.+wave,-84.,-68.-74.*u]]
            hair.lock(np.array(path)*[d,1.,1.],[.47,1.6,2.,2.61,2.8,2.,1.7,1.35,.033],
                      1,28,int(rng.choice([0,1,1,2])),6)


def flyaways(hair,name):
    """Break up the vertical grooves at the side and back of the mane."""
    rng = hair.seed
    spread,length = {'Vali':(126.,167.),'Sugriva':(116.,128.),'Angada':(99.,94.)}[name]
    for d in (-1.,1.):
        for i in range(62):
            u = rng.uniform(.0,1.)
            x = 2.8*np.sin(11.07*u)+rng.uniform(-2.,3.)
            flex = rng.uniform(-17.,17.)
            h = length+rng.uniform(-31.,21.)
            points = np.array([[79.+9.*u,132.,-41.-58.*u],
                               [94.+7.*u,112.,-49.-45.*u],
                               [109.+9.*u+x,77.+x,-37.-52.*u],
                               [113.+10.*u+x,48.,-42.-57.*u],
                               [118.+9.*u-x,27.,-49.-48.*u],
                               [119.+11.*u-x,6.,-52.-69.*u],
                               [spread+21.*u+x,-31.,-54.-68.*u],
                               [spread+21.*u+x+flex,-.536*h,-75.-81.*u],
                               [spread+4.*u+.53*flex,-.804*h,-94.-96.*u],
                               [spread+7.*u+flex,-h,-121.-104.*u]])
            width = rng.uniform(.347,2.78)
            hair.lock(points*[d,1.,1.],np.array([.3,.62,.79,.91,1.,.95,.77,.63,.33,.027])*width,
                      1,31,int(rng.choice([0,1,1,1,1,2,3])),6)


def tuck(hair,name):
    """Carry a narrow curl over the back of each ear beneath the crest."""
    rng = hair.seed
    for side in (-1.,1.):
        for j in range(15):
            u = j/14.
            lift = 2.*sin(j*1.173)
            x = 111. if name=='Sugriva' else 104.
            path = np.array([[71.+12.*u,159.,-19.-38.*u],
                             [91.+9.*u,144.,-19.-44.*u],
                             [96.+8.*u,120.+lift,-21.-51.*u],
                             [x-5.+4.*u,97.,-17.-41.*u],
                             [x+5.+4.*u,81.,-11.-37.*u],
                             [x+7.+4.*u,63.,-9.-37.*u],
                             [x+5.+4.*u,46.+lift,-7.-35.*u],
                             [x+1.+7.*u,27.+lift,-11.-39.*u],
                             [x+1.+8.*u,8.,-27.-41.*u],
                             [x+4.+8.*u,-16.,-39.-49.*u]])
            hair.lock(path*[side,1.,1.],[2.,3.,4.,5.1,4.9,4.9,4.5,3.7,2.4,.061],
                      2,27,int(rng.choice([0,1,1,2])),8)
        # A narrower curl below the prince's tied hair fills the turn
        # between the low circlet and the compact knot.
        if name=='Angada':
            for j in range(16):
                u = j/15.
                path = np.array([[68.+13.*u,175.,69.-29.*u],
                                 [78.+11.*u,173.-31.*u,43.-31.*u],
                                 [83.+10.*u,172.-37.*u,21.-44.*u],
                                 [86.+12.*u,171.-43.*u,-11.-39.*u],
                                 [89.+12.*u,162.-51.*u,-46.-33.*u],
                                 [86.+17.*u,151.-61.*u,-76.-37.*u],
                                 [79.+21.*u,125.-54.*u,-112.-27.*u],
                                 [69.+26.*u,61.-32.*u,-133.-22.*u]])
                hair.lock(path*[side,1.,1.],[.21,3.2,5.1,6.3,6.7,5.,3.,.05],
                          3,25,int(rng.choice([0,1,1,1,2])),7)


def nape(hair,frame,name):
    """Carry the temple curls below the lobes and back over the neck."""
    from locks import Comb
    hair.g = Comb(hair.M)
    rng = np.random.default_rng(617)
    size = {'Hanuman':1.,'Vali':1.058,'Angada':.981,'Sugriva':1.021}[name]
    for side in (-1.,1.):
        for j in range(27):
            u = (j+rng.uniform(-.34,.34))/26.
            width = rng.uniform(.96,2.43)
            arc = rng.uniform(-2.7,2.7)
            # Start behind the cartilage. Stay close to the cheek on the
            # upper turn and skim inward above the first beads on the back.
            path = np.array([[66.+9.*u,63.,-13.-18.*u],
                             [69.+11.*u,54.,-8.-11.*u],
                             [71.+11.*u,47.,3.-6.*u],
                             [73.+11.*u,41.,9.-5.*u],
                             [74.+12.*u,31.,9.-6.*u],
                             [74.+12.*u+arc,19.,1.-14.*u],
                             [73.+14.*u+arc,10.,-9.-23.*u],
                             [67.+19.*u+arc,-1.,-22.-38.*u],
                             [62.+18.*u+arc,-9.,-36.-53.*u],
                             [56.+11.*u,-16.-5.*u,-51.-63.*u],
                             [54.+7.*u,-26.-11.*u,-73.-78.*u]])
            if name=='Hanuman':
                # Fill the narrow strip of skin directly behind the lobe
                # without extending forward into the earring or the ear.
                path[2:6,0] -= (1.-u)*np.array([2.6,5.1,4.7,1.6])
                path[2:6,2] += (1.-u)*np.array([3.,5.,5.,3.])
            path[:,0] *= side*size
            radius = width*np.array([.41,.81,.94,1.02,.97,1.,.89,.68,.5,.29,.014])
            hair.lock(path,radius,2,31,int(rng.choice([0,1,1,1,2])),6)
        # Break the hard lower outline where the heavy locks meet the
        # silhouette of the neck. Taper each flyaway to a different length.
        for j in range(23):
            u = (j+rng.uniform(-.28,.28))/22.
            h = rng.uniform(52.,105.)
            swing = rng.uniform(-8.,12.)
            path = np.array([[77.+16.*u,62.,-47.-27.*u],
                             [72.+13.*u,33.,-35.-39.*u],
                             [68.+14.*u,15.,-35.-47.*u],
                             [62.+9.*u,1.,-48.-54.*u],
                             [64.+6.*u,-11.,-76.-53.*u],
                             [54.+11.*u,-17.,-111.-43.*u],
                             [43.+18.*u+swing,-.37*h,-137.-36.*u],
                             [38.+24.*u+swing,-.61*h,-146.-41.*u],
                             [47.+22.*u+swing,-.84*h,-157.-58.*u],
                             [43.+33.*u,-h,-163.-62.*u]])
            path[:,0] *= side*size
            radius = rng.uniform(.54,2.86)*np.array([.53,.77,1.,.98,.86,.72,.61,.39,.21,.018])
            hair.lock(path,radius,1,30,int(rng.choice([0,1,1,2])),6)
        if name=='Hanuman':
            # Stagger fine wisps on the underside of the swept hair.
            for j in range(31):
                phase = rng.uniform(-2.,3.)
                x = 14.+2.73*j
                depth = -167.-rng.uniform(-15.,11.)
                h = rng.uniform(72.,134.)
                path = np.array([[x*.78,61.,depth+31.],
                                 [x*.97,32.,depth+18.],
                                 [x+4.*phase,12.,depth+4.],
                                 [x+2.*phase,-16.,depth],
                                 [x-2.*phase,-31.,depth-2.],
                                 [x-3.*phase,-52.,depth-4.],
                                 [x+phase,-.82*h,depth-8.],
                                 [x+3.*phase,-h,depth-26.]])
                path[:,0] *= side
                span = rng.uniform(.92,3.47)*np.array([.78,.97,1.,.93,.81,.73,.31,.013])
                hair.lock(path,span,1,29,int(rng.choice([0,1,1,2])),6)
            # The upper rim of the ear peeks out from a smooth arch
            # beneath the diadem. Lay a few short wisps across it.
            for j in range(12):
                u = j/11.
                path = np.array([[84.+6.*u,134.,51.-14.*u],
                                 [93.+5.*u,122.,49.-16.*u],
                                 [97.+3.*u,111.,46.-14.*u],
                                 [99.+4.*u,103.+6.*u,39.-10.*u],
                                 [102.+3.*u,101.+7.*u,32.-17.*u],
                                 [103.+4.*u,102.+5.*u,21.-24.*u],
                                 [104.+3.*u,101.+2.*u,7.-18.*u],
                                 [103.+5.*u,95.+4.*u,-13.-22.*u],
                                 [105.+3.*u,84.+6.*u,-34.-33.*u]])
                path[:,0] *= side
                span = rng.uniform(.62,1.73)*np.array([.43,.73,1.,.96,.91,.84,.81,.58,.011])
                hair.lock(path,span,1,33,int(rng.choice([0,1,1,2])),6)
        # A dark, looser layer behind the outermost locks keeps the
        # silhouette continuous as the principal curls sway.
        for j in range(12):
            x = 78.+2.38*j
            h = rng.uniform(72.,119.)
            wave = rng.uniform(-3.6,3.6)
            path = np.array([[x*.81,73.,-123.],
                             [x*.97,41.,-141.],
                             [x+wave,17.,-154.],
                             [x+wave,-9.,-162.],
                             [x,-32.,-172.],
                             [x-wave,-53.,-177.],
                             [x-wave,-.82*h,-186.],
                             [x+wave,-h,-202.]])
            path[:,0] *= side*size
            hair.lock(path,[1.1,3.7,5.3,5.7,5.2,4.6,2.8,.03],1,29,j%2,6)
    hair.g.finish(frame,'Nape curls')
    hair.g = Comb(hair.M)
    # Short layers above the collar overlap the lower edge of the roots.
    for side in (-1.,1.):
        for j in range(29):
            u = j/28.
            x = 60.+29.*u
            h = rng.uniform(47.,84.)
            rake = 4.*sin(9.*u+side)
            path = np.array([[x+5.,49.,-48.-14.*u],
                             [x+10.,28.,-32.-11.*u],
                             [x+5.,13.,-26.-35.*u],
                             [x+7.,.0,-31.-42.*u],
                             [x+8.+rake,-10.,-45.-50.*u],
                             [x+1.+rake,-18.,-64.-49.*u],
                             [x-3.+rake,-25.,-92.-44.*u],
                             [x-1.,-33.,-126.-35.*u],
                             [x+4.,-44.,-144.-29.*u],
                             [x+9.,-h,-165.-18.*u]])
            path[:,0] *= side*size
            radius = rng.uniform(2.1,4.2)*np.array([.43,.7,.9,.98,1.,.81,.69,.48,.27,.023])
            hair.lock(path,radius,2,31,int(rng.choice([0,1,1,2])),6)
        if name=='Hanuman':
            # A feathered transition from the sideburn to the cheek hairs.
            for j in range(17):
                u = (j+rng.uniform(-.28,.28))/16.
                path = np.array([[81.,81.,46.+9.*u],
                                 [82.+1.*u,70.,41.+7.*u],
                                 [81.+2.*u,61.,36.+9.*u],
                                 [79.+1.*u,53.,32.+12.*u],
                                 [77.+1.*u,46.,31.+13.*u],
                                 [75.+1.*u,39.,31.+14.*u],
                                 [72.+1.*u,32.,32.+15.*u],
                                 [69.+2.*u,26.+5.*u,36.+16.*u],
                                 [65.+4.*u,21.+6.*u,39.+17.*u]])
                path[:,0] *= side
                radius = rng.uniform(.31,.98)*np.array([.53,1.,.96,.87,.76,.61,.48,.31,.013])
                hair.lock(path,radius,1,26,int(rng.choice([0,0,1,1,2])),5)
    hair.g.finish(frame,'Lower mane')


def trailing(hair,frame,name):
    """Overlapping outer locks with pivots embedded below the back of the crown."""
    from locks import Comb
    M = hair.M
    nape(hair,frame,name)
    rng = hair.seed
    spread,length = {'Vali':(137.,139.),'Sugriva':(121.,112.),
                     'Angada':(109.,92.),'Hanuman':(119.,111.)}[name]
    for d,side in ((1.,'l'),(-1.,'r')):
        hair.g = Comb(M)
        root = np.array([88.*d,142.,-64.])
        for j in range(33):
            u = (j+rng.uniform(-.44,.44))/32.
            x = 6.4*sin(10.3*u+d*.39)
            h = length+rng.uniform(-24.,17.)+u*15.
            shift = rng.uniform(-10.,12.)
            points = np.array([[84.+2.*u,141.,-46.-43.*u],
                               [93.+8.*u,123.,-39.-46.*u],
                               [107.+7.*u,107.,-29.-45.*u],
                               [117.+4.*u+x,89.,-22.-54.*u],
                               [119.+5.*u+x,69.,-22.-55.*u],
                               [117.+6.*u-x,43.,-27.-54.*u],
                               [118.+6.*u-x,12.,-38.-49.*u],
                               [spread+12.*u,-19.,-49.-56.*u],
                               [spread+12.*u+x+shift,-.442*h,-63.-63.*u],
                               [spread+9.*u+x+shift,-.673*h,-82.-69.*u],
                               [spread+1.*u+.68*shift,-.88*h,-98.-71.*u],
                               [spread+8.*u+.37*shift,-h,-113.-83.*u]])
            points[:,0] *= d
            radius = np.array([.2,.64,.86,1.,.93,.82,.71,.83,.89,.67,.34,.012])
            radius *= rng.uniform(1.1,4.9) if j%3 else rng.uniform(.42,1.22)
            hair.lock(points-root,radius,1 if j%3 else 0,36,int(rng.choice([0,1,1,1,2,3])),7)
        label = 'Trailing locks '+side
        hair.g.finish(frame,label)
        M.j['nodes'][M.nameid(label)]['translation'] = (.001*root).tolist()
    backcomb(M,frame,name)


def backcomb(M,frame,name):
    """Lift the nape into a loose wave above the collar and the angavastra.

    Use head space even for the two animated pieces. Push the lower ends
    behind the deepest turn of the necklace, leaving a softer bend above
    the shoulders and clear space for the beads when the head turns.
    """
    from atelier import norm
    length = {'Hanuman':.165,'Vali':.179,'Sugriva':.169,'Angada':.157}[name]
    def offset(p):
        x,y,z = p.T
        depth = length-.036*ease(abs(x),.109,.155)
        depth += .0084*np.sin((x-.31*y)*115.+.2)
        rise = ease(y,.023,-.052)*ease(z,.048,.019)
        excess = .5*(z+depth+np.hypot(z+depth,.018))
        return -.913*rise*excess

    for node in M.j['nodes'][frame]['children']:
        piece = M.j['nodes'][node]
        if piece.get('name') not in ('Combed filaments','Nape curls',
                                     'Trailing locks l','Trailing locks r'):
            continue
        root = np.array(piece.get('translation',[.0,.0,.0]))
        for pr in M.j['meshes'][piece['mesh']]['primitives']:
            attrs = pr['attributes']
            p,n = [M.arr(attrs[k]).astype(float) for k in ('POSITION','NORMAL')]
            ids = np.flatnonzero((p[:,1]+root[1]<.023)&(p[:,2]+root[2]<.048))
            if not len(ids):
                continue
            q = p[ids]+root
            h = .00012
            slope = np.column_stack([(offset(q+h*e)-offset(q-h*e))/(2.*h) for e in np.eye(3)])
            nz = n[ids,2]/np.maximum(.074,1.+slope[:,2])
            n[ids] = norm(n[ids]-slope*nz[:,None])
            p[ids,2] += offset(q)
            M.set(attrs['POSITION'],p)
            M.set(attrs['NORMAL'],n)


def follow(M,times,pitch,roll,yaw):
    """Turn the loose end into each nod with delayed, damped recovery."""
    from action import euler
    # Motion wraps at the seam. Work on the unique samples, then repeat
    # the first rotation to keep the start and the end coincident.
    u = times[:-1]*np.pi/2.6
    def offset(track,delay):
        series = track[:-1]
        shifted = np.roll(series,delay)
        for _ in range(6):
            shifted = .25*(np.roll(shifted,1)+2.*shifted+np.roll(shifted,-1))
        return shifted-series
    for d,side in ((1.,'l'),(-1.,'r')):
        a = .49*offset(pitch,3)+.47*np.sin(3.*u+d*.32)
        b = .43*offset(yaw,4)+.62*np.cos(2.*u-d*.33)
        c = .38*offset(roll,3)-.78*np.sin(2.*u+d*.42)
        values = np.stack([euler(x,y,z) for x,y,z in zip(a,b,c)])
        M.track(M.nameid('Trailing locks '+side),'rotation',times,np.r_[values,values[:1]])


def uncover(M,name):
    """Sweep the short locks in behind the pinna, then out above the crown.

    The narrower ear on Hanuman sits under a deeper temple sweep. Bend the
    whole tuft with an invertible radial compression so adjacent filaments
    and the sheen on each ridge follow the same arc from every angle.
    """
    from atelier import norm
    strength = {'Hanuman':.73,'Vali':.69,'Angada':.696,'Sugriva':.482}[name]
    def turned(p):
        x,y,z = p.T
        band = ease(y,.026,.055)*ease(y,.111,.088)
        pocket = ease(z,-.039,.004)*ease(z,.053,.019)
        excess = .5*(abs(x)-.054+np.hypot(abs(x)-.054,.009))
        return -np.sign(x)*strength*excess*band*pocket

    for mesh in M.j['meshes']:
        if mesh['name']!='Combed filaments':
            continue
        for pr in mesh['primitives']:
            attrs = pr['attributes']
            p,n = [M.arr(attrs[key]).astype(float) for key in ('POSITION','NORMAL')]
            mask = (p[:,1]>.014)&(p[:,1]<.12)&(p[:,2]>-.039)&(p[:,2]<.053)
            ids = np.flatnonzero(mask)
            q = p[ids]
            h = .00012
            slope = np.column_stack([(turned(q+h*e)-turned(q-h*e))/(2.*h) for e in np.eye(3)])
            nx = n[ids,0]/np.maximum(.11,1.+slope[:,0])
            n[ids] = norm(n[ids]-slope*nx[:,None])
            p[ids,0] += turned(q)
            M.set(attrs['POSITION'],p)
            M.set(attrs['NORMAL'],n)
