"""Fit the short necklace on a continuous curve on the skinned collarbones."""
from surface import *
from hip_silk import dense,channels
from scan import Skinned
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d


class Curve:
    def __init__(self,src,height,depth,stand):
        skin=Skinned(src,'Skin')
        g=skin.mesh
        tr=Tracer(g.cloud())
        a=np.linspace(-np.pi,np.pi,385)[:-1]
        radial=np.stack([np.sin(a),0.*a,np.cos(a)],1)
        h=height-depth*np.maximum(.0,np.cos(a))**1.65+.006*np.maximum(.0,-np.cos(a))
        p=np.column_stack([.0*a,h,.0*a-.005])+.108*radial
        origin=np.ascontiguousarray(p,dtype='f')
        aim=np.ascontiguousarray(-radial,dtype='f')
        face=tr.scene.run(origin,aim,query='INTERSECT')
        assert np.all(face>=0)
        r=tr.first(origin,aim,.142)
        q=p-r[:,None]*radial
        ids=g.tri[face]
        # Barycentrics at the point of contact. The band is placed along
        # the measured normal, never perpendicular to the ground plane.
        x,y,z=g.p[ids].transpose(1,0,2)
        n=np.cross(y-x,z-x)
        def span(i,j):
            return dot(np.cross(i-q,j-q),n)/dot(n,n)
        fraction=np.stack([span(y,z),span(z,x),span(x,y)],axis=1).clip(.0,1.)
        fraction/=fraction.sum(1,keepdims=True)
        mass=dense(skin.joints,skin.weights)
        def lift(v):return np.einsum('nk,nkj->nj',fraction,v[ids])
        def blur(t,d):return gaussian_filter1d(t,d,axis=0,mode='wrap')
        weights=blur(lift(mass),4.26)
        n=unit(blur(lift(g.n),5.17))
        # The back of the collar bunches above each clavicle on a
        # turn. Give the two arcs room to rise without lifting the pendant.
        lateral=np.sin(a)**2
        front=np.maximum(.0,np.cos(a))
        outer=height<1.58
        if outer:
            allowance=4.13*lateral**8+1.86*lateral**2*front
            allowance+=.29*lateral+2.19*lateral*front**1.38+.485*lateral**4
        else:
            allowance=1.67*lateral+.39*(1.-front)+.78+1.23*lateral*front
        pts=blur(q*1000.,2.93)+(stand+allowance[:,None])*n
        s=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(np.vstack([pts,pts[0]]),axis=0),axis=1))]
        self.zero=s[len(s)//2]
        self.total=s[-1]
        values=np.column_stack([pts,n,weights])
        self.spline=CubicSpline(s,np.vstack([values,values[0]]),bc_type='periodic')

    def at(self,distance):
        x=(distance+self.zero)%self.total
        v=self.spline(x)
        n=unit(v[...,3:6])
        tangent=unit(self.spline(x,1)[...,:3])
        up=unit(np.cross(n,tangent))
        n=unit(np.cross(tangent,up))
        w=np.atleast_2d(v[...,6:]).clip(.0,1.)
        return v[...,:3]-PIVOT*1000.,n,up,tangent,channels(w)

    def string(self,g,width,kind,shift=.0):
        sample=np.linspace(-self.zero,self.total-self.zero,105)
        p,n,up,t,g.along=self.at(sample)
        rise=(.71-.45*np.tanh((p[:,2]+6.)/14.))*shift
        g.path(p+rise[:,None]*up+(.67*shift)*n,width,6,kind,n,.883,closed=True)
        g.along=None

def set_necklace(g,src,bride):
    from regalia import GOLD,PEARL,JADE,RED
    band=Curve(src,1.572,.054,4.621)
    band.string(g,1.09,GOLD)
    if bride:
        band.string(g,.816,GOLD,3.48)
        top=Curve(src,1.584,.041,3.446)
        top.string(g,1.68,GOLD)
        for s in np.arange(-93.,94.,5.17):
            p,n,up,t,g.along=top.at(s)
            g.bead(p+n*.863,[2.28,2.61,1.91],PEARL,6,4,np.array([t,up,n]))
    for k in range(-11,12):
        s=k*9.22
        p,n,up,t,g.along=band.at(s)
        frame=np.array([t,up,n])
        if k and k%2==0:
            g.bead(p+.4*n,[4.28,4.57,2.3],GOLD,9,5,frame)
            g.bead(p+2.*n,[2.78,3.13,1.36],RED if bride else JADE,8,4,frame)
            g.bead(p-5.43*up+.65*n,[1.58,2.3,1.59],PEARL,7,4,frame)
        elif k:
            g.bead(p,[2.94,2.84,2.71],PEARL,7,4,frame)
            if bride:g.bead(p+3.37*up,[1.61,1.63,1.57],GOLD,6,3,frame)
        for direction in [-1.,1.]:
            g.bead(p+direction*4.4*t,[1.22,1.89,1.98],GOLD,6,3,frame)
    # A lobed pendant lies on the slope of the chest.
    p,n,up,t,g.along=band.at(.0)
    c=p-4.38*up+1.28*n
    frame=np.array([t,up,n])
    g.bead(c,[8.88,9.7,3.3],GOLD,12,6,frame)
    g.circle(c+2.47*n,t,up*1.12,6.48,.912,GOLD,23,5)
    for k in range(10):
        phi=(k+.5)*np.pi*.2
        centre=c+n*1.62+7.98*np.sin(phi)*t+8.89*np.cos(phi)*up
        g.bead(centre,1.77,PEARL if k%2 else GOLD,6,3)
    g.bead(c+2.86*n,[5.84,6.73,2.25],JADE if bride else RED,12,6,frame)
    g.bead(c-12.34*up+n*1.53,[2.8,4.34,2.66],PEARL,8,5,frame)
    g.along=None
