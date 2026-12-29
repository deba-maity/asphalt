"""The visible globe, folded lids and short black lashes of the elephant."""
import numpy as np
from math import pi
from atelier import Metalwork, norm, tint


def eyes(m,head,war):
    lower=m.material('Gaja | fold',tint('36242a' if war else '453634'),.011,.761)
    rim=m.material('Gaja | brow',tint('483639' if war else '5b4841'),.013,.858)
    ink=m.material('Lash margin',tint('21151a'),.018,.637)
    lining=m.material('Wet lid',tint('613932'),.049,.325)
    white=m.material('Scleral shadow',tint('21191d'),.031,.349)
    iris=m.material('Elephant amber',[1.,1.,1.],.039,.299)
    black=m.material('Pupil',tint('0b080c'),.0,.164)
    reflection=m.material('Sky reflection',tint('fef7d9'),.11,.094)
    eye=Metalwork(m)
    colours=[]
    moving=[]
    for d in (-1.,1.):
        centre=np.array([d*.424,.069,.653])
        outward=norm(np.array([d*.776,.062,.624]))
        side=norm(np.array([d*.624,.0,-.776]))
        up=norm(np.cross(outward,side))*d
        def pos(x,y,h):
            return centre+np.asarray(x)[...,None]*side+np.asarray(y)[...,None]*up+np.asarray(h)[...,None]*outward
        def pole(x,y):
            return .026+.132*x-6.96*x**2-9.43*y**2
        def normal(v,rounding=False):
            du=np.gradient(v,axis=0)
            dv=np.roll(v,-1,axis=1)-np.roll(v,1,axis=1) if rounding else np.gradient(v,axis=1)
            n=norm(np.cross(du,dv))
            if n.mean((0,1))@outward<0:n=-n
            return n
        theta=(np.arange(63)*2.*pi/63)[None,:]
        for mat,a,b in [(white,.0189,.05),(ink,.0174,.019),(iris,.0108,.01748),(black,.00001,.01084)]:
            rr=np.linspace(a,b,11)[:,None]
            x=rr*np.cos(theta)-.003
            y=rr*np.sin(theta)+.0016
            v=pos(x,y,pole(x,y))
            eye.grid(mat,v,normal(v,True))
            if mat==iris:
                r=(rr-a)/(b-a)
                lum=(.51+.83*np.sin(r*pi)**.6)*(.86+.174*np.cos(theta*39+np.sin(4.*r))+.13*np.sin(84.*theta))
                light=lum*(1.-.371*np.sin(theta))
                colours.append((light[...,None]*tint('a06f37' if war else '956539')).reshape(-1,3))
        for x,y,r in [(-.008,.009,.00257),(-.012,.005,.00105),(.008,-.007,.00078)]:
            eye.oval(reflection,pos(x,y,pole(x,y)-.00047),r,14,8)
        for s in (1.,-1.):
            def lid(f,x,u):
                # Outer row stays on the orbital ridge while the leading
                # edge travels over the curved cap. Leave a fold behind.
                span=np.cos(x)
                offset=.004*np.sin(x)
                reach=(1.-f)*(.0161 if s>0. else -.0126)+f*(-.0038-.0014*s)
                y=offset+span*(reach*(1.-u)+u*s*(.059 if s>0 else .064))
                h=(.046+.083*u)*np.sin(x)
                r=span*(.0041*np.sin(pi*u)+.0031*np.sin(5.*pi*u)*(1.-u))
                depth=pole(h,y)+.0046+.006*f*(1.-u)+r
                depth-=.041*u**3+.005*(1.-span)
                depth+=.016*np.sin(x)*u+.0023*np.sin(2.67*x+24.*u)*u
                return h,y,depth
            def add_lid(mat,u0,u1,rad,rows):
                x,u=np.meshgrid(np.linspace(-1.557,1.557,56),np.linspace(u0,u1,rows))
                def state(f):
                    h,y,z=lid(f,x,u)
                    v=pos(h,y,z+rad)
                    n=normal(v)
                    return v.reshape(-1,3),n.reshape(-1,3)
                v,n=state(.0)
                shut,ns=state(1.)
                k=np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
                k2=k+x.shape[1]
                faces=np.stack([k,k+1,k2,k2,k+1,k2+1],axis=-1).reshape(-1,3)
                if np.dot(np.cross(v[faces[:,1]]-v[faces[:,0]],v[faces[:,2]]-v[faces[:,0]]).mean(0),outward)<0:
                    faces=faces[:,::-1]
                p=m.primitive(v,n,faces,mat)
                p['targets']=[dict(POSITION=m.put(shut-v),NORMAL=m.put(ns-n))]
                moving.append(p)
            add_lid(ink if s>0 else lining,0.,.065,.00039,4)
            add_lid(rim if s>0 else lower,.061,1.,.0,22)
            if s<0:continue
            a0=Metalwork(m)
            a1=Metalwork(m)
            for i,a in enumerate(np.linspace(-1.28,1.29,31)):
                for f,g in enumerate((a0,a1)):
                    h,y,z=lid(float(f),a,.059)
                    l=.0076+.0039*np.cos(6.4*i)+.0071*np.cos(a)
                    g.wire(ink,[pos(h,y,z-.0006),pos(h+.002*a,y-.001,z+.0045),
                                pos(h+.005*a,y+.11*l-.003*f,z+l)], [.00093,.00082,.00015],6)
            for g in (a0,a1):
                pts,no,tri=zip(*g.geometry[ink])
                offset=np.cumsum([0]+[len(p) for p in pts[:-1]])
                if g==a0:
                    p0,n0=np.vstack(pts),np.vstack(no)
                    pr=m.primitive(p0,n0,np.vstack([v+o for v,o in zip(tri,offset)]),ink)
                else:
                    pr['targets']=[dict(POSITION=m.put(np.vstack(pts)-p0),NORMAL=m.put(np.vstack(no)-n0))]
                    moving.append(pr)
    idx=eye.finish(head,'Irides and corneas')
    parts=m.j['meshes'][m.j['nodes'][idx]['mesh']]['primitives']
    next(p for p in parts if p['material']==iris)['attributes']['COLOR_0']=m.put(np.vstack(colours).clip(.0,1.))
    idx=m.node('Lids and lashes',moving,head)
    mesh=m.j['meshes'][m.j['nodes'][idx]['mesh']]
    mesh.update(weights=[0.],extras={'targetNames':['Blink']})
    times,values=[.0],[.0]
    for moment in ((1.396,4.024) if war else (1.157,3.57)):
        times.extend(moment+np.array([-.202,-.113,-.051,.0,.043,.119,.206,.321]))
        values.extend([.0,.319,.845,1.,.953,.481,.098,.0])
    m.track(idx,'weights',times+[5.2],values+[0.])
