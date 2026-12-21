"""Pole and reed buildings at Chitrakuta. Local origin under the ridgepole.

The front lintel and the near section of the roof are fitted on camera.
The separate parts seat on the same coordinates in later districts.
"""
from kiln import *

cane=['ad7c36','906134','996436','a4773d','895024','bf9456']
rope='c69755'
foliage=['506f2f','627e3e','8c9442','7b953c','847638','527441','688534','96833d']


def tie(m,pt,axis,radius,count=3):
    a,b,c=frame(axis)
    m.turn(pt,[(i*.016,radius+(.009 if i%2 else .001)) for i in range(count*2+1)],rope,1,9,(a,b,c))


def timbers():
    m=Mesh('frame')
    for sx in [-1,1]:
        x=2.582*sx
        for z in [-1.891,0.,1.886]:
            m.turn((x,0,z),[(0,.153),(.167,.135),(1.281,.118),(2.439,.104)],'834620',1,11)
            tie(m,(x,.366,z),up,.137)
            tie(m,(x,1.935,z),up,.119)
            tie(m,(x,2.274,z),up,.123,4)
            if z!=0:
                m.beam((x,1.493,z),(x,2.235,z*.614),.055,'713e27',.048,7)
        # Knee braces meet over the two door posts.
        m.beam((x,2.235,-2.359),(x,2.235,2.32),.118,umber,.096,9)
        x=.877*sx
        m.beam((x,.0,2.),(x,2.09,2.),.111,'804626',.09,11)
        m.beam((x,1.716,1.97),(x+sx*.773,2.245,1.97),.044,oak,n=7)
        for y in [.171,.35,1.727,1.90]:tie(m,(x,y,2.),up,.113,2)
    for z in np.linspace(-2.3,2.291,6):
        for x in [-2.984,2.984]:m.beam((x,2.146,z),(0,3.67,z),.073,umber,n=7)
        if abs(z)<2.:m.beam((-2.78,2.234,z),(2.78,2.234,z),.083,oak)
    m.beam((0,3.664,-2.536),(0,3.664,2.565),.115,'673914',n=9)
    for z in [-1.91,1.91]:
        m.beam((0,2.264,z),(0,3.666,z),.066,umber)
        for s in [-1,1]:
            x=s*2.49
            m.beam((x,2.233,z),(0.,2.801,z),.047,oak,n=6)
            m.beam((x,2.223,z),(1.23*s,3.038,z),.037,oak,n=6)
            tie(m,(x,2.212,z),east,.126)
        tie(m,(0,3.418,z),up,.089)
    m=Mesh('lintel')
    m.beam((-1.327,0,0),(1.331,0,0),.088,'a96532',.08,13)
    for s in [-1,1]:
        tie(m,(s*1.116-.046,0,0),east,.092)
        m.beam((s*1.332,0,0),(s*1.336,0,0),.062,'d4974c',n=10)
    m=Mesh('ties')
    for s in [-1,1]:
        x=s*.877
        for k in range(3):
            pts=[(x+.148*cos(t),.125*sin(t)+.018*k,.134*sin(t)) for t in np.linspace(0,tau,16)]
            m.cable(pts,.014,rope,5)
        m.cable([(x,.108,.088),(x-.118,-.123,.1),(x-.018,-.204,.117),(x+.106,-.112,.116)],.021,'ad803d',5)
    # Timber is collected from a stand of straight, trimmed poles.
    m=Mesh('cut_pole')
    m.beam((0,0,-1.32),(0,0,1.32),.081,'9d632d',.084,11)
    for side in [-1,1]:
        tie(m,(0,0,.722*side),along,.091,2)
        m.beam((0,0,1.321*side),(0,0,1.325*side),.061,'cb9558',n=11)
    m=Mesh('trestle')
    for side in [-1,1]:
        z=side*.941
        for s in [-1,1]:m.beam((.463*s,0,z),(-.353*s,.714,z),.061,'6e3e26',n=6)
        m.beam((-.611,.476,z),(.611,.476,z),.045,'a05f24',n=7)
        tie(m,(0,.324,z),up,.129,2)


