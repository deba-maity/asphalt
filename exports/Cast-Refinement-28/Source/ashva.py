"""Stance, tension in the forelock, and individual head carriage for the horses."""
from math import cos,sin,pi
import os
import numpy as np
from action import euler
from atelier import Metalwork, tint, norm

# Lift under the barrel, fore and hind placement measured along the spine.
STANCE={'Ivory':(.062,(-.064,.124),(.063,-.071)),
        'Royal':(.108,(.157,-.042),(-.112,.071)),
        'Bronze':(.082,(-.113,.092),(.117,-.149))}


def track(m,node,keys):
    times=np.linspace(0.,5.2,105)
    rotations=[]
    keys=np.asarray(keys)
    for t in times:
        j=min(len(keys)-2,np.searchsorted(keys[:,0],t,side='right')-1)
        a,b=keys[j:j+2]
        u=(t-a[0])/(b[0]-a[0])
        rotations.append(euler(*(a[1:]+u*u*(3.-2.*u)*(b-a)[1:])))
    rotations[-1]=rotations[0]
    m.j['nodes'][node]['rotation']=rotations[0].tolist()
    m.track(node,'rotation',times,rotations)


def pose(m,r,head):
    breed=r['gear']
    # A soft nod, a high sideways look and a sudden turn towards a noise.
    motion={
        'Ivory':[(0,3,-2,1),(.54,6,-5,2),(1.41,9,-3,1),(2.18,2,2,-1),(2.72,-2,3,-1),
                 (3.63,3,5,1),(4.17,5,4,1),(4.73,3,-1,1),(5.2,3,-2,1)],
        'Royal':[(0,-5,6,0),(.46,-4,7,1),(1.26,0,8,2),(1.79,3,1,.5),(2.42,0,-7,-2),
                 (2.89,-4,-8,-2),(3.75,-1,-5,-1),(4.62,-3,4,0),(5.2,-5,6,0)],
        'Bronze':[(0,5,6,1),(.75,6,7,3),(1.32,5,6,2),(1.886,-5,-6,-1),(2.4,-7,-9,-2),
                  (2.875,-4,-7,0),(3.328,4,-1,1),(4.04,7,4,1),(5.2,5,6,1)]}
    track(m,head,motion[breed])
    m.j['nodes'][m.base]['translation']=[0.,STANCE[breed][0],0.]


def stance(m,r,d,rear,upper,lower,shoe):
    breed=r['gear']
    rise=STANCE[breed][0]
    reach=STANCE[breed][1+int(rear)][int(d>0)]
    # The chariot controller plants each hoof in world space, including
    # at rest. Give it the neutral leg lengths and retain the shaped feet.
    if os.environ.get('RAMAYANA_CAST_OUTPUT') and os.environ.get('CAST_ROOT'):
        rise=reach=0.
    # Curve the leg in its own space. Preserve a vertical hoof and a
    # continuous tangent at the fetlock. Retain the separate leg joints.
    def get(node):
        md=m.j['nodes'][node]
        v=m.j['meshes'][md['mesh']]['primitives'][0]
        return md,v['attributes']
    for node,base in ((upper,.0),(lower,-.59)):
        md,at=get(node)
        p=m.arr(at['POSITION'])
        y=p[:,1]+base
        normal=m.arr(at['NORMAL'])
        k=np.clip(-y/1.013,0.,1.)
        z=reach*(.26*k+.74*k*k*(3.-2.*k))
        # Derivative of the shear for the inverse-transpose normal.
        dz=-reach*(.26+4.44*k*(1.-k))/1.013
        dz[(k<=0.)|(k>=1.)]=.0
        dy=1.+rise/.947
        fade=np.clip((-y-.024)/.947,.0,1.)
        normal[:,1]-=dz*normal[:,2]
        normal[(fade>.0)&(fade<1.),1]/=dy
        p[:,1]-=rise*fade
        if node==upper:
            p[:,2]+=z
        else:
            hinge=.59/1.013
            knee=reach*(.26*hinge+.74*hinge*hinge*(3.-2.*hinge))
            md['translation'][2]+=knee
            p[:,2]+=z-knee
            # Fill the back of the fetlock, with a finite cannon below the knee.
            q=np.exp(-((p[:,1]+.274+rise)/.172)**2)
            p[:,0]*=1.+.063*q
        m.set(at['POSITION'],p)
        m.set(at['NORMAL'],norm(normal))
    md,at=get(shoe)
    md['translation'][1]-=rise
    md['translation'][2]+=reach-knee
    p=m.arr(at['POSITION'])
    p[:,1]=np.maximum(.0,p[:,1]-.0013)
    m.set(at['POSITION'],p)
    g=Metalwork(m)
    horn=m.material('Wall of horn',tint('3b271f' if breed!='Bronze' else '201d23'),.126,.519)
    rim=m.material('Coronary band',tint('766357' if breed=='Ivory' else '231c18'),.01,.681)
    for y,width,rx,rz,z,mat in [(.013,.007,.071,.091,.006,horn),(.078,.0041,.061,.068,-.018,rim)]:
        g.wire(mat,[[rx*sin(t),y+.0031*cos(t),z+rz*cos(t)]for t in np.linspace(0.,2.*pi,49)],width,8)
    g.finish(shoe,'Coronet and hoof wall')


