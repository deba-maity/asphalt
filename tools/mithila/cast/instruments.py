"""Portable instruments for Chapter I. Each piece is a single indexed
mesh with the trim, bindings, grain and baked contact on one surface.
All authoring dimensions below are millimetres.
"""
from surface import *
from math import pi,tau
from scipy.interpolate import CubicSpline
import struct
import sys


class Craft:
    def __init__(self):
        self.p=[]
        self.f=[]
        self.count=0

    def panel(self,p,n,m,ambient=.91,uv=None,shoulder=0.,detail=0.,loop=False):
        w,h=p.shape[:2]
        if uv is None:
            uv=np.stack(np.meshgrid(np.linspace(0.,1.,w),np.linspace(0.,1.,h),indexing='ij'),2)
        def band(a):return np.broadcast_to(a,(w,h))[:,:,None]
        q=np.concatenate((p*.001,unit(n),uv,band(m),band(ambient),band(shoulder),band(detail)),2)
        ids=self.count+np.arange(w*h).reshape(w,h)
        if loop:ids=np.vstack([ids,ids[:1]])
        k=ids[:-1,:-1].ravel()
        u=ids[1:,:-1].ravel()
        faces=np.vstack([np.stack([k,k+1,u],1),np.stack([u,k+1,u+1],1)])
        self.p.append(q.reshape(-1,12))
        self.f.append(faces)
        self.count+=w*h

    def lathe(self,rows,m,steps=64,hint=1.,detail=0.,ink=False,cap=False):
        a=np.linspace(0.,tau,steps+1)
        h,r,ao=np.array(rows).T
        v=np.stack((np.cos(a),.0*a,np.sin(a)),1)
        path=v[:,None,:]*r[None,:,None]+h[None,:,None]*[0.,1.,0.]
        delta=np.gradient(np.stack([r,h],1),axis=0)
        normal=v[:,None,:]*delta[None,:,1:2]-delta[None,:,0:1]*[.0,1.,.0]
        if cap:normal=0.*normal+[0.,1.,0.]
        if hint<0.:
            path[:,:,1]*=-1.
            normal[:,:,1]*=-1.
        uv=None
        if ink:
            uv=path[:,:,[0,2]]/(2.*np.max(r))+.5
        self.panel(path,normal,m,ao,uv,detail=detail)

    def tube(self,p,radius,m,ao=.91,steps=7,dir=None,detail=.0,travel=.0):
        axis=unit(np.gradient(p,axis=0))
        if dir is None:dir=p*[1.,.0,1.]
        w=unit(np.cross(axis,dir))
        f=unit(np.cross(w,axis))
        a=np.linspace(0.,tau,steps+1)
        n=f[:,None,:]*np.cos(a)[None,:,None]+w[:,None,:]*np.sin(a)[None,:,None]
        surface=p[:,None,:]+np.broadcast_to(radius,(len(p),))[:,None,None]*n
        self.panel(surface,n,m,np.broadcast_to(ao,(len(p),))[:,None],shoulder=np.broadcast_to(travel,(len(p),))[:,None],detail=detail)

    def finish(self,name):
        p=np.vstack(self.p).astype('<f4')
        tri=np.vstack(self.f).astype('<i4')
        assert np.isfinite(p).all() and p.shape[0]<65536 and tri.max()<len(p)
        assert (np.linalg.norm(p[:,3:6],axis=1)>.912).all()
        print(name,len(p),'vertices',len(tri),'faces')
        with open(CACHE/(name+'-prop.bin'),'wb') as out:
            out.write(struct.pack('<II',len(p),tri.size))
            for a in [p[:,:3],p[:,3:6],p[:,6:8],p[:,8:],tri]:
                out.write(a.tobytes())


