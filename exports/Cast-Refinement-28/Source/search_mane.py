"""Combed hair and individualized grooming for the vanara field parties."""
from math import pi, sin, cos
import numpy as np

from atelier import Metalwork, tint
from coif import Curl
from resolve import down
from vayu import ramp, bell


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


def rim(t,h,pad=.0):
    return np.array([(.104+pad-.003*h)*sin(t),
                     .151+.032*h-.022*abs(sin(t))-.028*(1.-cos(t)),
                     .002+(.119+pad-.008*h+.019*(1.-cos(t)))*cos(t)])


def contour(M):
    """Hold back the swept hair within the front edge of the headband."""
    for mesh in M.j['meshes']:
        name = mesh['name']
        if name not in ('Groomed strands','Search party hair','Combed filaments'):
            continue
        for pr in mesh['primitives']:
            index = pr['attributes']['POSITION']
            p = M.arr(index).copy()
            x,y,z = p.T
            if name=='Groomed strands':
                y -= .017*ramp(y,.123,.199)
                z -= .008*ramp(y,.121,.138)*ramp(z,.048,.095)
            a = np.arctan2(1.19*x,z-.002)
            height = .151-.022*abs(np.sin(a))-.028*(1.-np.cos(a))
            k = np.clip((y-height)/.032,.0,1.)
            rx = .103-.003*k
            rz = .118-.008*k+.019*(1.-np.cos(a))
            radius = np.hypot(x/rx,(z-.002)/rz)
            seat = ramp(y-height,-.049,-.004)*(1.-ramp(y-height,.039,.079))
            scale = 1.-seat*(1.-1./np.maximum(1.,radius))
            x *= scale
            z[:] = .002+(z-.002)*scale
            M.set(index,p)


def coil(c,y,z,radius):
    g = Metalwork(c.M)
    gold = c.M.metal[0]
    hide = c.M.material('Wound leather',tint('3e1f14'),.014,.743)
    root = c.M.material('Bound root',tint('201413'),.0,.813)
    g.oval(root,[0.,.001*y,.001*z],np.array([radius*.76,18.,radius*.81])*.001,31,19)
    for j in range(47):
        a = 2.*pi*j/47.
        h = 37.+2.21*sin(j*4.7)
        path = []
        for t in np.linspace(.0,1.,9):
            phase = a+.913*t
            length = radius*(.642+.423*sin(pi*t)-.536*t**4)
            path.append([length*sin(phase),y-18.+h*t+12.*t*t,z+length*cos(phase)])
        c.lock(path,[1.73,4.13,5.48,4.87,2.43,.071],2,19,j%3,6)
    for h in range(4):
        path = [[.001*radius*.93*sin(t),.001*(y-20.+3.36*h+1.92*cos(t)),
                 .001*(z+radius*.955*cos(t))] for t in np.linspace(0.,2*pi,63)]
        g.wire(gold if h in (0,3) else hide,path,.0026,7)
    g.finish(c.M.attach(),'Bound coil')


