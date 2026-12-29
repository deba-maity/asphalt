"""Fit swept moustaches and the jawline to each court face in head space."""
import numpy as np

from coif import Curl
from Principals.proportions import ramp

FIELD={'Guest02':'round','Jambumali':'spade','Durjaya':'king','EarlierPrince':'cropped'}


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
    salt = style in ('round','king','grey')
    aged = min(1.,r['grey']*1.4)
    long = {'round':24,'king':48,'spade':37,'cropped':8,'grey':72,'early':22}[style]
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
        z = skin.depth(skin.front,x*s,y)
        flow = ramp(t,.0,.256)
        lift = 1.1+1.15*v+.74*np.sin(x*.157+i)+(.8 if salt else .0)
        z += (-1.43*(1.-flow)+(1.51+lift)*flow+np.sin(np.pi*t)*.74)
        z += ramp(x,30.,48.)*(4.5 if salt else 1.1)
        width = rng.uniform(.34,.82) if i<86 else rng.uniform(.095,.24)
        path = np.column_stack([x*s,y,z])
        c.lock(path,width*np.array([.35,1.,.91,.79,.37,.035]),int(i%3==0),18,level(),6)

    # Short guards near the lower lip blend into the chin. Vary the length
    # continuously into the cheek so no straight beard edge crosses the jaw.
    for i in range(129):
        u = (i+.52)/129.
        x = 50*u
        y = 10.7+6.7*np.exp(-(x/7.6)**2)+.0102*x*x+rng.uniform(-5.3,6.5)
        z = skin.depth(skin.front,s*x,y)
        a,b = rng.uniform(-1.94,1.94,size=2)
        fall = long*(1.-.51*u*u)+rng.uniform(-1.6,3.2)
        t = np.linspace(0.,1.,11)
        h = y*(1.-t)+(-17.+u*u*26.-fall)*t
        width = 1.-(.084+long*.0017)*ramp(t,.435,1.)
        x1 = x*width+np.sin(t*6.3+a)*t*1.87+.47*a
        x1 += (1.6+a*.75)*np.sin(np.pi*t)*(2*u-.36)
        ground = np.maximum(h,-13.+u*u*20.)
        z1 = skin.depth(skin.front,x1*s,ground)
        cheek = ramp(t,.0,.266)
        z1 += -2.8*(1.-cheek)+cheek*(3.23+b+1.6*np.cos(5.*t+b))
        z1 += (long*.104+1.1)*np.sin(3.*t)-3.38*t**5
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
    c.finish(frame)
