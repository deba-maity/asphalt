"""Continuous coat, anatomical legs and split hooves on the original deer skeleton."""
from math import pi
import numpy as np
from atelier import Metalwork, norm, tint
from locks import sample
from natural import surface
from refine import joint_data


def step(x,a,b):
    u=np.clip((x-a)/(b-a),0.,1.)
    return u*u*(3.-2.*u)


def mix(a,b,t):
    return a+np.asarray(t)[...,None]*(b-a)


# Dorsal y,z, ventral y,z, half breadth. The cross sections curve up
# through the withers so that the neck and chest share vertices.
BODY=np.array([
    [.889,-.738,.885,-.738,.003],
    [.995,-.726,.781,-.724,.093],
    [1.061,-.683,.744,-.659,.158],
    [1.105,-.588,.711,-.562,.197],
    [1.114,-.46,.684,-.446,.207],
    [1.104,-.33,.711,-.341,.198],
    [1.093,-.19,.726,-.228,.188],
    [1.096,-.063,.692,-.076,.197],
    [1.106,.054,.654,.05,.208],
    [1.119,.121,.631,.179,.213],
    [1.144,.181,.634,.279,.205],
    [1.196,.229,.673,.369,.189],
    [1.259,.274,.747,.436,.161],
    [1.333,.329,.849,.478,.133],
    [1.418,.39,1.004,.505,.108],
    [1.496,.454,1.17,.529,.089],
    [1.555,.515,1.301,.591,.078],
    [1.562,.557,1.409,.632,.064],
    [1.529,.593,1.507,.623,.016],
    [1.512,.612,1.509,.617,.001],
])


def colours(key):
    field,back,light={
        'Stag':('934524','522612','f3d7a5'),
        'Doe':('b96737','773a20','ffdfa6'),
        'Fawn':('c97842','854125','ffebbf'),
        'Maricha':('e79526','a75613','fff2b8'),
    }[key]
    return tint(field),tint(back),tint(light)


def weight(m,amounts):
    w=np.stack(amounts,axis=1)
    j=np.argsort(-w,axis=1)[:,:4]
    w=np.take_along_axis(w,j,axis=1)
    w/=np.maximum(.0001,w.sum(1,keepdims=True))
    return {'JOINTS_0':joint_data(m,j),'WEIGHTS_0':m.put(w)}


def addskin(m,mat,p,normal,col,uv,weights):
    g=Metalwork(m)
    g.grid(mat,p,normal)
    v,n,f=g.geometry[mat][0]
    pr=m.primitive(v,n,f,mat,col.reshape(-1,3))
    pr['attributes'].update(TEXCOORD_0=m.put(uv.reshape(-1,2)),**weights)
    m.j['meshes'][0]['primitives'].append(pr)


def remap(p,frame):
    q=p.reshape(-1,3).copy()
    q[:,2]=np.where(q[:,2]<.109,(q[:,2]-.109)/1.213+.109,q[:,2])
    return frame(q).reshape(p.shape)


