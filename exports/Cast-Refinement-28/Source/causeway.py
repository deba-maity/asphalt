"""Working tools for the bridge party and the hands that operate them."""
from math import cos, pi, sin
import numpy as np

from action import euler, grip, inverse, mul, rotate
from atelier import tint
from wares import box


def compass(g,circ,mats):
    """A compass with four red stones over a stepped square."""
    old,gold,light,_,_,_ = mats
    M = g.model
    red = M.material('Garnet',tint('901c12'),.21,.22)
    stone = M.material('Survey enamel',tint('14594f'),.167,.231)
    for j in range(-14,15):
        t = .171*j
        g.oval(gold,circ(t,.453,.008),[.0057,.0072,.0051],11,8)
        g.oval(stone if j%2 else red,circ(t,.453,.011),.0047,12,8)
        g.wire(light,[circ(t+.038,.721,.005),circ(t+.081,.473,.005),
                      circ(t+.038,.231,.005)],.00121,6)
    origin = circ(.0,.587,.014)
    for j in range(2):
        step = pi*.25*j
        points = [origin+[.027*sin(t+step),.027*cos(t+step),.002*j]
                  for t in np.linspace(.0,2.*pi,5)]
        g.wire(gold if j else old,points,.00369,8)
        for p in points[:-1]:
            g.wire(light,[p,origin],.00219,7)
            g.oval(stone if j else red,p+[.0,.0,.0019],.0041,11,7)
    g.oval(gold,origin+[.0,.0,.004],[.018,.018,.006],21,13)
    g.oval(stone,origin+[.0,.0,.007],[.013,.013,.007],22,14)
    g.oval(light,origin+[.0,.0,.012],.00453,12,9)


def route(u):
    # Ink line between the two shores, also used to guide the pointing hand.
    return -.092+.179*u, -.052+.098*u+.012*sin(pi*u)


def chart(g):
    M = g.model
    paper = M.material('Palm fibre',tint('ccaa72'),.0,.848)
    edge = M.material('Palm grain',tint('835328'),.0,.722)
    teak = M.material('Oiled teak',tint('46211a'),.09,.683)
    brass = M.material('Temple gold',tint('d4973a'),.74,.363)
    ink = M.material('Indigo ink',tint('17283b'),.0,.891)
    umber = M.material('Cinnabar',tint('ad321c'),.0,.84)
    blue = M.material('Watered ink',tint('456776'),.0,.878)
    box(g,teak,[.0,.0,.0],[.369,.025,.244],.008)
    box(g,paper,[.0,.014,.0],[.348,.003,.219],.0012)
    # The common box's two cap fans wind against their normals. Restore
    # outward winding so Godot lights the open sheet from above.
    for mat in (teak,paper):
        for i in (0,1):
            p,n,f = g.geometry[mat][i]
            g.geometry[mat][i] = p,n,f[:,::-1]
    for d in (-1.,1.):
        z = .104*d
        g.wire(paper,[[-.174,.028,z],[.174,.028,z]],.0132,27)
        g.wire(teak,[[-.182,.028,z],[.182,.028,z]],.0078,16)
        for s in (-1.,1.):
            # The rolls have projecting spindles, with brass caps and two
            # fine bands that hold the rolled leaves against the board.
            for delta,r in ((.172,.0013),(.154,.001)):
                g.wire(edge,[[s*delta,.028+.0133*sin(t),z+.0133*cos(t)]
                             for t in np.linspace(.0,2.*pi,34)],r,7)
            g.oval(brass,[s*.179,.028,z],[.006,.012,.012],16,10)
        g.wire(brass,[[d*.18,.011,-.105],[d*.18,.011,.105]],.00156,9)
        g.wire(ink,[[d*.166,.0156,-.084],[d*.166,.0156,.084]],.00093,6)
        g.wire(ink,[[-.166,.0156,d*.084],[.166,.0156,d*.084]],.00093,6)
        # Fine hatching along the coastline. Two differently shaped shores.
        def coast(z):
            return d*(.106+.019*sin(45.*z+d)+.012*cos(81.*z)+.005*sin(294.*z))
        for pen,width,pad in ((ink,.0012,.0),(blue,.00059,-.007)):
            g.wire(pen,[[coast(z)+pad*d,.0156,z]for z in np.linspace(-.081,.081,79)],width,6)
        for z in np.linspace(-.079,.079,24):
            x = coast(z)
            extent = min(.014,.151-abs(x))
            g.wire(edge,[[x,.0156,z],[x+extent*d,.0156,z+.004*d]],.0007,5)
        for x in np.linspace(-.15,.15,39):
            span = .007 if abs(x)<.0001 or abs(x)>.149 else .0034
            g.wire(ink,[[x,.0156,d*.083],[x,.0156,d*(.083-span)]],.00056,5)
    for j in range(6):
        v = -.063+.025*j
        x = (.057 if j<3 else -.067)
        g.wire(blue,[[x+t,.0156,v+.0024*cos(584.*t)]for t in np.linspace(-.016,.016,33)],.00087,6)
    for j in range(14):
        u = j/13.
        x,z = route(u)
        g.wire(ink,[[x-.006,.0157,z+.01],[x+.006,.0157,z-.01]],.0011,6)
        if j in (0,6,13):
            g.wire(umber,[[x+.011*cos(t),.0157,z+.011*sin(t)]
                          for t in np.linspace(.0,2.*pi,19)],.001,6)
    for d in (-1.,1.):
        g.wire(umber,[[x-d*.003,.0159,z+d*.0048]
                      for x,z in (route(u) for u in np.linspace(-.141,1.085,41))],.00174,7)


