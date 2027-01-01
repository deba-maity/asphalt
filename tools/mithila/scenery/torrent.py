"""Dandaka's two monsoon routes and the dry chamber above the river."""
from math import cos, sin, tau, pi
from random import Random
from mesh import Part, add, mul, sub, tint, unit
from contact import contact, trunk
from rivers import FIBRE, OAK, WOOD, ROPE, CANE, MUD, line, pile, stone, rush, tuft, binding
from woodland import ginger


def offset(rope, z):
    # Keep the actual crossing_offset curve including its 1.55 m stations.
    step = min(7., max(0., (5.4-z)/1.55))
    lower = int(step)
    span, bend = (.45, .7) if rope else (.74, 1.18)
    x = sin(bend*lower)*(1+lower-step)+sin(bend*(lower+1))*(step-lower)
    u = min(1., max(0., (z+8.34)/2.89))
    return x*span*u*u*(3.-2.*u)


def drift():
    m = Part()
    a, b = (-1.72, 0, 0), (1.57, 0, .37)
    m.branch(WOOD, a, b, .131, .194, 11, caps=True)
    m.branch(OAK, b, add(b, (.031,.0,.0)), .172, .151, 11, caps=True)
    for j in range(4):
        p = (j*.61-1.21, 0, .06+j*.071)
        q = add(p, (-.23, .214, .473 if j%2 else -.612))
        m.branch(WOOD, p, q, .076, .027, 7)
        m.branch(OAK, q, add(q, (-.05, .033, .081*(2*(j%2)-1))), .021, .009, 5)
    for i in range(7):
        angle = i*tau/7
        p = add(a,(0,.109*cos(angle),.116*sin(angle)))
        m.branch(OAK,p,add(p,(-.154+.072*sin(4*angle),.028*cos(angle),.0)),.034,.011,4)
    return m


def parts():
    gate, slip = Part(), Part()
    result = {'FloodSnag': drift(), 'Handline': handrail(gate),
              'RockFord': stepping(slip), 'SlidingStone': slip,
              'RiverReach': riverbed(), 'BridgeWake': wake(False), 'FordWake': wake(True)}
    for i, code in enumerate('ABCDEFGH'):
        result['ReedSpan'+code] = planks(i,gate)
    result['BrokenSpan'] = gate
    result.update(debris())
    result['BridgeShade'] = bridge_shade()
    result['SnagBank'] = snag_edge()
    return result


def cavehouse():
    import refuge_site
    import refuge_path
    return {**refuge_site.parts(), **refuge_path.parts()}



DARK = ('856149', 3)
POLE = ('ba8d5d', 3)
LASH = ('ca9953', 0)
BAND = ('a3412e', 0)
CLOTH = ('d9b266', 6)
SLABS = [(.932,.836,.063,1.), (.762,.924,.117,1.), (.691,.818,.07,1.), (.941,.981,.116,1.)]


def coil(m, p, axis, reach, radius, loops, turns=8):
    """Bindings around a rail. The tail end crosses the same pole."""
    side = unit((axis[1], -axis[0], 0))
    along = (0, 0, 1)
    prev = None
    for i in range(loops*turns+1):
        angle = tau*i/turns
        about = add(mul(side, cos(angle)*radius), mul(along, sin(angle)*radius))
        here = add(add(p, about), mul(axis, reach*(i/(turns*loops)-.5)))
        if prev:
            m.branch(LASH if i%7==1 else FIBRE, prev, here, .019, sides=4)
        prev = here
    m.branch(LASH, p, add(prev, (.043, -.126, .081)), .016, .009, 5)


