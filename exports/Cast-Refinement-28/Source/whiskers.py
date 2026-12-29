"""Fit swept moustaches and the jawline to each court face in head space."""
import numpy as np

from coif import Curl
from Principals.proportions import ramp

FIELD={'Guest02':'round','Jambumali':'spade','Durjaya':'king','EarlierPrince':'cropped'}
FIELD.update(Guha='fire',Ferryman='spade',Boatman='king',Guest03='wave',
             Charioteer='sweep',Venu='sweep',WaterBearer='sweep',
             Sumantra='wave',Trijata='white',Elder='grey',IslandElder='king',
             Mahout='round',LankaDriver='cropped',Bearer='early',Miller='king',
             Coppersmith='fire',Carrier='cropped',Pilot='spade',Ketu='cropped')
FIELD.update(Khara='fire',Prahasta='early',Mahodara='round',Mahaparshva='spade',
             Subahu='king',Devantaka='gold',MarichaHost='early',
             Kalakarmuka='round',Rudhiraksha='fire',Yajnashatru='spade',
             Mahakapala='wave',Pramathi='early',RakshasaCaptain='king',
             Warden='round',Footman01='cropped',Footman03='spade',Attendant02='king',
             Vihangama='wave',Mahamali='cropped',Sthulaksha='round',RakshasaSpearman='early',
             HermitageLancer='early',HermitageShield='fire',SpearGuard='spade',
             Watchman='early',Guard='cropped',Attendant01='round',PalaceGuard='early')


class Cheek:
    """A millimetre grid for the front of the muzzle and the sides of the jaw."""
    def __init__(self,m):
        mesh = next(part for me in m.j['meshes'] for part in me['primitives']
                    if m.j['materials'][part['material']]['name'].startswith('Expression |'))
        p = m.arr(mesh['attributes']['POSITION']).astype(float)*1000.
        triangles = p[m.arr(mesh['indices']).reshape(-1,3)]
        region = triangles[(triangles[:,:,1].min(1)<89.)&
                           (triangles[:,:,1].max(1)>-30.)&(triangles[:,:,2].max(1)>6.)]
        self.front = self.chart(region)
        self.flank = {}
        for s in (-1,1):
            v = region[:, :, [2,1,0]].copy()
            v[:,:,2] *= s
            self.flank[s] = self.chart(v[v[:,:,2].max(1)>26.])

    @staticmethod
    def chart(tri):
        grid = np.zeros((122,222))
        low = np.maximum(np.floor(tri[:,:,:2].min(1)).astype(int),[-88,-29])
        high = np.minimum(np.ceil(tri[:,:,:2].max(1)).astype(int),[133,92])
        for (p,a,b),(x0,y0),(x1,y1) in zip(tri,low,high):
            if x0>x1 or y0>y1:
                continue
            u,v = a-p,b-p
            d = u[0]*v[1]-v[0]*u[1]
            if abs(d)<1e-8:
                continue
            x = np.arange(x0,x1+1)-p[0]
            y = np.arange(y0,y1+1)[:,None]-p[1]
            f = (x*v[1]-y*v[0])/d
            g = (y*u[0]-x*u[1])/d
            z = np.where((f>=-1e-5)&(g>=-1e-5)&(f+g<=1.00001),p[2]+u[2]*f+v[2]*g,0.)
            block = grid[y0+29:y1+30,x0+88:x1+89]
            np.maximum(block,z,out=block)
        return grid

    @staticmethod
    def depth(grid,x,y):
        x,y = np.asarray(x)+88,np.asarray(y)+29
        i,j = x.astype(int),y.astype(int)
        a,b = x-i,y-j
        return (grid[j,i]*(1-a)+grid[j,i+1]*a)*(1-b)+(grid[j+1,i]*(1-a)+grid[j+1,i+1]*a)*b