def barrel(c):
    c.lathe([(-251.,151.,.51),(-231.,166.,.79),(-189.,181.,.82),
             (-141.,191.,.94),(-94.,197.,.95),(-44.,201.,.89),
             (1.,202.,.97),(47.,201.,.95),(91.,198.,.91),
             (143.,193.,.92),(189.,182.,.77),(237.,163.,.67),(253.,150.,.5)],.05,72)
    # Dark rosewood, a fitted brass hoop and a red leather binding.
    for side in [-1.,1.]:
        c.lathe([(218.,169.,.53),(219.,174.,.81),(222.,176.,.94),
                 (225.,175.8,.95),(229.,172.,.85),(241.,167.,.93),(244.,167.,.7),
                 (247.,164.,.73),(247.4,161.,.47)],.241,72,side)
        c.lathe([(226.,172.,.53),(228.,174.,.8),(229.,174.,.94),
                 (238.,170.,.96),(239.,168.,.73)],.581,72,side)
        c.lathe([(239.,164.,.62),(242.,167.,.91),(246.,166.,.98),(256.,158.,.84),
                 (260.,157.,.76),(261.,155.,.8),(261.6,150.,.98),(261.7,148.,.91),
                 (260.,146.,.56)],.42,72,side)
        c.lathe([(257.,150.,.51),(261.61,147.,.6),(262.,140.,.88),
                 (262.,130.,.96),(262.,97.,.99),(262.,58.,.99),
                 (262.,26.,.99),(262.,.0,.99)],.733,72,side,1. if side<.0 else .0,True,True)
        # Fine peripheral cord sitting just proud of the skin.
        c.lathe([(258.9,159.,.51),(259.4,161.,.83),(260.,161.36,.92),
                 (261.,159.,.75),(261.42,156.,.53)],.163,72,side)
        for y,r in [(132.,195.2),(141.,193.9),(170.,187.3)]:
            c.lathe([(y-1.8,r-.85,.56),(y-1.,r+1.74,.97),(y+1.,r+1.71,.86),(y+2.,r-1.3,.6)],.242,72,side)
    for i in range(14):
        a=tau*i/14.
        for side in (-1.,1.):
            t=np.linspace(0.,1.,17)
            y=side*(244.-244.*t)
            theta=a+pi/14.*t
            radial=np.stack([np.cos(theta),t*.0,np.sin(theta)],1)
            r=np.interp(t,[.0,.076,.19,.41,.62,.91,1.],[166.,176.3,184.,195.,200.6,206.,206.])
            p=radial*(r+4.74)[:,None]
            p[:,1]=y
            c.tube(p,4.06,.416,.791+.146*np.sin(t*pi),6)
            bridge=p[4:8].copy()+radial[4:8]*.794
            c.tube(bridge,[4.6,6.63,6.42,4.78],.581,.898,7)
            # Lacing hooks under the seam at each end.
            a2=np.linspace(.0,tau,11)
            u=np.array([-np.sin(a),0.,np.cos(a)])
            hoop=p[0]+u*np.cos(a2[:,None])*6.4+[0.,1.,0.]*np.sin(a2[:,None])*5.29
            c.tube(hoop,1.76,.241,.89,5)



def sling(c):
    # Front strap across the chest, a smooth roll on the shoulder, then
    # a return under his upper arm, down to the back of the near hoop.
    b=np.array([[np.cos(1.33),-np.sin(1.33),0.],
                [np.sin(1.33),np.cos(1.33),0.],
                [0.,0.,1.]])
    origin=np.array([40.,940.,294.])
    low=np.array([162.,-213.,-57.])
    high=np.array([67.,212.,-159.])
    controls=np.array([origin+b@low,
                       [218.,1116.,243.],[120.,1223.,237.],[29.,1314.,195.],
                       [-58.,1405.,114.],[-101.,1447.,62.],[-124.,1486.,22.],
                       [-129.,1495.,-45.],[-128.,1483.,-110.],[-123.,1421.,-154.],
                       [-146.,1322.,-140.],[-162.,1236.,-73.],[-164.,1173.,-2.],
                       [-166.,1122.,72.],origin+b@high])
    knots=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(controls,axis=0),axis=1))]
    knots/=knots[-1]
    t=np.linspace(0.,1.,81)
    spline=CubicSpline(knots,controls)
    centre=spline(t)
    tangent=unit(spline(t,1))
    guides=np.array([[-.2,.8,.33],[-.24,.57,.63],[.0,.18,1.],[.0,.11,1.],
                     [-.38,.29,1.],[-.18,.68,.81],[-.12,.94,.35],[-.21,1.,.0],
                     [-.16,.86,-.57],[-.19,.38,-.91],[-.68,.11,-.84],[-.92,.32,-.34],
                     [-1.,.31,.16],[-.98,.39,.321],[-.8,.54,.04]])
    across=unit(np.cross(tangent,CubicSpline(knots,guides)(t)))
    normal=unit(np.cross(across,tangent))
    # Pin the brass rings to the drum. Blend the leather into the
    # four body anchors on the climb and return around the shoulder.
    weight=np.interp(t,knots,[.0,.27,.70,.99,1.,1.,1.,1.,1.,1.,1.,1.,.86,.55,.0])
    u=np.linspace(-1.,1.,7)
    for side in (-1.,1.):
        q=centre[:,None,:]+across[:,None,:]*14.3*u[None,:,None]+normal[:,None,:]*((2.7-.7*u*u)*side)[None,:,None]
        n=side*normal[:,None,:]+across[:,None,:]*u[None,:,None]*.118
        uv=np.stack(np.meshgrid(t,(u+1.)*.5,indexing='ij'),2)
        c.panel((q-origin)@b,n@b,.905,.882,uv,weight[:,None])
        edge=centre+across*side*14.27
        c.tube((edge-origin)@b,2.49,.165,.931,6,normal@b,travel=weight)
    for k in [low,high]:
        d=unit(k*[1.,.0,1.])
        side=np.cross(d,[.0,1.,.0])
        a=np.linspace(0.,tau,23)
        wire=k+side*np.cos(a[:,None])*16.+np.array([.0,1.,.0])*13.61*np.sin(a[:,None])+5.*d
        c.tube(wire,3.08,.247,.93,7,d)