def handrail(gate):
    m = Part()
    for s in (-1, 1):
        heads = []
        for j in range(10):
            z = 6.97-j*1.55
            x = offset(True,z)
            held = s==1 and j in (2,3)
            height = 1.133+.08*cos(j*1.783)
            if s>0 and j in (2,3,4,5):
                height *= .53 if j in (3,4) else .76
            radius = .066 if j%9 else .092
            base = (x+1.174*s, -.548, z)
            top = add(base, (.086*s, height+.574, -.023))
            axis = unit(sub(top,base))
            end = add(top, mul(axis,-.147))
            heads.append(end)
            use = gate if held else m
            use.branch(POLE,base,top,radius*1.3,radius,9,caps=True)
            use.branch(BAND,add(top,mul(axis,-.261)),add(top,mul(axis,-.211)),
                       radius+.007,radius+.004,9)
            use.branch(DARK,add(top,mul(axis,-.346)),add(top,mul(axis,-.282)),
                       radius+.011,radius+.007,9)
            coil(use,end,axis,.105,radius+.021,3)
            if not held:
                m.branch(DARK,add(base,(-.338*s, .012, .0)),
                         add(base,(.031*s,.733, .0)), .061, .037, 6)
            if j==0:
                continue
            old = heads[j-1]
            broken = s>0 and j in (2,3,4)
            rope = gate if broken else m
            dip = .483 if broken and j==4 else .242 if broken else .147
            line(rope,old,end,dip,.033)
            near = (old[0], -.043, old[2])
            far = (end[0], -.043,end[2])
            rope.branch(DARK,near,far,.066,.064,8)
            if broken:
                continue
            # A woven guard with a slack top, woven diagonals and a low
            # rope. Its feet are outside the party's walking arc.
            last = near
            for k in range(1, 7):
                t = k/6
                q = add(old,mul(sub(end,old),t))
                q = add(q,(0,-4*dip*t*(1-t),0))
                low = (q[0],-.023,q[2])
                join = q if k%2 else low
                rope.branch(LASH if k%2 else FIBRE,last,join,.013,.017,4)
                if k%2:
                    rope.branch(ROPE, low, q, .011,.012,4)
                    rope.branch(CLOTH, add(q,(0.,-.049,.044)),add(q,(0.,-.034,-.049)),.033,.028,6)
                last = join
        for i, sign in [(0,1),(9,-1)]:
            p = heads[i]
            x, z = p[0]+.762*s, p[2]+.879*sign
            pile(m, x, z, .53,.118)
            line(m, p, (x,.381,z),.071,.039,ROPE)
            line(m, add(p,(0,-.15,0)), (x,.422,z),.034,.024)
    # A single unbroken vine takes the load around the outside of the
    # upstream rail. It trails in the current where the posts lean.
    last = None
    for i in range(47):
        t = i/46
        z = 6.97-13.95*t
        x = offset(True,z)-1.248-.183*sin(t*pi)-.051*sin(t*29.)
        y = 1.127-.857*sin(t*pi)+.119*sin(t*33.)
        p = (x,y,z)
        if last:
            m.branch(('84724b',3),last,p,.059,.055,6)
        if i%7==3:
            fork = add(p,(-.207,-.127,.029))
            m.branch(DARK,p,fork,.033,.011,4)
            for j in range(4):
                tip = add(fork,(-.081+.086*sin(j*1.88),-.257+.17*cos(j),.149*sin(j)))
                side = add(fork,(-.05,-.118,.094*sin(j)))
                m.face(('8b934b',8),[fork,side,tip],shade=(.63,1.,.84))
                m.face(('6a8247',8),[fork,tip,side],shade=(.71,.842,1.))
        last = p
    return m


def board(m, shade, start, end, z, top, phase):
    # Lay the wood grain along each sawn face, independent of the
    # continuous bark UVs used on the rough upright poles.
    foot = [(start,z+.079), (end,z+.079), (end,z-.079), (start,z-.079)]
    base = [(x,top-.117,v) for x,v in foot]
    line = [(x,top-.016,v) for x,v in foot]
    rim = [(x,top,z+.827*(v-z)) for x,v in foot]
    def uv(row):
        return [(phase+1.431*(v-z)+.072*y,x*.528+phase) for x,y,v in row]
    for i in range(4):
        j = (i+1)%4
        side = [base[i],base[j],line[j],line[i]]
        m.face(shade,side,uv=uv(side),shade=(.312,.391,.672,.62))
        if i%2:
            # The end grain remains square.
            m.face(DARK,[line[i],line[j],rim[j],rim[i]],uv=uv([line[i],line[j],rim[j],rim[i]]))
        else:
            edge = [line[i],line[j],rim[j],rim[i]]
            m.face(shade,edge,uv=uv(edge),shade=(.573,.613,.961,.896))
    m.face(shade,rim,uv=uv(rim))
    m.face(DARK,base,reverse=True)
    # Backing strips lie below the narrow joints in the deck.
    m.face(DARK,[(start,-.041,z+.087),(end,-.041,z+.087),
                 (end,-.041,z-.087),(start,-.041,z-.087)])


