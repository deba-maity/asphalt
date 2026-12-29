"""Profile-specific crests and embossed shield faces for the field armour."""
from math import sin, cos, pi

import numpy as np
from armour import arc, badge
from couture import open_sheet
from action import norm


def crest(g,name,surface,mats,plate,iron,silk,horn):
    old,gold,shine,stone,strap,thread=mats
    if name=='Narantaka':
        # A swept plume parts into two streams behind the peak.
        for i in range(31):
            u=i/30.
            s=2.*u-1.
            root=surface(s*.09,.83,.001)
            tip=np.array([.058*s,.28-.031*s*s+.016*sin(i*31),
                          -.238+.05*s*s+.016*cos(i*9)])
            path=[root,[.018*s,.262,.006],[.024*s,.314,-.032],
                  [.031*s,.354-.016*s*s,-.094],[.049*s,.324,-.181],tip]
            arc(g,iron if i%5==0 else silk,path,[.006,.007,.006,.003,.00013],7,26)
        for i in range(4):
            g.oval(old if i%2 else gold,[0,.228+.009*i,.008],
                   [.019+.002*i,.008,.031],18,9)
        for s in (-1,1):
            for i in range(3):
                p=surface(s*(1.2+.143*i),.178,.009)
                arc(g,gold,[p,p+[s*.022,.016,-.034],p+[s*.032,.023+i*.019,-.076],
                         p+[s*.027,.041+i*.027,-.114]],[.006,.018,.009,.00012],10)
        return
    if name in ('Subahu','Devantaka'):
        # The two horned helmets differ at the skull and in silhouette.
        n=5 if name=='Subahu' else 8
        for side in (-1.,1.):
            for j in range(n):
                t=side*(.152+j*.172)
                if name=='Subahu':
                    p=surface(t,.277,.003)
                    q=surface(t,.769,.0)
                    shoulder=p*.32+q*.68+[side*.005,.013,.014]
                    arc(g,iron,[p,shoulder,q+[0,.018,-.006],q+[0,.044,-.051]],
                        [.002,.012,.005,.00006],8,18)
                else:
                    for s in (-1.,1.):
                        arc(g,gold,[surface(t+s*.077*sin(pi*u),.152+.39*u,.004)
                                 for u in np.linspace(0.,1.,8)],[.0011,.0022,.0014],6)
                    g.oval(stone,surface(t,.334,.005),[.005,.009,.005],9,6)
        return
    if name=='Aksha':
        # A gold bud, narrow blue-black recesses and a row of small gems.
        for j in range(22):
            p=j*pi/11.
            for side in (-1.,1.):
                arc(g,gold,[surface(p+side*.111*sin(pi*u),.148+.211*u,.0036)
                           for u in np.linspace(0.,1.,9)],[.00112,.0022,.00086],6)
            g.oval(stone if j%2==0 else iron,surface(p,.237,.004),
                   [.0062,.0093,.0062],10,7)
            if j%2==0:
                p0=surface(p,.848,.0)
                arc(g,old,[p0,p0+[.007*sin(p),.019,.007*cos(p)],
                           [0.,.352,-.018]],[.002,.008,.0002],9)
        g.oval(stone,[0.,.346,-.018],[.009,.012,.009],14,9)
        return
    if name=='MarichaHost':
        # A single narrow brow plate between the long lateral feathers.
        for side in (-1.,1.):
            for j in range(3):
                t=side*(.112+.207*j)
                arc(g,iron,[surface(t+side*.284*u,.151+.527*u,.0038)
                           for u in np.linspace(0.,1.,9)],[.01,.006,.0002])
            for j in range(10):
                p=surface(side*(.207+.077*j),.101,.004)
                g.oval(shine,p,.00231,8,5)
        return
    for side in (-1.,1.):
        if name=='Dushana':
            # Hooked edges echo the hood and leave daylight below the tips.
            for j in range(4):
                v=j*.133
                p=surface(side*(1.16+v),.21,.0)
                q=p+[.043*side,.042+v*.046,.011]
                arc(g,old,[p,q,q+[0.,.051,-.018],q+[-.022*side,.082,-.075]],
                    [.008,.014,.006,.00021],9)
                arc(g,plate,[p,q+[0.,0.,.008],q+[0.,.049,-.009]],
                    [.002,.008,.00021],9)
        else:
            p=surface(side*1.21,.178,.002)
            arc(g,old,[p,p+[side*.024,.013,-.037],p+[side*.031,.028,-.096],
                       p+[side*.037,.025,-.154]],[.021,.015,.007,.00021],12)
            for j in range(3):
                g.oval(shine,p+[side*.013,.009,-.016*j],.0063,12,6)
            for j in range(5):
                t=.374*side
                arc(g,gold,[surface(t+side*.192*j,.209,.003),
                            surface(t+side*.154*j,.419,.013),
                            surface(side*.148*j,.842,.006)],[.002,.004,.00014],7)


