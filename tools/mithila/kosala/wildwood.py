"""Chital, low fruiting boughs and provisions in the country of Vatsa."""
from kiln import *

chestnut='b86232'
tawny='c7793d'
brown='763e26'
belly='f9eed6'
hoof='38241e'
velvet='9d7850'
dark='211717'


def coat(m):
    # Cross sections through the haunch, waist, ribcage, shoulders and chest.
    # Measurements are in metres. The shoulder is just under a metre high.
    neck=[
        (-.539,.78,.013,.063),(-.495,.81,.106,.123),(-.435,.791,.154,.173),
        (-.348,.772,.165,.193),(-.212,.783,.144,.169),(-.115,.764,.15,.178),
        (.027,.751,.178,.194),(.118,.748,.184,.211),(.207,.756,.165,.211),
        (.288,.772,.15,.203),(.352,.783,.131,.178),(.427,.817,.092,.128),(.482,.839,.008,.026)
    ]
    columns=np.array(neck).T

    def point(z,a,pad=.0):
        y,w,h=(np.interp(z,columns[0],dim) for dim in columns[1:])
        return [(w+pad)*sin(a),y+(h+pad)*cos(a),z]

    for a,b,colour,count in [(-pi,-2.336,belly,6),(-2.336,-.144,chestnut,11),(-.144,.144,brown,3),(.144,2.336,chestnut,11),(2.336,pi,belly,6)]:
        angles=np.linspace(a,b,count+1)
        pts=[[point(z,u) for u in angles] for z,_,_,_ in neck]
        tint=np.array([[.93+.24*cos(t-.92) for t in angles] for _ in neck])
        m.grid(pts,colour,3,True,tint=tint)
    # Longitudinal flecks follow the ribs even around the saddle.
    r=random.Random(8127)
    for side in [-1,1]:
        for j in range(5):
            for i in range(11-j%3):
                z=-.444+i*.076+.029*(j%3)+r.uniform(-.012,.012)
                if z>.366 or (.182<z and j>=3):continue
                a=(.331+j*.391+r.uniform(-.068,.052))*side
                dz=r.uniform(.016,.028)
                da=r.uniform(.059,.109)
                ring=[point(z+dz*sin(t),a+da*cos(t),.0028) for t in np.linspace(0,tau,9)]
                normal=np.tile([sin(a),cos(a),.02],(2,len(ring),1))
                m.grid([ring,[point(z,a,.004)]*len(ring)],belly,3,normal=normal)


def limb(m,rows,colour,n=10):
    # Rings running from a proximal origin to the lower end of a bone.
    m.grid([[(w*cos(a),y,z+b*sin(a)) for a in np.linspace(0,tau,n+1)] for y,z,w,b in rows],
           colour,3,False,True)


def legs(prefix='chital',coat=chestnut,lower=tawny):
    m=Mesh(prefix+'_upper')
    limb(m,[(.193,.008,.017,.032),(.141,.01,.046,.078),(.066,.009,.064,.099),
            (.004,-.014,.069,.092),(-.094,-.037,.051,.061),(-.143,-.038,.042,.051),
            (-.246,.0,.029,.038),(-.329,.016,.025,.028),(-.366,.016,.019,.01)],coat)
    m=Mesh(prefix+'_haunch')
    limb(m,[(.21,-.016,.023,.056),(.164,-.021,.056,.133),(.087,-.007,.081,.159),
            (.016,.013,.078,.144),(-.037,.04,.069,.123),(-.089,.066,.061,.092),
            (-.137,.081,.049,.065),(-.182,.047,.04,.056),(-.263,-.016,.032,.042),
            (-.319,-.079,.034,.033),(-.352,-.084,.023,.025)],coat,12)
    m=Mesh(prefix+'_shin')
    limb(m,[(.015,0.,.019,.012),(.0,.0,.026,.031),(-.035,.0,.021,.025),(-.104,-.002,.018,.019),
            (-.226,-.005,.018,.021),(-.27,-.006,.024,.026),(-.319,.007,.021,.02),(-.331,.011,.012,.012)],lower,8)
    m=Mesh(prefix+'_foot')
    for s in [-1,1]:
        m.bulb((.014*s,.019,.023),(.018,.025,.047),hoof,0,7,4)
    m.bulb((0,.051,.0),(.027,.038,.022),lower,3,7,4)