def planks(i, gate):
    # All eight floats have their own hinge and retain a gentle roll.
    # Seat each crossbeam on the bend of the woven rails at its own Z.
    m = Part()
    rng = Random(526+i)
    middle = 5.4-i*1.55
    px = offset(True,middle)
    for j in range(9):
        local = (4-j)*1.55/9
        z = middle+local
        x = offset(True,z)
        left = x-rng.uniform(1.284,1.386)
        right = x+rng.uniform(1.263,1.338)
        opening = 2.53<z<4.613
        edge = x+rng.uniform(.418,.506) if opening else right
        shade = tint(POLE,rng.uniform(.893,1.173))
        top = .002+rng.uniform(-.007,.007)
        board(m, shade, left-px, edge-px, local, top, 1.783*z)
        if opening:
            board(gate,tint(shade,.91),edge+.014,right,z,top,1.783*z)
            for n in range(3):
                m.branch(CANE,(edge-.034-px,top-.04,local+.044*(n-1)),
                         (edge+.02*n-px,top-.019,local+.061*(n-1)),.017,.003,5)
        for sign in (-1,1):
            taper = sign*(.969+.021*cos(z))
            shape = gate if sign==1 and opening else m
            a = (x+taper-(.0 if shape==gate else px),top-.081,z if shape==gate else local)
            shape.branch(BAND,a,add(a,(0,.092,0)),.036,.034,8,caps=True)
            b = add(a,(.136*sign,.089,0))
            for v in (-.021, .021):
                shape.branch(LASH if not j%3 else FIBRE,add(b,(v,0,.089)),
                             add(b,(v,0,-.089)),.017,sides=5)
    for x in (-.78, .184):
        for j in (-1,1):
            m.branch(WOOD,(x,-.184,0),(x+offset(True,middle+.789*j)-px,-.188,.789*j),.086,.079,7)
    return m


def block(m, rng, ends, depth):
    # Each flat clast has its own broken corner, a tide lip, an iron
    # seam below it and a darker continuation below the waterline.
    colour = rng.choice(SLABS)
    m.face((.421,.516,.396,1.), [(px,-.036,pz) for px,pz in ends])
    x = sum(p[0] for p in ends)*.25
    y = rng.uniform(.006,.017)
    z = sum(p[1] for p in ends)*.25
    contour = []
    for i, p in enumerate(ends):
        for distance, t in [(-1, rng.uniform(.051,.29)), (1, rng.uniform(.096,.291))]:
            q = ends[(i+distance)%4]
            contour.append((p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t))
        q = ends[(i+1)%4]
        contour.append(((p[0]+q[0])*.5+rng.uniform(-.061,.061),
                        (p[1]+q[1])*.5+rng.uniform(-.067,.067)))
    before = []
    for level, extent, sun in [(-depth,1.074,.473),(-.196,1.043,.516),(-.149,.963,.574),
                               (-.112,1.004,.724),(-.047,.979,.781),(-.019,.934,.897),(.0,.82,1.)]:
        edge = []
        for px,pz in contour:
            r = extent+.038*sin(13.41*px-5.337*pz+4.2*level)
            at = y+level+.013*sin(9.43*px+7.85*pz)
            edge.append((x+(px-x)*r,at,z+(pz-z)*r))
        if before:
            for j in range(len(edge)):
                k = (j+1)%len(edge)
                m.face(colour,[before[j],before[k],edge[k],edge[j]],shade=(last,last,sun,sun))
        before,last = edge,sun
    for j in range(len(edge)):
        m.face(colour, [(x,y+.004,z),edge[j],edge[(j+1)%len(edge)]],
               shade=(1.,.861,.924))