def brush(c, skin, s, style, r):
    rng = c.seed
    salt = style in ('round','king','grey','white','gold','wave','fire','sweep')
    aged = min(1.,r['grey']*1.4)
    long = {'round':24,'king':48,'spade':37,'cropped':8,'grey':72,'early':22,
            'white':95,'wave':67,'gold':24,'fire':33,'sweep':0}[style]
    # Lay a fan of short hairs outwards from the philtrum. Offset individual
    # roots vertically and keep the lower lip free, even near the corners.
    def level():
        return int(rng.choice(4,p=[.21-.09*aged,.52-.16*aged,.22+.14*aged,.05+.11*aged]))
    for i in range(139):
        u = rng.uniform(.0,1.)
        curl = 1. if salt else -.27 if style=='spade' else 0.
        part = .34 if style in ('king','early') else .63
        x0 = .12+part+rng.uniform(0,20)*u**1.25
        reach = 10+u*(39 if salt else 33)+rng.uniform(-4.,4.)
        h0 = 42.94+rng.uniform(-1.5,2.)-.068*x0
        v = rng.uniform(-1.,1.)
        t = np.linspace(0.,1.,16)
        x = x0+(reach-x0)*t
        y = h0-(6.+.27*reach)*t**.79+v*(3.35*t+2.13*np.sin(t*np.pi))
        y += curl*8.6*ramp(x,28.,52.)-.051*x+np.cos(x*.25+i)*.37
        if style=='sweep':y+=ramp(x,34.,51.)*(10.+3.1*np.sin(r['var']))
        if r['name']=='Warden':
            y+=ramp(x,26.,51.)*(10.+.82*v)
        elif r['name']=='RakshasaCaptain':
            y+=3.8*ramp(x,6.,15.)-6.8*ramp(x,19.,46.)
        elif r['name']=='HermitageShield':
            y+=4.2*ramp(t,.0,.38)+4.9*ramp(x,25.,46.)
        z = skin.depth(skin.front,x*s,y)
        flow = ramp(t,.0,.256)
        lift = 1.1+1.15*v+.74*np.sin(x*.157+i)+(.8 if salt else .0)
        z += (-1.43*(1.-flow)+(1.51+lift)*flow+np.sin(np.pi*t)*.74)
        z += ramp(x,30.,48.)*(4.5 if salt else 1.1)
        width = rng.uniform(.34,.82) if i<86 else rng.uniform(.095,.24)
        path = np.column_stack([x*s,y,z])
        c.lock(path,width*np.array([.35,1.,.91,.79,.37,.035]),int(i%3==0),18,level(),6)

    if style=='sweep':return
    # Short guards near the lower lip blend into the chin. Vary the length
    # continuously into the cheek so no straight beard edge crosses the jaw.
    for i in range(129):
        u = (i+.52)/129.
        x = 50*u
        y = 10.7+6.7*np.exp(-(x/7.6)**2)+.0102*x*x+rng.uniform(-5.3,6.5)
        z = skin.depth(skin.front,s*x,y)
        a,b = rng.uniform(-1.94,1.94,size=2)
        fall = long*(1.-.51*u*u)+rng.uniform(-1.6,3.2)
        if r['name']=='Warden':
            fall*=.61+.11*np.sin(4.*u)
        elif r['name']=='RakshasaCaptain':
            fall+=13.*np.sin(2.*np.pi*u-.56)-6.3
        elif r['name']=='HermitageShield':
            fall+=6.9*(1.-u*u)-3.5*u
        if style in ('white','wave','gold','fire'):
            fall *= (1.-.31*u*u)+.085*np.cos(u*16.5+.8)+.061*a
        t = np.linspace(0.,1.,11)
        h = y*(1.-t)+(-17.+u*u*26.-fall)*t
        width = 1.-(.084+long*.0017)*ramp(t,.435,1.)
        x1 = x*width+np.sin(t*6.3+a)*t*1.87+.47*a
        x1 += (1.6+a*.75)*np.sin(np.pi*t)*(2*u-.36)
        if r['name']=='RakshasaCaptain':
            x1+=7.3*(1.-u)*ramp(t,.41,1.)
        ground = np.maximum(h,-13.+u*u*20.)
        z1 = skin.depth(skin.front,x1*s,ground)
        cheek = ramp(t,.0,.266)
        z1 += -2.8*(1.-cheek)+cheek*(3.23+b+1.6*np.cos(5.*t+b))
        z1 += (long*.104+1.1)*np.sin(3.*t)-3.38*t**5
        if style in ('white','wave','fire'):
            amp = 1. if style=='wave' else .49
            x1 += (4.3*amp*np.sin(11.2*t+3.*u+.4*a)+2.3*np.cos(7.*u))*ramp(t,.13,.92)
            z1 += amp*t*(3.6*np.cos(9.*t+3.*u+b*.75)+1.8*np.sin(t*np.pi))
            if style=='white':
                x1 += 6.8*(1.-u)*t**1.69
                z1 += (10.-4.*u)*t*t
            elif r['name']=='HermitageShield':
                # Join the two waves at the tip while retaining a part at the lip.
                x1 -= (3.7+.39*a)*(1.-u)*ramp(t,.51,.875)
        z1[0] = z-1.9
        path = np.column_stack([x1*s,h,z1])
        spread = rng.uniform(.79,1.35) if i%3==0 else rng.uniform(.25,.66)
        c.lock(path,spread*np.array([.08,.63,.94,1.07,.84,.445,.017]),1,16,level(),6)
    for i in range(154):
        z = rng.uniform(23.,89.)
        u = (z-23.)/66.
        y = 65.-35.*u**.64+4.17*np.cos(6.2*u)+rng.uniform(-6.4,5.3)
        t = np.linspace(0.,1.,12)
        dz = rng.uniform(-2.8,6.9)
        z1 = z+(9.+dz)*t+2.4*np.sin(5.1*t+u)
        h = y*(1.-t)+(13.-21.*u-long*(.087+.26*u)+rng.uniform(-2.8,2.8))*t
        ground = np.maximum(h,3.-u*12.)
        xx = skin.depth(skin.flank[s],z1,ground)
        xx += ramp(t,.01,.38)*(3.4+rng.uniform(-1.3,1.4))-.93-.89*np.sin(t*6+i)
        path = np.column_stack([xx*s,h,z1])
        spread = rng.uniform(.84,1.45) if i%3==0 else rng.uniform(.25,.78)
        c.lock(path,spread*np.array([.04,.56,1.,1.,.87,.58,.02]),1,16,level(),6)


