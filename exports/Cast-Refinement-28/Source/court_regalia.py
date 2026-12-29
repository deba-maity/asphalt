"""Hair-mounted filigree and polished stones for the court studies."""
from math import cos, sin, pi
import numpy as np
from atelier import Metalwork, norm, tint


# Stone, secondary stone, number of bays per side, height, fall, bead colour.
DESIGNS = {
    'Kaikeyi': ('037558','c72318',4,.026,.009,'ffefc1'),
    'Sumitra': ('257d70','ebfff7',3,.011,.015,'fff7e5'),
    'Mandodari': ('ac1238','127365',5,.032,.004,'f5cf99'),
    'Kausalya': ('b22520','d98f29',3,.020,.008,'fff4de'),
    'Shurpanakha': ('00645b','a31830',2,.016,.012,'c09368'),
    'Swayamprabha': ('ffa735','fff6b8',3,.023,.007,'fff9b2'),
    'Ruma': ('057560','bc3c51',2,.010,.014,'ffeecc'),
}


class Hairline:
    """Sample the combed silhouette at the height of the stones."""
    def __init__(self,m):
        p = np.vstack([m.arr(pr['attributes']['POSITION'])
                       for n in m.j['nodes'] if n.get('name') in ('Combed filaments','Knot and pins')
                       for pr in m.j['meshes'][n['mesh']]['primitives']])
        p = p[(p[:,1]>.115)&(p[:,1]<.196)&(p[:,2]>-.016)]
        x,y,z = p.T
        count = 87
        delta = 3.4/(count-1)
        a = np.rint((np.arctan2(x,z)+1.7)/delta).astype(int).clip(0,count-1)
        b = np.rint((y-.115)/.002).astype(int).clip(0,40)
        atlas = np.zeros((41,count))
        np.maximum.at(atlas,(b,a),np.hypot(x,z))
        for k in range(2):
            pad = np.pad(atlas,1,mode='edge')
            atlas = np.maximum.reduce([pad[i:i+41,j:j+count] for i in range(3) for j in range(3)])
        for k in range(7):
            pad = np.pad(atlas,1,mode='edge')
            atlas = (.4*atlas+.15*(pad[1:-1,:-2]+pad[1:-1,2:]+pad[:-2,1:-1]+pad[2:,1:-1]))
        self.profile = atlas
        self.step = delta

    def __call__(self,t):
        u = min(abs(t),1.55)
        r = np.interp(u,[0.,.21,.4,.6,.84,1.09,1.3,1.55],
                      [.108,.111,.113,.109,.099,.095,.09,.088])
        j = (t+1.7)/self.step
        k = int(j)
        sample = self.profile[16,k]*(1.-j+k)+self.profile[16,k+1]*(j-k)
        return max(r,sample-.0007)


def jewel(g,metal,stone,p,axis,w,h,tilt=0.,pear=0.):
    across = norm(np.cross([0.,1.,0.],axis))
    up = norm(np.cross(axis,across))
    right = across*cos(tilt)-up*sin(tilt)
    high = across*sin(tilt)+up*cos(tilt)
    phase = np.arange(20)*pi/10.
    rim = (w*np.cos(phase)*(1.-pear*np.sin(phase)))[:,None]*right+h*np.sin(phase)[:,None]*high
    rise = min(w,h)
    for mat,profile in [(metal,[(.02,-.78),(1.13,-.54),(1.2,-.18),(1.19,.16),(.94,.29),(.76,.18)]),
                        (stone,[(.89,.19),(.95,.34),(.76,.67),(.37,.85),(.006,.89)])]:
        shape = np.array([p+r*rim+b*rise*axis for r,b in profile])
        normal = norm(np.cross(np.roll(shape,-1,1)-np.roll(shape,1,1),np.gradient(shape,axis=0)))
        g.grid(mat,shape,normal)
    g.wire(metal,p+np.vstack([rim,rim[0]])*1.013+axis*rise*.282,min(.00074,.133*w),6)


