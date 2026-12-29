"""Low brow shields, round iris, nasal pits and the paired labial rows."""
from math import pi
import numpy as np
from natural import norm, tint, surface
from atelier import Metalwork
from locks import sample


def head(m,parent,coat,jaw,shield):
    g=Metalwork(m)
    black=m.material('Pupil',tint('070a0c'),.019,.181)
    ink=m.material('Labial seam',tint('221815'),.0,.543)
    brown=m.material('Eye stripe',tint('1e2116'),.071,.44)
    rim=m.material('Orbital scales',tint('343921'),.061,.463)
    pale=m.material('Lower lip',tint('866339'),.017,.517)
    ochre=m.material('Amber',[1.,1.,1.],.26,.214)
    glint=m.material('Cornea',tint('fffcf2'),.067,.112)
    # Keep the lip line as a stationary z section through the changing
    # profile. The end of the nose is blunt, with a short overbite.
    shape=np.array([[.0,-.092,.005,.011],[-.004,-.068,.067,.047],
                    [.002,-.021,.097,.064],[.004,.031,.106,.063],
                    [.004,.076,.101,.06],[.0,.116,.083,.054],
                    [-.004,.151,.071,.049],[-.011,.186,.055,.041],
                    [-.014,.211,.038,.031],[-.017,.222,.019,.019],
                    [-.021,.225,.001,.002]])
    t=np.linspace(.0,1.,105)
    y,z,rx,ry=sample(shape,t).T[:,:,None]
    a=np.arange(98)*2*pi/98.
    x=rx*np.cos(a)
    y=y+ry*np.sin(a)
    y-=np.maximum(.0,y-.022)*.204
    y+=np.maximum(.0,-.021-y)*.588
    z=z+.0*x
    # Socket and outer ring are carved into the temple.
    u=np.hypot((z-.127)/.027,(y-.009)/.023)
    x+=np.sign(x)*(.0037*np.exp(-((u-1.)/.346)**2)-.0093*np.exp(-(u/.79)**2))
    v=np.hypot((z-.193)/.011,(y-.002)/.008)
    x+=np.sign(x)*(.0015*np.exp(-((v-1.)/.381)**2)-.0055*np.exp(-(v/.77)**2))
    y+=.0032*np.exp(-((z-.118)/.053)**2)*np.exp(-((abs(x)-.06)/.012)**2)
    p=np.stack([x,y,z],-1)
    shield(m,parent,'Supraocular scales',coat,p,p-p.mean(1,keepdims=True),21,13)
    section=np.array([[-.026,-.054,.011,.011],[-.031,-.027,.067,.031],
                      [-.034,.015,.093,.034],[-.037,.072,.094,.028],
                      [-.038,.134,.074,.024],[-.038,.187,.048,.019],
                      [-.037,.208,.034,.014],[-.033,.219,.003,.004]])
    y,z,rx,ry=sample(section,np.linspace(.0,1.,61)).T[:,:,None]
    p=np.stack([rx*np.cos(a),y+ry*np.sin(a),z+.0*a],-1)
    shield(m,parent,'Mandible',jaw,p,p-p.mean(1,keepdims=True),19,11)
    colour=[]
    for s in (-1.,1.):
        origin=np.array([s*.0728,.009,.127])
        axis=norm(np.array([s*.886,.08,.451]))
        across=norm(np.array([-.451*s,.0,.886]))
        up=norm(s*np.cross(across,axis))
        a=np.arange(109)*2*pi/109.
        def dome(r):
            return .0113-.00966*(r/.019)**2
        def at(r,u,h):
            return origin+np.cos(u)[...,None]*r*across+np.sin(u)[...,None]*r*up+h*axis
        for mat,lo,hi in ((black,.00004,.0098),(ochre,.00979,.0166),(brown,.01659,.023)):
            r=np.linspace(lo,hi,19)[:,None,None]
            pos=at(r,a,dome(r))
            g.grid(mat,pos,surface(pos,pos-origin+.015*axis))
            if mat==ochre:
                w=(r-lo)/(hi-lo)
                fibers=.821+.194*np.sin(71.*a[None,:,None]+w*.442)+.172*np.cos(29.*a[None,:,None]+w)
                base=tint('a77834')*fibers*(.519+.787*np.sin(pi*w)**.611)
                base*=.872-.243*np.sin(a[None,:,None])
                colour.append(base.reshape(-1,3))
        for rad,u,size in ((.009,1.026,.0027),(.012,.721,.0011),(.013,4.397,.00061)):
            g.oval(glint,at(rad,u,dome(rad)-size*.251),size,14,10)
        a=np.linspace(.0,2*pi,66)
        ring=at(.0212,a,.0004)
        g.wire(rim,ring,.00214+.00076*np.sin(a),9)
        # Recessed nostril and labial seam.
        g.oval(ink,[s*.0404,.002,.193],[.0059,.0053,.0083],23,13)
        path=sample(np.array([[.084*s,-.026,.013],[.094*s,-.023,.057],
                       [.084*s,-.023,.094],[.069*s,-.026,.142],
                       [.054*s,-.029,.176],[.04*s,-.03,.202],
                       [.022*s,-.031,.217],[.0,-.032,.223]]),np.linspace(0.,1.,103))
        g.wire(ink,path,.00267-.00057*np.cos(2.*pi*np.linspace(.0,1.,len(path))),9)
        u=np.linspace(.0,1.,82)
        lower=path[9:91].copy()
        lower[:,1]-=.0032
        lower[:,0]-=s*(.0029+.0071*(2.*u-1.)**6)
        g.wire(pale,lower,.0034*np.sin(pi*u)**.481+.00004,9)
        for j in range(7):
            point=path[27+8*j]+[s*.0006,-.0033,.0]
            g.oval(ink,point,.0016+.00021*np.cos(j),9,7)
    index=g.finish(parent,'Cornea, pits and lip')
    parts=m.j['meshes'][m.j['nodes'][index]['mesh']]['primitives']
    next(t for t in parts if t['material']==ochre)['attributes']['COLOR_0']=m.put(np.clip(np.vstack(colour),.0,1.))