def hang(m):
    # A lintel over the window, three tied bundles of drying leaves on
    # the opposite wall and a laced cane blind rolled clear of the opening.
    # Keep the door and the centre lintel clear for the two assembly scenes.
    r=random.Random(5162)
    for i in range(10):
        a=tau*i/10
        y,z=1.884+.075*sin(a),2.047+.075*cos(a)
        m.beam((1.137,y,z),(2.378+r.uniform(-.038,.024),y,z),.028,
               r.choice(cane),.022,n=5,mat=1)
    for i in (1.263,1.942,2.211):
        tie(m,(i,1.884,2.047),east,.098,2)
        m.cable([(i,2.035,1.998),(i,2.011,2.105),(i,1.879,2.131),
                 (i-.032,1.718,2.093),(i+.023,1.666,2.066)],.011,rope,4,1)
    m.cable([(-2.492,2.038,2.024),(-1.86,1.959,2.088),(-1.099,2.041,2.019)],
            .018,'d5a565',5,1)
    for k,left in enumerate((-2.261,-1.817,-1.479)):
        origin=array([left,2.014-.05*(k%2),2.079])
        for j in range(9):
            angle=2.4*j+k
            stalk=east*cos(angle)+along*sin(angle)
            length=r.uniform(.183,.397)+.133*(k%2)
            stem=origin+stalk*.011
            mid=origin-up*.146+stalk*.041
            tip=origin-up*length+stalk*.122+along*.117
            side=(east*sin(angle)-along*cos(angle))*.047
            m.beam(stem,mid,.007,'a58d3f',.005,n=4,cap=False)
            m.grid([[mid-side*.07,mid,mid+side*.07],
                    [mid*.56+tip*.44-side,mid*.56+tip*.44+stalk*.018,mid*.56+tip*.44+side],
                    [tip-side*.03,tip,tip+side*.03]],
                   r.choice(foliage+['9a672d','ab8231']),1,True,
                   tint=np.tile([.69,1.18,.97],(3,1)))
        tie(m,origin-up*.107,up,.044,2)
    # Cross each cane lashing over its neighbour. The outline of the
    # largest crossings stays visible after the fine fibres mip away.
    for x in (-2.53,-2.04,-1.54,-1.041,1.041,1.54,2.04,2.53):
        for y in (.189,.867,2.034):
            for sign in (-1.,1.):
                m.cable([(x-.074,y-.103*sign,1.926),(x-.042,y-.066*sign,2.007),
                         (x+.048,y+.056*sign,2.019),(x+.088,y+.111*sign,1.921)],
                        .0123,rope,4,1)


def verge(m):
    # Split, folded ends of the outer course extend past the gable.
    # Use a private seed so the panel carried in the scene stays identical.
    r=random.Random(5163)
    for s in (-1.,1.):
        for i in range(39):
            a=.008+i*.08
            y=3.856-.523*a
            root=array([s*a,y,2.492])
            length=r.uniform(.129,.263)
            tip=root+along*length-up*r.uniform(.09,.26)+east*r.uniform(-.048,.076)
            v=array([s,-.523,.0])*r.uniform(.034,.069)
            knee=.48*root+.52*tip+up*.037
            m.grid([[root-v,root+up*.014,root+v],
                   [knee-v,knee+up*.018,knee+v],
                   [tip-v*.16,tip,tip+v*.16]],
                   r.choice(['ab8a45','d4ae65','94522d','7d652b','ab8232','886e39']),0,s>0,
                   tint=np.tile([.69,1.17,.827],(3,1)))
        # Loose strips under each binding, clear of the moving panel.
        for x in (.24,.71,1.281,1.825,2.372,2.892):
            p=array([s*x,3.776-.527*x,2.49])
            m.cable([p+along*.083,p+along*.046-up*.123,p+east*.044*s-up*.251],.012,'bc8e47',4,1)


