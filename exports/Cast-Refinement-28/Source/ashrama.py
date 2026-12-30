"""Rehearsal bodies and measured shaft positions for the forest teachers."""
import numpy as np
from dataclasses import replace
from action import R_GRIP, euler, mul, rotate, norm, rotation, grip, ease, quat
from Principals.proportions import Figure, rebind_arms, sculpt, triceps, ramp
from Principals.field_arm import ease_joint

# Ground point X/Z, height of the hand above the shoe, pitch, lean,
# change in pitch as the weight shifts, and rotation about the staff.
STAFF={
 'Vishvamitra':(-.422,.251,1.174,1.28,1.57,1.33,-24.),
 'Gautama':(-.328,.241,1.116,.34,2.29,1.13,-13.),
 'Atri':(-.376,.254,1.133,.81,-1.6,.83,-4.),
 'Sharabhanga':(-.321,.252,1.108,.51,-2.1,1.19,9.),
 'Guest06':(-.381,.296,1.106,-.62,2.31,.82,-19.),
 'Visitor':(-.386,.346,1.129,.6,.44,1.37,-11.),
 'Ascetic':(-.341,.277,1.166,1.38,.44,1.25,-3.),
 'HanumanAscetic':(-.386,.294,1.177,.54,1.46,.89,-14.),
 'Parashurama':(-.389,.254,1.136,1.6,3.51,1.4,-19.),
}
SHOE=.0194
WRAPS={
    # Supporting shoulder, loose second panel, length, half-width, seam and bead drops.
    'Vishvamitra':(-1,1,.842,.079,'e4aa61',(.15,.212)),
    'Gautama':(1,0,.704,.087,'e2c499',(.166,.219)),
    'Atri':(-1,1,.751,.073,'b99a65',(.134,.186)),
    'Sharabhanga':(1,0,.689,.067,'cb9e67',(.161,)),
    'Guest06':(-1,0,.752,.082,'a86934',(.129,.185)),
    'Visitor':(1,0,.817,.069,'d3a353',(.125,.183,.224)),
    'Ascetic':(1,0,.619,.066,'c79759',(.164,)),
    'HanumanAscetic':(-1,0,.635,.077,'dfac62',(.141,.206)),
    'Parashurama':(1,0,.753,.079,'db873f',(.103,.169,.226)),
    'WeddingPriest':(-1,0,.643,.083,'d9a246',(.128,.192)),
    'WaterPriest':(1,0,.696,.067,'a26735',(.189,)),
    'Valmiki':(-1,1,.821,.074,'cd8a39',(.157,.234)),
    'Vasishtha':(1,1,.773,.081,'c49a54',(.174,.241)),
    'Bharadvaja':(1,0,.761,.082,'d5a16a',(.148,.219)),
    'Agastya':(1,1,.784,.087,'d48134',(.134,.186,.252)),
    'Sutikshna':(-1,0,.618,.079,'be6c37',(.173,)),
    'Father':(-1,0,.719,.068,'aa7e51',(.221,)),
}


def body(m,fig,gain=.066):
    from Principals.keyura import cleanup
    from Principals.mudra import hands
    from Principals.radius import setup
    from court_fit import collar,skin_detail,ribcage
    from myology import olecranon
    from Principals.sentinel import mantle
    cleanup(m)
    mesh=m.j['meshes'][0]
    pr=mesh['primitives'][0]
    skin_detail(m,pr)
    hands(m,pr,gain)
    m.cap_swing=.927
    olecranon(m,pr,compact=True)
    mantle(m,pr)
    sculpt(m,pr,lambda p:ribcage(p,fig))
    sculpt(m,pr,upper_arm)
    sculpt(m,pr,triceps)
    collar(m,pr)
    cloth=replace(fig,biceps=0.,hip=fig.hip*.51,waist=fig.waist*.51)
    for q in mesh['primitives'][1:]:
        if 'JOINTS_0' not in q['attributes']:continue
        mat=m.j['materials'][q['material']]['name']
        if mat in ('Hair','SweptHair','KnotBinding','Head','Diadem'):continue
        sculpt(m,q,lambda p:ribcage(p,cloth))
    rebind_arms(m,fig)
    setup(m,soften_web=True)