def mouth(p,n,c,groups):
    # No second floating lip. Shape a continuous crease directly in the
    # barrel of the muzzle. Use the same guide in the coat shader.
    x,y,z=p.T
    low=(groups==4)&(y<.441)&(y>.26)&(z>1.055)
    line=.327+.195*(1.247-z)+.012*np.sin(16.*(z-1.152))
    t=(y-line)/.012
    fade=np.clip((z-1.066)/.063,.0,1.)*low
    amount=fade*(.0065*np.exp(-t**2)-.0043*np.exp(-((t+1.74)/1.57)**2))
    p-=amount[:,None]*n
    c[:,:3]*=(1.-.482*fade*np.exp(-t**2))[:,None]


def feet(r):
    h,front,hind=STANCE[r['gear']]
    s=np.sqrt(r['w'])
    return [[d*.215*r['w'],(z+reach)*s] for z,pair in ((.61,front),(-.721,hind))
            for d,reach in zip((-1,1),pair)]


def muzzle(p,n,c,f):
    # 49 rings of 41 vertices, including the duplicate along the UV seam.
    assert len(p)==5617
    # Close the end with a second, smaller ring and a fan. Match the
    # curvature of the lower lip when the adjacent faces subdivide.
    edge=p[1968:2009]
    centre=edge[:-1].mean(0)
    axis=norm(n[1968:2008].mean(0))
    count=len(p)
    v=centre+.543*(edge-centre)+.0013*axis
    col=c[1968:2009]
    p=np.vstack([p,v,centre+.002*axis])
    n=np.vstack([n,norm(n[1968:2009]+axis),axis])
    c=np.vstack([c,col,col[0]])
    i=np.arange(40)+1968
    k=np.arange(40)+count
    patch=np.stack([i,k,i+1,k,k+1,i+1,k,np.full_like(i,count+41),k+1],-1).reshape(-1,3)
    f=np.vstack([f,patch])
    # Recess the alar cartilage. A shallow radial furrow links the rim to
    # the cheek instead of leaving a straight-sided cylinder on the nose.
    for side,start in ((-1,2490),(1,3208)):
        out=norm(np.array([.751*side,.371,.546]))
        centre=p[start:start+15].mean(0)
        points=p[start:start+105].reshape(7,15,3)
        h=(points-centre)@out
        transverse=points-centre-h[...,None]*out
        # Let the cartilage die into the rounded cheek, especially at
        # the lateral wall where the muzzle curves away from the slit.
        broadening=np.array([1.,1.,1.,1.,1.,1.13,1.17])[:,None,None]
        h-=np.array([.011,.01,.009,.009,.0095,.01,.011])[:,None]
        h-=.0071*(np.linalg.norm(transverse,axis=2)/.039)**2
        points[:]=centre+transverse*broadening+h[...,None]*out
        offset=p[:2009]-centre
        val=np.sum(offset*out,1)
        rho=np.linalg.norm(offset-val[:,None]*out,axis=1)
        swell=(.006*np.exp(-((rho-.047)/.02)**2)-.016*np.exp(-(rho/.033)**2))*np.clip(1.+val/.08,.0,1.)
        p[:2009]+=swell[:,None]*out
        # Terminate the edge under the face. Measure along the local
        # axis, as the curvature differs a great deal around the inlet.
        tri=p[f[(f<2009).all(1)]]
        origin,a,b=np.moveaxis(tri,1,0)
        a=a-origin
        b=b-origin
        d=np.cross(b,out)
        pad=np.sum(d*a,axis=1)
        inv=np.divide(1.,pad,where=abs(pad)>1e-10,out=np.zeros_like(pad))
        for j,v in enumerate(points[-1]):
            delta=v-origin
            u=(delta*d).sum(1)*inv
            w=(np.cross(a,delta)@out)*inv
            hit=(u>=-.0001)&(w>=-.0001)&(u+w<=1.0001)&(inv!=0.)
            if hit.any():
                z=np.max((np.cross(a,b)[hit]*delta[hit]).sum(1)*-inv[hit])
                v+=(z-.004)*out
                points[-2,j]+=np.clip(.531*z-.0023,-.023,.0)*out
                k=np.argmax(np.where(hit,-(np.cross(a,b)*delta).sum(1)*inv,-np.inf))
                align=norm(np.cross(a[k],b[k]))
                if align@out<0:align=-align
                n[start+90+j]=align
                n[start+75+j]=norm(n[start+75+j]+1.87*align)
        c[start:start+105,:3]*=np.array([.136,.223,.304,.55,.813,.96,1.]).repeat(15)[:,None]
    return p,n,c,f