def wattle():
    m=Mesh('walls')
    hang(m)
    r=random.Random(772)
    # A river-facing window in the front wall. Dark weft shows between
    # upright canes inside, with a lighter lash running across the face.
    for side in [-1,1]:
        for j in range(31):
            z=-1.874+j*.124
            x=2.577*side+r.uniform(-.011,.012)
            m.beam((x,.0,z),(x,2.28,z+r.uniform(-.024,.024)),.067,r.choice(cane),.063,5,0,False)
        for h in (.214,.937,1.947):
            m.beam((2.659*side,h,-1.98),(2.659*side,h,2.01),.048,umber)
            for off in [-.076,.076]:
                m.beam((2.645*side,h+off,-1.9),(2.645*side,h+off,1.9),.017,rope,n=5)
        for n in range(41):
            x=(n-20)*.126
            if side>0 and abs(x)<.853:
                m.beam((x,2.209,1.883),(x,3.495-abs(x)*.512,1.883),.068,r.choice(cane),.064,6,0,False)
                continue
            z=1.883*side+r.uniform(-.02,.02)
            spans=[(.0,.971),(1.934,2.674)]
            if side<0 or not 1.211<x<2.318:
                spans=[(.0,2.26+max(.0,(2.39-abs(x))*.513))]
            for start,end in spans:
                m.beam((x,start,z),(x,end,z-.009),.068,r.choice(cane),.064,6,0,False)
        z=1.957*side
        for h in (.189,.867,2.034):
            for x in [-1,1]:
                m.beam((x*(.942 if side>0 else -.016),h,z),(x*2.571,h,z),.055,'673819',n=7)
                for a in np.arange(1.04,2.6,.497):
                    tie(m,(x*a,h,z),east,.065,2)
    for y in [.938,1.976]:
        m.box((1.76,y,1.918),(1.334,.086,.246),oak,1)
    for x in [1.196,2.323]:
        m.beam((x,.936,1.919),(x,1.952,1.919),.062,'6a3b1d',n=9)
    for x in [-1.,1.]:
        m.beam((.94*x,2.082,1.896),(.94*x,2.881,1.896),.083,umber)
    # Rush sleeping mat and a water jar just inside.
    m.box((0,-.017,0),(5.261,.071,3.815),'935e3a',8)
    for sx in [-1.,1.]:
        m.box((sx*1.62,.026,-.37),(1.16,.029,2.352),'caa056',3)
        for z in [-1.39,.612]:
            for x in range(3):
                m.box((sx*1.619,.041,z+.041*x),(1.132,.004,.022),'9c371f',3)
    m.turn((-2.143,.037,1.313),[(0,.141),(.191,.256),(.31,.26),(.475,.139),(.548,.122),(.559,.169),
        (.598,.16),(.608,.126),(.493,.097),(.26,.158),(.109,.02)],'a6552d',1,16)
    for i in range(64):
        x=r.uniform(-2.3,2.31)
        z=r.uniform(-1.68,1.821)
        if abs(x)<1.09:m.beam((x,.021,z),(x+.145,.02,z+r.uniform(-.12,.16)),.008,'dfa55a',n=3,cap=False)