def stepping(slip):
    rng = Random(355)
    m = Part()
    rows = []
    for i in range(10):
        z = 6.175-min(i,1)*.775-max(i-1,0)*1.55
        mid = offset(False,z)
        broken = 2.26<z<4.811
        ends = [-1.814+.167*cos(z),-.618+.224*cos(z*1.782),
                (.887 if broken else .581)+.171*sin(z*2.1),1.771+.169*sin(2.41*z)]
        rows.append([(mid+dx,z+rng.uniform(-.244,.244)) for dx in ends])
    for i in range(len(rows)-1):
        a, b = rows[i],rows[i+1]
        for j in range(3):
            out = slip if j==2 and i in [1,2,3] else m
            block(out, rng, [a[j],a[j+1],b[j+1],b[j]], .622)
    for i in range(29):
        z = rng.uniform(-5.31,5.31)
        sign = 1 if i%2 else -1
        if sign>0 and 1.97<z<5.:continue
        loc = offset(False,z)+sign*rng.uniform(1.882,2.13)
        stone(m,rng,(loc,-.209,z),(rng.uniform(.152,.402),rng.uniform(.147,.314),.441),7)
    return m


def wake(stepping):
    # U follows the curved seam between the route and the near water.
    # The top of the foam is displaced in the shader, overtopping the
    # bottom lip of each step as the current builds.
    m = Part()
    before = []
    for j in range(45):
        z = 5.12-10.24*j/44
        centre = offset(not stepping,z)
        row = []
        for k in range(-28,29):
            distance = k/28
            x = distance*(4.818+5.24*distance*distance)
            # Preserve waves through the importer's distance bands. A
            # planar grid would collapse into a handful of large triangles.
            h = -.137+.011*cos(5.13*z+6.81*x)+.007*sin(8.751*z-4.16*x)
            row.append((x+centre,h,z))
        if before:
            for k in range(len(row)-1):
                points = [before[k],before[k+1],row[k+1],row[k]]
                m.face((1.,1.,1.,1. if stepping else 0.), points,
                       uv=[(x-offset(not stepping,pz),pz) for x,_,pz in points],
                       normals=[(0,1,0)]*4)
        before = row
    return m


def riverbed():
    m = Part()
    rng = Random(668)
    for side in (-1,1):
        for x in (-4.13,4.37):
            width = rng.uniform(1.36,2.19)
            for i in range(11):
                z = (5.361+rng.uniform(-1.041,.996))*side
                spot = x+rng.uniform(-width,width)
                size = rng.uniform(.263,.782)
                stone(m,rng,(spot,-.19,z),(size,size*.701,size*.821),7)
            for i in range(5):
                spot = x+rng.uniform(-width,width)
                z = (5.81+rng.uniform(-.562,.795))*side
                if i%2:
                    rush(m,(spot,-.061,z),rng.uniform(.51,1.37),i*2.7,False)
                else:tuft(m,rng,(spot,-.029,z),rng.uniform(.391,.832),9)
                for j in range(4):
                    loc = spot+rng.uniform(-.832,.851),-.018,z+rng.uniform(-.151,.631)*side
                    tuft(m,rng,loc,rng.uniform(.066,.381),4)
            ginger(m,(x-.24,-.081,6.091*side),rng.uniform(.63,1.097),side*1.6,False)
    return m


def bridge_shade():
    ink = Part()
    for side in (-1,1):
        for j in [0,1,8,9]:
            z = 6.97-j*1.55
            x = offset(True,z)+side*1.174
            contact(ink,(x,0,z),(.348,.422),.611)
            trunk(ink,(x,0,z),(x+.081*side,1.217,z-.023),.146,.331)
            if j in (0,9):
                foot = (x+.836*side,0,z+(.879 if j==0 else -.879))
                contact(ink,foot,(.361,.373),.527)
                trunk(ink,foot,add(foot,(0,.53,0)),.158,.334)
    return ink


def high_water(m, ink):
    # A pale line of lodged grass marks the same height on the remnants
    # of the fence. Both posts stand outside the approach to the marker.
    for sign, origin, height in [(-1,(-7.946,-.094,21.19),1.339),
                                 (1,(-1.622,-.071,18.53),.936)]:
        with m.place(origin):
            for a,b,wood in [(0,.809,DARK),(.809,.884,CANE),(.884,height,POLE)]:
                m.branch(wood,(0,a,0),(0,b,0),.153-.03*a,.153-.03*b,9,caps=True)
            binding(m,0,0,.621,.146)
            binding(m,0,0,.212,.157,2)
            m.branch(WOOD,(0,.374,0),(1.23*sign,-.056,-.431),.094,.083,7,caps=True)
            m.branch(CANE,(-.36*sign,.851,.063),(.491*sign,.921,.017),.029,.015,5)
            for i in range(14):
                x = .23*sin(.673*i)
                stem = (x,.849+.061*x*sign,.129+.028*cos(i))
                tip = (x+.073+cos(i)*.154,.667+.126*sin(i*4.61),.276)
                m.branch(ROPE if i%2 else CANE,stem,tip,.014,.008,4)
        x,_,z = origin
        contact(ink,origin,(.619,.642),.71)
        trunk(ink,(x,0,z),(x,height,z),.198,.372)


