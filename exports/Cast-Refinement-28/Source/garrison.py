"""Held implements and stances for the Kishkindha fighting line."""
from math import acos, atan2, cos, pi, sin
import numpy as np

from action import L_GRIP, R_GRIP, euler, grip, inverse, mul, rotate
from atelier import norm, tint
from gada import turn, rim
from kushti import hilt
from royal_pose import hand


def haft(g,wood,band,brass,leather,stitch,low,top,double):
    """The nominal shaft radius is 18 mm, with a 6 mm leather wrap."""
    turn(g,wood,[(low-.039,.001),(low-.034,.022),(low-.021,.034),
                 (low,.036),(low+.043,.026),(low+.08,.022),
                 (-.117,.021),(-.092,.018),(top-.041,.018),(top,.033)],36)
    for y,r in [(low-.013,.035),(low,.037),(low+.014,.035),
                (low+.043,.027),(-.124,.023),(-.11,.022),(top-.031,.023)]:
        rim(g,band,y,r,.0045)
        rim(g,brass,y,r+.004,.00146)
    for y in ([.0,.384] if double else [.0]):
        turn(g,leather,[(y-.097,.017),(y-.094,.024),(y+.094,.024),(y+.097,.017)],40)
        for d in (-1.,1.):
            rim(g,band,y+.097*d,.024,.0038)
        p = [[.0237*cos(t),y-.091+.182*t/(35.*pi),.0237*sin(t)]
             for t in np.linspace(.0,35.*pi,461)]
        g.wire(stitch,p,.00174,6)
    for i in range(8):
        a = i*pi*.25
        for y,end,r0,r1 in ((low+.081,-.131,.022,.021),
                             (.111,.274 if double else top-.094,.018,.018)):
            p = [[(r0+u*(r1-r0))*sin(a+.579*u),y+u*(end-y),
                  (r0+u*(r1-r0))*cos(a+.579*u)] for u in np.linspace(.0,1.,16)]
            g.wire(brass,p,.0013,6)


def stone(g,band,brass,stone,red):
    """Weathered octagonal stone head, with bronze collars and corner studs."""
    def flute(y,r,t):
        return (r+.00056*(sin(31.*y+7.*t)+cos(63.*y+17.*t)))/cos((t+pi*.125)%(pi*.25)-pi*.125)
    turn(g,stone,[(.391,.035),(.413,.074),(.456,.106),(.493,.119),
                  (.624,.119),(.661,.106),(.707,.074),(.727,.028)],64,flute)
    for y,d in ((.487,-1.),(.63,1.)):
        for dl in (.0,.009):
            a = np.linspace(.0,2.*pi,65)
            p = [[sin(t)*flute(y,.12,t),y+d*dl,cos(t)*flute(y,.12,t)] for t in a]
            g.wire(brass if dl else band,p,.0024 if dl else .0051,7)
        for i in range(8):
            t = pi*(i+.5)*.25
            pos = np.array([.127*sin(t),y-d*.006,.127*cos(t)])
            g.oval(band,pos,.013,13,9)
            g.oval(brass,pos+[.005*sin(t),.0,.005*cos(t)],.0097,12,8)
    for i in range(8):
        a = pi*.25*i
        # A striking face remains exposed between each pair of ribs.
        for d in (-1.,1.):
            p = [[.122*sin(a+d*.231*sin(t)),.556+.067*cos(t),
                  .122*cos(a+d*.231*sin(t))] for t in np.linspace(.0,pi,25)]
            g.wire(band,p,.00293,7)
        pos = np.array([.122*sin(a),.556,.122*cos(a)])
        g.oval(band,pos,.015,13,9)
        g.oval(red,pos+[.007*sin(a),.0,.007*cos(a)],.0109,12,7)
    turn(g,band,[(.323,.019),(.342,.041),(.372,.037),(.394,.061),(.426,.092),
                 (.431,.084)],41)
    turn(g,band,[(.688,.08),(.697,.09),(.72,.061),(.744,.036),(.746,.001)],41)
    for y,r in ((.346,.041),(.381,.047),(.41,.078),(.425,.093),
                (.697,.09),(.713,.071),(.737,.047)):
        rim(g,brass,y,r,.0037)


