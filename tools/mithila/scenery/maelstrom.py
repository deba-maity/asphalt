"""The surrounding reefs and the breaking water in the open ocean encounters."""
from math import cos, sin, pi, tau
from random import Random

from coast import GRANITE, SHALE, FERN, OCHRE, palm, spur, cluster
from mesh import Part, add, tint


def skerry():
    m = Part()
    rng = Random(2347)
    for j in range(9):
        a = j*2.4
        x,z = 2.673*sin(a),1.862*cos(a)
        h = 1.832+.949*cos(a*4.971)
        spur(m,rng,(x,-.614,z),(1.632,1.379),h,GRANITE if j%2 else SHALE,count=8)
    spur(m,rng,(.0,-.691,.0),(2.186,1.724),4.61,SHALE,count=16,top=('68624e',11))
    for i in range(17):
        a = i*tau/17
        x,z = 1.969*sin(a),1.389*cos(a)
        h = .941+2.214*(.51+.493*cos(a*1.831))
        spur(m,rng,(x,-.591,z),(.716,.757),h,GRANITE if i%2 else SHALE,count=6,top=OCHRE)
    for j in range(9):
        a = j*2.4
        x,z = 3.838*sin(a),2.633*cos(a)
        spur(m,rng,(x,-.641,z),(.763,.812),.873+.47*sin(j*2.2),SHALE,count=6)
    return m


def breaking_wave(spiral):
    """Crests roll up out of the water, turn over and fall back.

    The same lip is partly under and partly above water. Width changes
    in the tighter inside turn. UVs give the flowing foam material a
    local basis even while the centre of the vortex moves.
    """
    m = Part()
    rng = Random(1942+int(spiral))
    segments = 5 if spiral else 7
    for i in range(segments):
        phase = i*tau/segments+rng.uniform(-.139,.096)
        arc = rng.uniform(.77,1.24)*(1.81 if spiral else 1.026)
        full = rng.uniform(.874,1.117)
        last = []
        count = 31 if spiral else 22
        for j in range(count+1):
            t = j/count
            a = phase+arc*t
            strength = (max(0.,sin(t*pi))**.573)*(.724+.242*cos(a*8.73)+.289*sin(a*13.076))
            r = full*(.943-.372*t+.044*cos(5*a+1.343*i)) if spiral else full+.067*sin(2*a)
            sw = .667+.293*sin(1.735*i)
            profile = [(-.16,-.27,.0),(-.08,.016,.21),(-.033,.299,.761),
                       (-.067,.461,1.),(.017,.359,.857),(.096,.161,.33),(.23,-.29,.0)]
            row = []
            for k,(width,h,lather) in enumerate(profile):
                curved = strength*(h+.033*sin(j*2.614+k*.72))
                y = (-.261+curved+.261*min(1.,strength*2.1))*(.611 if spiral else 1.217)
                offset = width*sw*(.761 if spiral else 1.426)
                d = r+offset
                row.append(((d*sin(a),y,d*cos(a)),(a*1.761,k/6),
                            (lather,min(1.,strength),.0,1.)))
            if last:
                for k in range(6):
                    loop = [last[k],last[k+1],row[k+1],row[k]]
                    coords,uv,pigment = zip(*loop)
                    light = [max(.001,col[0]) for col in pigment]
                    m.face((1.,.0,.0,1.),coords,uv,shade=light)
            last = row
    if not spiral:
        # Each droplet has a single phase across all its vertices. Keep
        # the splash inside the near-reef crests, clear of the jaw opening.
        for i in range(197):
            a = i*2.398
            p = rng.uniform(.81,1.113)
            size = rng.uniform(.004,.012)
            h = rng.uniform(.019,.057)
            phase = (i*.631)%1.
            origin = (p*sin(a),.0,p*cos(a))
            shell = [add(origin,(size*sin(k*tau/3),.041,size*cos(k*tau/3))) for k in range(3)]
            for k in range(3):
                dye = (.886,phase,1.,1.)
                m.face(dye,[shell[k-1],shell[k],add(origin,(.028*sin(a),h+.044,.028*cos(a)))])
                m.face(dye,[shell[k],shell[k-1],origin])
    return m