def grow(M,r,frame,face,style,dye,mass):
    c = Curl(M,r)
    rng = c.seed
    silver = style in ('silver','sage')
    cropped = style in ('knot','rook','crest','field')
    fierce = style in ('king','lion')
    base = M.material('Search party roots',tint('3d2a25' if silver else '221417'),.0,.877)
    for k,mat in enumerate(c.mats):
        grey = tint('c4bbb1')*(.49 if silver else .0)
        color = tint(dye)*np.array([.186,.411,.756,1.036])[k]+grey*(.132,.41,.807,1.)[k]
        surface = M.j['materials'][mat]['pbrMetallicRoughness']
        surface.update(baseColorFactor=[*np.clip(color,.0,1.),1.],roughnessFactor=.687)
    g = Metalwork(M)
    g.oval(base,[0.,.109,-.028],[.093,.092,.114],37,25)
    g.oval(base,[0.,.063,-.076],[.082,.094,.089],31,20)
    g.oval(base,[0.,.146,.009],[.086,.063,.092],32,21)
    for d in (-1.,1.):
        g.oval(base,[d*.079,.091,-.031],[.024,.058,.067],22,18)
    g.finish(frame,'Search party hair')
    if style in ('sage','knot','crest'):
        coil(c,232. if silver else 226.,-59. if silver else -35.,41. if silver else 37.)

    lift = 5. if cropped else 11. if fierce else .0
    part = rng.uniform(-.23,.23)
    for j in range(-29,30):
        u = j/29.
        a = abs(u)
        peak = 207.+lift-36.*a**2
        skew = 4.*sin(1.311*j)
        split = np.tanh((u-part)*9.)
        path = [[73.*u,151.-22.*a,112.-49.*u**2],
                [76.*u+7.*split,164.-21.*a,119.-53.*u**2],
                [82.*u+9.*split,183.-22.*a+skew,111.-68.*u**2],
                [87.*u+8.*split,peak+skew,71.-61.*a],
                [85.*u+7.*split,peak+12.,7.-45.*a],
                [83.*u+6.*split,peak+4.,-58.-23.*a],
                [77.*u,168.-12.*a,-121.+37.*u**2],
                [86.*u,103.,-143.+46.*u**2]]
        c.lock(path,[3.,5.8,7.2,7.8,8.2,7.8,6.31,.26],3,31,int(rng.choice([0,1,1,1,2,3])),7)
    # Long lengths fall behind the torso with several looser tips at either side.
    for j in range(-32,33):
        u = j/32.
        a = abs(u)
        wave = rng.uniform(-13.,13.)
        length = (62. if cropped else 137. if fierce else 99.)+rng.uniform(-19.,31.)
        width = 96.+mass*34.+(16. if fierce else .0)
        path = [[u*48.,188.-29.*a,-74.],
                [u*77.,164.-25.*a,-128.+38.*a*a],
                [u*99.,119.+wave,-157.+71.*a*a],
                [u*111.,66.+wave,-176.+92.*a*a],
                [u*116.,13.+wave,-181.+93.*a*a],
                [u*width+.52*wave,-.37*length,-186.+87.*a*a],
                [u*width+wave,-.66*length,-197.+91.*a*a],
                [u*width+1.3*wave,-length,-214.+96.*a*a]]
        c.lock(path,[2.9,7.8,11.,12.,10.,8.2,5.17,.019],2,29,int(rng.choice([0,0,1,1,2,3])),7)
    for d in (-1.,1.):
        # Interleave sweeps from above the ears with the ones off the
        # forehead. They close the line between the topknot and the nape.
        for j in range(28):
            u = j/27.
            path = np.array([[83.,114.,-29.-68.*u],
                             [95.-5.*u,138.,-24.-69.*u],
                             [94.-9.*u,151.,-33.-62.*u],
                             [91.-17.*u,173.,-55.-52.*u],
                             [69.-24.*u,188.,-85.-43.*u],
                             [51.-31.*u,181.,-112.-34.*u]])
            c.lock(path*[d,1.,1.],[1.21,5.49,5.6,4.2,3.7,.041],2,20,j%3,7)
        for j in range(31):
            u = j/30.
            h = rng.uniform(-5.,6.)
            path = np.array([[74.+13.*u,134.,64.-75.*u],
                             [93.+8.*u,157.+h,54.-101.*u],
                             [98.-4.*u,174.+h,21.-103.*u],
                             [89.-11.*u,193.+h,-21.-88.*u],
                             [64.-16.*u,202.+h-8.*u,-66.-57.*u],
                             [37.-21.*u,182.+h-9.*u,-91.-34.*u]])
            c.lock(path*[d,1.,1.],[1.4,4.1,6.21,5.63,4.19,.06],2,24,j%3,7)
        for j in range(33):
            u = j/32.
            drop = rng.uniform(-27.,21.)
            w = 1.061 if fierce else .891 if cropped else .936
            path = np.array([[73.+9.*u,161.,68.-111.*u],
                             [86.+6.*u,135.,49.-103.*u],
                             [94.+8.*u,104.,36.-98.*u],
                             [99.+7.*u,87.,23.-102.*u],
                             [92.+14.*u,61.,5.-86.*u],
                             [87.+21.*u,38.,-9.-81.*u],
                             [85.+29.*u,13.,-17.-91.*u],
                             [w*(89.+33.*u),-19.+drop,-36.-84.*u],
                             [w*(104.+29.*u),-64.+drop,-74.-85.*u],
                             [w*(109.+21.*u),-93.+drop,-128.-69.*u]])
            c.lock(path*[d,1.,1.],[2.1,5.9,6.54,7.43,7.78,6.73,5.4,4.,2.28,.036],
                   2,27,int(rng.choice([0,1,1,2,3])),7)
        for j in range(28):
            u = rng.uniform(0.,1.)
            lift = rng.uniform(-21.,19.)
            path = [[d*(92.+9.*u),123.,32.-96.*u],
                    [d*(101.+7.*u),91.,25.-107.*u],
                    [d*(99.+9.*u),61.,12.-96.*u],
                    [d*(99.+11.*u),24.,-9.-93.*u],
                    [d*(111.+8.*u),-12.+lift,-38.-108.*u],
                    [d*(118.+9.*u),-67.+lift,-61.-127.*u],
                    [d*(121.+6.*u),-103.+lift,-102.-96.*u]]
            c.lock(path,[.52,3.41,4.11,3.36,2.19,.927,.016],1,19,j%4,6)
        for j in range(53):
            u = rng.uniform(.0,1.)
            curl = rng.uniform(-11.,16.)
            height = rng.uniform(-29.,25.)
            path = np.array([[92.+6.*u,137.,43.-84.*u],
                             [104.+7.*u,102.,18.-95.*u],
                             [106.-7.*u,73.,9.-97.*u],
                             [107.+7.*u,27.,-12.-86.*u],
                             [97.+21.*u,-7.+height*.4,-26.-83.*u],
                             [104.+23.*u,-54.+height,-49.-102.*u],
                             [111.+19.*u+curl,-96.+height,-82.-102.*u],
                             [109.+15.*u+curl,-127.+height,-106.-95.*u]])
            c.lock(path*[d,1.,1.],[.117,.74,1.,1.11,.819,.747,.63,.019],1,24,j%4,5)
    if r['name'] in ('Mainda','Dvivida') or M.turning_shoulder:
        # Close the straight ends near the nape with softer crossing curls.
        for d in (-1.,1.):
            for j in range(42):
                u = j/41.
                h = rng.uniform(-21.,18.)
                sweep = 17. if fierce else 2.
                a = 11.*sin(17.*u)
                path = np.array([[95.,71.,-18.-75.*u],
                                 [104.+a,42.,-23.-79.*u],
                                 [93.+a+15.*u,7.,-29.-82.*u],
                                 [96.+a+28.*u,-29.,-49.-84.*u],
                                 [111.+a+21.*u,-64.+h*.5,-59.-78.*u],
                                 [109.+a+19.*u,-88.+h,-81.-72.*u],
                                 [121.+a+8.*u,-107.+h-sweep,-99.-77.*u],
                                 [117.+a+9.*u,-142.+h-sweep,-111.-83.*u]])
                c.lock(path*[d,1.,1.],[1.,3.,4.14,4.37,3.73,2.28,.97,.037],2,23,j%4,6)
    if M.turning_shoulder:
        crown_flyaways(c,part,cropped)
        temples(c)
    beard(c,face,fierce,cropped)
    if r['name'] in ('Nala','Nila','Mainda','Dvivida'):
        stubble(c,face)
    if M.turning_shoulder:
        chin(c,face,r['name'])
        if M.surveyor or M.porter:
            wisps(c,r['name'])
    down(c,face,646 if silver or fierce else 449)
    if silver:
        whiskers(c,face)
    c.finish(frame)
    contour(M)
    if r['name'] in ('Sushena','Nala'):
        nod(M,len(M.j['nodes'])-1,.32 if silver else .417)
    elif r['name'] in ('Mainda','Dvivida'):
        nod(M,len(M.j['nodes'])-1,-.091 if cropped else .064)
    elif M.turning_shoulder:
        nod(M,len(M.j['nodes'])-1,.094 if style=='king' else -.057)


