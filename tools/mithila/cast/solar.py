"""Ayodhya's narrow gold fillet. Retain its garnets and flame-shaped points.
Shape a small sun in relief over the centre of the original band.
"""
from surface import *
from math import tau
from scipy.interpolate import CubicSpline

def emblem(s,add,pearl):
    for name,pr in parts(s):
        if name not in ('GoldFiligree','Garnet'):continue
        a=pr['attributes']
        p=s.array(a['POSITION']).astype(float)
        n=s.array(a['NORMAL']).astype(float)
        tri=s.array(pr['indices']).reshape(-1,3)
        theta=np.arctan2(p[:,0],p[:,2]+.008)
        y=p[:,1]-1.765-.006*(1.-np.cos(theta))
        uv=np.stack((theta/tau,y/.022),1)
        if name=='GoldFiligree':
            add(p,n,tri,np.where(y<.023,.22,.0),uv=uv)
            # Extract the lower contour from the existing band. Keep the
            # irregular curvature at the temples on the small metal rims.
            take=np.flatnonzero(y<.0025)
            pts=p[take]
            angles=theta[take]
            phi,ix=np.unique(np.round(angles,5),return_index=True)
            pts=pts[ix]
            if phi[-1]-phi[0]>tau-.022:
                phi=phi[:-1]
                pts=pts[:-1]
            spline=CubicSpline(np.r_[phi,phi[0]+tau],np.vstack([pts,pts[0]]),bc_type='periodic')
        else:add(p,n,tri,.64)
    def circle(a):
        q=spline(a)
        normal=unit(q-np.array([.0,1.772,-.01]))
        normal[:,1]=0.
        return q,unit(normal)
    def cable(height,radius,inset):
        h=8
        steps=134
        t=np.linspace(.0,tau,steps+1)
        u=np.linspace(.0,tau,h)
        points,n=circle(t)
        points=points-n*inset+np.array([.0,height,.0])
        normal=n[:,None]*np.cos(u)[None,:,None]+np.array([.0,1.,.0])*np.sin(u)[None,:,None]
        pts=points[:,None]+normal*radius
        k=np.arange(len(t)*h).reshape(len(t),h)[:-1,:-1].ravel()
        faces=np.vstack([np.stack([k,k+1,k+h],1),np.stack([k+h,k+1,k+h+1],1)])
        add(pts.reshape(-1,3),normal.reshape(-1,3),faces,.0)
    cable(.0,.00179,.00023)
    cable(.0062,.00073,.0)
    cable(.018,.00147,.0021)
    # A tiny granulated edge above the forehead.
    rim,n=circle(np.arange(126)*tau/126)
    for i,pt in enumerate(rim):
        pearl(pt+n[i]*.00106+[.0,.00324,.0],.00146,.42 if i%3 else .0,lod=6)
    sun=np.array([.0,1.786,.094])
    pearl(sun,[.0134,.0134,.004],.0,lod=22)
    pearl(sun+[.0,.0,.00371],[.0081,.0083,.00397],.64,lod=16)
    for i in range(16):
        a=i*tau/16.
        axis=np.array([np.cos(a),np.sin(a),.0])
        pearl(sun+axis*.0113+[.0,.0,.0027],.00152,.42,lod=6)
        if i%2:continue
        pearl(sun+axis*.0148+[.0,.0,.00016],.00246,.0,lod=9)
    # A pair of discrete gold and garnet studs, low on the ear.
    for side in (-1.,1.):
        centre=np.array([side*.0811,1.689,-.0029])
        pearl(centre,[.0058,.0067,.0061],.0,True,11)
        pearl(centre+[side*.00441,.0,.002],[.00329,.0044,.0035],.64,True,11)
        pearl(centre+[.0,-.0067,.0],.0027,.42,True,8)