def upper_arm(p):
    x,y,z=p.T
    # Ease the old pinch where the lower edge of the deltoid meets the
    # biceps. The forearm already carries enough volume for the bracer.
    mid=np.exp(-((abs(x)-.296)/.068)**2)*ramp(y,1.284,1.364)
    return np.column_stack((x*0.,.137*(y-1.446)*mid,.144*(z+.011)*mid))


def sage_arm(m,name):
    """Carry the thinner biceps of the elders into a rounded elbow."""
    from Principals.proportions import chest_and_elbow
    part = m.j['meshes'][0]['primitives'][0]
    skin = m.j['skins'][0]
    bind = np.linalg.inv(m.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    elbow = bind[skin['joints'].index(m.nameid('lowerarm_l')),0,3]
    young = name=='Parashurama'

    def taper(p):
        x,y,z = p.T
        u = abs(x)
        active = ramp(y,1.299,1.361)*ramp(u,.13,.204)
        arm = np.exp(-((u-elbow+.149)/.062)**2)
        muscle = np.exp(-((u-elbow+.089)/.042)**2)
        head = np.exp(-((u-elbow+.262)/.073)**2)
        joint = np.exp(-((u-elbow+.008)/.047)**2)
        radius = np.exp(-((u-elbow-.076)/.056)**2)
        growth = (.087 if young else .095)*joint+.049*radius-.031*arm-.046*muscle
        growth += (.040 if young else .019)*head
        fall = .0042*head-.0016*arm+.0022*joint
        return np.stack([0*x,(y-1.443)*growth+fall,(z+.011)*growth+.0051*head],axis=1)*active[:,None]

    def blend(p):
        x,y,z = p.T
        arm = ramp(abs(x),.114,.186)*(1.-ramp(abs(x),elbow-.069,elbow-.006))
        return arm*ramp(y,1.271,1.364)*(1.-ramp(y,1.498,1.552))*.38

    def join(p):
        x,y,z = p.T
        u = abs(x)
        influence = ramp(y,1.254,1.363)*ramp(u,.139,.223)
        head = np.exp(-((u-elbow+.249)/.065)**2)
        upper = np.exp(-((u-elbow+.144)/.061)**2)
        low = np.exp(-((u-elbow+.052)/.045)**2)
        joint = np.exp(-((u-elbow+.012)/.041)**2)
        pressure = .072*low-.005*upper+.068*head
        rise = .0078*upper-.0047*head-.0024*low
        drift = .0037*upper-.0038*joint
        # Leave space for the inner elbow as the free hand closes.
        inner = np.exp(-((u-elbow+.033)/.064)**2)*ramp(y,1.356,1.411)*ramp(z,.003,.054)
        drift -= (.009 if young else .0045)*inner
        return np.stack([x*0.,(y-1.44)*pressure+rise,(z+.011)*pressure+drift],axis=1)*influence[:,None]

    def fair(p):
        x,y,z = p.T
        back = 1.-ramp(z,-.045,.019)
        span = 1.-ramp(abs(abs(x)-elbow),.029,.075)
        return span*ramp(y,1.30,1.356)*back*.57

    def softer(p):
        x,y,z = p.T
        span = np.exp(-((abs(x)-elbow+.014)/.036)**2)
        return np.column_stack([0*x,0*y,.005*span*ramp(y,1.30,1.36)*(1.-ramp(z,-.079,-.016))])

    sculpt(m,part,taper)
    chest_and_elbow(m,part,surface=blend)
    sculpt(m,part,join)
    chest_and_elbow(m,part,surface=fair)
    sculpt(m,part,softer)


def grasp(m):
    m.sword=True
    m.handle_radius=.0187
    m.shaft_offset=np.array([-.072,-.0427,-.0051])
    m.knuckle_fit={'r':np.array([.00205,.0019,.00165])}
    m.thumb_fit={'r':np.array([[.023,.037,-.031],[.034,.024,-.016],[.034,.001,.009]])}


def prepare(m,r):
    name=r['name']
    if name not in WRAPS:return
    if name in ('Ascetic','HanumanAscetic'):
        from coif import hide_part
        hide_part(m,{'SweptHair','KnotBinding','Hair','Diadem'})
    from stature import factors
    radius,waist,offset,*_=factors(r)
    extra=.032 if name in ('Parashurama','Ascetic','HanumanAscetic') else .018
    if name=='Parashurama':extra+=.014
    shoulder=max(.012,extra-.32*offset)
    if name in ('Vishvamitra','Vasishtha'):shoulder+=.022
    height=.003 if name not in ('Sharabhanga','Visitor') else .006
    widen=.091-.5*waist if radius>.88 else .074-.59*waist
    if name in ('HanumanAscetic','Parashurama'):widen+=.028
    power=np.clip(.031+.48*(.83-radius),-.061,.112)
    body(m,Figure(shoulder,height,.028,widen,widen*.57,widen*.65,power))
    teachers = ('Vishvamitra','Vasishtha','Parashurama')
    elders = ('Agastya','Bharadvaja','Valmiki')
    if name in teachers+elders:
        from Principals.fingers import campaign_hands,grip_pose
        from Principals.field_arm import ELDER,ribs
        # The free hand can close further in speech than in the staff
        # or rice poses. Keep both sides of the thumb web open.
        thumb = [(-16,4,-27),(33,1.5,5),(27,7,29)]
        curls = [[(24,1,2),(27,0,0),(24,0,0)],[(39,0,0),(62,0,0),(38,0,0)]]
        sage_arm(m,name)
        skin=m.j['meshes'][0]['primitives'][0]
        if name in teachers:
            from court_fit import blend_collar
            ease_joint(m,skin)
            blend_collar(m,name)
            if name=='Vasishtha':
                ribs(m,skin)
            m.grip_samples = []
        else:
            # Allow the lamp bearer's upper arm to cross the chest
            # without pinching the underside of the shoulder.
            profile = (*ELDER[:-1],.022) if name=='Bharadvaja' else ELDER
            ease_joint(m,skin,profile)
            ribs(m,skin)
            m.grip_samples=campaign_hands(m)
            curls.append([(40,-1,-2),(25,0,0),(34,0,0)])
        m.grip_samples.extend(grip_pose(m,thumb,curl,'l') for curl in curls)
    if name in STAFF:
        grasp(m)
        m.walking_stick=STAFF[name]
    bracelets(m,r)


def bracelets(m,r):
    from atelier import Metalwork,tint
    from Principals.keyura import fitted
    from sections import section
    seed=m.material('Sage | prayer seeds',tint('642a16'),.078,.62)
    knot=m.material('Sage | cord',tint('a65c29'),.05,.78)
    brass=m.material('Sage | hammered brass',tint('ba7738'),.55,.41)
    for side in 'lr':
        for upper in [False,True]:
            if upper and r['name'] not in ('Parashurama','Vishvamitra','HanumanAscetic','Atri'):continue
            g=Metalwork(m)
            bone=('upperarm_' if upper else 'lowerarm_')+side
            axis=.129 if upper else .213
            width=.066 if upper else .036
            path=section(m,bone,np.linspace(axis-.024,axis+.024,9),
                         [.006,.003] if upper else [0.,.005],width,.0016)
            count=2 if upper or side=='r' else 1
            for k in range(count):
                x=axis+.014*(k-(count-1)*.5)
                angles=np.linspace(0.,2.*np.pi,84)
                line=np.stack([path(t,x,.003) for t in angles])
                g.wire(knot,line,.0039,7)
                for offset in (-.0056,.0056):
                    g.wire(brass if k==1 else seed,[path(t,x+offset,.0025) for t in angles],.0016,7)
                d=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
                n=int(d[-1]/.012)
                # Re-space the same two strings of prayer seeds.
                if upper and r['name']=='Vishvamitra':n=31
                if upper and r['name']=='Parashurama':n=38+k
                for i,t in enumerate(np.interp(np.linspace(0.,d[-1],n,endpoint=False),d,angles)):
                    pos=path(t,x,.0043)
                    g.oval(brass if not (i+k)%6 else seed,pos,[.0057,.0061,.0061],9,6)
                    if not i%2:g.oval(knot,path(t,x,.0096),.0018,6,4)
            fitted(g,m,bone,'Seed binding '+bone)


def free_hand(rig,position,pole,facing,amount,lift=.0,side='l'):
    # Along the fingers is +X, out through the palm is -Y. Project the
    # gesture onto the forearm before choosing roll, to spare the wrist.
    d=1 if side=='l' else -1
    rig.arm(side,position,pole)
    wrist=rig.global_pose('hand_'+side)[0]
    elbow=rig.global_pose('lowerarm_'+side)[0]
    aim=norm(wrist-elbow+[.0,lift,.012])
    across=norm(np.cross(aim*d,-np.asarray(facing)))
    rot=rotation([d,0.,0.],aim)
    # Roll about the forearm even at a half-turn. A shortest-arc
    # rotation between opposite normals has no unique axis there.
    normal=rotate(rot,[0.,0.,1.])
    roll=np.arctan2(np.dot(aim,np.cross(normal,across)),np.dot(normal,across))
    rot=mul(quat(aim,roll),rot)
    rig.orient('hand_'+side,mul(rot,rig.rest['hand_'+side][1]))
    grip(rig,side,.136+amount*.55)
    for j,digit in enumerate(('index','middle','ring','pinky')):
        for k in range(1,4):
            key=digit+'_0'+str(k)+'_'+side
            rig.rot[key]=rig.orig[key]
            curl=amount*(.65+.119*j)+.021*j
            rig.turn(key,euler((52.,72.,41.)[k-1]*curl,(j-1.5)*3.3*d if k==1 else 0.,0.))
    for i,p in enumerate([[.041,-.016,.042],[.071,-.024,.058],[.096,-.027,.069]]):
        key=f'thumb_0{i+1}_'+side
        end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
        p[0]*=d
        rig.align(key,end,wrist+rotate(rot,p),1.-amount*.56)


def gesture(rig,name,t):
    show=ease((t-.71)/1.41)*ease((4.91-t)/1.64)
    speak=ease((t-1.28)/1.0)*ease((4.51-t)/1.35)
    wave=np.sin(t*np.pi/2.6)
    if name=='Vishvamitra':
        free_hand(rig,[.196+.236*show,1.151+.223*show,.248+.156*show],
                  [.438,1.112,.096],[-.56,.78,.47],.321-.269*speak,.025)
    elif name=='Guest06':
        free_hand(rig,[.249+.064*show,1.183+.238*show,.257+.031*show],
                  [.349,1.113,.051],[-.174,.141,1.],.165-.125*speak,.052)
    elif name in ('Visitor','Gautama'):
        beg=name=='Visitor'
        free_hand(rig,[.152+.068*show,1.128+.115*show,.243+(.131 if beg else .084)*show],
                  [.377,1.073,.036],[-.26,1.,.13],.296-.154*speak,.027)
    elif name=='Atri':
        free_hand(rig,[.103+.039*show,1.16+.14*show,.26+.019*show],
                  [.391,1.081,.025],[.0,.25,-.91],.19,.02)
    elif name=='Parashurama':
        free_hand(rig,[.362+.034*show,1.015+.127*show,.168+.149*show],
                  [.451,1.081,-.093],[-.89,.381,.197],.47+.199*show)
    elif name in ('Sharabhanga','Ascetic','HanumanAscetic'):
        free_hand(rig,[.309+.012*wave,.998+.044*show,.123+.026*speak],
                  [.413,1.079,-.085],[-1.,-.16,.031],.251+.047*wave)


def regard(r,names,base):
    """Lead the head turn with the eyes, then settle into the gesture."""
    name=r['name']
    point=(r['var']%7)*.036
    beats=[.642+point,3.796+point]
    f=np.unique(np.round(np.r_[np.linspace(0.,5.2,40),1.23,1.45,2.85,2.994,
                    [t+b for t in beats for b in (-.189,-.074,0.,.072,.174)]],3))
    v=np.broadcast_to(base,(len(f),len(base))).copy()
    def setkey(k,w):
        if k in names:v[:,names.index(k)]=w
    a=np.sin(np.pi*f/5.2)**2
    hand=np.interp(f,[0.,.6,1.23,1.45,2.85,2.994,4.135,4.51,5.2],[0.,.04,.38,.76,1.,.841,.47,.08,0.])
    eye=np.interp(f,[0.,1.23,1.45,2.85,2.994,4.135,4.51,5.2],[.039,.058,.189,.203,.07,-.071,.041,.039])
    if name in ('Vishvamitra','Visitor','Sharabhanga'):eye=-eye
    setkey('LookLeft',np.maximum(.0,eye))
    setkey('LookRight',np.maximum(.0,-eye))
    setkey('Blink',sum(np.exp(-((f-t)/np.where(f<t,.054,.083))**2)for t in beats))
    setkey('Breath',.071+.067*np.sin(f*np.pi/2.6))
    setkey('Mouth01',.043+.055*hand)
    if name=='Parashurama':
        setkey('Focus',.414+.219*a)
        setkey('Steady',.34+.151*hand)
        setkey('Concern',-.287)
        setkey('Squint',.094+.167*hand)
        setkey('Mouth06',.136*a)
    elif name=='Visitor':
        # A low, deferential look, then a brief and very still inspection.
        setkey('LookDown',.283*(1.-hand))
        setkey('Smile',.173-.169*a)
        setkey('Steady',.22+.148*hand)
        setkey('Squint',.081+.122*a)
    elif name=='Vishvamitra':
        setkey('Steady',.214+.049*a)
        setkey('Squint',.048+.066*hand)
        setkey('Welcome',.051+.197*hand)
        setkey('Mouth02',.011+.174*hand)
    elif name=='Father':
        setkey('Concern',.524+.347*hand)
        setkey('LookDown',.504+.241*a)
        setkey('Squint',.137+.248*hand)
        setkey('Mouth01',.114+.126*hand)
        setkey('Blink',np.maximum(v[:,names.index('Blink')],.67*np.exp(-((f-2.41)/.56)**2)))
    elif name=='Valmiki':
        setkey('LookDown',.62-.476*hand)
        setkey('Steady',.196+.221*a)
        setkey('Concern',.112+.097*a)
    elif name in ('WeddingPriest','WaterPriest','Bharadvaja','Sutikshna'):
        setkey('LookDown',.264+.165*hand)
        setkey('Mouth02',.041+.094*hand)
        setkey('Smile',.143-.102*hand)
    elif name in ('Vasishtha','Agastya'):
        setkey('LookDown',.317-.223*a)
        setkey('Welcome',.176+.191*a)
        setkey('Squint',.049+.116*hand)
        setkey('Mouth02',.041+.13*hand)
    elif name in ('Guest06','HanumanAscetic','Ascetic','Atri'):
        setkey('Smile',.113+.237*hand)
        setkey('Welcome',.118+.213*a)
        setkey('Squint',.069+.058*a)
        setkey('LookDown',.102+.1*hand)
    else:
        setkey('Concern',.074+.092*hand)
        setkey('LookDown',.083+.16*a)
        setkey('Mouth02',.067*hand)
    v[-1]=v[0]
    return f,v


def shaft_pose(rig,r,t):
    x,z,height,pitch,lean,reach,turn=rig.M.walking_stick
    wave=np.sin(t*np.pi/2.6)
    tip=np.array([x,.078+SHOE,z])
    # Rotate about the rounded ferrule, including on the leaning axe.
    axis=mul(euler(pitch+reach*wave,0.,lean),euler(0.,turn+1.83*wave,0.))
    wrist=mul(axis,R_GRIP)
    pin=tip+rotate(axis,[0.,height,0.])
    goal=pin-rotate(wrist,rig.M.shaft_offset)
    drop=max(0.,1.133-height)
    rig.arm('r',goal,[-.511,1.108-1.47*drop,-.057])
    rig.orient('hand_r',mul(wrist,rig.rest['hand_r'][1]))
    gesture(rig,r['name'],t)
    for s,lift in [('l',.00119),('r',.00137)]:
        rig.shift('calf_'+s,[.0,lift,.0])