def set_hand(rig,side,pole,wrist,cuff,centre,tilt,frame,t):
    rig.arm(side,centre+rotate(tilt,wrist),pole)
    rig.orient('hand_'+side,mul(mul(tilt,cuff),rig.rest['hand_'+side][1]))
    if side=='r' and t==.0:
        rig.M.j['nodes'][frame].update(translation=rotate(inverse(cuff),-wrist).tolist(),
                                      rotation=inverse(cuff).tolist())


def trace(rig,frame,t):
    a = t*pi/2.6
    lift = .5-.5*cos(a)
    sway = sin(a)
    # Transfer the weight to the open right palm. Turn the board slightly
    # toward the other builders as the left index traces the causeway.
    centre = np.array([.02+.013*sway,1.189+.029*lift,.406+.012*lift])
    tilt = euler(3.1+5.4*lift,-1.2-3.9*sway,-2.1-.61*cos(a))
    cuff = euler(1.7,-46.,182.65)
    wrist = np.array([-.116,-.04958,-.082])
    set_hand(rig,'r',[-.495,1.115,.068],wrist,cuff,centre,tilt,frame,t)
    grip(rig,'r',.015)
    for i,finger in enumerate(('index','middle','ring','pinky')):
        for j,bend in enumerate(((9.,2.,1.),(4.,1.,1.),(8.56,2.8,1.7),(11.,1.,1.))[i]):
            k = finger+'_0'+str(j+1)+'_r'
            rig.rot[k] = rig.orig[k]
            rig.turn(k,euler(bend,.0,(-5.,-1.,2.,4.)[i] if not j else .0))
    for j,p in enumerate([[-.042,-.006,.041],[-.059,-.007,.067],[-.092,-.01,.064]]):
        node = 'thumb_0'+str(j+1)+'_r'
        target = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_r'
        rig.align(node,target,centre+rotate(tilt,wrist+rotate(cuff,p)))
    progress = .627+.194*sway
    x,z = route(progress)
    marker = np.array([x,.01525+.019*(1.-lift),z])
    cuff = euler(29.,-151.+8.*sway,-16.)
    wrist = marker-rotate(cuff,[.16,-.0439,.0329])
    set_hand(rig,'l',[.615,1.45,.015],wrist,cuff,centre,tilt,frame,t)
    grip(rig,'l',.805)
    for j,bend in enumerate((12.,24.,9.)):
        k = 'index_0'+str(j+1)+'_l'
        rig.rot[k] = rig.orig[k]
        rig.turn(k,euler(bend,.0,1.74 if not j else .0))


COIL = .158
STRAIGHT = .074