def breaker(g,band,edge,iron,gem):
    """Curving flanges on an iron core."""
    turn(g,band,[(.29,.021),(.361,.033),(.422,.056),(.507,.073),(.627,.064),
                 (.669,.053),(.721,.037),(.759,.017),(.773,.001)])
    for i in range(9):
        x = i*2.*pi/9.
        def rib(u,a):
            depth = sin(u*pi)**.61
            v = x+.598*u+.225*sin(pi*u)
            radius = .034+(.057+.056*cos(a)**2)*depth
            angle = v+(.176-.076*depth)*sin(a)
            return np.array([radius*sin(angle),.362+u*.378,radius*cos(angle)])
        p = np.array([[rib(u,a) for a in np.linspace(-pi*.5,pi*.5,14)]
                      for u in np.linspace(.0,1.,32)])
        p = np.concatenate([p,p[:,::-1]*[.51,1.,.51]],axis=1)
        g.grid(iron,p,norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0))))
        for side in (-1.,1.):
            g.wire(edge,[rib(u,.29*side) for u in np.linspace(.031,.984,25)],.00274,7)
        c = rib(.331,.0)
        g.oval(band,c,.011,12,7)
        g.oval(gem,c*[1.039,1.,1.039],.0081,12,7)
    for y,r in ((.299,.023),(.318,.028),(.343,.034),(.367,.039),
                (.736,.04),(.747,.032)):
        rim(g,edge,y,r,.00387)


def cudgel(g,wood,band,brass,dark):
    """A shorter and blunter hardwood head, bound under repeated impacts."""
    profile = [(.485,.021),(.511,.039),(.589,.074),(.617,.087),
               (.764,.079),(.795,.061),(.831,.043),(.849,.001)]
    turn(g,wood,profile)
    knots = np.array(profile)
    for i in range(32):
        a = i*pi*.0625
        p = []
        for y in np.linspace(.518,.813,25):
            t = a+.133*sin(10.32*y+i)
            r = np.interp(y,*knots.T)
            p.append([r*sin(t),y,r*cos(t)])
        g.wire(dark,p,.00152 if i%3 else .002,5)
    for y in (.524,.575,.622,.716,.766,.798):
        r = np.interp(y,*knots.T)
        rim(g,band,y,r+.001,.00836)
        for d in (-1.,1.):
            rim(g,brass,y+.006*d,r+.007,.0021)
        for i in range(10):
            a = .2*pi*i
            g.oval(brass,[(r+.007)*cos(a),y,(r+.007)*sin(a)],.0047,9,5)


def weapon(M,g,name):
    wood = M.material('Oiled sal',tint('733b21'),.057,.633)
    band = M.material('Beaten bronze',tint('8a4a24'),.713,.364)
    brass = M.material('Brass edge',tint('d28e45'),.717,.354)
    leather = M.material('Forge | strap',tint('4f2b21'),.017,.621)
    stitch = M.material('Hilt lace',tint('bf8251'),.04,.761)
    if name=='Rishabha':
        rock = M.material('Granite',tint('534344'),.151,.627)
        garnet = M.material('Garnet',tint('972319'),.143,.247)
        haft(g,wood,band,brass,leather,stitch,-.388,.351,False)
        stone(g,band,brass,rock,garnet)
    elif name=='Rabhasa':
        iron = M.material('Blued steel',tint('394858'),.723,.353)
        bright = M.material('Tempered edges',tint('aec8d3'),.671,.293)
        blue = M.material('Deep water',tint('2e8c9a'),.19,.215)
        haft(g,wood,iron,bright,leather,stitch,-.418,.331,False)
        breaker(g,band,bright,iron,blue)
    else:
        haft(g,wood,band,brass,leather,stitch,-.311,.511,True)
        cudgel(g,wood,band,brass,leather)


def supporting_grip(rig,centre,frame):
    """Curl the supporting hand around the same shaft as the lead hand."""
    wrist = mul(frame,L_GRIP)
    grip_point = hilt(rig.M)*[-1.,1.,1.]
    rig.arm('l',centre-rotate(wrist,grip_point),[.511,1.069,.006])
    rig.orient('hand_l',mul(wrist,rig.rest['hand_l'][1]))
    grip(rig,'l',.69)
    for i,key in enumerate(('index','middle','ring','pinky')):
        for j in range(3):
            node = key+'_0'+str(j+1)+'_l'
            end = key+'_0'+str(j+2)+('_leaf' if j==2 else '')+'_l'
            x,y,z = rotate(inverse(frame),rig.global_pose(node)[0]-centre)
            length = np.linalg.norm(rig.lengths[end])
            d = np.hypot(x,z)
            radius = (.0447,.0395,.03725)[j]-(.00083 if i==3 else .00061)*i
            radius = .023+(radius-.023)*(rig.M.fist/1.249)
            theta = atan2(z,x)+acos(np.clip((d*d+radius*radius-length*length)/(2.*d*radius),-1.,1.))
            rig.align(node,end,centre+rotate(frame,[radius*cos(theta),y,radius*sin(theta)]))
    for j,point in enumerate([[-.018,.043,-.051],[-.036,.023,-.026],[-.038,.002,.006]]):
        rig.align('thumb_0'+str(j+1)+'_l','thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_l',
                  centre+rotate(frame,point))


