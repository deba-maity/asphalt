"""Hinged fore- and hindwings, abdomen, antennae and legs.
The leading edges wear a dark border. The live shader places scales
and flecks between the veins on both sides of every wing.
"""
from pools import Surface, np, pi, tau, sin, cos, v, Y, unit

def butterfly():
    insect=Surface()
    def body(a,b,r,w,side=0.):
        z=unit(b-a)
        x=unit(np.cross(z,Y if abs(z[1])<.9 else v(1)))
        y=unit(np.cross(x,z))
        def shell(u,t):
            p=a+(b-a)*t
            q=(x*cos(tau*u)+y*sin(tau*u))*(r+(w-r)*t)
            return p+q,(u,t),[.0,.0,.0,.0]
        insect.grid(5,1,shell)
    # The body runs forward along +Z and the wing joint lies at the thorax.
    body(v(z=-.024),v(z=.003),.00081,.0031)
    body(v(z=.003),v(z=.012),.00386,.00192)
    body(v(z=.011),v(y=.001,z=.016),.00281,.00124)
    for sign in [-1.,1.]:
        body(v(sign*.001,.001,.012),v(sign*.009,.009,.031),.00036,.000254)
        body(v(sign*.009,.009,.031),v(sign*.011,.0092,.033),.000577,.000437)
        for j in range(3):
            body(v(.0019*sign,0.,.003*j),v(.0092*sign,-.006,-.008+.009*j),.00052,.000266)
        for front in [False,True]:
            def wing(u,t):
                phi=(.763-1.459*u) if front else (-.24-1.315*u)
                length=(.061+.015*cos((u-.252)*3.83)) if front else (.043+.009*sin(u*pi))
                length*=.663+.337*(sin(pi*u)**.39)
                if not front:length+=.00152*cos(13*pi*u)+.012*np.exp(-((u-.673)*17.)**2)
                fraction=.024+.976*t
                offset=.005 if front else -.003
                p=v(.002+cos(phi)*length*fraction,.0038*sin(u*pi)*t+(.0009 if front else .0),offset+sin(phi)*length*fraction)
                p[0]*=sign
                return p,(u,t),[1.,1. if front else 0.,1. if sign>0 else .0,1.]
            insect.grid(16,4,wing)
    return insect.finish()
