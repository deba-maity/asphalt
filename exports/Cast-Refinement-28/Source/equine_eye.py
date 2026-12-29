"""A horizontal pupil with articulated lids, fit to each ungulate's orbit."""
import numpy as np
from math import pi
from atelier import Metalwork, norm, tint


def eyes(m,head,breed,*,socket=None,scale=1.,label='Equine eyes',animation=None):
    eye=Metalwork(m)
    mane=m.material('Velvet lid',tint({'Royal':'41251b','Ivory':'483937','Bronze':'201b20'}[breed]),.012,.691)
    fold=m.material('Lid groove',tint('211819'),.014,.651)
    ink=m.material('Lash',tint('170f13'),.014,.483)
    limbus=m.material('Deep limbus',tint('1a1015'),.043,.191)
    black=m.material('Horizontal pupil',tint('07060b'),.013,.172)
    colour=m.material('Horse amber',[1.,1.,1.],.023,.269)
    ref=m.material('Upper cornea',tint('fff6e8'),.087,.15)
    base=tint('745036' if breed!='Bronze' else '98612d')
    dyed=[]
    moving=[]
    for d in (-1.,1.):
        corner=np.array([.165*d,.699,.937])
        outward=norm(np.array([.893*d,.0,.45]))
        side=norm(np.array([.45*d,.0,-.893]))
        up=np.array([0.,1.,0.])
        if socket:
            corner,side,up,outward=socket(d)
        def place(x,y,h):
            return corner+.001*(np.asarray(x)[...,None]*side+np.asarray(y)[...,None]*up+
                                np.asarray(h)[...,None]*outward)
        def dome(x,y):
            return 12.83-.00575*x*x-.0111*y*y+.064*x
        def normals(p,ring=False):
            u=np.gradient(p,axis=0)
            v=np.roll(p,-1,axis=1)-np.roll(p,1,axis=1) if ring else np.gradient(p,axis=1)
            n=norm(np.cross(u,v))
            return n*(-1. if n.mean((0,1))@outward<0 else 1.)
        a=np.arange(88)[None,:]*2.*pi/88.
        for mat in (black,colour,limbus):
            t=np.linspace(.0,1.,11)[:,None]
            # Pupil, iris and limbus occupy the same curved surface.
            if mat==black:
                x=t*13.7*np.cos(a)
                y=t*7.33*np.sin(a)
            elif mat==colour:
                x=(13.69+(7.51 if socket else 4.71)*t)*np.cos(a)
                y=(7.32+9.73*t)*np.sin(a)
                intensity=(.23+.91*np.sin(pi*t)**.548)*(1.-.197*np.sin(a))
                fiber=.972+.11*np.sin(63.*a+2.76*t)+.099*np.sin(31.*a-.67*t)
                dyed.append((base*(fiber*intensity)[...,None]).reshape(-1,3))
            else:
                x=((21.19+18.2*t) if socket else (18.39+21.*t))*np.cos(a)
                y=(17.04+2.76*t)*np.sin(a)
            x-=4.33
            y+=1.81
            retreat=.092*np.maximum(abs(y)-8.6,.0)**2+.079*np.maximum(abs(x)-28.,.0)**2
            v=place(x,y,dome(x,y)-retreat)
            eye.grid(mat,v,normals(v,True))
        for x,y,r in ((-10.,7.3,.00274),(-6.,9.3,.00114),(6.,-4.8,.00068)):
            eye.oval(ref,place(x,y,dome(x,y)-r*309.),r*scale,15,9)
        def record(a,b):
            for mat in a.geometry:
                def gather(g):
                    v,n,faces=zip(*g.geometry[mat])
                    offsets=np.cumsum([0]+[len(x) for x in v[:-1]])
                    return np.vstack(v),np.vstack(n),np.vstack([f+j for f,j in zip(faces,offsets)])
                p,n,f=gather(a)
                v,axes,_=gather(b)
                pr=m.primitive(p,n,f,mat)
                pr['targets']=[dict(POSITION=m.put(v-p),NORMAL=m.put(axes-n))]
                moving.append(pr)
        states=[]
        for closed in (False,True):
            g=Metalwork(m)
            for sign in (1.,-1.):
                def lid(x,u,extra=.0):
                    width=39.+18.*u
                    fringe=sign*(15.7 if sign>0 else 11.8) if not closed else -2.91-1.02*sign
                    f=np.cos(x)
                    height=sign*(39. if sign>0 else 32.)
                    y=f*(fringe+(height-fringe)*u)+3.74*np.sin(x)
                    h=width*np.sin(x)
                    rise=(.623+.727*np.sin(4.*pi*u))*(1.-u)*f
                    z=dome(h,y)+rise+2.1+extra+closed*4.1*(1.-u)*f
                    z-=(16.3 if socket else 10.)*u*u+1.4*sign*u
                    return place(h,y,z)
                for mat,lo,hi,dh in ((mane,.038,1.,.0),(ink,.0,.046,.121),(fold,.415,.446,.088)):
                    x,u=np.meshgrid(np.linspace(-1.559,1.559,51),np.linspace(lo,hi,19 if mat==mane else 3))
                    pos=lid(x,u,dh)
                    n=normals(pos)
                    v=np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
                    w=v+x.shape[1]
                    f=np.stack([v,v+1,w,v+1,w+1,w],-1).reshape(-1,3)
                    p=pos.reshape(-1,3)
                    if np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]]).mean(0)@outward<0:f=f[:,::-1]
                    g.geometry[mat].append((p,n.reshape(-1,3),f))
                if sign<0:continue
                for i,u in enumerate(np.linspace(-1.07,1.12,29)):
                    v=lid(u,.049)
                    a=.009+.0029*np.sin(i*2.43)+.00247*np.cos(u)
                    ray=outward-.51*closed*up+.35*side
                    g.wire(ink,[v,v+.37*a*ray,v+a*(ray+.412*up)],np.array([.00081,.0006,.0001])*scale,5)
            states.append(g)
        record(*states)
    idx=eye.finish(head,label)
    pr=m.j['meshes'][m.j['nodes'][idx]['mesh']]['primitives']
    next(p for p in pr if p['material']==colour)['attributes']['COLOR_0']=m.put(np.vstack(dyed))
    idx=m.node('Blink and lashes',moving,head)
    mesh=m.j['meshes'][m.j['nodes'][idx]['mesh']]
    mesh.update(weights=[.0],extras={'targetNames':['Blink']})
    if animation:
        animation(m,idx)
        return
    times,values=[.0],[.0]
    for t in {'Ivory':(1.34,3.78),'Royal':(1.76,3.94),'Bronze':(1.53,3.27,3.72)}[breed]:
        times.extend(t+np.array([-.144,-.078,-.024,.0,.031,.083,.14,.229]))
        values.extend([.0,.34,.88,1.,.927,.481,.131,.0])
    m.track(idx,'weights',times+[5.2],values+[0.])