def pelt(m,r,frame):
    key=r['name']
    gold=key=='Maricha'
    calf=key=='Fawn'
    width=148
    u=np.linspace(.0,1.,235)
    a=2.*pi*np.arange(width)[None,:]/width
    dy,dz,by,bz,b=np.moveaxis(sample(BODY,u),1,0)[:,:,None]
    upper=.5+.5*np.cos(a)
    lift=step(u[:,None],.654,.848)
    z=bz+(dz-bz)*upper
    y=by+(dy-by)*upper
    # Keep the shoulder blade broad, then turn into the narrow brisket.
    x=b*np.sin(a)*(1.-.113*lift*np.cos(a))
    if key=='Stag':x*=1.+.076*lift
    if calf:x*=1.+.061*lift
    chest=np.exp(-((u[:,None]-.56)/.08)**2)
    x*=1.-.176*chest*(1.-upper)**2
    p=remap(np.stack([x,y,z],axis=-1),frame)
    n=surface(p,p-p.mean(1,keepdims=True))
    field,back,light=colours(key)
    # Rows of flecks follow the flanks. Use independent placement on both
    # sides and keep the markings in the mesh as the spine twists.
    a=np.broadcast_to(np.arctan2(np.sin(a),np.cos(a)),x.shape)
    s=np.broadcast_to(u[:,None],x.shape)
    spinal=step(abs(a),.41,.07)
    line=.045*np.cos(24.*z)+.017*np.sin(51.*z)
    color=mix(field,back,np.clip(.61*spinal+.131*np.sin(6.*a+17.*s)+.134*lift,.0,1.))
    buff=step(upper,.24+line,.054+.5*line)
    throat=step(s,.578,.794)*step(upper,.351,.09)
    if key=='Stag':
        color=mix(color,tint('43251b'),.73*step(s,.537,.812))
        throat*=.59
    color=mix(color,light,np.maximum(buff*(.721-.456*lift),throat*.857))
    rng=np.random.default_rng(r['var'])
    spot=np.zeros_like(z)
    for side in (-1.,1.):
        for j in range(7):
            count=(15,14,13,12,11,11,13)[j]
            for i in range(count):
                t=(i+.55+.45*(j%2)+rng.uniform(-.22,.22))/count
                c=.075+t*.51
                h=.287+.293*j+.128*np.sin(11.*t+j*.7)+rng.uniform(-.104,.104)
                k=rng.uniform(.0053,.0084)*(.91 if j in (0,6) else 1.)
                major=1.214 if calf or gold else 1.
                v=(s-c)/(k*major)
                w=(side*a-h)/(k*10.8*major)
                d=np.sqrt(v*v+w*w)
                spot=np.maximum(spot,step(d,1.28,.44))
    color=mix(color,light,spot*(.85 if gold or calf else .76))
    color*=.81 if gold else .86
    uv=np.stack([s*2.13,a*.184],-1)
    # Wither and neck weights follow the bend on the inside and outside.
    t=s.ravel()
    mid=step(t,.378,.578)
    neck=step(t,.642,.88)
    poll=step(t,.849,.995)*.69
    mat=m.material('Chital | coat',[1.]*3,.139 if gold else .0,.622)
    addskin(m,mat,p,n,color,uv,weight(m,[1.-mid,mid-neck,neck-poll,poll]))


# x, height, depth, half breadth, sagittal radius. Rings are horizontal
# at the roots and tips and turn a little at the stifle and hock.
FORE=np.array([
    [.088,1.017,.268,.011,.012],
    [.108,.938,.258,.043,.062],
    [.115,.854,.252,.064,.095],
    [.119,.797,.249,.067,.096],
    [.124,.724,.243,.063,.085],
    [.129,.658,.215,.048,.061],
    [.132,.611,.204,.043,.048],
    [.133,.544,.219,.036,.043],
    [.133,.462,.238,.026,.033],
    [.133,.386,.245,.026,.031],
    [.133,.346,.249,.029,.031],
    [.133,.297,.256,.021,.025],
    [.133,.211,.261,.017,.02],
    [.133,.159,.266,.023,.027],
    [.133,.126,.27,.024,.027],
    [.134,.091,.287,.017,.02],
    [.135,.062,.303,.021,.026],
    [.135,.044,.309,.025,.026],
    [.135,.029,.311,.011,.015],
])
HIND=np.array([
    [.077,1.03,-.48,.021,.037],
    [.099,.957,-.466,.067,.113],
    [.121,.875,-.45,.078,.146],
    [.132,.801,-.415,.079,.157],
    [.141,.749,-.388,.074,.157],
    [.144,.666,-.335,.057,.138],
    [.144,.616,-.31,.051,.105],
    [.145,.552,-.37,.044,.099],
    [.143,.503,-.451,.037,.089],
    [.142,.455,-.524,.03,.067],
    [.141,.407,-.571,.03,.047],
    [.14,.379,-.574,.032,.041],
    [.14,.334,-.556,.024,.032],
    [.14,.26,-.527,.02,.025],
    [.139,.161,-.495,.019,.024],
    [.139,.106,-.478,.024,.028],
    [.139,.08,-.463,.022,.031],
    [.139,.055,-.439,.019,.032],
    [.139,.036,-.421,.023,.034],
    [.139,.025,-.413,.015,.02],
])


