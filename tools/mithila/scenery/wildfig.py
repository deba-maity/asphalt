"""A low fork for Venu, with a clear throw between its prongs.

Everything shares the rescue's local origin. The ledge ends under the
first foot mark, and only the short gold ribs rise over the upper split.
"""
from math import sin, cos, tau
from random import Random

from mesh import Part, add, tint
from palace_garden import limb, smooth, spray
from rivers import tuft
from woodland import fern, ginger

WOOD = ('765943',2)
BARK = ('826044',2)
LOW = ('62402e',2)
SAP = ('91724f',2)
FIBRE = ('c18739',3)
BAND = ('f6bf54',4)
RUST = ('ae4224',0)

# Same coordinates as the rescue platform and the centre of the cast.
FORK = (-.517,5.433,-5.812)
LEDGE = (.714,2.651,-5.84)
FOOT = (2.77,0,-6.26)


def shoot(m,leaf,rng,pt,span,angle,lift):
    """Taper to a fan, then break the outer edge with smaller shoots."""
    with m.place(pt[:3],yaw=angle),leaf.place(pt[:3],yaw=angle):
        path = [(0,0,0,pt[3]),(-.266,.37*lift,.21*span,.783*pt[3]),
                (.159,.837*lift,.621*span,.494*pt[3]),(.161,lift,span,.059)]
        limb(m,smooth(path,3),BARK,8)
        for s in [-1.,.0,1.]:
            start = path[2] if s else path[-1]
            h = lift+rng.uniform(-.457,.596)
            tip = (1.371*s,h,span+.798)
            ray = [(*start[:3],.112 if s else .076),(.68*s,.991*lift,.898*span,.057),
                   (*tip,.021)]
            limb(m,smooth(ray,2),SAP,6)
            for k in range(9):
                a = 2.3999*k+rng.uniform(-.41,.41)
                pitch = rng.uniform(-.954,.619)
                shade = .64+.273*min(1.,pt[1]*.105)+.079*sin(a)
                spray(leaf,tip,a,pitch,rng.uniform(1.44,2.44),rng.uniform(.913,1.433),
                      rng.choice([0,0,1,2]),shade)
            if s<0:
                spray(leaf,tip,-.671,-1.103,1.417,.644,5,.817)


def curtain(m,leaf,rng,p,reach):
    for i in range(4):
        x,y,z = p[:3]
        dx,dz = .077*cos(i*2.411),.091*sin(i*2.411)
        h = reach*rng.uniform(.41,1.024)
        w = .062 if i==0 else .033
        path = [(x+dx,y,z+dz,w),(x+.191+dx,y-.239*h,z-.063+dz,.81*w),
                (x-.13+dx,y-.633*h,z+.173+dz,.426*w),(x+.041+dx,y-h,z-.013+dz,.008)]
        limb(m,smooth(path,4),LOW if i%2 else SAP,6,phase=i)
        if i>1:continue
        for j,pt in enumerate(path[1:]):
            spray(leaf,pt[:3],i*2.29+j*.74,-.263,.483,.273,2,.674)