def flute(c):
    # Local +Y down the bore. Zero is at the blowing edge, not the
    # centre, so the two grips have a common reference in millimetres.
    r=12.26
    c.lathe([(-74.,9.2,.31),(-74.,11.84,.75),(-73.41,r,.91),
        (-68.,r,.98),(-47.,r,.75),(-32.,r,.9),(23.,r,.98),(36.,r,.87),
        (53.,r,.93),(107.,r,.91),(167.,r,.85),(189.,r,.95),(222.,r,.91),
        (239.,r,.85),(312.,r,.87),(355.,r,.97),(361.,r,.83),(386.,r,.71),
        (399.1,r,.88),(399.8,11.91,.93),(400.,10.22,.83),(399.4,9.43,.46),
        (395.,9.21,.17),(389.,9.22,.061),(388.,.01,.04)],.957,32)
    c.lathe([(-67.,.01,.06),(-68.,9.35,.28),(-74.,9.19,.31)],.156,24)
    for base,width in [(-59.,21.),(39.,8.),(184.,13.),(371.,24.)]:
        lo,hi=base-width*.5,base+width*.5
        c.lathe([(lo,12.13,.74),(lo+.6,13.22,.84),(lo+1.,13.57,.961),
                 (hi-1.,13.57,.938),(hi-.6,13.22,.864),(hi,12.13,.72)],.57,24)
        for shift in [lo+1.01,hi-1.01,base]:
            c.lathe([(shift-.963,12.5,.81),(shift-.7,13.84,.937),
                (shift+.65,13.84,.927),(shift+.91,12.5,.72)],.241,24)
        if width>15:
            for shift in [base-3.26,base+3.26]:
                c.lathe([(shift-.61,13.49,.86),(shift,13.94,.92),(shift+.61,13.49,.92)],.36,22)
    # Small rolled lips on the six tone holes follow the actual cylinder.
    for h,rad,angle in [(0.,5.,-1.395),(112.,3.97,.13),(131.,4.21,-.04),
            (151.,4.06,-.01),(245.,4.37,-.089),(264.,4.12,.10),(284.,3.96,.04)]:
        t=np.linspace(.0,tau,21)[:,None]
        width=np.array([.001,.721,.833,.939,1.,1.128])*rad
        u=angle+np.cos(t)*width/r
        y=h+np.sin(t)*width
        radius=np.array([r+.061,r+.082,r+.166,r+.438,r+.387,r-.05])
        normal=np.stack([np.cos(u),np.zeros_like(u),np.sin(u)],2)
        points=radius[None,:,None]*normal+y[:,:,None]*np.array([0.,1.,0.])
        n=normal+.13*unit(np.cross(np.gradient(points,axis=0),np.gradient(points,axis=1)))
        c.panel(points,n,.148,np.array([.026,.046,.15,.847,.987,.88]))


if __name__=='__main__':
    c=Craft()
    if sys.argv[1:]==['pipe']:
        flute(c)
        c.finish('pipe')
    else:
        barrel(c)
        sling(c)
        c.finish('drum')
