"""Pampa's shallow overflows and the low stepping-stone route.

The two pools meet the actual sloping district bank at Z=42. The apron
uses the same sampling pitch and scallops as district.river_banks().
"""
from math import cos, floor, pi, sin, tau
from random import Random

from mesh import Part, add, mul, tint
from pampa import DARK, SLATE, WARM
from rivers import stone, tuft
from streambed import smooth

PROFILE = [(-.51,-.012),(-.106,.004),(.108,-.007),(.362,-.043),
           (.62,-.152),(.863,-.259),(1.21,-.404)]
BLOCKS = [
    (-27.4,36.4,.686,.517,.131),(-27.85,37.636,.54,.363,-.602),
    (-28.1,38.9,.563,.481,.531),(-28.82,39.732,.462,.326,-.741),
    (-29.6,40.4,.613,.524,.932),(-30.416,40.339,.49,.372,.147),
    (-31.313,40.541,.633,.419,.145),(-32.3,40.3,.579,.512,-.734),
    (-32.717,39.49,.492,.371,-.531),(-33.219,38.667,.562,.442,-.832),
    (-33.4,37.6,.619,.527,.311),(-34.36,37.17,.447,.363,-.551)]
RAIN = [
    (-35.39,41.71),(-34.64,40.56),(-34.06,38.786),(-33.49,38.051),
    (-32.077,37.837),(-31.22,38.111),(-30.38,37.647),(-29.38,37.596),
    (-28.619,37.891),(-27.736,37.665),(-26.991,38.219),(-26.512,40.051),
    (-25.84,41.721)]
LOTUS = [
    (-20.551,41.747),(-20.031,41.16),(-19.321,40.747),
    (-18.341,40.818),(-17.561,40.631),(-16.491,40.776),
    (-15.871,41.093),(-15.43,41.761)]


def shelf(i):
    x = i*.551
    bend = .27*sin(.633*x+42.)+.17*sin(1.144*x-.198*42.)+.114*cos(3.18*x+.646*42.)
    gap = min(abs(abs(x)-33.),abs(x-31.),abs(x+22.))
    spread = (1.+bend)*(.47+.53*smooth(1.88,4.12,gap))
    return [(x,y+(.006*sin(x*3.54+42.+k*.9) if k else .0),42.+z*spread)
            for k,(z,y) in enumerate(PROFILE)]


def limit(x, points):
    if x<points[0][0] or x>points[-1][0]:
        return 41.817
    for (a,b),(c,d) in zip(points,points[1:]):
        if a<=x<=c:
            t = smooth(a,c,x)
            return b+(d-b)*t+.048*sin(9.93*x)*sin(t*pi)


def edge_gap(x,z):
    # Encode stone rims in the water mesh so foam and small reflected
    # highlights line up with the crossing without a texture lookup.
    radius = 1.
    for cx,cz,a,b,yaw in BLOCKS[1:11]:
        if abs(x-cx)>1.33 or abs(z-cz)>1.33:continue
        u,v = x-cx,z-cz
        dx = u*cos(yaw)-v*sin(yaw)
        dz = u*sin(yaw)+v*cos(yaw)
        d = ((dx/a)**2+(dz/b)**2)**.5
        radius = min(radius,.367*(d-.746))
    return min(1.,max(.0,radius+.287))


def shallows():
    """Nonuniform sampling spends the vertices around the wet stones."""
    m = Part()
    for bank,divisions in [(RAIN,5),(LOTUS,3)]:
        start = floor(bank[0][0]/.551)
        end = floor(bank[-1][0]/.551)+2
        last = []
        for j in range((end-start)*divisions+1):
            i = start+j//divisions
            w = j/divisions-(i-start)
            bankline = [add(mul(a,1.-w),mul(b,w)) for a,b in zip(shelf(i),shelf(i+1))]
            x = bankline[0][0]
            far = bankline[1][2]
            reach = limit(x,bank)
            reach = min(reach,far-.07)
            taper = smooth(bank[0][0]-.081,bank[0][0]+.227,x)*(1.-smooth(bank[-1][0]-.219,bank[-1][0]+.094,x))
            surface = .032 if bank is RAIN else .023
            row = []
            n = 31 if bank is RAIN else 11
            for k in range(n+1):
                t = k/n
                z = reach+t*(far-reach)
                depth = smooth(.0,.256,z-reach)
                height = surface+.004*sin(1.77*x+.34*z)
                y = -.014+(height+.014)*depth*taper
                row.append((x,y,z))
            # Lay a film over the earth lip. Continue below the main
            # surface at -18 cm so the two sheets intersect cleanly.
            for k,p in enumerate(bankline[2:]):
                h = p[1]-.056+taper*(.056+[.035,.044,.071,.061,.053][k])
                row.append((x,h,p[2]))
            if last:
                for k in range(len(row)-1):
                    nodes = [last[k],last[k+1],row[k+1],row[k]]
                    uv = [(edge_gap(a,z),min(1.,max(.0,(z-41.97)*1.76))) for a,b,z in nodes]
                    v = [smooth(-.008,.029,p[1]) for p in nodes]
                    # The shader derives surface normals from the current.
                    m.face((1.,.0,.0,1.),nodes,uv=uv,shade=v,normals=[(.0,1.,.0)]*4)
            last = row
    return m


