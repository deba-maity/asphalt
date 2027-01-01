"""A regent's outdoor court at Nandigrama. The paduka rest at 512 mm.

Neither district is a palace. Retain the two standards and the original
processional parasol, then use incised wood, woven cloth and bamboo at
the same sites as the earlier low seat, mat and banner posts.
"""
from math import pi, cos, sin, tau

from audience import JADE, RUBY, halo
from mesh import Part, tint
from metalwork import facets
from palace import BRONZE, CREAM, GOLD, ROSE, flower, urn
from regalia import arch_band, drop
from rivers import CANE, binding, line

ROSEWOOD = ("6f3023", 3)
TEAK = ("ae6331", 3)
TERRACOTTA = ("9b4335", 0)
CRIMSON = ("912036", 6)
WARP = ("d59139", 6)
MARIGOLD = ("eb8827", 0)
JASMINE = ("fff1c9", 0)
LEAF = ("546737", 0)


def edging(m, width, depth, x, y, z, radius, count):
    # A line of woven diamonds. Keep the gilt edging and the centre in one mesh.
    m.box(WARP, (x,y,z), (width,.003,depth))
    for i in range(count):
        a = x+(i-(count-1)*.5)*width/count
        m.face(CRIMSON, [(a-radius,y+.002,z), (a,y+.002,z+radius),
                        (a+radius,y+.002,z), (a,y+.002,z-radius)])


def seat():
    m = Part()
    # The front edge stops at +.41. Bharata kneels at +.741 and the
    # petition rests on the lower platform at +.59, height .079.
    m.box(ROSEWOOD, (0,.036,0), (1.528,.083,1.231), bevel=.081, lower=.37)
    m.box(BRONZE, (0,.064,0), (1.539,.013,1.234), bevel=.079)
    m.box(GOLD, (0,.079,0), (1.447,.004,1.114), bevel=.073)
    m.box(ROSE, (0,.082,0), (1.394,.004,1.096), bevel=.071)
    for side in (-1,1):
        for z in (-.331,.326):
            x = side*.435
            m.profile(TEAK, x, z, [(.078,.078), (.116,.086), (.141,.073), (.151,.047),
                      (.204,.06), (.251,.038), (.293,.079), (.316,.081)], 12, flutes=.094)
            for y in (.12,.287):
                m.profile(GOLD, x, z, [(y,.08), (y+.012,.08)], 12)
    m.box(ROSEWOOD, (0,.334,0), (1.045,.116,.824), bevel=.031)
    m.box(BRONZE, (0,.29,0), (1.053,.018,.828), bevel=.034)
    for side in (-1,1):
        with m.place(yaw=pi*.5*side):
            for i in range(-3,4):
                flower(m,(i*.094,.339,.528),.041,6)
    for i in range(-4,5):
        flower(m,(i*.103,.339,.419),.044,6,i%2==0)
    m.box(GOLD, (0,.399,0), (1.098,.036,.889), bevel=.044)
    m.box(ROSEWOOD, (0,.431,0), (1.077,.029,.872), bevel=.049)
    m.box(CRIMSON, (0,.478,.026), (1.006,.068,.781), bevel=.047)
    m.box(WARP, (0,.477,.026), (1.013,.009,.786), bevel=.048)
    for side in (-1,1):
        with m.place(yaw=side*pi*.5):
            edging(m, .641,.061,-side*.026,.513,.431,.021,12)
    edging(m,.916,.047,0,.513,.351,.016,19)
    for j in range(48):
        a = j*tau/48
        phase = cos(a)*.288+.032
        # Silk stitch outlines the area where the sandals will be put down.
        x = sin(a)*.347
        mat = WARP if j%3 else CREAM
        m.face(mat, [(x-.016,.513,phase), (x,.513,phase+.009),
                     (x+.016,.513,phase), (x,.513,phase-.009)])
    m.box(ROSEWOOD, (0,.813,-.424), (.89,1.018,.113), bevel=.044)
    m.box(TERRACOTTA, (0,.913,-.365), (.814,.801,.027), bevel=.027)
    for i in range(-3,4):
        m.box(tint(TEAK, .841+.059*sin(i*2.739)), (i*.11,.729,-.343), (.104,.403,.033))
        flower(m,(i*.11,.612,-.326),.041,7,i%2==0)
        m.box(GOLD, (i*.11,.799,-.323), (.007,.247,.009))
    with m.place((0,1.053,-.32), scale=.229):
        halo(m, 28)
    for side in (-1,1):
        x = side*.445
        m.profile(TEAK,x,-.429,[(.387,.08),(.51,.068),(.543,.041),
                  (1.132,.037),(1.171,.076),(1.26,.06),(1.351,.044)],12,flutes=.124)
        for y in (.542,.671,.924,1.119,1.236,1.319):
            r=.067 if y>=1.18 else .052
            m.profile(GOLD,x,-.429,[(y,r),(y+.019,r)],12)
        urn(m,x,1.337,-.429,.132)
        for j in range(4):
            flower(m,(side*.334,.797+j*.12,-.323),.042,8)
    with m.place((0,0,-.429)):
        path = [(i*.038,1.24+.138*(1.-abs(i/12))**.641) for i in range(-12,13)]
        arch_band(m,path,.083,.09,JADE)
    # A ring of real flower heads follows the perimeter of the plinth.
    for i in range(42):
        a=i*tau/42
        if abs(sin(a))<.351 and cos(a)>0:
            continue
        p=(.648*sin(a),.106+.007*sin(a*11),.502*cos(a))
        facets(m,p,(.048,.036,.049),[MARIGOLD, JASMINE, MARIGOLD, RUBY][i%4],7,4)
    return m


