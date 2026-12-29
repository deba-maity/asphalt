"""A lidded copper vessel and the grove keeper's circlet."""
from math import pi, cos, sin
import numpy as np

from atelier import tint
from wares import circ, lathe, ring


HANDLE = .193
# The bearing surface at the foot of the jar sits flat on the fingers.
PROFILE = [(-.119,.0001),(-.119,.084),(-.117,.089),(-.113,.091),
           (-.109,.089),(-.103,.081),(-.098,.077),(-.093,.079),
           (-.081,.095),(-.063,.108),(-.044,.117),(-.02,.122),
           (.006,.122),(.022,.119),(.043,.111),(.059,.101),
           (.074,.085),(.084,.069),(.092,.061),(.105,.059),
           (.114,.061),(.12,.066),(.125,.067),(.128,.064),
           (.128,.055),(.117,.055)]


def vessel(g):
    M = g.model
    copper = M.material('Beaten copper',tint('b8643a'),.683,.327)
    dark = M.material('Oxide',tint('592519'),.56,.413)
    brass = M.material('Wrought brass',tint('df9841'),.752,.27)
    bright = M.material('Bright edge',tint('f7d58c'),.797,.219)
    amber = M.material('Honey amber',tint('d6721b'),.091,.183)
    skin = M.material('Palm cord',tint('784321'),.0,.61)
    lathe(g,copper,PROFILE,96)
    ring(g,dark,-.111,.089,.0031)
    ring(g,bright,-.113,.09,.00137)
    ring(g,brass,-.098,.078,.0036)
    ring(g,dark,.102,.06,.0037)
    ring(g,brass,.122,.064,.0047)
    # A short stepped lid with a lotus finial and an amber cabochon.
    dome = [(.124,.054),(.127,.064),(.129,.066),(.133,.066),(.137,.061),
            (.139,.056),(.146,.044),(.153,.028),(.155,.02),
            (.159,.014),(.163,.014),(.169,.018),(.173,.015),(.174,.003)]
    lathe(g,brass,dome,72)
    ring(g,bright,.131,.065,.0023)
    ring(g,dark,.139,.056,.0019)
    g.oval(amber,[.0,.174,.0],[.012,.014,.012],21,13)
    for i in range(12):
        t = i*pi/6.
        path = [circ(r+.001,h,t+u*.109) for u,(h,r) in enumerate(dome[5:10])]
        g.wire(bright,path,[.0011,.0022,.0027,.0021,.0011],8)
    # Each small cell follows the curved surface. The narrow raised ribs cast
    # a shadow on the deeper red metal where the vessel rounds into the foot.
    height,radius = np.asarray(PROFILE[1:23]).T
    def wall(t,y,pad=.0):
        return circ(np.interp(y,height,radius)+pad,y,t)
    for y in (-.056,-.051,.03,.035,.072):
        ring(g,brass if y not in (-.051,.03) else bright,
             y,np.interp(y,height,radius)+.0007,.00186,96)
    for j in range(21):
        a = j*2.*pi/21.
        for row in (-1,0,1):
            t = a+(j%3)*.0001+(pi/21. if row else .0)
            y = -.011+row*.024
            line = [wall(t+.137*sin(u),y+.0159*cos(u),.001) for u in np.arange(7)*pi/3.]
            g.wire(brass,line,.00115,7)
            if row==0:
                g.oval(dark,wall(t,y,.0007),.0079,14,8)
                g.oval(amber,wall(t,y,.004),.0057,14,8)
        lip = wall(a,.065,.0003)
        for d in (-1.,1.):
            pts = [wall(a+.137*d*sin(pi*u),.043+.027*u,.001) for u in np.linspace(0.,1.,12)]
            g.wire(brass,pts,.00147,7)
        g.oval(bright,lip,.0041,9,7)
    for d in (-1.,1.):
        x = d*HANDLE
        # A heavy loop on the gripping side and a narrower one on the far side.
        if d<0.:
            path = [np.array([-.092-.072*sin(u),.071*cos(u)-.008,.0])
                    for u in np.linspace(.0,pi,37)]
            g.wire(brass,path,.0107,16)
        else:
            for sign in (-1.,1.):
                path = [[.089,.066*sign,.0],[.127,.078*sign,.0],[.153,.085*sign,.0],
                        [.174,.084*sign,.0],[.187,.077*sign,.0],[x,.064*sign,.0],[x,.044*sign,.0]]
                g.wire(brass,path,[.016,.014,.011,.011,.012,.014,.016],18)
                line = [[x+.023*sin(u),sign*.061,.023*cos(u)] for u in np.linspace(.0,2.*pi,32)]
                g.wire(bright,line,.0038,9)
                g.oval(brass,[x,.061*sign,.0],[.025,.007,.025],28,10)
            g.wire(skin,[[x,-.063,.0],[x,.0,.0],[x,.063,.0]],.0217,32)
            a = np.linspace(.0,28.*pi,481)
            g.wire(dark,[[x+.02177*sin(u),-.059+.118*i/(len(a)-1),.02177*cos(u)]
                         for i,u in enumerate(a)],.00101,7)
        for y in (.058,-.067):
            g.oval(brass,[d*.104,y,.0],[.014,.021,.022],17,11)
            for s in (-1.,1.):
                g.oval(bright,[d*.114,y,s*.014],.0042,10,7)


def circlet(g,circ,mats):
    M = g.model
    _,gold,bright,*_ = mats
    dark = M.material('Antique silver',tint('70564a'),.67,.37)
    silver = M.material('Grove silver',tint('cebea8'),.72,.291)
    amber = M.material('Grove amber',tint('b35119'),.081,.144)
    for j in range(32):
        a = j*pi/16.
        y = .44+.19*sin(a)
        line = [circ(a+.113*sin(u),y+.411*cos(u),.0092) for u in np.arange(7)*pi/3.]
        g.wire(silver,line,.0024,8)
        g.oval(amber if j%3 else gold,circ(a,y,.0089),.0056,12,9)
    # The bee's head and thorax sit below a pair of pierced silver wings.
    for d in (-1.,1.):
        for j in (0,1):
            def vein(t):
                u = .5-.5*cos(t)
                a = d*(.067+(.412-.117*j)*u+.084*sin(t))
                h = .65+(1.117-1.314*j)*u-.181*sin(t)
                return circ(a,h,.0137)
            edge = [vein(t) for t in np.linspace(.0,2*pi,36)]
            g.wire(dark,edge,.0047,8)
            g.wire(silver,np.asarray(edge)+[.0,.0,.0032],.0031,8)
            g.wire(bright,[.5*(vein(t)+vein(-t)) for t in np.linspace(.0,pi,13)],.0014,6)
    for j in range(6):
        y = .193+j*.187
        u = .006+.0043*sin(j*.563)
        g.oval(gold if j%2 else dark,circ(.0,y,.019),[u,.0048,.006],18,11)
    g.oval(silver,circ(.0,1.34,.017),.0117,18,12)
    g.oval(amber,circ(.0,1.34,.023),.0091,17,11)