def leg(m,r,frame,side,rear,mat,horn):
    key=r['name']
    field,back,light=colours(key)
    profiles=HIND if rear else FORE
    joint=(12 if rear else 8)+(11 if side<0 else 0)
    angle=2.*pi*np.arange(42)/42.
    t=np.linspace(0.,1.,123)
    x,y,z,rx,rz=sample(profiles,t).T[:,:,None]
    factor={'Fawn':1.086,'Stag':1.056,'Doe':.959,'Maricha':1.}[key]
    k=rx*factor*np.cos(angle)
    h=rz*factor*np.sin(angle)
    x=side*x+k
    p=remap(np.stack([x,y+0.*k,z+h],-1),frame)
    n=surface(p,p-p.mean(1,keepdims=True))
    # Let the joints carry the deep part of the thigh. Fade the shoulder
    # into the body to avoid a rotating ball at the attachment.
    y=np.broadcast_to(y,x.shape)
    turn=[(.97,.746),(.71,.54),(.457,.347),(.174,.079),(.059,.025)] if rear else [
        (.956,.719),(.703,.505),(.215,.104),(.078,.035)]
    a=[np.ones(y.size)]+[step(y.ravel(),*q)for q in turn]+[np.zeros(y.size)]
    w=[a[0]-a[1]]+[np.zeros(y.size)]*(joint-1)
    w.extend(a[i]-a[i+1] for i in range(1,len(a)-1))
    # Body and thigh share the same local coat, fading to cream at the cannon.
    lower=mix(field,light,.392+.173*np.sin(angle)[None,:])
    col=mix(lower,field,step(y,.22,.712))
    stripe=step(y,.162,.426)*step(y,.79,.521)*step(side*k,.002,.026)
    col=mix(col,back,.593*stripe)
    col=mix(col,back,.418*step(y,.191,.056))
    col=mix(col,light,step(side*k,-.002,-.059)*.31)
    uv=np.stack([y,np.broadcast_to(angle*.042,y.shape)],-1)
    addskin(m,mat,p,n,col*(.81 if key=='Maricha' else .86),uv,weight(m,w))
    # Paired claws. The ground face is flat and the pastern sinks between
    # the rounded upper walls. Use the last joint on each chain.
    end=joint+len(turn)-1
    g=Metalwork(m)
    base=profiles[-2,[0,2]]*[side,1.]
    for d in (-1.,1.):
        rings=np.array([[0.,.015,.014,.0001,.0001],[0.,.015,.014,.009,.018],[0.,.017,.014,.016,.037],
                        [.007,.017,.016,.016,.038],[.018,.016,.012,.017,.037],
                        [.035,.014,.005,.015,.029],[.046,.011,-.003,.012,.022],
                        [.049,.008,-.007,.008,.003],[.049,.008,-.007,.0001,.0001]])
        if rear:rings[:,0]*=.848
        u,dx,dz,rx,rz=rings.T[:,:,None]
        theta=2.*pi*np.arange(31)/31.
        x=base[0]+d*(dx+rx*np.cos(theta))
        z=base[1]+dz+rz*np.sin(theta)
        hoof=remap(np.stack([x,u+0.*x,z],axis=-1),frame)
        orient=hoof-hoof.mean(1,keepdims=True)
        orient[0,:,1]=-.023
        orient[-1,:,1]=.016
        g.grid(horn,hoof,surface(hoof,orient))
    from refine import mount
    mount(m,g,end)


def feet(m,r,frame):
    mat=m.material('Chital | leg',[1.]*3,.0,.661)
    horn=m.material('Split deer hoof',tint('604027' if r['name']=='Maricha' else '402e27'),.034,.487)
    for d in (-1,1):
        leg(m,r,frame,d,False,mat,horn)
        leg(m,r,frame,d,True,mat,horn)