def mat():
    m=Part()
    m.box(CRIMSON,(0,.004,0),(1.353,.014,1.414),bevel=.018)
    for i in range(4):
        with m.place(yaw=i*pi*.5):
            edging(m,1.242,.081,0,.014,.581,.032,16)
            m.box(JASMINE,(0,.013,.51),(1.037,.006,.012))
            m.box(WARP,(0,.014,.639),(1.286,.005,.008))
    for side in (-1,1):
        for i in range(36):
            x=(i-17.5)*.036
            m.branch(CREAM,(x,.009,side*.7),(x+.002,.002,side*(.757+.009*sin(3.76*i))),
                     .006,.012,4)
    for j in range(16):
        with m.place(yaw=j*tau/16):
            y=.019 if j%2 else .018
            paint = TERRACOTTA if j%2 else WARP
            m.face(paint,[(-.058,y,.237),(0,y,.464),(.058,y,.237),(0,y,.141)])
    m.profile(WARP,0,0,[(.018,.226),(.021,.197)],32)
    return m


def standards():
    m=Part()
    span=2.693
    z=-1.929
    # The curved festoon hangs between the two existing kovidara poles.
    for side in (-1,1):
        x=side*span
        m.box(TEAK,(x,.166,z),(.477,.386,.477),bevel=.066)
        m.profile(BRONZE,x,z,[(.354,.233),(.411,.211),(.508,.164),(.596,.181)],12)
        m.profile(ROSEWOOD,x,z,[(.594,.144),(.923,.132),(.967,.128),(3.722,.096)],12,flutes=.103)
        for y in (.628,.787,.924,1.386,2.367,3.084,3.482,3.646):
            r=.151-.042*y/3.65
            m.profile(GOLD,x,z,[(y,r),(y+.056,r+.013)],12)
        for i in range(3):
            flower(m,(x+i*.127-.127,.199,z+.247),.061,8)
        for j in range(2):
            binding(m,x,z,3.281+j*.379,.121)
            m.branch(TEAK,(x,3.349+j*.387,z),(x,3.349+j*.387,z+.597),.051,.044,8)
            drop(m,x,3.342+j*.38,z+.491,.422-.251*j,.089-.056*j)
        m.branch(CANE,(x,2.839,z),(x,3.343,z+.421),.038,.031)
    for strand in range(2):
        sag=.622+strand*.243
        top=3.71-strand*.092
        line(m,(-span,top,z),(span,top,z),sag,.012)
        for j in range(51):
            t=j/50
            x=span*(2*t-1)
            y=top-4*sag*t*(1-t)
            petals=JASMINE if strand else MARIGOLD
            facets(m,(x,y,z),(.073,.068,.064),petals if j%5 else RUBY,6,4)
            if strand==1 and j%2==0:
                m.face(LEAF,[(x-.069,y-.031,z),(x-.033,y-.211,z+.069),
                             (x+.019,y-.302,z+.097),(x+.052,y-.116,z+.061)])
                if j%10==0:drop(m,x,y,z,.269,.076)
    return m


def parts():
    return {"RegentSeat":seat(),"RegentWeave":mat(),"Kovidara":standards()}