def crest(m,mask='a85d34',ring=1.):
    # Head is a child of the neck. It can turn to listen while the
    # neck is lowered and the ears pivot independently of the skull.
    pos=[
        (-.095,.003,.023,.041),(-.055,.019,.064,.082),(-.007,.022,.079,.088),
        (.067,.019,.077,.084),(.114,.006,.061,.071),(.154,-.021,.05,.054),
        (.226,-.064,.046,.037),(.245,-.065,.026,.021)
    ]
    for a,b,c in [(-pi,-2.1,belly),(-2.1,2.1,mask),(2.1,pi,belly)]:
        m.grid([[(w*sin(u),y+h*cos(u),z) for u in np.linspace(a,b,12)] for z,y,w,h in pos],c,3,True)
    m.bulb((0,-.058,.235),(.049,.035,.03),dark,0,12,6)
    m.bulb((0,-.098,.195),(.04,.014,.052),belly,3,11,6)
    for k in [-1,1]:
        m.bulb((.035*k,-.054,.253),(.011,.007,.009),'130f0e',0,7,4)
        m.bulb((.07*k,.035,.076),(.015*ring,.023*ring,.033*ring),belly,3,8,4)
        m.bulb(((.075+(ring-1)*.015)*k,.037,.076),(.014,.018,.023),dark,7,9,6)
        m.bulb(((.087+(ring-1)*.015)*k,.041,.081),(.004,.004,.005),'fffbe9',6,6,3)
        m.cable([(.069*k,.061,.045),(.073*k,.066,.076),(.061*k,.059,.112)],.006,brown,6)
        m.cable([(.046*k,-.075,.163),(.046*k,-.086,.21),(.031*k,-.088,.238)],.0039,hoof,5)


def antlers(m):
    for k in [-1,1]:
        def spur(nodes):
            p=[(x*k,y,z) for x,y,z,d in nodes]
            rows=[]
            for (axis,mid,(_,_,_,d)) in zip(np.gradient(p,axis=0),p,nodes):
                x,y,z=frame(axis)
                rows.append([array(mid)+d*(x*cos(a)+z*sin(a)) for a in np.linspace(.0,tau,10)])
            m.grid(rows,velvet,1,True,True)
        spur([(.052,.078,-.008,.018),(.061,.132,-.047,.022),(.068,.151,-.053,.018),
              (.11,.238,-.121,.017),(.168,.313,-.197,.016),(.201,.39,-.244,.014),
              (.224,.487,-.237,.012),(.238,.573,-.208,.009),(.231,.683,-.144,.0018)])
        spur([(.063,.153,-.056,.018),(.073,.204,-.025,.014),(.098,.31,.099,.009),(.102,.383,.147,.0019)])
        spur([(.215,.45,-.242,.014),(.222,.531,-.284,.011),(.204,.604,-.314,.006),(.18,.681,-.333,.0018)])
        m.bulb((.063*k,.131,-.045),(.026,.011,.026),velvet,1,8,4)


def deer():
    coat(Mesh('chital'))
    legs()
    m=Mesh('chital_neck')
    limb(m,[(.417,.224,.054,.052),(.342,.179,.074,.083),(.231,.144,.086,.103),
             (.13,.073,.099,.13),(.068,.048,.115,.142),(.006,.0,.122,.134),(-.09,.002,.084,.06)],'a35930',14)
    # Strip of cream below the jaw.
    m.bulb((.0,.335,.229),(.057,.106,.051),belly,3,10,7,[east,up*.897+along*.442,along*.897-up*.442])
    crest(Mesh('chital_head'))
    antlers(Mesh('chital_horns'))
    m=Mesh('chital_ear')
    limb(m,[(.162,-.008,.003,.002),(.133,.0,.03,.012),(.08,.0,.044,.018),(.026,.0,.027,.018),(.0,.0,.016,.012)],brown,9)
    m.bulb((.0,.081,.013),(.032,.069,.009),belly,3,7,4)
    m=Mesh('chital_tail')
    limb(m,[(.003,.0,.019,.024),(-.041,-.018,.039,.034),(-.1,-.043,.046,.038),(-.171,-.056,.028,.023),(-.205,-.064,.007,.007)],belly,8)
    m.bulb((0,-.084,-.068),(.034,.092,.019),brown,3,8,5)
    m=Mesh('hoofprint')
    for side in [-1,1]:
        m.bulb((.017*side,0.,.0),(.014,.0025,.042),'644129',1,7,4)
        m.bulb((.023*side,.0,-.043),(.006,.0023,.012),'755036',1,6,3)

FRUIT=[(-.781,1.283,.832),(-.393,1.527,1.04),(-.093,1.173,1.167),(.197,1.459,.882),(.547,1.092,1.039),(.761,1.482,.834)]