def leaves():
    r=random.Random(9931)
    m=Mesh('roof')
    verge(m)
    # A dark layer under the courses keeps rain and rays of light out.
    # The final panel has its own pivot so it can be hoisted into place.
    for s in [-1,1]:
        for row in range(5):
            x=.61*row
            for col in range(8):
                z=(col-4)*.646
                if s>0 and row==4 and col in (5,6):continue
                section(m,x,z,s,r)
        for end in [-2.498,2.498]:
            m.beam((.0,3.776,end),(s*3.185,2.106,end),.082,'996034',.053,n=7)
            for x in [.24,.71,1.281,1.825,2.372,2.892]:
                d=array([s, -.527, .0])
                tie(m,d*x+array([0.,3.776,end]),d,.088,2)
        m.beam((s*3.072,2.074,-2.509),(s*3.072,2.074,2.516),.073,umber,n=7)
    m.beam((0,3.903,-2.67),(0,3.903,2.68),.135,'996e36',n=13)
    for i in range(9):tie(m,(0,3.903,i*.582-2.377),along,.144,3)
    m=Mesh('last_leaves')
    for col in (5,6):
        section(m,2.44,(col-4)*.646,1,r)
    # A flat stack of fresh leaves, cut stems still attached.
    m=Mesh('leaf_wrap')
    for j in range(17):
        height=j*.016
        angle=r.uniform(-.31,.31)
        axis=east*math.sin(angle)+along*math.cos(angle)
        across=east*math.cos(angle)-along*math.sin(angle)
        point=array([.097*sin(j*2.41),height,-.399+.082*cos(j*4.79)])
        length=r.uniform(.677,.885)
        width=r.uniform(.153,.211)
        blade(m,point,length*axis,width*across,r.choice(foliage),.082)
        m.beam(point-axis*.14,point+up*.086+axis*.341,.008,rope,n=4,cap=False)
    for z in [-.173,.097]:
        m.cable([(.265*cos(a),.148+.196*sin(a),z) for a in np.linspace(0,tau,23)],.019,rope,6)
    m=Mesh('plantain')
    for j in range(16):
        a=j*2.41
        axis=along*math.cos(a)+east*math.sin(a)
        across=east*math.cos(a)-along*math.sin(a)
        pt=up*.691+.234*axis
        end=axis*r.uniform(.76,1.273)+up*r.uniform(-.46,1.237)
        m.beam((0,0,0),pt,.043,'71662e',.018,n=6)
        blade(m,pt,end,across*.244,r.choice(foliage),.401)
        m.beam(pt,pt+end*.437+up*.391,.012,'94953c',n=5)
    m=Mesh('altar')
    for j in range(2):
        for s in [-1,1]:
            for i in range(3):
                a=(i-1)*.183
                m.box((a,.058+.083*j,.341*s),(.172,.081,.117),['bd6736','ae5231','a9492b'][i],8)
                m.box((.331*s,.058+.083*j,a),(.108,.081,.172),['a9492b','c0763a','b4623c'][i],8)
    for i in range(17):
        t=i*2.31
        m.bulb((.209*cos(t),.124,.198*sin(t)),(.083,.039,.118),'45271c',1,7,4)
    for x in [-1.,1.]:
        m.turn((x*.597,.0,.287),[(0,.097),(.109,.181),(.127,.167),(.038,.013)],'b78939',2,16)
        for i in range(21):
            a=i*2.391
            m.bulb((x*.597+.103*cos(a),.12+.019*sin(i*3.378),.287+.107*sin(a)),(.049,.046,.057),
                   r.choice(['f49319','e3491b','ffba27',cream]),0,5,3)
    m=Mesh('stool')
    m.box((0,.196,0),(1.096,.073,.645),oak,1)
    for z in [-.227,.227]:
        for x in [-.406,.406]:m.beam((x,0,z),(x,.19,z),.067,umber,n=7)


def blade(m,base,direction,side,color,height):
    rows=[]
    for t,width in [(0,.2),(.34,.951),(.68,.864),(1.,.039)]:
        spine=base+direction*t+up*(sin(pi*t)*height-.033*t)
        rows.append([spine+side*width*j-up*.043*abs(j)*width for j in [-1,0,1]])
    m.grid(rows,color,0,True,tint=np.tile([.79,1.27,.96],(4,1)))


def section(m,x,z,s,r):
    def row(a,t,y=.0):
        return array((s*a,3.856-.523*a+y,t))
    m.grid([[row(a,t) for t in (z,z+.646)] for a in (x,x+.655)],'796132',1,s<0)
    for n in range(5):
        a=x+r.uniform(-.056,.021)
        t=z+n*.141+r.uniform(-.043,.04)
        span=r.uniform(.691,.813)
        off=r.uniform(-.101,.101)
        pos=row(a,t,.103)
        end=row(a+span,t+off,.016 if x<2.4 else -.125)
        blade(m,pos,end-pos,along*.148*s,r.choice(foliage),.047)
        if n%2==1:
            m.beam(pos+up*.012,(pos+end)*.5+up*.044,.009,'b89c49',.005,n=4,cap=False)


def make():
    timbers()
    wattle()
    leaves()