def fork(m,leaf,rng):
    # The low seat turns up at the end, behind the Venu descent line.
    ledge = [(2.766,1.167,-6.231,.584),(2.52,1.711,-6.046,.491),
             (2.13,2.013,-5.986,.359),(1.6,2.203,-5.912,.331),
             (1.217,2.388,-5.843,.263),(LEDGE[0],LEDGE[1]-.214,LEDGE[2],.217),
             (.288,2.463,-5.84,.189),(.027,2.787,-5.911,.144),(-.077,3.077,-5.99,.053)]
    limb(m,smooth(ledge,4),BARK,23,ridges=.066,phase=.677)
    p = add(FORK,(1.267,-.119,-.026))
    top = [(2.741,4.076,-6.218,.514),(2.4,4.59,-6.103,.467),
           (2.046,4.931,-5.914,.375),(1.126,5.112,-5.713,.273),
           (*p,.206),(.341,5.422,-5.794,.18),(-.021,5.444,-5.794,.173),
           (-.517,5.339,-5.812,.147),(-.928,5.433,-5.873,.164),
           (-1.538,5.48,-5.985,.11),(-2.291,5.766,-5.826,.064)]
    limb(m,smooth(top,4),BARK,22,phase=.56)
    for s in [-1.,1.]:
        shoot_tip = add(FORK,(.497*s,.524,.037*s))
        path = [(*add(FORK,(.268*s,-.044,.0)),.084),
                (*add(FORK,(.341*s,.111,.0)),.087),
                (*shoot_tip,.056),(*add(shoot_tip,(s*.347,.199,.137)),.013)]
        limb(m,smooth(path,4),SAP,9)
        for k in range(4):
            spray(leaf,path[-1][:3],s*(1.31+.38*k),.41-.15*k,.517,.227,1,.719)
        tips = [(*top[-2][:3],.079),(*top[-1][:3],.069),
                (-2.861,5.784+.27*s,-5.863,.054),(-3.28,5.941+.676*s,-5.86,.013)]
        limb(m,smooth(tips,3),WOOD,7)
        for j in range(9):
            spray(leaf,tips[-1][:3],j*2.397,-.647+.149*j,1.111,.577,j%2,.767)
    for j in range(8):
        spray(leaf,ledge[-1][:3],-1.99+.119*j,.36-.1*j,.487,.174,1,.827)
    # A second fork recedes behind the ledge. Its sprays stay clear
    # of the actor and the rope even at the deepest permitted descent.
    recess = [(2.59,2.483,-6.391,.31),(2.293,2.817,-7.153,.243),
              (1.34,3.551,-7.938,.141),(.261,3.727,-8.216,.084),
              (-.61,3.446,-8.328,.031)]
    limb(m,smooth(recess,3),BARK,10)
    for j in range(3):
        root = recess[-1-j][:3]
        for i in range(7):
            spray(leaf,root,i*2.398,rng.uniform(-.781,.257),rng.uniform(.821,1.431),
                  rng.uniform(.432,.949),j,.647+.063*j)
    curtain(m,leaf,rng,top[-1],1.641)
    curtain(m,leaf,rng,ledge[3],1.273)
    curtain(m,leaf,rng,top[2],1.328)


def colour():
    m = Part()
    for j in range(7):
        x = .018+.043*j
        p = (x,5.439,-5.794)
        m.branch(BAND if j%2 else FIBRE,p,add(p,(.037,-.002,.0)),.208,.205,17,caps=True)
    # A short length of dyed fibre catches against the shoulder.
    for j in range(4):
        x = .37+.031*j
        p = (x,5.409,-5.789)
        m.branch(RUST if j%2 else BAND,p,add(p,(.026,-.004,.0)),.212,.21,17,caps=True)
    return m


def rescue():
    m,leaf = Part(),Part()
    rng = Random(41563)
    lead = [(2.77,-.351,-6.26,1.206),(2.773,.039,-6.26,.941),
            (2.681,1.252,-6.274,.713),(2.757,2.571,-6.235,.674),
            (2.571,4.051,-6.364,.573),(2.861,5.124,-6.394,.509),
            (2.919,6.771,-6.372,.383),(3.692,8.179,-6.188,.271),
            (3.486,9.384,-6.769,.191),(3.984,10.911,-6.413,.052)]
    limb(m,smooth(lead,4),WOOD,33,ridges=.171,phase=.364)
    for i in range(13):
        a = i*tau/13+.128*sin(1.122*i)
        span = (1.622 if sin(a)<-.3 else 2.367)*rng.uniform(.937,1.117)
        with m.place(FOOT,a):
            path = [(-.16,2.187,.212,.187),(.033,1.414,.481,.249),(-.118,.687,.704,.286),
                    (.093,.089,.731*span,.199),(-.146,-.121,span,.049)]
            limb(m,smooth(path,3),tint(LOW,.866+.359*rng.random()),9,flatten=True,phase=a)
    # Keep the western crown high and behind the rope. Lower eastern
    # shoots and their aerial roots extend away from both cameras.
    for i in range(14):
        n = 4+i//3
        x,h,z,r = lead[n]
        span = rng.uniform(3.481,5.027)-.387*(n-4)
        a = i*2.399
        if n<=5 and sin(a)<.47:a = 1.131+i*.183
        if n==6 and cos(a)>.49:a+=1.74
        shoot(m,leaf,rng,(x,h,z,.527*r),span,a,rng.uniform(1.661,2.879))
    shoot(m,leaf,rng,(2.886,5.637,-6.392,.241),4.747,-1.996,1.956)
    fork(m,leaf,rng)
    return m,leaf


def footbed():
    rng = Random(1587)
    m = Part()
    for j in range(10):
        a = -.393+.462*j
        r = rng.uniform(1.134,1.861)
        p = add(FOOT,(r*sin(a),-.041,r*cos(a)))
        if j%3==0:ginger(m,p,.78,a,True)
        else:fern(m,p,.886,a,True)
        tuft(m,rng,(p[0]+.187,-.039,p[2]+.217),.534,11)
    return m


def parts():
    m,leaf = rescue()
    return {'RescueWood':m,'RescueLeaves':leaf,'RopeMarker':colour(),'FigBed':footbed()}