def ornament(m,frame,r):
    who = r['name']
    tone,other,n,ht,sag,white = DESIGNS[who]
    old = m.material('ChasedGold',tint('a05a20'),.79,.35)
    gold = m.material('Burnished rims',tint('de942f'),.72,.275)
    pale = m.material('Bright cut',tint('ffdd81'),.69,.228)
    stone = m.material('Polished inlay',tint(tone),.28,.171)
    seed = m.material('Alternating inlay',tint(other),.293,.214)
    pearl = m.material('Ivory pearl',tint(white),.137,.268)
    g = Metalwork(m)
    surface = Hairline(m)

    def base(t):
        return .1465-sag*sin(2.1*abs(t))+.008*sin(t)**2

    def at(t,h=0.,pad=.0):
        y = base(t)+h
        rad = surface(t)+.0024+pad-.17*max(.0,y-.15)
        return np.array([rad*sin(t),y,rad*cos(t)])

    # Two overlapping strands carry stones on the part down to the bindi.
    def part(t):
        height = .051 if who=='Sumitra' else .057
        return np.array([.0014*sin(t*5.),.156+height*sin(t),.114*cos(t)])
    g.wire(old,[part(t) for t in np.linspace(0.,1.58,52)],.00188,8)
    for i,t in enumerate(np.linspace(.0,1.58,27)):
        g.oval(pearl if i%3 else gold,part(t),.00229,10,6)
    extent = 1.48 if who!='Shurpanakha' else .69
    for offset,material,wire in [(-.0038,gold,.00136),(.0,old,.0021),(.0036,pale,.00113)]:
        g.wire(material,[at(t,offset) for t in np.linspace(-extent,extent,121)],wire,7)
    bays = (extent-.144)/n
    for i,t in enumerate(np.linspace(-extent,extent,101 if n>3 else 85)):
        g.oval(gold if i%4==0 else pearl,at(t,0.,.00196),.00179,9,6)
    for j in range(-n,n+1):
        t = j*bays
        size = 1.-.36*abs(j)/n
        length = ht*size
        width = min(.125,bays*.437)
        if who=='Shurpanakha':
            width *= 1.18
        axis = norm(np.array([sin(t),.21,cos(t)]))
        # A lotus, diamond, leaf, or stepped fan at each bay.
        def path(u):
            if who=='Mandodari':
                return np.interp(u,[.0,.39,.61,1.],[.0,.96,.86,.0])
            if who=='Kaikeyi':
                return sin(pi*u)**.79*(1.21-.56*u)
            return sin(pi*u)**.66
        for sign in (-1.,1.):
            rows = [at(t+sign*width*path(u),.003+length*u) for u in np.linspace(0.,1.,19)]
            g.wire(gold,rows,.00131,8)
            if who in ('Kausalya','Mandodari'):
                g.wire(pale,[p+.00113*axis for p in rows],.00063,6)
        mid = at(t,.003+.45*length,.0014)
        if who in ('Sumitra','Kausalya'):
            for k in range(8):
                a = k*pi/4
                g.oval(pearl if k%2 else pale,at(t+.051*size*cos(a),.003+length*.46+.0049*size*sin(a),.002),
                       .00188*size,9,6)
        color = stone if j%2==0 or who=='Kaikeyi' else seed
        jewel(g,gold,color,mid,axis,.005*size,.0052*size+.09*length,pear=.36 if who=='Kaikeyi' else .07)
        g.oval(pearl,at(t,.005+length),.00191,8,6)
        if j!=0:
            g.oval(pale,at(t,-.0055,.0007),.0019,9,6)
    # The pendant stays between the brows and the jewelled band.
    axis = norm(np.array([0.,.03,1.]))
    mid = at(0.,-.008,.002)
    jewel(g,pale,stone,mid,axis,.0063,.0077,pear=.16)
    for i in range(16):
        t = i*pi/8.
        g.oval(pearl if i%4 else gold,mid+[.00884*cos(t),.0102*sin(t),.00063],.00177,9,6)
    g.finish(frame,'Fitted court filigree')