def grove():
    # Open the branch on the south side so Rama can reach the fruit.
    m=Mesh('low_fig')
    r=random.Random(491)
    for side in [-1.,1.]:
        m.cable([(0,2.056,.0),(.37*side,1.831,.281),(.643*side,1.874,.516),
                 (.866*side,1.721,.608),(1.207*side,1.632,.729)],.047,'725236',8,1)
        for j in range(7):
            z=.282+j*.056
            x=side*(.39+.123*j)
            top=1.871-.034*j
            m.beam((x,top-.012,z),(x*1.07,top+.11,z+.183),.017,'785436',.008,6)
            for k in range(4):
                start=array((x*1.07,top+.106,z+.183))
                a=r.uniform(.05,6.25)
                d=r.uniform(.186,.264)
                u=array([d*cos(a),r.uniform(-.177,.057),d*sin(a)])
                v=unit(np.cross(u,up))*.077
                tone=r.choice(['67863a','5e7928','85a446','416437'])
                m.grid([[start+q*u+v*t*h+up*(.063*sin(q*pi)-abs(t)*.021) for t in [-1,0,1]]
                        for q,h in [(0,.04),(.22,.82),(.59,.96),(.92,.213),(1.,.009)]],tone,3,True)
                m.cable([start+q*u+up*(.063*sin(q*pi)+.0024) for q in [0,.22,.59,.92]],.0028,'b3ba57',4)
    for x,y,z in FRUIT:
        side=1 if x>0 else -1
        p=array([side*(.416+abs(x)*.372),1.822,.453])
        base=array([x,y+.054,z])
        a=.56*p+.44*base+array([.096*side,-.057,.02])
        b=base+array([.037*side,.122,-.07])
        m.beam(p,a,.034,'68432c',.023,8)
        m.beam(a,b,.025,'84603b',.013,7)
        m.beam(b,base,.014,'65712c',.007,7)
        for pt in [a,b]:
            for k in [-1,1]:
                ray=unit(array([k*r.uniform(.7,1.),r.uniform(-.34,.43),r.uniform(-.43,.65)]))
                u=ray*r.uniform(.154,.243)
                across=unit(np.cross(ray,up))*.058
                colour=r.choice(['64752b','516627','709338','436537'])
                m.grid([[pt+u*t+s*across*w+up*(.051*sin(pi*t)-.016*abs(s))
                         for s in [-1.,0.,1.]]
                        for t,w in [(0,.016),(.216,.74),(.509,.98),(.812,.636),(1.,.012)]],colour,3,True)
                m.cable([pt+u*t+up*(.051*sin(pi*t)+.0023) for t in [0,.216,.509,.812]],.0027,'a1ae54',4)
    for j,key in enumerate(['red_fig','green_fig']):
        m=Mesh(key)
        color=['bf4a33','69973d'][j]
        m.beam((0,.019,0),(0,.096,0),.007,'769445',.004,5)
        m.turn((0,0,0),[(-.064,.002),(-.055,.035),(-.031,.059),(.006,.058),(.036,.037),(.064,.013)],color,3,14)
        m.bulb((.0,-.054,.0),(.022,.012,.022),brown,3,9,4)
        for k in range(8):
            a=tau*k/8
            m.cable([(cos(a)*w,y,sin(a)*w) for y,w in [(-.052,.034),(-.031,.059),(.006,.058),(.036,.037),(.064,.013)]],.0029,['db773f','a7b83e'][j],4)
    m=Mesh('reed_basket')
    m.turn((0,0,0),[(.003,.007),(.006,.125),(.193,.228),(.204,.222),(.031,.113),(.028,.003)],'a97838',1,20)
    for i in range(7):
        radius=.132+i*.017
        m.cable([(radius*cos(u),.016+.03*i,radius*sin(u)) for u in np.linspace(.0,tau,25)],.009,'c48f40',6)
    for i in range(12):
        u=tau*i/12.
        m.beam((.128*cos(u),.011,.128*sin(u)),(.229*cos(u),.197,.229*sin(u)),.011,'d49950',n=6)
    m=Mesh('provisions')
    m.bulb((.0,.122,.0),(.24,.131,.197),'876035',3,14,8)
    m.turn((.0,0.,.0),[(.183,.127),(.237,.038),(.29,.076),(.292,.014)],'896529',3,14)
    for i in range(2):
        m.turn((0,.227+.012*i,.0),[(.0,.065),(.01,.065)],cream,1,15)
    for j in range(3):
        m.cable([(.19*cos(t),.123+.128*sin(t),.071*(j-1)) for t in np.linspace(.0,tau,21)],.008,cream,5)


def make():
    deer()
    grove()