def clench(rig,side,lift,pointing=False):
    """Roll the fingers onto the palm before the thumb settles over them."""
    from action import blend
    from vayu import ramp
    d = 1. if side=='l' else -1.
    amount = ramp(lift,.08,.944)
    if amount<=.0:
        return
    for finger,bends in (('index',(72.8,89.,51.)),('middle',(80.,90.,53.)),
                         ('ring',(77.,90.,48.5)),('pinky',(81.,92.,51.))):
        if pointing:
            flex = dict(middle=68.,ring=73.8,pinky=77.6).get(finger,bends[0])
            bends = (flex,*bends[1:])
        for j,angle in enumerate(bends):
            k = finger+'_0'+str(j+1)+'_'+side
            rig.rot[k] = blend(rig.rot[k],mul(rig.orig[k],euler(angle)),amount)
    centre,q = rig.global_pose('hand_'+side)
    frame = mul(q,inverse(rig.rest['hand_'+side][1]))
    for j,p in enumerate(([.051,-.042,.044],[.081,-.064,.036],[.1,-.063,.009])):
        k = 'thumb_0'+str(j+1)+'_'+side
        end = 'thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+side
        gesture = blend(rig.rot[k],rig.orig[k],.94*ramp(lift,.08,.48))
        rig.rot[k] = rig.orig[k]
        local = np.asarray(p)*[d,1.,1.]
        if pointing:
            local[1] += .012
        rig.align(k,end,centre+rotate(frame,local))
        rig.rot[k] = blend(gesture,rig.rot[k],ramp(lift,.646,.953))


def bearing(rig,name,lift,sway):
    rig.shift('neck_01',[.0,-.013,.004])
    rig.shift('Head',[.0,-.004,.003])
    if name=='Rishabha':
        rig.worldturn('spine_03',euler(1.7+1.57*lift,6.49+4.7*lift,-1.7+.64*sway))
        where = np.array([-.422-.033*lift,1.156+.04*lift,.256+.023*sway])
        tilt = mul(euler(7.+6.*lift,.0,8.7+8.*lift),euler(.0,-31.1+1.1*lift+1.7*sway))
        hand(rig,'l',[.294+.068*lift,1.095+.063*lift,.236+.048*lift],
             [.491,1.053,-.199],[.31,.687,.617],.431+.287*lift,.364-.297*lift,1.28,-4.3)
        clench(rig,'l',lift)
        head = (1.1-3.7*lift,3.6+12.4*lift+3.1*sway,-1.1+.83*lift)
    elif name=='Rabhasa':
        rig.worldturn('spine_03',euler(1.37-3.21*lift,-1.1+8.7*lift,1.3-1.9*sway))
        where = np.array([-.442+.094*lift,1.141-.02*lift,.266+.066*lift])
        tilt = mul(euler(2.3+6.6*lift,.0,22.+14.8*lift),euler(.0,-32.3+17.1*lift))
        hand(rig,'l',[.271+.144*lift,1.158+.284*lift,.243+.091*lift],
             [.472,1.136,-.212],[.374+.461*lift,.388-.14*lift,.123-.42*lift],
             .322-.239*lift,.425+.445*lift,3.+12.*lift,-2.1)
        head = (2.4-4.9*lift,2.4+17.3*lift-1.86*sway,1.3+1.7*lift)
    else:
        from atelier import quat
        # Carry the tail out beyond the silhouette of the raised cudgel.
        rig.rot['Tail00'] = mul(quat([.0,.95941,-.28203],2.443),rig.rot['Tail00'])
        rig.worldturn('spine_03',euler(2.9+2.1*lift,-4.1-3.3*lift,-1.6-1.3*sway))
        where = np.array([-.231-.017*lift+.017*sway,1.119+.039*lift,
                          .356+.027*lift-.017*sway*sway])
        axis = euler(4.1-2.9*lift-5.1*sway*sway,.0,-49.-4.8*lift+2.*sway)
        tilt = mul(axis,euler(.0,17.3-6.3*lift+2.68*sway))
        support = where+rotate(axis,[.0,.384,.0])
        supporting_grip(rig,support,mul(axis,euler(.0,-50.6+1.5*lift-4.1*sway*sway)))
        head = (1.3+2.6*lift,-13.8-9.1*lift-3.*sway,-2.93+1.8*lift)
    wrist = mul(tilt,R_GRIP)
    pole = [-.596,1.076,.048] if name=='VanaraWarrior' else [-.52,1.072,-.047]
    rig.arm('r',where-rotate(wrist,hilt(rig.M)),pole)
    rig.orient('hand_r',mul(wrist,rig.rest['hand_r'][1]))
    return head