def cable(g):
    """Coir cable in seven overlapping loops, tied above and below each grip."""
    from atelier import norm
    M = g.model
    core = M.material('Coir core',tint('512915'),.0,.866)
    rope = [M.material('Coir '+str(i),tint(tone),.0,.81) for i,tone in
            enumerate(('693e21','935b32','6e3c20','84522c','b2824d'))]
    red = M.material('Shore cord',tint('8a251a'),.0,.73)
    blue = M.material('Binding silk',tint('105858'),.0,.714)
    brass = M.material('Temple gold',tint('c89646'),.72,.337)
    # Lay the cable flat along both grip regions. Away from the hands the
    # seven wraps relax and splay, particularly near the foot of the coil.
    line = np.linspace(-STRAIGHT,STRAIGHT,103,endpoint=False)
    half = np.linspace(.0,pi,286,endpoint=False)
    left = np.column_stack([np.full_like(line,-COIL),line,.0*line])
    top = np.column_stack([-COIL*np.cos(half),STRAIGHT+.135*np.sin(half),.0*half])
    path = np.concatenate([left,top,-left,-top])
    path = np.vstack([path,path[0]])
    u = np.linspace(.0,2.*pi,len(path))[:,None]
    normal = norm(np.cross(np.gradient(path,axis=0),[.0,.0,1.]))
    depth = np.array([.0,.0,1.])
    rng = np.random.default_rng(739)
    dy = np.clip((abs(path[:,1:2])-STRAIGHT)/.125,.0,1.)
    fan = (.0155+(.01-.053*path[:,1:2])*dy*dy)
    path[:,1:2] -= .015*dy*(path[:,1:2]<.0)*(.73+.27*np.sin(2.9*u))
    for j in range(7):
        a = 2.*pi*j/6.+.223+.21*dy*np.sin(4.*u)
        d = (np.cos(a)*normal+np.sin(a)*depth)*fan
        c = path+(d if j<6 else .0)
        c += .0059*dy*np.sin(5.*u+j*1.33)*normal
        c += .0061*dy*np.cos(7.*u+j*.913)*depth
        g.wire(core,c,.00674,8)
        for i in range(3):
            twist = u*53.+2.*pi*i/3.+j*.722
            strand = np.cos(twist)*normal+np.sin(twist)*depth
            g.wire(rope[(j+i*2)%5],c+.00441*strand,.0047,6)
            # Short, fine coir fibres break the braided surface.
            for k in rng.integers(0,len(u)-8,19):
                span = c[k:k+7]+strand[k:k+7]*np.array(
                    [.0054,.0078,.0097,.0103,.0106,.0104,.01])[:,None]
                g.wire(rope[(j+i)%5],span,np.linspace(.00052,.000084,7),5)
    for d in (-1.,1.):
        for sign in (-1.,1.):
            h = sign*.065
            for j in range(-2,3):
                colour = brass if abs(j)==2 else blue if j==0 else red
                path = [[COIL*d+.0237*cos(t),h+.0048*j,.0237*sin(t)]
                        for t in np.linspace(.0,2.*pi,43)]
                g.wire(colour,path,.00272,7)
    # The seized end hangs below the nearest shoulder of the coil.
    from locks import sample
    loose = sample(np.array([[.081,-.173,.029],[.137,-.126,.027],[.154,-.083,.018],
                             [.162,-.107,.031],[.181,-.172,.044],[.174,-.215,.037],
                             [.181,-.269,.032]]),np.linspace(.0,1.,196))
    g.wire(core,loose,.00617,9)
    w = np.linspace(.0,1.,len(loose))
    for j in range(3):
        h = w*103.+j*2.*pi/3.
        g.wire(rope[j+1],loose+.00447*np.stack([np.cos(h),.24*np.sin(h),np.sin(h)],1),.00456,6)
    tip = loose[-1]
    for k in range(5):
        g.wire(red if k in (0,4) else brass,
               [tip+[.009*cos(t),.004*k,.009*sin(t)] for t in np.linspace(.0,2.*pi,26)],.00251,6)
    for i in range(16):
        a = i*2.39996
        delta = np.array([cos(a),.0,sin(a)])
        g.wire(rope[i%5],[tip+.006*delta,tip+.008*delta+[.0,-.009,.0],
                          tip+.015*delta+[.0,-.031+.009*sin(i),.0]],[.0038,.0027,.0003],6)


def grasp(rig,side,d,hilt,tilt):
    """Oppose thumb and fingers around the local axis of either rope bundle."""
    from math import acos, atan2
    grip(rig,side,.692)
    for i,key in enumerate(('index','middle','ring','pinky')):
        for j in range(3):
            segment = key+'_0'+str(j+1)+'_'+side
            end = key+'_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
            x,y,z = rotate(inverse(tilt),rig.global_pose(segment)[0]-hilt)
            length = np.linalg.norm(rig.lengths[end])
            dist = np.hypot(x,z)
            radius = (.0451,.0409,.0384)[j]-(.00083 if i==3 else .00061)*i
            radius = .024+(radius-.024)*(rig.M.fist/1.249)
            radius -= .0021 if i==3 else .0
            y += (.00191,.00078,-.00093,-.00223)[i]*(1.-.36*j)
            arc = acos(np.clip((dist*dist+radius*radius-length*length)/(2.*dist*radius),-1.,1.))
            theta = atan2(z,x)+d*arc
            rig.align(segment,end,hilt+rotate(tilt,[radius*cos(theta),y,radius*sin(theta)]))
    for j,p in enumerate([[.018,.043,-.051],[.036,.023,-.026],[.038,.002,.006]]):
        node = 'thumb_0'+str(j+1)+'_'+side
        target = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
        rig.align(node,target,hilt+rotate(tilt,np.asarray(p)*[-d,1.,1.]))


def haul(rig,frame,t):
    """Nila checks the binding, holds the cable high and turns to the crew."""
    from action import R_GRIP,L_GRIP
    from kushti import hilt
    a = t*pi/2.6
    lift = .5-.5*cos(a)
    sway = sin(a)
    centre = np.array([.018*sway,1.187+.085*lift,.394+.023*lift])
    tilt = euler(.7-16.4*lift,6.8*sway,-6.2-6.1*lift)
    for side,d,orientation in (('r',-1.,R_GRIP),('l',1.,L_GRIP)):
        shaft = np.array([d*COIL,.0036*d,.0])
        yaw = euler(.0,-d*17.7-2.4)
        cuff = mul(yaw,orientation)
        wrist = shaft-rotate(cuff,hilt(rig.M)*[-d,1.,1.])
        set_hand(rig,side,[d*.449,1.057,.037],wrist,cuff,centre,tilt,frame,t)
        grasp(rig,side,d,centre+rotate(tilt,shaft),mul(tilt,yaw))