def beard(m,frame,r,style):
    c = Curl(m,r)
    profile = Cheek(m)
    for side in (-1,1):
        brush(c,profile,side,style,r)
    if style in ('white','wave'):
        # A softer, dense inner layer behind the individually lit hairs.
        length=91 if style=='white' else 63
        for i in range(39):
            u=(i-19.)/19.
            z=98.-19.*u*u
            fall=length*(1.-.65*u*u)+4.7*np.cos(u*15.+.4)
            c.lock([[44*u,7.+17.*u*u,z-13],[46*u,-4.+18.*u*u,z-2.],
                    [45*u,-15.+16.*u*u,z-1.],[42*u,-.46*fall-9.*u*u,z+2.],
                    [39*u,-.74*fall,z+6.],[31.*u+2.*np.sin(u*8.),-fall,z-4.]],
                   [.53,3.74,5.91,6.35,4.24,.14],2,25,i%3)
    c.finish(frame)


def attendant(m,frame,r,index):
    """Silver curls behind each of Brahma's three outward-looking faces."""
    c = Curl(m,dict(r,var=r['var']+index*23))
    # Sweep the beard back under the mandible and into the central
    # collar. Cover the open edge of the shared neck with a continuous
    # soft underlayer, even when viewed from below and behind.
    from action import Metalwork,tint
    lining = Metalwork(m)
    silver = m.material('Silver lining',tint('857466'),0.,.71)
    lining.oval(silver,[.0,-.029,.017],[.069,.046,.067],32,18)
    lining.oval(silver,[.0,-.059,-.03],[.057,.038,.062],32,18)
    lining.finish(frame,'Silver mantle')
    for side in (-1,1):
        for j in range(13):
            u = j/12.
            def p(x,y,z):
                return [side*x,y,z]
            c.lock([p(57,131,54-81*u),p(80,124,43-88*u),p(86,91,21-84*u),
                    p(82,66,-11-67*u),p(74,33,-16-69*u),p(71,-23,-36-55*u),
                    p(61,-61,-44-53*u),p(57,-78+13*u,-29-44*u)],
                   [3.,7.,9.,11.,12.,11.,6.,.23],3,31,j%3)
        for j in range(16):
            u=j/15.
            c.lock([p(65.,76.-28.*u,31.-69.*u),p(76.,57.-18.*u,23.-66.*u),
                    p(80.,23.-12.*u,11.-56.*u),p(78.,-11.+9.*u,13.-65.*u),
                    p(73.,-44.,21.-74.*u),p(67.,-75.,11.-83.*u),p(51.,-98.,-21.-72.*u),
                    p(44.,-113.,-72.-59.*u)],
                   [1.,4.3,7.2,9.2,10.5,9.,7.,.14],3,27,1+j%3)
        for j in range(31):
            u=j/30.
            v=np.pi*u*.5
            x=68.*np.cos(v)
            z=13.+72.*np.sin(v)
            q=c.seed.normal(0.,2.6)
            c.lock([p(x*.9,44.-32.*u,z-8),p(x*.98,29.-33.*u,z+3.5),
                    p(x*1.07,7.-25.*u,z+10.+q),p(x*1.12,-27.-19.*u,z+9.),
                    p(x*1.13,-57.-14.*u,z-5.+q),p(x*.89,-86.-4.*u,z-35.),
                    p(x*.81,-103.+11.*u,z-75.),p(x*.71,-117.+20.*u+q,z-114.)],
                   [1.1,3.2,6.6,8.2,10.,10.2,6.,.27],3,28,1+j%3)
        for j in range(47):
            u=(j+.63)/47.
            height=7.+36.*u**2+3.*np.sin(j*17.8)
            base=109.-25.*u*u
            c.lock([p(51*u,height,base-13),p(54*u,height-8.,base+1),
                    p(55*u,-4.+u*u*24,base+4),p(47*u,-33.+22.*u,base+7),
                    p(39*u,-69.+28.*u,base+11),p(18*u+8,-98.+40.*u+3.*np.cos(j),base+7)],
                   [.54,3.53,4.1,4.7,3.34,.13],2,23,1+j%3)
        for j in range(26):
            u=j/26.
            c.lock([p(3,42+u*2,105),p(11,39-u,112),p(26,34-7*u,106),
                    p(39,30-6*u,97),p(50+3*u,33.,86)],
                   [.41,1.14,1.75,1.79,.17],2,19,1+j%2)
    c.finish(frame)
