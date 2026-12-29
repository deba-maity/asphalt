"""Contoured saddle pads and hand-worked borders for the two ridden horses."""
import numpy as np
from math import pi
from atelier import Metalwork,tint,norm

# Cross sections over the haunch and the hollow behind the withers.
# Distance from (0,1.204,z) at 0.236 radian intervals, in millimetres.
RADII=np.array([
    [397,390,376,368,366,366,359,343,321,303],
    [410,403,390,383,381,382,375,359,339,319],
    [410,403,391,385,387,390,384,366,345,323],
    [401,395,383,379,382,384,378,360,340,319],
    [384,378,369,362,362,364,360,348,332,316],
    [367,360,350,343,345,349,350,344,337,330],
    [350,346,336,334,340,352,360,361,357,352],
    [341,337,331,331,341,359,374,381,381,379],
    [336,333,328,331,343,362,384,395,398,399],
    [341,337,332,333,343,367,386,402,409,413],
    [349,345,338,340,351,369,388,404,412,419],
    [366,361,352,348,355,370,391,402,410,418],
])*.001


def radius(angle,z):
    def interpolate(x,limit):
        i=np.clip(np.floor(x).astype(int),0,limit-2)
        return i,x-i
    i,v=interpolate(abs(angle)/.236,RADII.shape[1])
    j,u=interpolate((z+.8)/.08,RADII.shape[0])
    def plane(k):
        return RADII[k,i]*(1-v)+RADII[k,i+1]*v
    return plane(j)*(1-u)+plane(j+1)*u