def rainpool(m, earth, water, rng):
    # Short muddy pools trace the course of the storm water.
    for j in range(5):
        cx = -4.93+.651*j+.71*sin(5.2*j)
        cz = 22.21-j*3.24
        reach = rng.uniform(1.421,1.86)
        radius = rng.uniform(.418,1.136)
        last, last_water = [], []
        for i in range(17):
            t = i/16
            x = cx+.317*sin(3.151*t+1.85*j)+.196*cos(t*5.21+j*3.42)
            z = cz+(1.-2*t)*reach
            r = radius*(.086+sin(t*pi)**.67)*(.817+.117*sin(z*3.35)+.165*cos(4.81*z))
            row = []
            for side in (-1,1):
                x1 = x+side*r
                edge = (.461+.191*cos(z*3.173+side*3.93))*side
                row.append([(x+.744*side*r,-.012,z),
                            (x1,.016+.007*sin(5.81*z+side),z),
                            (x1+edge*.381,.021+.011*cos(3.69*z+side),z),
                            (x1+edge,.011,z),(x1+1.721*edge,-.034,z)])
            wet = [(x+r*u,.004+.002*cos(4.61*z+u),z)
                   for u in (-1.,-.73,.0,.73,1.)]
            if last:
                for k in range(4):
                    q = [last_water[k],last_water[k+1],wet[k+1],wet[k]]
                    water.face(('779587',0),q,
                               uv=[((i-1)/16,k/4),((i-1)/16,(k+1)/4),(t,(k+1)/4),(t,k/4)],
                               normals=[(0,1,0)]*4)
                for s in range(2):
                    light = (.214,.457,.681,.966,1.)
                    for k in range(4):
                        earth.face((1.,1.,1.,.5),[last[s][k],last[s][k+1],row[s][k+1],row[s][k]],
                                   shade=(light[k],light[k+1],light[k+1],light[k]),reverse=s==0)
            if i%3==1:
                side = 1 if i%2 else -1
                tip = (x+side*(r+.061),.013,z)
                for k in range(3):
                    p = add(tip,(rng.uniform(-.189,.174),-.024,rng.uniform(-.11,.233)))
                    d = rng.uniform(.051,.147)
                    stone(m,rng,p,(d,.461*d,.629*d),5)
                tuft(m,rng,add(tip,(.09*side,.0,.162)),rng.uniform(.107,.286),5)
                for k in range(4):
                    a = add(tip,(.25*side+.074*sin(k),.017,.117*cos(k)))
                    b = add(a,(.147*cos(z*1.326),.0,.371*sin(j+2*k)))
                    m.branch(ROPE if k%2 else WOOD,a,b,.013,.005,3)
            last, last_water = row, wet


