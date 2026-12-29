"""Shoulder mantles of scorched bark, tipped with pale thorns."""
from math import cos, sin, pi
import numpy as np
from action import Metalwork, tint, norm
from vesture import skin
from armour import arc


def grow(m,gold,thorn,dark,bone):
    from night import flex
    bark = m.material('Forge | horn',tint('6e392e'),.10,.48)
    band = m.material('Forge | plate',tint('814635'),.34,.42)
    amber = m.material('Forge | stone',tint('c25621'),.3,.25)
    g = Metalwork(m)
    for d in (-1.,1.):
        def shell(a,v,offset=0.):
            theta = .097+(1.41-.14*cos(a))*v
            dist = sin(theta)
            r = offset+.0031*sin(pi*v)*cos(9.*a+v*.41)
            x = (.091+r)*cos(a)*dist
            y = (.105+r)*cos(theta)-.317*x
            z = (.113+r)*sin(a)*dist
            return np.array([d*(.171+x),1.451+y,.003+z])

        arc_a = np.arange(84)*pi/42
        sheet = np.stack([[shell(a,u) for a in arc_a] for u in np.linspace(.0,1.,20)])
        dx = np.roll(sheet,-1,axis=1)-np.roll(sheet,1,axis=1)
        g.grid(bark,sheet,d*norm(np.cross(dx,np.gradient(sheet,axis=0))))
        g.oval(dark,[d*.171,1.553,.003],[.032,.006,.029])
        for v,w,mat in ((.966,.007,dark),(.975,.0026,gold),(.834,.0034,band),(.803,.0018,gold)):
            g.wire(mat,[shell(a,v,.004) for a in np.linspace(.0,2.*pi,85)],w,9)
        for i in range(18):
            a = i*pi/9
            arc(g,thorn,[shell(a+.084*sin(5.*u),u,.002) for u in np.linspace(.09,.844,9)],
                [.0013,.0037,.0011],6)
            if sin(a)>-.6:
                g.oval(gold,shell(a,.888,.003),.0032,8,6)
        # Each tine follows the curve of the shoulder, with alternating
        # bronze rings and a much smaller offshoot on its concave side.
        for k in range(8):
            u = k/7
            a = 1.54-3.18*u
            length = .084+.065*sin(pi*u)+.018*cos(6.*pi*u+.43*d)
            p = shell(a,.53+.13*cos(2.*pi*u))
            q = p+[d*.023,.032,.003*sin(a)]
            h = p+[d*(.043+length*.17),length*.57,.05*sin(a)-.022]
            t = p+[d*(.033+length*.40),length*.85,.072*sin(a)-.056]
            tip = t+[d*(.006+.014*sin(pi*u)),.034+.016*cos(k*2.4+.58*d),-.042]
            flex(g,thorn if k%2 else bark,[p,q,h,t,tip],
                 [.021,.018,.011,.0056,.00013],gold,1+(k%2))
            if k%3!=1:
                arc(g,thorn,[q,(q+h)*.5+[d*.017,.0,.004],h+[d*.031,.025,.011]],
                    [.011,.008,.00011],10)
        # Small talismans fastened to the forward rim.
        for j in range(5):
            a = .761+j*.31
            p = shell(a,.974,.008)
            g.oval(gold,p,.008,11,8)
            g.oval(amber,p+[.003*d,0.,.005],.005,9,6)
            arc(g,bone,[p,p+[d*.003,-.017,.003],p+[d*.011,-.035+.01*cos(j*3),.014]],
                [.0057,.0041,.00016],9)

    def bind(p,bones):
        j = np.tile(np.array([bones[k] for k in ('spine_03','clavicle_l','clavicle_r','neck_01')],'<u2'),(len(p),1))
        left = p[:,0]>.0
        return j,np.column_stack([np.full(len(p),.188),.812*left,.812*~left,np.zeros(len(p))])
    skin(m,g,'Forest shoulder mantles',bind)
