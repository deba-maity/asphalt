"""Reed mats, quilts, pillows, fires and the trail in the river sand."""
from kiln import *


def blanket():
    m=Mesh('reed_mat')
    m.box((.0,.014,.0),(.962,.028,2.093),'715237',1)
    for sign in [-1,1]:
        for x in [.378,.431]:
            m.box((x*sign,.028,.0),(.027,.006,2.083),'b68a51',1)
        for i in range(14):
            x=-.449+.068*i
            m.beam((x,.02,sign*1.026),(x+.019*sign,.017,sign*1.113),.011,'bb8744',.006,4,1,False)
    m.bulb((.0,.093,-.757),(.387,.11,.203),'ae8a58',3,12,8)
    m=Mesh('quilt')
    # Width and loft measured at the upper chest, waist, bent knee and feet.
    rows=[(-.628,.358,.367,.0),(-.612,.371,.389,.0),(-.586,.398,.395,.0),
          (-.513,.409,.387,.012),(-.369,.435,.376,.017),(-.203,.408,.343,.028),
          (-.064,.386,.317,.036),(.086,.398,.301,.042),(.218,.39,.296,.031),
          (.368,.406,.348,.022),(.432,.411,.349,.0),(.585,.393,.273,.014),
          (.718,.356,.241,.009),(.866,.328,.264,.0),(.899,.31,.218,.0),
          (.96,.28,.126,.0),(.983,.28,.036,.0)]
    forms=[]
    for z,w,h,x in rows:
        ring=[]
        for t in np.linspace(-1,1,19):
            pleat=(sin(12.*t+.61*cos(z*5.))+.78*cos(21.*t+z*7.))*.013
            y=.022+(h+pleat)*max(.0,1.-abs(t)**3.)**.83
            ring.append((x+w*t,y,z+.031*sin(6.*t+.75*z)))
        forms.append(ring)
    for k in range(len(rows)-1):
        m.grid(forms[k:k+2],'dcac68' if k in [1,11] else 'a43932' if k in [0,2,12] else 'dbb492',2 if k in [1,11] else 3 if k in [0,2,12] else 4,True)
    m.grid([[(x,.024,z+.033) for x,y,z in forms[0]],forms[0]],'ac704f',4)
    m=Mesh('camp_embers')
    for j in range(11):
        a=tau*j/11
        m.bulb((.349*cos(a),.073,.349*sin(a)),(.147,.093,.112),'5f5140',1,8,4)
    for j in range(6):
        q=tau*j/6
        m.beam((.352*cos(q),.057,.376*sin(q)),(-.146*cos(q),.174,-.123*sin(q)),.056,'392620',n=7)
    for j in range(15):
        q=tau*j/15
        m.bulb((.188*cos(q),.127+.056*sin(7.*q),.151*sin(q)),(.038,.046,.042),['d6552c','e87f38','7c3026'][j%3],0,7,4)


def make():
    blanket()
