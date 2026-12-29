"""Twin scouts with complementary diadems and a shared gesture timing."""
from math import cos, pi, sin
import numpy as np

from action import euler, grip, inverse, mul, rotate
from atelier import tint
from royal_pose import hand


def diadem(g,circ,mats,day):
    """Lay the rays and the crescent over matching, open temple bands."""
    M = g.model
    old,metal,edge,gem,_,_ = mats
    red = M.material('Sunstone',tint('a73d15'),.22,.246)
    dark = M.material('Twilight enamel',tint('243b66'),.143,.192)
    bright = M.material('Moonstone',tint('8bcade'),.26,.157)
    ivory = M.material('Flame heart',tint('f4d294'),.116,.241)
    for j in range(-13,14):
        t = j*.206
        h = .491+.146*sin(t)
        g.oval(metal,circ(t,h,.008),[.0076,.0104,.007],13,9)
        g.oval((red if day else dark) if j%2 else gem,circ(t,h,.013),.00593,12,9)
        for f in (-1.,1.):
            g.wire(edge,[circ(t+.206*u,h+.221*f*sin(pi*u),.008)
                         for u in np.linspace(.0,1.,11)],.00144,6)
    for d in (-1.,1.):
        for j in range(1,9):
            t = d*(.224+.225*j)
            peak = (.731 if day else .482)+.414*cos(.417*j)
            for f in (-1.,1.):
                g.wire(metal,[circ(t+.113*f*sin(pi*u),1.+peak*u,.002-.006*u)
                           for u in np.linspace(.0,1.,17)],np.linspace(.0028,.0018,17),7)
            g.oval(edge,circ(t,1.+peak,-.005),.00297,10,6)
            g.oval(gem if day else bright,circ(t,1.+.49*peak,.001),.00381,10,6)
    c = circ(.0,.769,.021)
    for d in (-1.,1.):
        # Solder the raised device to the band on either side of its jewel.
        pin = c+[d*.014,-.006,.0]
        g.wire(metal,[circ(.131*d,.512,.0),pin],.0056,12)
        g.oval(metal,pin,.0067,14,8)
    if day:
        for j in range(13):
            t = (j-6)*.273
            direction = np.array([sin(t),cos(t),-.071])
            radius = .039+.017*(j%2==0)+.007*cos(t)
            width = np.array([cos(t),-sin(t),.0])
            for d in (-1.,1.):
                g.wire(edge if d>0. else metal,
                       [c+direction*(.018+u*(radius-.018))+width*d*.00421*sin(pi*u)
                       for u in np.linspace(.0,1.,11)],.00196,7)
            g.oval(metal,c+direction*radius,.00216,10,7)
        g.oval(metal,c,[.025,.025,.007],28,19)
        g.oval(red,c+[.0,.0,.004],[.02,.02,.006],24,16)
        g.oval(gem,c+[.0,.0,.007],[.015,.015,.005],24,16)
        g.oval(ivory,c+[.0,.0,.01],.0059,13,10)
    else:
        # Two tapering sweeps frame a drop of blue stone.
        c[1] += .013
        g.oval(metal,c+[.0,-.012,-.007],[.023,.013,.008],19,12)
        for k in range(5):
            a = np.linspace(-2.302,2.302,48)
            path = [c+[(.038-.0022*k)*sin(t),
                      -(.038-.0027*k)*cos(t)+.00169*k,.0033*sin(k*pi*.25)]
                    for t in a]
            g.wire(edge if k in (0,4) else metal,path,.00294-.00035*k,8)
        g.oval(dark,c,[.014,.021,.008],22,15)
        g.oval(bright,c+[.0,-.002,.004],[.011,.016,.008],19,13)
        for d in (-1.,1.):
            g.wire(metal,[c+[d*.009*sin(t),.022+.017*cos(t),.0]
                          for t in np.linspace(.0,pi,22)],.00176,7)
        g.oval(edge,c+[.0,.039,.0],.00295,11,7)
        g.oval(bright,c+[.0,.021,.001],.00479,11,7)


def pledge(rig,lift):
    """Rest the padded side of the right hand on the upper chest."""
    rest,base = rig.rest['spine_03']
    chest,q = rig.global_pose('spine_03')
    tilt = mul(q,inverse(base))
    # The breath settles under the thumb. Keep the wrist clear of the ribs.
    drift = max(.0,1.-1.046*lift)
    local = np.array([-.131,1.339,.20174])+np.array([-.034,-.056,.039])*drift
    centre = chest+rotate(tilt,local-rest)
    cuff = mul(tilt,mul(euler(.0,8.5-26.*drift,209.-9.*drift),euler(91.)))
    rig.arm('r',centre,centre+rotate(cuff,[.204,.0,.0]))
    rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
    grip(rig,'r',.082)
    for i,finger in enumerate(('index','middle','ring','pinky')):
        bends = [(26.,10.,5.),(19.8,9.,4.),(17.1,7.,3.),(18.8,8.,4.)][i]
        for j,bend in enumerate(bends):
            k = finger+'_0'+str(j+1)+'_r'
            rig.rot[k] = rig.orig[k]
            rig.turn(k,euler(bend+3.6*drift,.0,(-6.,-1.,2.,7.)[i] if not j else .0))
    for j,p in enumerate([[-.042,-.023,.05],[-.065,-.03,.072],[-.095,-.042,.083]]):
        node = 'thumb_0'+str(j+1)+'_r'
        target = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_r'
        rig.align(node,target,centre+rotate(cuff,p))


def bearing(rig,name,lift,sway):
    # On the same beat, one twin pledges and the other presents a route.
    rig.shift('neck_01',[.0,-.01,.003])
    rig.shift('Head',[.0,-.004,.003])
    if name=='Mainda':
        rig.worldturn('spine_03',euler(1.3-1.6*lift,1.8-7.6*lift,-1.2+.9*sway))
        pledge(rig,lift)
        hand(rig,'l',[.329+.007*lift,.989+.034*lift,.139+.029*sway],
             [.451,1.041,-.089],[.11,.412,.95],.293+.097*lift,.43+.059*lift,-1.7,-3.4)
        return 1.91-3.1*lift,6.9-16.4*lift+1.6*sway,-1.7+.9*sway
    rig.worldturn('spine_03',euler(.9+1.9*lift,1.-9.3*lift,1.6+.89*sway))
    hand(rig,'l',[.166-.052*lift,1.119+.159*lift,.289+.1*lift],
         [.466,1.127,.091],[.691+.25*lift,.616-.711*lift,.209-.083*lift],
         .421-.269*lift,.219+.84*lift,3.+1.5*lift,-4.+2.3*lift)
    hand(rig,'r',[-.314+.012*lift,1.004+.119*lift,.153+.071*lift],
         [-.471,1.051,-.078],[-.163,.436,1.],.399-.095*lift,.327+.047*lift,1.45,-.87)
    return 1.28+2.47*lift,-14.2+12.4*lift+3.3*sway,.76+2.37*lift