def panel(g,mat,v):
    rows,cols=v.shape[:2]
    n=norm(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
    i=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()
    f=np.stack([i,i+1,i+cols,i+1,i+1+cols,i+cols],axis=1).reshape(-1,3)
    flip=n[rows//2,cols//2,1]<0
    g.geometry[mat].append((v.reshape(-1,3),n.reshape(-1,3)*(-1 if flip else 1),f if flip else f[:,::-1]))


def saddle(m,r,mats):
    if r['gear']=='Ivory':
        return
    dark=r['gear']=='Bronze'
    antique,gold,light,ruby,_,_=mats
    field=m.material('Dyed wool',tint('561329' if dark else '07545a'),.031,.719)
    silk=m.material('Brocaded border',tint('301b29' if dark else '11313f'),.181,.431)
    seat=m.material('Oiled saddle leather',tint('261a23' if dark else '663426'),.083,.432)
    foil=m.material('Chased edging',tint('b27240' if dark else 'eeac53'),.64,.321)
    g=Metalwork(m)

    # Extend both skirts with a different silhouette at the trailing edge.
    def surface(x,y,extra=.0):
        x,y=np.broadcast_arrays(x,y)
        hem=.061*np.cos(6.*pi*x) if dark else .024*np.cos(10.*pi*x)
        span=1.878+hem-.341*x**6
        a=y*span
        z=-.738+.796*x+.057*y**4*(1.-2.*x)
        dist=radius(a,z)+.014+.005*np.sin(13*pi*x+2.*y*y)*y**6+extra
        return np.stack([dist*np.sin(a),1.204+dist*np.cos(a),z],-1)

    x=np.linspace(0.,1.,97)
    y=np.linspace(-1.,1.,113)
    panel(g,field,surface(*np.meshgrid(x,y)))
    for a,b in ((.0,.047),(.95,1.)):
        panel(g,silk,surface(*np.meshgrid(np.linspace(a,b,7),y),.002))
        for u in (a,b):
            g.wire(foil,surface(u,y,.005),.0042)
    for d in (-1.,1.):
        for u,w,thick in ((1.,antique,.009),(.986,light,.0021),(.953,gold,.0037),(.916,foil,.0036)):
            g.wire(w,surface(x,d*u,.004),thick)
        panel(g,silk,surface(*np.meshgrid(x,np.linspace(d*.917,d,11)),.0023))
        for i in range(6):
            theta=np.linspace(0.,2.*pi,49)
            u=.101+.156*i
            t=.052+.018*np.cos((4 if dark else 8)*theta)
            g.wire(foil,surface(u+t*np.cos(theta),d*(.823+t*np.sin(theta)),.004),.0032,6)
            g.oval(gold,surface(u,d*.823,.004),[.008,.018,.017])
            g.oval(ruby,surface(u,d*.823,.011),.01)
        for u in x[3::5]:
            v=surface(u,d,.002)
            g.oval(foil,v+[.0,-.013,.0],[.007,.014,.008],9,6)
            g.oval(light,v+[.0,-.029,.0],.0064,8,5)

        # Solar rosette for Kosala and a pointed flame for Lanka.
        for h in (.0,.035):
            a=np.linspace(0.,2.*pi,129)
            q=.174-h+.026*np.cos((5 if dark else 12)*a)
            g.wire(foil,surface(.503+q*np.sin(a),d*(.543+q*np.cos(a)),.005),.005)
        for a in np.arange(10)*pi/5:
            p=np.linspace(.02,.104,12)
            g.wire(gold,surface(.503+p*np.sin(a),d*(.543+p*np.cos(a)),.007),.003+.004*np.sin(np.linspace(0.,pi,12)))
        g.oval(foil,surface(.503,d*.543,.011),[.017,.036,.036])
        g.oval(ruby,surface(.503,d*.543,.024),[.012,.025,.025])

    def pad(t,u):
        z=-.546+.591*t
        a=u*(.55-.19*np.sin(pi*t))
        h=.052+.071*np.exp(-((t-.024)/.104)**2)+.04*np.exp(-((t-.944)/.124)**2)
        v=radius(a,z)+.019+(h-.019)*(1.-.821*u*u)
        return np.stack([v*np.sin(a),1.204+v*np.cos(a),z],-1)
    v=pad(*np.meshgrid(x,y))
    panel(g,seat,v)
    for line in (v[0],v[-1],v[:,0],v[:,-1]):
        g.wire(seat,line,.011,10)
        g.wire(foil,line+[0,.009,0],.0026,6)
    for i in (0,-1):
        line=v[:,i]
        z=line[:,2]
        d=line-[0,1.204,0]
        d[:,2]=0.
        inset=norm(d)
        a=np.arctan2(d[:,0],d[:,1])
        h=np.linalg.norm(d,axis=1)-radius(a,z)
        for j in np.linspace(.12,1.,9):
            g.wire(seat,line-(h-.014)[:,None]*inset*j,.009,9)
        g.wire(foil,line-(h-.026)[:,None]*inset,.0044,8)
    g.finish(m.base,'Embroidered saddlecloth and seat')


def guard(m,head,mats,face):
    """Embossed nosepiece follows the frontal rings of the skull."""
    g=Metalwork(m)
    shell=m.material('Blackened bronze',tint('693629'),.69,.354)
    enamel=m.material('Garnet enamel',tint('92132a'),.2,.202)
    rim,gold,light,*_=mats
    skull=face[:2009].reshape(49,41,3)
    def shape(x,y,h=.0):
        x,y=np.broadcast_arrays(x,y)
        b=y*12.7+12.64
        w=1.97+1.81*np.exp(-((y-.186)/.217)**2)+.841*np.exp(-((y-.86)/.09)**2)
        a=10.+w*x
        i,j=a.astype(int),b.astype(int)
        u,v=(a-i)[...,None],(b-j)[...,None]
        def row(k):return skull[k,i]*(1.-u)+skull[k,i+1]*u
        relief=.011+.005*(1.-x**2)+h
        return (1.-v)*row(j)+v*row(j+1)+relief[...,None]*[0.,.652,.759]
    x=np.linspace(-1.,1.,37)
    y=np.linspace(0.,1.,63)
    panel(g,shell,shape(*np.meshgrid(x,y)))
    for d in (-1,1):
        g.wire(gold,shape(d,y,.001),.0043,8)
        g.wire(rim,shape(.868*d,y,.002),.0026,7)
        g.wire(gold,shape(d*(.132+.531*np.sin(pi*y)**2),y,.003),.0024,6)
        for i in range(6):
            g.oval(light,shape(.728*d,.111+.149*i,.003),.0031,8,6)
    for h in (0.,1.):g.wire(gold,shape(x,h,.0),.004,8)
    for y,r in ((.287,.025),(.68,.018)):
        g.oval(gold,shape(.0,y,.0),r)
        g.oval(enamel,shape(.0,y,r*.57),r*.719,16,11)
    g.finish(head,'Garnet and bronze nosepiece')