def crown_flyaways(c,part,cropped):
    """Lift a few lighter hairs away from the sweep over the ears."""
    rng = c.seed
    for j in range(91):
        u = rng.uniform(-1.,1.)
        a = abs(u)
        split = np.tanh((u-part)*9.)
        h = (211. if cropped else 217.)-36.*a*a+rng.uniform(-3.,9.)
        drift = rng.uniform(-11.,12.)
        path = [[81.*u+9.*split,167.-19.*a,108.-58.*u*u],
                [82.*u+10.*split,189.-24.*a,113.-62.*u*u],
                [86.*u+8.*split,h+5.,71.-58.*a],
                [85.*u+7.*split+.6*drift,h+18.,7.-46.*a],
                [81.*u+6.*split+drift,h+13.,-57.-23.*a],
                [78.*u+drift,181.-17.*a,-117.+35.*a*a],
                [86.*u,144.,-138.+46.*a*a]]
        c.lock(path,[.26,1.71,1.28,.834,.46,.23,.02],2,24,j%4,5)
    for d in (-1.,1.):
        for j in range(44):
            u = rng.uniform(.0,1.)
            w = 5.1*sin(12.3*u)
            h = rng.uniform(-37.,23.)
            path = np.array([[93.,79.,18.-39.*u],
                             [102.+w,51.,3.-37.*u],
                             [97.+w,21.,-9.-41.*u],
                             [98.+w+u*17.,-13.,-23.-51.*u],
                             [111.+w+u*21.,-42.+h*.31,-38.-61.*u],
                             [121.+w+u*21.,-71.+h*.54,-66.-72.*u],
                             [107.+w+u*23.,-98.+h,-79.-79.*u],
                             [102.+w+u*23.,-124.+h,-109.-81.*u]])
            c.lock(path*[d,1.,1.],[.42,1.63,1.44,1.26,1.09,.889,.451,.02],1,27,j%4,5)