def stack():
    """An outcrop split along its sloping bedding. A salt-tolerant
    grove stands on the broad windward shelf behind the split."""
    m = Part()
    rng = Random(3241)
    profile = [(-1.741,5.611,SHALE),(.34,5.457,SHALE),(.83,5.268,GRANITE),
               (1.031,5.31,OCHRE),(1.451,4.67,SHALE),(2.641,4.56,GRANITE),
               (2.92,4.16,OCHRE),(3.11,3.31,FERN),(3.249,3.61,SHALE),
               (4.631,3.16,GRANITE),(4.821,2.411,FERN),(5.23,2.162,SHALE),
               (6.23,1.843,GRANITE),(7.271,.716,OCHRE)]
    last = []
    n = 36
    for j,(level,radius,dye) in enumerate(profile):
        row = []
        for i in range(n):
            a = i*tau/n
            fold = 1.+.361*cos(a*2+.31)+.086*cos(7*a+level*.519)+.103*sin(a*13)
            fold += .136*sin(3*a+level*.419)+.064*sin(a*9-level*.332)
            delta = .311*sin(a*3+level*.41)+.127*cos(a*8.316)+.531*sin(a+.628)
            h = level+(delta-.314*sin(a))*min(1.3,.627+.163*j)
            row.append((1.187*fold*radius*sin(a)-.416*level,h,.671*radius*fold*cos(a)))
        if last:
            for i in range(n):
                k = (i+1)%n
                left = .896+.151*sin(2.168*i)
                m.face(tint(dye,left),[last[i],last[k],row[k],row[i]],
                       shade=(.593,.704,.992,.954) if j%3 else (.913,.962,.738,.734))
        if j in (7,10):
            for i in range(1,n,2):
                if (i+j)%11==0:
                    palm(m,add(row[i],(.0,-.376,.0)),rng.uniform(.591,.814),i*2.117,True)
                else:
                    cluster(m,row[i],i*tau/n,rng.uniform(.657,1.416),('87973e',8))
        last = row
    for i in range(n):
        m.face(FERN,[(-2.961,7.76,.0),last[i-1],last[i]])
    palm(m,(-2.777,7.121,.0),.718,2.128,True)
    for k in range(19):
        a = k*tau/19
        x = 4.877*sin(a)
        z = 3.761*cos(a)
        size = rng.uniform(1.025,1.824)
        h = size*(1.41+.791*sin(a*7.742))
        spur(m,rng,(x,-.812,z),(size,size*.965),h,GRANITE if k%2 else SHALE,count=7)
    return m


def rock_surf():
    """A broken lip at the foot of each island, following the live tide."""
    m = Part()
    last = []
    for i in range(65):
        a = i*tau/64
        profile = [(.71,-.071,.34),(.827,.187,.92),(.951,.221,.927),
                   (1.046,.106,.637),(1.157,.043,.211),(1.229,-.16,.0)]
        row = []
        for r,h,foam in profile:
            d = r*(1.+.136*sin(a*4+.54)+.082*cos(a*9+r))
            y = h*(.84+.419*sin(6*a)+.298*cos(17*a))
            row.append(((d*sin(a),y,d*cos(a)),(a*2.75,r),foam))
        if last:
            for j in range(5):
                points,uv,light = zip(last[j],last[j+1],row[j+1],row[j])
                m.face((1.,.0,.0,1.),points,uv,shade=light)
        last = row
    return m


def parts():
    return {'SerpentSkerry':skerry(), 'TwinStacks':stack(),
            'BreakingWave':breaking_wave(False),'Undertow':breaking_wave(True),
            'TidalRim':rock_surf()}
