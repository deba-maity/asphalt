"""Profile-specific crests and embossed shield faces for the field armour."""
from math import sin, cos, pi

import numpy as np
from armour import arc, badge
from couture import open_sheet
from action import norm
from locks import sample


def socket(g,points,bone,mats):
    """Spin a flared ferrule around the first part of the horn spline."""
    old,gold,shine,stone,_,_=mats
    path=np.asarray(points,float)
    u=np.linspace(0.,1.,51)
    radii=np.interp(u,[0.,1/3,2/3,1.],[.024,.018,.011,.00023])
    curve=sample(path,u)
    g.wire(bone,curve,radii,28)
    # Use length along the centreline. The short black horns have fewer
    # control points than the ivory ones and need a longer parameter range.
    length=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(curve,axis=0),axis=1))]
    d=np.array([0.,.003,.007,.011,.014,.018,.022,.024,.025])
    t=np.interp(d,length,u)
    r=np.interp(t,u,radii)+[.006,.006,.004,.0037,.0035,.003,.0027,.0025,-.0009]
    centre=sample(path,t)
    tangent=norm(np.gradient(centre,axis=0))
    g.wire(old,centre,r,32)
    for i in (1,4,6):
        x=norm(np.cross(tangent[i],[.0,1.,.0]))
        y=np.cross(tangent[i],x)
        theta=np.linspace(.0,2*pi,41)[:,None]
        ring=centre[i]+r[i]*(np.cos(theta)*x+np.sin(theta)*y)
        g.wire(gold,ring,.00187 if i!=4 else .00094,9)
        if i==4:
            for j,boss in enumerate(ring[:-1:5]):
                g.oval(shine if j%2 else stone,boss,.00217,9,6)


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
    if name=='Warden':
        # A hammered sun linked to the red stone on the spear socket.
        # Keep the four grip rivets in the gaps between the long rays.
        for i in range(16):
            a=i*pi/8.
            wide=i%2==0
            reach=.508 if i%4==2 else .774 if wide else .646
            def ray(v,w):
                half=(.117 if wide else .063)*(1.-v**1.32)
                turn=.076*sin(2.*pi*v) if not wide else .0
                return point(a+w*half+turn,.324+v*(reach-.324),
                             .004+(1.-abs(w))*.012*(1.-v*v))
            for side,mat in [(-1.,gold),(1.,old)]:
                open_sheet(g,mat,[[ray(v,w)for w in (0.,side)]for v in np.linspace(0.,.995,26)])
            g.wire(light,[ray(v,0.)for v in np.linspace(.0,.964,23)],.00137,6)
            if not wide:
                g.oval(gold,point(a,.708,.007),.0087,11,7)
                g.oval(stone,point(a,.708,.014),.0067,10,7)
    elif name=='RakshasaCaptain':
        # A ring of paired gilded hooks around a turquoise eye.
        for i in range(4):
            a=i*pi*.5
            for side in (-1.,1.):
                path=[point(a+side*turn,u,lift) for turn,u,lift in
                      [(.064,.34,.009),(.28,.403,.014),(.39,.546,.014),
                       (.341,.689,.011),(.148,.764,.006)]]
                arc(g,old,path,[.012,.023,.021,.011,.0004],14,32)
                arc(g,gold,[p+[0.,0.,d] for p,d in zip(path,[.011,.022,.02,.01,.0])],
                    [.001,.003,.002,.001,.00016],7,32)
            spike=point(a,.48,.01)
            g.oval(gold,spike,.018,14,9)
            g.oval(stone,spike+[0.,0.,.013],.013,14,9)
    elif token in ('lotus','petal'):
        # The two battalions have different rims and petal profiles.
        count=8 if token=='petal' else 12
        for i in range(count):
            angle=i*2.*pi/count
            def blossom(u,x):
                width=sin(pi*u)**.77*(.79+.31*u)
                return point(angle+2.97/count*width*x,.285+.483*u,
                             .005+.013*width*(1.-abs(x)))
            open_sheet(g,old if i%2==0 else plate,
                       [[blossom(u,x) for x in np.linspace(-1.,1.,7)]
                       for u in np.linspace(.001,.999,19)])
            for x in (-1.,0.,1.):
                g.wire(gold if x else light,
                       [blossom(u,x) for u in np.linspace(.007,.986,21)],
                       .00281 if x else .0014,7)
            p=point(angle,.41,.017)
            g.oval(old,p,.0091,10,6)
            g.oval(stone,p+[0.,0.,.004],.006,10,6)
    elif token=='flame':
        for j in range(8):
            t=j*pi*.25
            def flame(u,x):
                turn=.202*u-.142*sin(pi*2.*u)
                return point(t+turn+x*.143*sin(pi*u),.294+.498*u,
                             .006+.012*(1.-abs(x))*sin(pi*u))
            open_sheet(g,old,[[flame(u,x)for x in (-1.,0.,1.)]
                       for u in np.linspace(.001,.999,31)])
            for x in (-1.,0.,1.):
                g.wire(light if x else gold,
                       [flame(u,x)for u in np.linspace(.013,.97,30)],.0022)
            p=point(t+.22,.433,.014)
            arc(g,stone,[p,point(t+.309,.535,.016),point(t+.52,.679,.011)],
                [.0011,.012,.00013],10)
    elif serpent:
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
    elif name=='Sthulaksha':
        for i in range(24):
            t=i*pi/12.
            end=.767 if i%2 else .584
            arc(g,gold if i%2 else old,[point(t,.31,.001),point(t,.42,.016),
                      point(t,end,.004)],[.011,.009,.00018],9)
            if i%2==0:g.oval(stone,point(t,.676,.008),.009,10,7)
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