def stubble(c,face):
    """Chin down deepens into the pointed cheek tufts at the jawline."""
    x,y,z = (face*1e3).T
    rng = c.seed
    for j in range(323):
        u = rng.uniform(-1.,1.)
        xx = u*47.
        yy = rng.uniform(-13.,-4.)+5.1*u*u
        depth = (z-.593*np.hypot(x-xx,y-yy)).max(initial=28.)
        h = rng.uniform(4.6,13.8)+5.6*abs(u)
        path = [[xx,yy,depth-2.6],[xx+u*.7,yy-h*.21,depth+.9],
                [xx+u*1.8,yy-h*.67,depth-.65],[xx+u*2.5,yy-h,depth-4.11]]
        c.lock(path,[.23,.661,.471,.028],1,12,int(rng.choice([0,1,1,2])),5)


def chin(c,face,name):
    """Swept locks wrap around the projecting chin under the lower lip."""
    region = (face[:,1]<.024)&(face[:,2]>.079)
    x,y,z = (face[region]*1e3).T
    rng = c.seed
    for j in range(421):
        u = rng.uniform(-1.,1.)
        xx = 48.*u
        yy = rng.uniform(-13.7,-5.)+6.1*u*u
        depth = (z-.267*np.hypot(x-xx,y-yy)).max(initial=81.)
        za = (z-.374*abs(x-xx)).max(initial=96.)
        h = rng.uniform(14.,21.)+(6.4 if name=='Rishabha' else 2.9)*(1.-u*u)
        if name in ('Gandhamadana','VanaraWorker','Dadhimukha'):
            taper = {'Gandhamadana':6.7,'Dadhimukha':13.8,'VanaraWorker':3.1}[name]
            h += taper*(1.-u*u)-3.7*u*u+2.31*sin(18.*u)
        wave = 3.1*u+rng.uniform(-1.,.7)
        path = [[xx,yy,depth-3.4],[xx+wave*.21,yy-h*.176,za+1.7],
                [xx+wave*.53,yy-h*.401,za+2.7],[xx+wave*.87,yy-h*.747,za+.1],
                [xx+wave,yy-h,za-8.4]]
        c.lock(path,[.28,1.18,1.77,1.16,.027],1,16,int(rng.choice([0,1,1,2])),6)


def nod(M,node,angle):
    """Counter the nod by letting loose lengths settle toward the chest."""
    mesh = M.j['meshes'][M.j['nodes'][node]['mesh']]
    for part in mesh['primitives']:
        a = part['attributes']
        p,n = [M.arr(a[key]) for key in ('POSITION','NORMAL')]
        u,v,w = p.T
        weight = (1.-ramp(v,-.068,.058))*(1.-ramp(w,-.037,.0))
        c = np.cos(angle*weight)
        s = np.sin(angle*weight)
        dy = v-.074
        dz = w+.061
        diff = np.column_stack((np.zeros_like(u),(c-1.)*dy+s*dz,(c-1.)*dz-s*dy))
        normal = np.column_stack((np.zeros_like(u),(c-1.)*n[:,1]+s*n[:,2],
                                  (c-1.)*n[:,2]-s*n[:,1]))
        part['targets'] = [dict(POSITION=M.put(diff),NORMAL=M.put(normal))]
    mesh.update(weights=[0.],extras=dict(targetNames=['Settle']))
    times = np.linspace(0.,5.2,65)
    M.track(node,'weights',times,.5-.5*np.cos(times*pi/2.6-.24))