def plates(M,name):
    """Keep each harness consistent with the material of its weapon."""
    if name=='Rishabha':
        return
    cold = name=='Rabhasa'
    surface = M.material('Blued steel' if cold else 'Oiled hide',
                         tint('354058' if cold else '522619'),
                         .673 if cold else .063,.391 if cold else .621)
    edge = M.material('Tempered edges' if cold else 'Beaten bronze',
                      tint('87a7c4' if cold else '945424'),.68,.369)
    for pr in M.j['meshes'][0]['primitives']:
        field = pr.get('extras',{}).get('garment')
        if field not in ('Sun plate','Sun disk','Angavastra'):
            continue
        mat = M.j['materials'][pr['material']]['name']
        if mat=='Burnished bronze':
            pr['material'] = surface
        if mat=='Temple gold' or (mat=='Dark gold' and cold):
            pr['material'] = edge


def insignia(g,circ,mats,name):
    old,metal,edge,gem,_,_ = mats
    M = g.model
    cold = name=='Rabhasa'
    ox = name=='Rishabha'
    if cold:
        gem = M.material('Wave enamel',tint('124657'),.37,.218)
    if ox:
        gem = M.material('Garnet',tint('972319'),.143,.247)
    for j in range(-15,16):
        a = j*.196
        h = .524+.193*sin(a)
        tip = circ(a,h,.009)
        g.oval(metal,tip,.0076,11,8)
        g.oval(gem if j%2 else edge,circ(a,h,.013),.00533,10,7)
        if cold:
            height = 1.167+.654*cos(1.421*a)**2
            for k in (-1.,1.):
                p = [circ(a+.137*k*sin(t*pi)+.26*t,1.+height*t,.0)
                     for t in np.linspace(.0,1.,19)]
                g.wire(metal if k<0. else edge,p,np.linspace(.0032,.00081,19),6)
            g.wire(metal,[circ(a+.26*t,1.+height*t,.0007) for t in np.linspace(.0,.47,8)],.0017,6)
            g.oval(gem,circ(a+.118,1.+height*.45,.002),.0051,10,8)
        if ox:
            for d in (-1.,1.):
                g.wire(edge,[circ(a+.098*u,h+.379*u*d,.007)
                             for u in np.linspace(.0,1.,5)],.0017,6)
        if not cold and not ox:
            for d in (-1.,1.):
                g.wire(old,[circ(a+.098*u,h+.217*u*d,.005)
                            for u in np.linspace(.0,1.,5)],.0027,6)
    pos = circ(.0,.629,.012)
    if ox:
        # Two ridged horns curve forward from the bronze boss.
        for d in (-1.,1.):
            u = np.linspace(.0,1.,28)
            p = np.stack([d*(.013+.032*np.sin(2.31*u)),.021*u+.043*u*u,
                          -.009*u+.012*u*u],axis=1)+pos
            g.wire(old,p,.012*(1.-u)**.62+.0009,13)
            for j in range(-1,2):
                a = j*1.32
                delta = [.0079*cos(a),.0,.0086*sin(a)]
                g.wire(metal,p+delta*(1.-u[:,None]),.0017*(1.-u)+.0006,7)
    if cold or ox:
        g.oval(metal,pos,[.023,.026,.012],27,18)
        g.oval(gem,pos+[.0,.0,.007],[.017,.021,.009],25,17)
        for j in range(12):
            t = j*pi/6.
            g.oval(edge,pos+[.02*sin(t),.023*cos(t),.007],.0037,11,7)
    else:
        g.oval(old,pos,[.028,.014,.0074],22,12)
        for j in (-1,0,1):
            g.oval(metal,pos+[j*.014,.0,.006],.0069,13,8)
            g.oval(gem,pos+[j*.014,.0,.011],.0047,11,7)
