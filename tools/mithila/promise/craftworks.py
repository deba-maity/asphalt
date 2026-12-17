"""Timber, rope, rolled silks and vessels for the inhabited streets and pier."""
from math import sin, cos, pi, tau
import numpy as np


def pigments(art):
    art.SURFACES.update({
        "plank":("mango-bark.webp","ba9469"),
        "rubbing":("mango-bark.webp","795343"),
        "rope":("river-stone.webp","f9d8ab"),
        "rope_dark":("river-stone.webp","d1a971"),
        "peacock":("jade-brocade.webp","a5ccdb"),
        "claret":("pomegranate.webp","b88189"),
    })


def line(s,points,width,mat="rope",sides=5):
    # A shared band at each station prevents light leaking through at bends.
    points=np.array(points,dtype=float)
    axis=np.gradient(points,axis=0)
    axis/=np.linalg.norm(axis,axis=1)[:,None]
    normal=np.eye(3)[np.argmin(abs(axis[0]))]
    ring=[]
    for p,v in zip(points,axis):
        side=np.cross(v,normal)
        side/=max(.0001,np.linalg.norm(side))
        normal=np.cross(side,v)
        ring.append([p+width*(cos(i*tau/sides)*normal+sin(i*tau/sides)*side) for i in range(sides)])
    for a,b in zip(ring,ring[1:]):
        for i in range(sides):
            j=(i+1)%sides
            s.face(mat,[a[i],a[j],b[j],b[i]])


def pontoon(s):
    # The supporting logs stay below the waterline when the pontoons
    # gather. The steps and corners remain inside the existing footpath.
    for k in range(9):
        x=(k-4)*.33
        length=4.018-.016*abs(k-4)**2
        s.box("plank" if k%3 else "woodlight",(x,-.087,0),(.324,.166,length),(.276,3.))
        for direction in (-1,1):
            s.box("rubbing",(x,-.121,direction*1.794),(.325,.041,.072))
    for side in (-1,1):
        s.box("rubbing",(0,-.236,1.43*side),(3.14,.21,.26))
        x=side*1.511
        s.box("plank",(x,.012,0),(.126,.372,3.544),(.13,3.))
        s.box("rubbing",(x,.213,0),(.164,.076,3.58),(.31,2.))
        s.box("ochre",(x,.251,0),(.053,.009,3.34))
        for y in (.042,.137):
            s.box("gunmetal",(x+side*.061,y,0),(.026,.028,3.49))
        for sign in (-1,1):
            z=sign*1.561
            p=x*.93
            s.lathe("plank",p,z,[(-.236,.128),(.454,.088),(.542,.116),(.607,.112),(.636,.0)],10)
            s.lathe("gunmetal",p,z,[(.512,.113),(.551,.124)],10)
            s.lathe("edgegold",p,z,[(.603,.118),(.629,.097),(.638,.0)],10)
            # A helix wound under the cleat ends in a dipped handline.
            rings=np.linspace(0.,tau*2.84,28)
            pts=[(p+.119*cos(a),.331+.0075*a,z+.119*sin(a)) for a in rings]
            line(s,pts,.024,"rope_dark",4)
        run=np.linspace(0.,1.,12)
        pts=[(x*.935,.396-.534*t*(1.-t),3.118*(t-.5)) for t in run]
        line(s,pts,.022)
        s.box("ochre",(.552*side,.007,0),(.036,.014,3.967))
    s.box("peacock",(0,.002,0),(1.052,.017,3.963),(1,3))
    # Sparse rivets pin the two short bronze strips into each side.
    for z in (-1.29,1.29):
        for side in (-1,1):
            s.box("gunmetal",(1.049*side,.003,z),(.886,.016,.051))
            for k in range(3):
                s.lathe("ochre",side*(.66+k*.33),z,[(.011,.037),(.023,.027),(.024,.0)],6)
    s.place()
