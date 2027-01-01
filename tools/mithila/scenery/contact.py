"""Low-profile contact and projected foliage shadows for exposed ground.

One sparse layer per instanced assembly. Heights remain in model space so
rotating a plant does not rotate the direction of the light with it.
"""
from math import cos, sin, tau


def contact(m, centre, radii, level, angle=0., *, count=10, solid=.18):
    paint = level, 0., 0., 1.
    inner, outer = [], []
    x,y,z = centre
    for j in range(count):
        a = tau*j/count
        u,v = radii[0]*sin(a),radii[1]*cos(a)
        dx,dz = u*cos(angle)+v*sin(angle),v*cos(angle)-u*sin(angle)
        inner.append((x+dx*solid,y,z+dz*solid))
        outer.append((x+dx,y,z+dz))
    for i in range(count):
        j = (i+1)%count
        m.face(paint,[centre,inner[i],inner[j]])
        m.face(paint,[inner[i],outer[i],outer[j],inner[j]],shade=(1.,0.,0.,1.))


def trunk(m, a, b, width, opacity):
    """The direction in which a cast falls is a property of the light.
    Spread the trunk on two axes so a side-on cast also reads cleanly."""
    for u,v in [(width,0.),(0.,width)]:
        def rim(p,t):
            x,y,z = p
            return x+u*t,y,z+v*t
        paint = opacity, 0., 0., 1.
        for direction in [-1.,1.]:
            m.face(paint,[a,rim(a,direction),rim(b,direction),b],shade=(1.,0.,0.,.63))
