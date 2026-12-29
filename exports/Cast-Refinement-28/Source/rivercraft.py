"""River oars. All ornament is built in the moving socket's local space."""
from math import cos, sin, pi
import numpy as np
from action import tint, norm


def timber(m,name):
    colour={'Guha':'553222','Ferryman':'8a5532','Boatman':'603626'}[name]
    return m.material('Oiled hardwood',tint(colour),.06,.524)


def paddle(m,g,name,mats,wood,top):
    copper,gold,light,stone,dye,_=mats
    royal=name=='Guha'
    binding=m.material('Twill | jute',tint('b48952'),.034,.68)
    grain=m.material('Carved hardwood',tint('331913' if royal else '512e15'),.04,.561)
    pale=m.material('Sage | binding',tint('b87836'),.44,.47)
    blue=m.material('Twill | river blue',tint('133c3c'),.01,.68)
    a,b,width,shape,bulge={
        'Guha':(-1.132,-.548,.108,.63,-.21),
        'Ferryman':(-1.131,-.667,.082,.38,-.27),
        'Boatman':(-1.132,-.623,.093,.77,.11),
    }[name]
    def blade(t,u,offset=.0):
        f=sin(pi*u)**shape
        w=.0161+width*f*(1.+bulge*(2*u-1.))
        d=.0164+.0027*f+.0009*cos(3*t+.61)*f
        return np.array([(w+offset)*sin(t),a+u*(b-a),
                         (d+offset)*cos(t)*(1.-.346*f*sin(t)**2)])
    hoop=np.arange(40)*pi/20.
    points=np.stack([[blade(t,u) for t in hoop] for u in np.linspace(.0,1.,57)])
    outward=norm(np.cross(np.roll(points,-1,axis=1)-points,np.gradient(points,axis=0)))
    g.grid(wood,points,outward)
    # Shallow grooves following the grain. A central spine rises smoothly
    # from the blade, with a binding where it meets the handle.
    for rear in [.0,pi]:
        for j in (-3,-2,-1,1,2,3):
            trail=np.linspace(.031+.023*(j%3),.964-.017*(j%4),53)
            g.wire(grain,[blade(rear+.30*j+.027*sin(21*u+j),u,.0002) for u in trail],.00089,5)
        g.wire(pale if royal else grain,[blade(rear,u,.002) for u in np.linspace(.024,.943,49)],
               [.0026+.0036*sin(.8*pi*u) for u in np.linspace(.024,.943,49)],10)
        if royal:
            # Three swept fins on each side and a hollow lozenge nearer the tip.
            for sign in (-1.,1.):
                g.wire(gold,[blade(rear+sign*1.39,u,.0)for u in np.linspace(.017,.964,61)],.0023)
                for j in range(3):
                    path=np.linspace(.0,1.,31)
                    g.wire(copper,[blade(rear+sign*(.082+.481*sin(.75*pi*f)),
                          .477+.094*j+.14*f,.00071)for f in path],
                          .001+.0012*np.sin(pi*path),7)
                g.wire(gold,[blade(rear+sign*.41*sin(pi*t),.172+t*.222,.001)
                             for t in np.linspace(.0,1.,23)],.00221)
            g.oval(copper,blade(rear,.281,.003),[.017,.039,.005],19,11)
            g.oval(stone,blade(rear,.281,.008),[.011,.027,.004],17,11)
    wrap=blue if royal else binding
    for start,turns in [(b+.017,11 if royal else 7),(top-.111,8 if royal else 12)]:
        g.wire(wrap,[[.0163*sin(t),start+.0057*t/(2*pi),.0163*cos(t)]
                     for t in np.linspace(0.,2*pi*turns,24*turns)],.0035,7)
        for y in (start-.003,start+.0057*turns+.003):
            g.wire(copper if royal else pale,[[.018*sin(t),y,.018*cos(t)]
                  for t in np.linspace(.0,2*pi,33)],.0026)
    # Slightly crowned cross-grip with inset end caps.
    g.oval(wood,[0.,top+.008,.0],[.067,.022,.026],30,13)
    for side in (-1.,1.):
        g.oval(copper if royal else grain,[side*.057,top+.008,.0],[.013,.016,.019],16,11)
        if royal:g.oval(stone,[side*.067,top+.008,.0],[.004,.008,.009])
    if royal:
        for j in range(4):
            p=j*pi*.5
            g.wire(copper,[[.0164*cos(p+t),.167+.309*t/pi,.0164*sin(p+t)]
                          for t in np.linspace(.0,pi,33)],.0013,7)