def emboss(g,name,token,mats,plate,dark,leather,radius,point):
    """An inner hide layer, convex bosses and separate patterns at the rim."""
    old,gold,light,stone,strap,thread=mats
    serpent=token=='serpent'
    plume=token=='wing'
    rays=14 if token in ('sun','bull') else 10 if plume else 8 if serpent else 12
    def ring(u,h,wire,mat):
        g.wire(mat,[point(t,u,h) for t in np.linspace(-pi,pi,99)],wire,9)
    # Backing and cross straps meet the iron standoffs on the hand side.
    q=np.array([[point(t,u,-.006) for t in np.arange(72)*pi/36.]
                for u in np.linspace(.002,.994,21)])
    g.grid(leather,q,-norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
    for t in np.arange(4)*pi*.5:
        g.wire(strap,[point(t,u,-.009)for u in np.linspace(.24,.953,21)],.0061,9)
    ring(.937,-.008,.0032,old)
    for u,h,w,mat in [(.294,.003,.008,old),(.321,.004,.002,gold),
                        (.797,.003,.0027,gold),(.862,.004,.0041,old),
                        (.945,.002,.0028,old),(1.,.0,.009,dark)]:
        ring(u,h,w,mat)
    for j in range(rays*3):
        t=j*2*pi/(rays*3)
        g.oval(light if j%3==0 else old,point(t,.909,.004),.0047,8,6)
        if j%3==0:
            g.oval(stone,point(t,.909,.008),.0031,8,6)
    if serpent:
        for s in (-1.,1.):
            for u in (-.031,.0,.031):
                def braid(t):
                    a=t*4.
                    return point(t,.555+u+.167*s*sin(a),.008+.004*s*cos(a))
                g.wire(old if u else gold,[braid(t) for t in np.linspace(-pi,pi,177)],
                       .0063 if u else .003,8)
            for i in range(4):
                t=i*pi*.5+s*pi*.125
                p=point(t,.534,.008)
                g.oval(old,p,[.012,.012,.007],13,8)
                g.oval(stone,p+[0.,0.,.006],.008,11,7)
    elif plume:
        for i in range(rays):
            t=i*2*pi/rays
            def feather(u,x):
                return point(t+.18*u+x*.102*sin(pi*u),.321+.463*u,.006+.007*(1.-abs(x)))
            open_sheet(g,old,[[feather(u,x) for x in (-1.,0.,1.)]for u in np.linspace(0.,1.,25)])
            g.wire(gold,[feather(u,.0)for u in np.linspace(.011,.93,17)],.0023)
            for j in range(4):
                u=.12+.124*j
                arc(g,light,[feather(u,.0),feather(u+.069,.59),feather(u+.121,1.)],[.0014,.0008,.00024],5,9)
    else:
        for i in range(rays):
            t=i*2*pi/rays
            sign=1. if i%2 else -1.
            arc(g,old,[point(t,.317,.004),point(t+.137*sign,.56,.009),
                       point(t+.15*sign,.774,.003)],[.004,.019,.00068],9)
            g.oval(gold,point(t+.133*sign,.561,.024),.0058)
    for t in np.arange(4)*pi/2.+pi/4.:
        p=point(t,.581,.011)
        g.oval(old,p,[.021,.021,.013],17,9)
        g.oval(plate,p+[0.,0.,.009],[.016,.016,.011],16,9)
        g.oval(light,p+[0.,0.,.018],.0058)
    badge(g,mats,point(0.,0.,.007),radius*.312,token)