def stepping(m,rng,index,x,z,a,b,yaw):
    """Broad foot-polished tops, chips on the water side, level landings."""
    col = [SLATE,WARM,DARK,SLATE][index%4]
    dye = [('82735c',7),('a48967',7),('70675a',7)][index%3]
    count = 11
    angles = [(tau*(k+rng.uniform(-.166,.166))/count,rng.uniform(.833,1.169)) for k in range(count)]
    # Two shelves just under the surface reveal the break in the
    # current. Keep the rest clear of the highest crest by 8 mm.
    under = index in (4,7)
    y = .017 if under else .056+.004*cos(2.174*index)
    with m.place((x,.0,z),yaw):
        last = []
        for height,radius in [(-.16,1.107),(.003,1.),(y*.671,.914),(y,.794),(y+.003,.438)]:
            row = []
            for k,(angle,f) in enumerate(angles):
                uneven = .0027*sin(2.731*k+1.4*index)
                row.append((sin(angle)*f*a*radius,height+uneven,cos(angle)*f*b*radius))
            if last:
                for j in range(count):
                    tone = tint(dye if radius<.812 else col,1.062+.124*cos(j*2.589+index))
                    m.face(tone,[last[j-1],last[j],row[j],row[j-1]],shade=(.773,.841,1.161,1.202))
            last = row
        for j in range(count):
            m.face(dye,[(.0,y+.003,.0),row[j-1],row[j]],shade=(1.164,1.178,1.191))


def stones():
    m = Part()
    rng = Random(4473)
    for i,block in enumerate(BLOCKS):
        stepping(m,rng,i,*block)
    # Gravel, rushes and occasional larger slabs interrupt the straight
    # lip where the rock pools cross the shore apron.
    for i,(x,z,scale) in enumerate([
            (-35.228,41.7,.446),(-34.581,41.862,.249),(-34.221,40.592,.417),
            (-32.391,42.01,.207),(-31.843,41.783,.316),(-30.891,41.557,.184),
            (-29.14,41.72,.421),(-28.43,41.443,.226),(-28.071,41.81,.173),
            (-26.991,40.22,.28),(-26.136,41.454,.618),(-25.681,41.887,.492),
            (-20.564,41.681,.277),(-19.941,41.996,.192),(-15.537,41.859,.328)]):
        stone(m,rng,(x,-.056,z),(scale,.511*scale,.783*scale),8)
        if i%3!=1:tuft(m,rng,(x-.217,-.037,z+.147),scale*1.571,8)
        for j in range(6):
            axis = scale*(.134+.181*rng.random())
            p = x+rng.uniform(.184,.723),-.014,z+rng.uniform(-.183,.174)
            stone(m,rng,p,(axis,.574*axis,.911*axis),5)
    for bank in (RAIN,LOTUS):
        n = 51 if bank is RAIN else 24
        x0,x1 = bank[0][0],bank[-1][0]
        for i in range(n):
            x = x0+(x1-x0)*(i+.417)/n
            z = limit(x,bank)
            scale = rng.uniform(.034,.114)
            p = (x,-.016,z+rng.uniform(-.221,.119))
            stone(m,rng,p,(scale,scale*.597,scale*.769),5)
            if i%3==1 and bank is RAIN and -32.3<x<-29.4:
                tuft(m,rng,p,rng.uniform(.197,.381),7)
    return m


def parts():
    return {"PampaOverflow":shallows(),"WetCrossing":stones()}