def broken_thatch(m, ink):
    # Remnants of Venu's roof above the waterline. Wattle on two split
    # joists, with a jar and the remains of the net caught beneath them.
    rng = Random(291)
    at = (21.864,.0,45.632)
    with m.place(at,.371):
        for z in (-.635,.071,.691):
            y = .312+.337*z
            m.branch(POLE,(-1.767,y,z),(1.416,y,z),.075,.068,7,caps=True)
        for i in range(25):
            x = -1.46+.104*i
            z1 = rng.uniform(-.911,-.763)
            z2 = rng.uniform(.692,.936) if i<19 else rng.uniform(-.158,.813)
            a = (x,.377+.337*z1,z1)
            b = (x+.063*sin(i*2.17),.377+.337*z2,z2)
            m.branch(CANE if i%3 else OAK,a,b,.052,.038,6,caps=True)
            if i%3:
                for j in range(5):
                    d = rng.uniform(.124,.452)
                    p = add(b,(rng.uniform(-.069,.062),.014,-.17))
                    end = add(p,(rng.uniform(-.113,.125),-.237*d,d))
                    m.branch(tint(FIBRE,.66+.39*rng.random()),p,end,.018,.007,3)
        for z in (-.559,.241):
            m.branch(ROPE,(-1.577,.431+.337*z,z),(1.227,.431+.337*z,z),.023,.026,6)
        for j in range(122):
            x = rng.uniform(-1.417, .446)
            z = rng.uniform(-.764,.756)
            a = (x,.444+.337*z,z)
            tip = (x+rng.uniform(-.126,.02),a[1]-.189,z-.536+rng.uniform(-.061,.096))
            m.face(tint(CANE,rng.uniform(.818,1.211)),[add(a,(-.057,0,0)),add(a,(.057,0,0)),
                                                      add(tip,(.023,0,0)),add(tip,(-.026,0,0))],
                   shade=(1.,.91,.691,.641))
        m.branch(WOOD,(-1.384,.55,.711),(-1.688,.0,.921),.087,.051,7)
        m.branch(WOOD,(1.013,.531,.648),(1.329,.0,1.134),.092,.067,7)
        for j in range(8):
            x = -.75+j*.17
            line(m,(x,.463,.701),(x+.143,.0,1.29),.081,.012)
            k = j/8
            line(m,(-.749+.143*k,.472*(1-k),.704+.573*k),(.443+.143*k,.472*(1-k),.704+.573*k),.038,.013)
        m.profile(('ac5635',0),1.793,.621,[(0,.143),(.12,.236),(.26,.251),(.39,.134),(.439,.106),(.465,.128)],14,caps=False)
        m.profile(('7a3623',0),1.793,.621,[(.465,.128),(.475,.096),(.329,.079)],14,caps=False)
        for k in range(22):
            p = (rng.uniform(-3.,2.),.004,rng.uniform(-.94,.77))
            q = add(p,(rng.uniform(-.43,.712),.021,rng.uniform(-.681,.917)))
            m.branch(CANE if k%2 else WOOD,p,q,.021,.013,4)
    contact(ink,at,(2.186,1.41),.667,.371)
    contact(ink,add(at,(1.921,0,-.07)),(.411,.341),.695)


def debris():
    m, earth, water, ink = Part(), Part(), Part(), Part()
    high_water(m,ink)
    rainpool(m,earth,water,Random(1244))
    broken_thatch(m,ink)
    return {"FloodMarks":m, "FloodSilt":earth, "RainPools":water, "FloodShade":ink}


def snag_edge():
    """The backed-up pool around the kingfisher, sampled on its exact banks."""
    m = Part()
    rng = Random(7108)
    for side in (-1,1):
        last = []
        for i in range(79):
            t = i/78
            x = -14.72+28.93*t
            q = min(1.,min(t/.273,(1.-t)/.357))
            spread = q*q*(3-2*q)
            r = .08+(3.2355+.225*sin(1.516*x))*spread
            z = -24.274+.42*sin(.348*x)+r*side
            h = .101+.021*sin(2.517*x)+.016*cos(x*4.117+side)
            width = .449+.161*sin(x*1.91)
            row = [(x,-.013,z-.697*side*spread),(x,.054,z-.346*side*spread),
                   (x,h,z+.017*side),(x,h*.38,z+width*.613*side),(x,-.032,z+width*side)]
            if last:
                for j in range(4):
                    m.face(MUD if j<3 else ('847545',0),
                           [last[j],last[j+1],row[j+1],row[j]],reverse=side<0,
                           shade=(.736,.926,.971,.792))
            if i%3==0:
                for j in range(3):
                    p = (x+rng.uniform(-.35,.49),.023,z+rng.uniform(.065,.351)*side)
                    tuft(m,rng,p,rng.uniform(.092,.241),4)
            if abs(x)>5.941 or side<0:
                if rng.random()<.216:
                    rush(m,(x,.0,z+.267*side),rng.uniform(.412,1.217),i*2.4,False)
                if rng.random()<.291:
                    stone(m,rng,(x,.0,z),(.324,.217,.235),7)
            last = row
    return m