def whiskers(c,face):
    """A soft grey cheek fringe and taper below the chin of the elder."""
    x,y,z = (face*1e3).T
    rng = c.seed
    for d in (-1.,1.):
        for j in range(131):
            u = rng.uniform(.0,1.)
            xx = d*(.4+63.*u)
            yy = -5.7+27.*u**2+rng.uniform(-5.4,1.41)
            zz = (z-.53*np.hypot(x-xx,y-yy)).max(initial=31.)
            length = rng.uniform(35.,59.)*(1.-.34*u)
            path = [[xx,yy,zz-4.],[xx+2.*d,yy-.199*length,zz+3.],
                    [xx+d*(-4.+8.*u),yy-.523*length,zz+.49],
                    [xx+d*(-5.+9.*u),yy-.783*length,zz-9.],
                    [xx+d*(-5.+9.*u),yy-length,zz-rng.uniform(14.,23.)]]
            c.lock(path,[.961,2.79,3.17,1.78,.047],2,16,int(rng.choice([0,1,2,2,3])),6)
        for j in range(117):
            xx = d*rng.uniform(-1.,36.)
            yy = rng.uniform(25.,39.)-.134*abs(xx)
            zz = (z-.62*np.hypot(x-xx,y-yy)).max(initial=48.)
            h = rng.uniform(7.,14.)
            path = []
            for t in (.0,.31,.65,1.):
                a = xx+d*h*t*(.186+.881*abs(xx)/31.)
                b = yy-h*t
                depth = (z-.62*np.hypot(x-a,y-b)).max(initial=51.)
                path.append([a,b,depth-1.84+5.61*sin(t*2.319)])
            c.lock(path,[.27,.97,.715,.031],1,9,j%4,5)


def wisps(c,name):
    """Feather the loose ends over the neck and just behind each earring."""
    rng = c.seed
    for sign in (-1.,1.):
        for j in range(79):
            u = j/78.
            sweep = 6.*sin(11.1*u)+5.7*cos(26.*u)
            h = 44.+49.*u+rng.uniform(-16.,23.)
            if name=='Sharabha':
                h += 14.
            shift = rng.uniform(-13.,11.)
            path = [[85.+13.*u,37.-12.*u,7.-34.*u],
                    [88.+16.*u,23.-9.*u,13.-37.*u],
                    [84.+27.*u+.48*sweep,8.,12.-39.*u],
                    [81.+36.*u+sweep,-.219*h,5.-35.*u],
                    [84.+36.*u+.71*sweep,-.491*h,-6.-34.*u],
                    [91.+35.*u+shift*.51,-.719*h,-16.-31.*u],
                    [94.+36.*u+shift,-.914*h,-32.-33.*u],
                    [89.+34.*u+shift,-h,-53.-33.*u]]
            shade = int(rng.choice([0,0,1,1,2,2,3]))
            c.lock(np.asarray(path)*[sign,1.,1.],[.51,1.83,2.36,1.95,1.33,.816,.411,.03],1,23,shade,5)


def temples(c):
    """Turn the hair behind the earring into the loose lengths at the nape."""
    for d in (-1.,1.):
        for j in range(33):
            t = j/32.
            h = c.seed.uniform(-17.,27.)
            wave = 4.17*sin(17.*t)
            path = np.array([[79.,137.,49.-76.*t],
                             [82.+8.*t,111.,42.-66.*t],
                             [81.+11.*t,85.,31.-62.*t],
                             [82.+13.*t,66.,16.-64.*t],
                             [86.+12.*t,44.,7.-62.*t],
                             [89.+12.*t,17.,6.-65.*t],
                             [85.+21.*t+wave,-12.,2.-71.*t],
                             [88.+19.*t+wave,-39.+.21*h,-8.-75.*t],
                             [94.+21.*t,-63.+h,-26.-75.*t],
                             [107.+21.*t,-85.+h,-54.-71.*t]])
            c.lock(path*[d,1.,1.],[.74,3.26,4.13,4.81,5.91,4.87,3.41,2.84,1.41,.086],
                   2,25,int(c.seed.choice([0,0,1,1,2])),6)
        for j in range(48):
            t = c.seed.uniform(.0,1.)
            h = c.seed.uniform(-25.,18.)
            path = np.array([[81.+9.*t,79.,43.-57.*t],
                             [87.+6.*t,52.,31.-48.*t],
                             [92.+9.*t,26.,23.-44.*t],
                             [84.+13.*t,7.,18.-36.*t],
                             [92.+13.*t,-21.,12.-49.*t],
                             [86.+15.*t,-49.+h*.4,-9.-52.*t],
                             [98.+13.*t,-76.+h,-19.-59.*t],
                             [107.+18.*t,-89.+h,-28.-67.*t]])
            c.lock(path*[d,1.,1.],[.186,1.02,1.41,1.73,1.57,1.49,.711,.027],1,21,j%3,5)