def ears(m,r,frame):
    key=r['name']
    from refine import mount
    field,back,light=colours(key)
    mat=m.material("Fine pinna",[1.]*3,.0,.759)
    fringe=m.material('Ear down',tint('c69866' if key=='Maricha' else '956d48'),.013,.724)
    shade=m.material('Ear edge',tint('77432a' if key=='Maricha' else '522d20'),.0,.791)
    rng=np.random.default_rng(r['var']+811)
    length,rise,breadth={
        'Stag':(.164,.114,.043),'Fawn':(.145,.134,.049),
        'Maricha':(.159,.141,.043),'Doe':(.173,.116,.048),
    }[key]
    for d,joint in [(1.,6),(-1.,17)]:
        def at(t,a):
            u=np.sin(pi*t)**.632
            v=np.cos(a)
            h=np.sin(a)
            cross=u*v
            x=d*(.071+(length+d*.004)*t-.0231*cross)
            y=1.564+(rise+.0084*d)*t+.009*u+cross*breadth
            z=.569-.045*t+u*(.029+.029*v*v+.009*h)
            z+=d*.009*np.sin(4.*t)
            return np.stack([x,y,z],-1)
        t=np.linspace(.0001,.9999,72)[:,None]
        a=np.arange(54)*pi/27.
        p=at(t,a)
        v=frame(p.reshape(-1,3)).reshape(p.shape)
        dirn=frame((p+[0.,.0,.008]).reshape(-1,3)).reshape(v.shape)-v
        n=surface(v,dirn*np.sin(a)[None,:,None])
        rim=step(abs(np.cos(a)),.658,.998)
        side=mix(field,back,.37+.57*t)
        inner=mix(tint('6a372a'),tint('a35e49'),np.sin(pi*t)*.763)
        col=mix(side,inner,step(np.sin(a),-.01,.201))
        col=mix(col,light,rim*.479*step(t,.997,.56))
        col=mix(col,back,.76*step(t,.772,.98))
        col*=rng.uniform(.838,1.083,v.shape[:2])[...,None]
        g=Metalwork(m)
        g.grid(mat,v,n)
        pos,nrm,tri=g.geometry[mat][0]
        pr=m.primitive(pos,nrm,tri,mat,col.reshape(-1,3))
        pr['attributes'].update(**weight(m,[np.zeros(len(pos)) for _ in range(joint)]+[np.ones(len(pos))]))
        m.j['meshes'][0]['primitives'].append(pr)
        g=Metalwork(m)
        for edge in (-1.,1.):
            for k in range(121):
                b=rng.uniform(.048,.901)
                c=rng.uniform(.104,.902)
                width=rng.uniform(.022,.101)
                u=np.linspace(.0,1.,5)
                p=at(b+u*width,(c+.609*u)*edge+(pi if edge<0 else .0))
                p[:,2]+=.00287*np.sin(u*1.9)
                g.wire(fringe if k%4 else shade,frame(p),[.000633,.000553,.00038,.000216,.00004],4)
        mount(m,g,joint)


def brush(m,r,frame):
    """White underside and a narrow dark guard on the moving tail."""
    field,back,light=colours(r['name'])
    shade=m.material('Chital | coat',[1.]*3,.0,.641)
    t=np.linspace(.0,1.,46)[:,None]
    a=np.arange(34)*pi/17.
    y=.976-.204*t+.081*np.sin(t*pi)
    z=-.649-.225*t-.034*np.sin(t*pi)
    v=np.stack([y,z],-1)
    tng=norm(np.gradient(v,axis=0))
    rx=.047*np.sin(pi*t)**.676+.0003
    rz=.034*np.sin(pi*t)**.574+.0003
    x=rx*np.cos(a)
    v=np.stack([x,y+rz*np.sin(a)*tng[...,1],z-rz*np.sin(a)*tng[...,0]],-1)
    p=remap(v,frame)
    n=surface(p,p-p.mean(1,keepdims=True))
    color=mix(field,back,step(t,.2,.91)*step(-np.sin(a),-.16,.944))
    color=mix(color,light,step(np.sin(a),-.41,.235))
    color=mix(color,light,step(t,.827,1.))
    uv=np.stack(np.broadcast_arrays(t*.27,a*.05),-1)
    w=np.zeros(x.size)
    addskin(m,shade,p,n,color,uv,weight(m,[w]*5+[1.+w]))
