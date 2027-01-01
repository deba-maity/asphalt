"""Cedar, broad-leaf alpine rosette and the four medicinal flowers.

Shared by the herb meadow, its broken crest and the pass. The scale of
the plants and colours of the stamens follow summit_range.gd::herb().
"""
from math import sin, cos, tau
from random import Random

from mesh import add, mul, tint

PINE = ('345045', 3)
NEEDLE = ('76914e', 3)
FROST = ('c7d6d7', 3)
BARK = ('724c31', 1)
GRASS = ('78904a', 3)
MOSS = ('60733d', 3)
LEAF = ('95b454', 3)
BLOOM = [('f4d26e', 8), ('f9f4d5', 8), ('ef845b', 8), ('78cbba', 8)]


def spread(m, paint, start, high, tip, edge, *, curved=False):
    """Two sides of a leaf, with an arched vein and trailing lip."""
    left = add(high,mul(edge,-1.))
    right = add(high,edge)
    mid = add(high,(0,.013 if curved else .027,0))
    m.face(paint,[start,left,mid],shade=(.68,.831,1.))
    m.face(paint,[left,tip,mid],shade=(.831,.94,1.))
    m.face(paint,[tip,right,mid],shade=(.94,.87,1.))
    m.face(paint,[right,start,mid],shade=(.87,.68,1.))


def rosette(m, foot, size, seed, *, leaves=11):
    with m.place(foot,seed*.719,size):
        for k in range(leaves):
            a = k*2.4
            vec = (sin(a),.0,cos(a))
            width = .047+.016*sin(a*2.3+seed)
            reach = .257-.011*k+.021*sin(k*4.172+seed)
            up = .084+.019*k+.032*cos(k*3.343+seed)
            tip = add(mul(vec,reach),(.0,up,.0))
            mid = add(mul(tip,.628),(.0,.093-.004*k,.0))
            dye = tint(LEAF if k%3==1 else MOSS,.872+.128*cos(a+seed))
            spread(m,dye,(.0,.0,.0),mid,tip,mul((cos(a),.0,-sin(a)),width))


def flower(m, foot, size, hue, phase):
    """Four flowers with recognisably different petal counts and lengths."""
    with m.place(foot,phase,size):
        rosette(m,(0,0,0),1.,phase,leaves=8)
        tip = (.013,.406,-.021)
        elbow = (-.021,.277,.016)
        m.branch(MOSS,(0,-.062,0),elbow,.014,.011,5)
        m.branch(GRASS,elbow,tip,.011,.008,5)
        paint = BLOOM[hue]
        for k in range(5+hue):
            a = tau*k/(5+hue)
            rise = .107-.023*hue+.018*cos(a+phase*1.63)
            reach = .089+.013*hue+.007*cos(3*a+phase)
            leaf = add(tip,(reach*sin(a),rise,reach*cos(a)))
            edge = mul((cos(a),.0,-sin(a)),.051+.008*sin(k*1.64))
            mid = add(tip,(reach*.743*sin(a),.413*rise-.031,reach*.743*cos(a)))
            spread(m,tint(paint,.98+.081*cos(a)),tip,mid,leaf,edge,curved=True)
            if k%2==1:
                anther = add(tip,(.041*sin(a),.087,.041*cos(a)))
                m.branch(('ffcc62',8),tip,anther,.007,.006,3)
        m.profile(('ffe38c',8),tip[0],tip[2],[(.399,.011),(.433,.043),(.46,.021)],6,caps=True)


def cedar(m, foot, size, phase, *, snow=True, tiers=6):
    """The upper fans hold snow. Lower sprays retain a dark underside."""
    rng = Random(331+int(phase*431))
    with m.place(foot,phase,size):
        lean = .143*sin(phase+1.32)
        def axis(y):
            return (lean*y*y,y,-.046*y)
        m.branch(BARK,axis(-.174),axis(.496),.047,.026,6)
        m.branch(BARK,axis(.496),axis(1.),.026,.006,6)
        for j in range(tiers):
            t = j/max(1,tiers-1)
            y = .271+.664*t
            count = 7 if j<tiers-2 else 5
            breadth = .269-.18*t
            for k in range(count):
                a = k*tau/count+2.19*j+rng.uniform(-.201,.201)
                ray = (sin(a),0,cos(a))
                reach = breadth*rng.uniform(.668,1.286)
                width = reach*.398
                side = mul((cos(a),.0,-sin(a)),width)
                fall = .071+.043*cos(a*2.73+phase)-.06*t
                start = axis(y)
                high = axis(y+.221-.116*t)
                end = add(start,add(mul(ray,reach),(.0,-fall,.0)))
                mid = add(start,add(mul(ray,reach*.613),(.0,-fall*.627-.051,.0)))
                left,right = add(mid,mul(side,-1)),add(mid,side)
                # A triangular spray is folded at the main branch.
                ridge = add(mid,(.0,.083-.038*t,.0))
                leaf = tint(PINE,.981+.163*cos(a+phase))
                green = tint(NEEDLE,.817+.181*cos(1.34*a))
                frost = tint(FROST,.89+.103*cos(a-1.2))
                dye = frost if snow and rng.random()<.428+.476*t else green
                m.face(leaf,[start,right,end,left],shade=(.446,.514,.761,.586))
                m.face(dye,[high,left,ridge],shade=(.93,.71,.984))
                m.face(leaf,[left,end,ridge],shade=(.643,.846,1.))
                m.face(green,[end,right,ridge],shade=(.852,.621,1.))
                m.face(dye,[right,high,ridge],shade=(.73,.93,.984))
                for n in range(3):
                    branch = [left,end,right][n]
                    stem = add(mul(ridge,.63),mul(branch,.37))
                    off = add(branch,add(mul(ray,.19*reach),mul(side,.319*(n-1))))
                    tip = add(off,(.0,-.067+.031*sin(3.17*a+n),.0))
                    crown = add(mul(branch,.84),mul(ridge,.16))
                    fork = add(crown,mul(side,-.343))
                    m.face(leaf,[stem,tip,fork],shade=(.633,.88,.729))
                    m.face(green,[stem,add(crown,mul(side,.364)),tip],shade=(.673,.836,.914))
