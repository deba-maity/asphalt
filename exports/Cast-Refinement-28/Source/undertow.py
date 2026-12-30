"""Surasa's throat armour and the shadow catcher's leonine snout."""
from abyss import spline, pipe, tooth, surface, section
from atelier import norm
from math import pi, sin, cos
import numpy as np


def snarl(g,mats):
    skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
    # Pinch the bridge between the eyes. Turn the upper lip up at the two
    # canine roots and bury the nostrils in a single curved nasal plane.
    a=np.linspace(.0,2.*pi,129,endpoint=False)[None,:]
    t=np.linspace(-pi/2+.002,pi/2-.002,78)[:,None]
    x=.502*np.cos(t)*np.cos(a)*(.947+.199*np.sin(t))
    y=.228*np.sin(t)+.249*x*x
    z=.214*np.cos(t)*np.sin(a)
    high=y-.287*(abs(x)-.252)
    r=np.sqrt(((abs(x)-.264)/.108)**2+(high/.056)**2)
    axial=np.clip(z/.121,.0,1.)
    z-=axial*(.106*np.exp(-(r/.788)**2)-.024*np.exp(-((r-1.09)/.41)**2))
    z-=.017*np.exp(-(x/.016)**2)*axial
    p=np.stack([x,.857+y,2.289+z],-1)
    g.grid(onyx,p,surface(p,p-[.0,.857,2.289]))
    for s in [-1.,1.]:
        g.oval(ink,[s*.261,.859,2.383],[.082,.046,.019],33,21)
        # The jowls converge on a central groove below the nose.
        path=[[s*.056,.768,2.311],[s*.129,.637,2.241],[s*.369,.59,2.184],
              [s*.691,.689,1.993],[s*.93,.647,1.636],[s*1.068,.638,1.337]]
        spline(g,skin,path,[.062,.193,.251,.263,.184,.063],45,24)
        spline(g,ridge,[[s*.11,.697,2.367],[s*.312,.727,2.321],
                        [s*.533,.797,2.182],[s*.773,.879,1.986],
                        [s*.883,.979,1.676]],[.017,.051,.072,.078,.013],33,12)
        for j in range(3):
            arc=[[s*.081,.994+.057*j,2.183-.137*j],
                 [s*.34,1.037+.077*j,2.062-.154*j],
                 [s*.631,1.105+.081*j,1.822-.149*j],
                 [s*.893,1.195+.078*j,1.479-.111*j]]
            spline(g,skin if j!=1 else ridge,arc,[.024,.083,.048,.004],36,14)
        for i in range(4):
            seam=[s*(.379+.098*i),.552+.032*i,2.428-.061*i]
            g.oval(onyx,seam,.025,12,7)
    spline(g,ink,[[.0,.807,2.368],[.0,.67,2.362],[.0,.543,2.409],[.0,.387,2.439]],
           [.012,.02,.016,.007],19,9)


def neck(g,mats,cobra):
    skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
    # A continuous nape first. The raised ventral scales follow the
    # discrete sections so the rows narrow as the throat turns away.
    body=([[.1,-5.99,-1.18,1.17,1.44],[-.611,-4.13,-.755,1.153,1.072],
           [-.582,-3.109,-.293,1.164,1.117],[-.317,-2.176,-.099,1.129,1.148],
           [.041,-1.314,-.541,1.162,1.131],[.035,-.79,-.624,1.318,1.129],
           [0.,.361,-.536,1.243,.976],[0,.617,-.272,1.22,.826]] if cobra else
          [[.0,-5.717,-.021,2.21,2.122],[-.446,-3.719,-.459,1.893,1.319],
           [-.472,-3.015,-.733,1.536,1.219],[-.192,-2.14,-.847,1.395,1.279],
           [0.,-1.394,-.991,1.449,1.207],[0.,-.208,-.822,1.775,1.437]])
    p,v=section(body,157,96)
    if cobra:
        # In the crossing her hinge bobs to nearly 8m above the sea.
        # Let the last bend run below the troughs even at minimum size.
        depth=np.maximum(-p[:,:,1]-3.86,0.)
        p[:,:,1]-=.875*depth**2
        p[:,:,0]+=.116*depth**2
    else:
        # Simhika looks straight up out of the tide. The back of her
        # neck must go into the sea, including at the peak of the lunge.
        p[:,:,2]-=.425*np.maximum(-p[:,:,1]-2.54,0.)**2
    g.grid(skin,p,surface(p,v))
    if cobra:
        for i in range(34,112,6):
            j=np.arange(-41,-6)
            q=p[i,j].copy()+.037*v[i,j]
            mid=np.sin(np.linspace(0.,pi,len(j)))
            q[:,1]-=.157*mid**3
            g.wire(pale,q,.022+.138*mid**.561,13)
            g.wire(ridge,q+[.0,-.044,.082],.019+.047*mid,9)
            if i%12==4:
                g.wire(bronze,q+[.0,-.031,.094],.012+.018*mid,9)
    for s in (-1.,1.):
        for i in range(2 if cobra else 4):
            path=([[-.561+.873*s,-3.617,.473],[-.347+.858*s,-2.719,.59],
                   [-.164+.834*s,-2.115,.686],[.087+.976*s,-1.142,.346],
                   [1.17*s,-.47,.329],[1.347*s,.233,.17]] if cobra else
                  [[-.471+1.046*s,-3.788,.241],[-.517+.968*s,-3.123,.259],
                   [-.136+.832*s,-2.277,.297],[.928*s,-1.67,.232],
                   [1.317*s,-.806,-.069],[1.514*s,-.329,-.133]])
            path=np.asarray(path)+[s*i*.135,.029*i,-.137*i]
            spline(g,ridge if i==1 and cobra else skin,path,[.059,.131,.118,.154,.171,.045],49,19)
        if not cobra:
            for i in range(5):
                y=-1.89-.263*i
                x=-.09-.148*i
                z=.38-.051*i
                spline(g,skin,
                       [[x,y,z],[x+.566*s,y+.124,.299],[x+.969*s,y+.356,-.011],
                        [x+1.47*s,y+.832,-.405]],[.024,.145,.122,.014],37,13)
                base=np.array([s*(1.112+.027*i)-.154*i,-.982-.353*i,-.784])
                tooth(g,onyx,base,base+[s*(1.243-.103*i),.471+.372*sin(i),-.536],
                      [s*.143,.284,-.041],.297-.013*i)
