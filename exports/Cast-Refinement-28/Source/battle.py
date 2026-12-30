"""Armoured men. Bind the forearms and solve the two hands separately."""
import numpy as np
from action import euler,ease,mul,rotate
from Principals.proportions import Figure
from ashrama import free_hand,grasp,SHOE
from haft import present

CHAMPIONS=frozenset('MarichaHost Subahu Aksha Viradha Khara Dushana Trishira Prahasta Narantaka Devantaka Mahodara Mahaparshva'.split())
CAPTAINS=frozenset('Shyenagami Prithugriva Yajnashatru Vihangama Karaviraksha Parusha Kalakarmuka Hemamali Mahamali Rudhiraksha Mahakapala Sthulaksha Pramathi RakshasaSpearman RakshasaCaptain'.split())
GUARDS=frozenset('ThirdClaimant HermitageLancer HermitageSlinger HermitageShield PalaceGuard BannerBearer Warden GateSentry Footman01 Footman02 Footman03 ChariotGuard Watchman Guard Herald Attendant01 Attendant02 Attendant04 SpearGuard'.split())
FIGHTERS=CHAMPIONS|CAPTAINS|GUARDS

# X, Z and height of the grip above the ferrule, lean at rest and at
# attention, then the pitch and the change in pitch through the movement.
SHAFTS={
    'MarichaHost':(-.387,.211,1.109,-1.8,1.7,2.1,2.82),
    'Subahu':(-.367,.284,1.144,1.2,5.3,.6,3.9),
    'Aksha':(-.358,.238,1.087,-1.3,2.4,1.62,1.8),
    'Trishira':(-.396,.201,1.096,2.2,2.85,1.4,2.86),
    'Narantaka':(-.353,.253,1.153,1.3,.92,-.6,4.2),
    'Mahaparshva':(-.413,.244,1.127,-1.8,2.7,1.5,3.1),
    'Shyenagami':(-.347,.290,1.139,.7,-4.3,.4,3.5),
    'Yajnashatru':(-.386,.238,1.108,-.58,2.87,1.66,2.23),
    'Vihangama':(-.418,.258,1.146,1.3,4.6,1.18,3.61),
    'Parusha':(-.382,.221,1.096,2.37,-2.1,2.31,3.11),
    'Hemamali':(-.379,.207,1.108,2.67,1.22,2.19,3.65),
    'Mahamali':(-.448,.284,1.103,.21,-2.83,1.72,1.78),
    'Mahakapala':(-.373,.318,1.144,-1.7,3.36,1.24,2.62),
    'Pramathi':(-.397,.194,1.089,1.21,3.84,1.78,3.7),
    'RakshasaSpearman':(-.322,.253,1.107,2.32,-1.2,2.81,4.12),
    'HermitageLancer':(-.457,.243,1.147,-3.33,1.12,.51,4.24),
    'PalaceGuard':(-.355,.243,1.171,.37,1.21,.77,1.21),
    'BannerBearer':(-.321,.226,1.108,1.86,2.34,1.83,1.78),
    'Warden':(-.367,.267,1.112,-2.57,1.27,.84,3.23),
    'GateSentry':(-.314,.262,1.143,1.42,1.04,1.37,1.62),
    'Footman01':(-.372,.207,1.119,2.22,1.23,2.06,2.68),
    'Footman03':(-.368,.235,1.108,.42,.81,1.42,1.61),
    'Watchman':(-.362,.289,1.148,-.52,2.66,1.72,2.172),
    'Herald':(-.326,.231,1.108,1.04,-1.28,1.44,2.164),
    'Attendant01':(-.398,.21,1.122,-.86,-2.26,2.11,2.56),
    'Attendant04':(-.321,.217,1.085,1.7,.52,3.06,3.49),
    'SpearGuard':(-.434,.279,1.123,-.94,-3.05,1.07,3.14),
}

# Start, duration of advance, hold, turn towards the challenge and recoil.
MOTION={
    'MarichaHost':(.49,1.52,1.43,-24.,-4.),
    'Subahu':(1.05,.92,1.37,28.,5.4),
    'Aksha':(.87,.81,1.58,-18.,-1.4),
    'Viradha':(.61,1.48,.82,23.,8.4),
    'Khara':(.92,.83,1.44,-19.,3.81),
    'Dushana':(1.33,.97,.71,18.,2.13),
    'Trishira':(.67,1.22,1.7,9.,-1.2),
    'Prahasta':(1.41,.88,1.25,27.,2.2),
    'Narantaka':(.84,.77,1.27,-28.,-3.),
    'Devantaka':(.53,1.53,1.12,21.,3.37),
    'Mahodara':(1.28,1.09,1.03,-16.,3.88),
    'Mahaparshva':(.97,.94,1.68,17.,1.14),
    'Shyenagami':(1.21,.946,1.38,24.,-2.1),
    'Prithugriva':(.77,1.348,1.19,26.,2.7),
    'Vihangama':(1.227,1.04,1.4,-15.,3.57),
    'Karaviraksha':(1.477,.82,.721,-23.,.76),
    'Kalakarmuka':(.84,1.12,1.41,17.,5.31),
    'Mahamali':(.681,1.477,1.391,26.,3.1),
    'Rudhiraksha':(.85,1.39,1.51,-26.,5.33),
    'Mahakapala':(1.061,1.36,1.24,19.,6.15),
    'Pramathi':(.791,1.131,1.112,16.,-.85),
    'RakshasaCaptain':(.684,.791,1.741,29.,6.78),
    'HermitageShield':(1.063,1.121,1.404,-21.6,3.1),
    'Herald':(.518,1.173,1.293,-12.,-3.57),
    'Warden':(1.176,1.11,.841,24.,4.8),
}


def timing(r):
    v=r['var']
    side=1. if v%3==0 else -1.
    return MOTION.get(r['name'],(.55+.125*(v%8),.91+.056*(v%6),
                      .99+.093*(v%7),side*(14.+v%16),1.34*(v%6-2)))


def frame_fighter(view,r,i):
    name=r['name']
    v=r['var']
    start,rise,wait,turn,pitch=timing(r)
    side=1 if turn>0. else -1
    tall=name in SHAFTS and r['gear']!='Staff'
    # Give an axe or standard room above the shoulder and keep the
    # sword point outside the face as the guard comes across the chest.
    shield=r['gear'] in ('Sword','Shield','General')
    broad=name in ('Viradha','Dushana','Devantaka','Mahodara')
    axis,mid,z,distance,base={
        'MarichaHost':(7.,-13.,.064,3.864,32),
        'Subahu':(-9.,9.,.026,3.943,-17),
        'Aksha':(16.,14.,.086,3.979,18),
        'Viradha':(-17.,7.,.043,4.259,-29),
        'Khara':(-8.,-34.,-.034,3.512,15),
        'Dushana':(13.,-7.,.038,3.897,27),
        'Trishira':(4.,-1.,.044,3.936,-6),
        'Prahasta':(-15.,23.,-.049,3.622,42),
        'Narantaka':(8.,9.,.064,3.96,-21),
        'Devantaka':(-19.,12.,.055,3.946,19),
        'Mahodara':(14.,-11.,.027,3.974,-36),
        'Mahaparshva':(13.,23.,.034,3.836,42),
    }.get(name,(-side*(10+v%11),-27. if shield else side*(13.+v%12),
                .042 if tall else -.13,3.91 if tall else 3.351,12+v%27))
    if name in CAPTAINS or name in GUARDS:
        if shield:
            mid=(22 if turn>0. else -37) if name in CAPTAINS else 15. if turn>0. else -18.
            distance=3.771
            z=-.019
        if r['gear']=='Banner':distance=4.064
        if r['gear']=='Staff':z=-.033
        if r['gear']=='Sling':mid=-21.
        if name in ('ThirdClaimant','Warden','PalaceGuard','GateSentry','BannerBearer',
                    'Footman01','Footman02','Footman03','Attendant01','Attendant02','Attendant04','Herald'):
            view.update(room='court',hallz=1.,hally=.006 if i==2 else 0.,lamps=True)
        if name in ('HermitageLancer','HermitageSlinger','HermitageShield','Pramathi','Watchman'):
            view.update(room='gate',hallz=-.64,lamps=False)
    close=2.315 if name=='Trishira' else 2.147 if name=='Viradha' else 1.918
    far=5.81 if tall else 5.612 if broad else 5.322
    press=start+rise+.31*wait
    view.update(time=[.101+.017*(v%4),press,4.613][i],
                lift=[-.039,-.117,-.069][i],yaw=[axis,mid,side*(9.+v%10)][i],
                y=[.072,z,1.094 if tall else 1.029][i],
                x=[-.002*axis,-.064 if not shield else .076,-.057][i],
                dist=[close,distance,far][i],turn=base+i*12,hallx=-.62,
                continuous_light=True,modelling=[.798,.621,.443][i],
                key_side=side,blur=[1.53,1.312,1.038][i],tilt=side*(.266+i*.31))
    if name=='Trishira':
        if i==0:view.update(y=.096,yaw=-1.)
        if i==2:view.update(yaw=4.)
    if name=='Viradha':view.update(lift=[-.146,-.242,-.173][i])
    if name in ('Aksha','Hemamali','Karaviraksha','Herald','Warden','RakshasaCaptain') and i==0:
        view.update(dist=2.141,y=.099)
    if name=='Khara' and i==1:view.update(dist=3.673,y=-.006)
    if name in CAPTAINS:
        if i==2:
            # Show the change in load as it reaches the front foot.
            lead={'Prithugriva':17.,'Vihangama':-17.,'Karaviraksha':-10.,
                  'Kalakarmuka':14.,'Rudhiraksha':21.,'Mahakapala':16.,
                  'Parusha':14.,'Sthulaksha':18.,'Pramathi':7.,
                  'Yajnashatru':-9.,'Hemamali':13.,'Shyenagami':8.}
            view.update(yaw=lead.get(name,side*(18.+v%9)),
                        time=start+rise*(.66+.057*(v%5)),lift=-.086)
            if name in ('Karaviraksha','Sthulaksha'):
                view.update(y=1.067,dist=5.566)
            if name in ('Pramathi','Mahamali'):
                view.update(dist=5.371,y=1.008)
        if name=='Parusha' and i==1:view.update(yaw=-1.)
        if name=='Yajnashatru' and i==1:view.update(yaw=-2.,x=-.175,dist=3.966)
        if name=='Pramathi' and i==0:view.update(yaw=5.)
        if name=='RakshasaSpearman' and i==1:view.update(yaw=12.)
        if name=='Pramathi' and i==1:view.update(yaw=-7.)
        if name=='Rudhiraksha' and i==1:view.update(yaw=-29.,dist=3.724,y=-.066)
        if name=='Prithugriva' and i==1:view.update(yaw=-9.,dist=3.881)
        if name=='Kalakarmuka' and i==1:view.update(yaw=28.,dist=3.777,y=-.052)
        if name=='Karaviraksha' and i==1:view.update(yaw=-41.,dist=3.917,y=-.047)
        if name=='Sthulaksha' and i==1:view.update(yaw=-41.,dist=3.71)
        if name=='Vihangama' and i==1:view.update(yaw=-6.)
    if r['gear']=='Banner' and i:view.update(x=-.221)
    if name in GUARDS and i==2:
        view.update(time=start+rise*(.449+.079*(v%5)),lift=-.127)
    if name=='PalaceGuard' and i==0:view.update(dist=2.163,y=.108)
    if name=='Herald' and i==1:view.update(time=start+rise+.337)
    if name=='HermitageSlinger' and i==1:view.update(y=-.236,dist=4.262)
    if name in GUARDS and view.get('room')=='gate' and i==2:
        # Look down the path. The shrubs along its sides reach shin height.
        a=np.deg2rad(view['yaw']-9.)
        view.update(turn=view['yaw']+39.,hallx=-.62*np.cos(a)-.64*np.sin(a),
                    hallz=.62*np.sin(a)-.64*np.cos(a))
        if tall:view.update(dist=5.118,fov=27.991,lift=-.091)
    if name=='ChariotGuard' and i==1:view.update(yaw=-3.,x=.037)
    if name=='Guard' and i==0:view.update(time=.084)
    if name=='Warden' and i==0:
        view.update(yaw=.0,y=.115,dist=2.217)
    if name=='RakshasaCaptain' and i==0:
        view.update(yaw=-11.,y=.115,x=.004,dist=2.043)
    if name=='HermitageShield' and i==1:
        view.update(y=-.061,dist=3.89)
    if name=='SpearGuard' and i==1:view.update(yaw=-11.)
    if view.get('room')=='court' and name not in CHAMPIONS:
        view.update(hallx=-4.68,turn=46+v%34)
    if view.get('room')=='night':
        view.update(ambient=.192,sunlight=.219,side=.191,sunset=.39,
                    exposure=1.087,pillars=base-17)
        if name=='SpearGuard' and i==1:view.update(pillars=51.)


def challenge(r,names,base,side):
    # Eyes acquire a target before the head moves. Trishira's two outer
    # faces scan the flanks and have independent blink and breathing times.
    name=r['name']
    start,rise,wait,turn,pitch=timing(r)
    still=start+rise+wait
    take=start-.387
    close=(max(.16,.22+.037*(r['var']%9)+.197*side),
           min(4.973,still+.526-.24*side))
    keys=np.unique(np.round(np.r_[np.arange(0,5.2,.114),5.2,take-.053,take+.045,
                          start,start+rise,still,still+.224,still+.352,
                          [t+x for t in close for x in (-.13,-.051,0.,.064,.161)]],3))
    times=keys[(keys>=0.)&(keys<=5.2)]
    v=np.broadcast_to(base,(len(times),len(base))).copy()
    def set_weight(k,x):
        if k in names:v[:,names.index(k)]=x
    active=np.array([ease((t-take)/rise)*ease((5.16-t)/(5.16-still)) for t in times])
    gaze=np.interp(times,[0.,take-.053,take+.045,start,start+rise,still,still+.224,still+.352,5.2],
                   [-.16,-.19,1.,.98,.49,.38,.36,-.51,-.16])*turn*.0112
    if side:gaze=side*(.26-.289*active+.076*np.sin(2.41*times+side*.51))
    hostile=.562 if name in CHAMPIONS else .413 if name in CAPTAINS else .13
    beat=np.sin(times*np.pi/2.6+.73*side)
    set_weight('Blink',sum(np.exp(-((times-t)/np.where(times<t,.051,.085))**2) for t in close))
    set_weight('LookLeft',np.maximum(0.,gaze))
    set_weight('LookRight',np.maximum(0.,-gaze))
    set_weight('Steady',.136+hostile*.377*active)
    set_weight('LookDown',(.238 if name=='Viradha' else .047)+.035*(1.-active))
    set_weight('Breath',(.084+.064*beat)*(1.-.66*active))
    set_weight('Squint',.042+(.086+hostile*.244)*active)
    set_weight('Mouth05',.076+.052*beat+.24*hostile*active)
    set_weight('Mouth02',.094*np.exp(-((times-still-.26)/.361)**2))
    if name in ('Viradha','Khara','Subahu','Dushana','Rudhiraksha'):
        set_weight('Mouth06',.094+.171*active+.038*beat)
    if name=='Herald':
        # Shape a silent call with a breath before the open vowel.
        def pulse(offset,width):
            return np.exp(-((times-start-rise-offset)/width)**2)
        set_weight('Breath',.19*pulse(-.37,.22)+.089*beat+.09)
        set_weight('Mouth05',.062+.423*pulse(.02,.215)+.33*pulse(.71,.17))
        set_weight('Mouth02',.68*pulse(.34,.247))
        set_weight('Notice',.32*active)
    if name in ('GateSentry','Watchman','HermitageSlinger'):
        set_weight('LookUp',.28*active if name=='GateSentry' else .0)
        set_weight('LookDown',.025+(.335 if name=='Watchman' else .0)*active)
        set_weight('Focus',.086+.41*active)
    if name in ('ThirdClaimant','Attendant04','BannerBearer'):
        set_weight('Welcome',.061+(.276 if name=='Attendant04' else .138)*active)
        set_weight('Smile',(.074+.124*active) if name=='ThirdClaimant' else .076)
    if name in ('Warden','HermitageShield','RakshasaCaptain'):
        # Recognition and the intake of breath precede the shift of weight.
        cue=np.exp(-((times-start+.04)/.287)**2)
        if name=='Warden':
            set_weight('Smile',.177*(1.-active))
            set_weight('Welcome',.116*(1.-active))
            set_weight('Notice',.446*cue)
            set_weight('Focus',.12+.45*active)
            set_weight('Mouth05',.07+.2*cue)
        elif name=='HermitageShield':
            set_weight('Concern',.188+.309*cue)
            set_weight('Notice',.17+.31*cue)
            set_weight('LookUp',.28*cue+.089*active)
            set_weight('Steady',.096+.44*active)
            set_weight('Mouth06',.128+.175*cue)
        else:
            set_weight('Squint',.284+.251*active-.194*cue)
            set_weight('Steady',.478+.148*active)
            set_weight('Focus',.44+.27*active)
            set_weight('Mouth06',.16+.138*active+.032*beat)
            set_weight('Mouth05',.04+.261*cue)
    v[-1]=v[0]
    return times,v


def prepare(m,r):
    from archers import tailor
    from fittings import tool_for
    from stature import factors
    name=r['name']
    arm,waist,offset,*_=factors(r)
    broad=name in ('Viradha','Mahodara','Devantaka')
    draw=(.032 if broad else .038)-.69*offset
    belly=.108-.61*waist+(.026 if broad else .0)
    fig=Figure(draw,.003,.032,belly,.061-.23*waist,.069-.18*waist,
               -.057-.284*(arm-1.))
    tailor(m,r,fig)
    if name in ('Subahu','Mahaparshva','Yajnashatru','Rudhiraksha','Sthulaksha','ThirdClaimant','Attendant04'):
        # Roll the top of the trouser fabric underneath the upper sash.
        from Principals.proportions import sculpt,ramp
        def tuck(p):
            x,y,z=p.T
            fold=ramp(y,.963,1.031)
            return np.column_stack([-.103*x*fold,-.017*fold,-.128*(z-.014)*fold])
        for piece in m.j['meshes'][0]['primitives']:
            if m.j['materials'][piece['material']]['name']=='RoadJourneyBrocade':
                sculpt(m,piece,tuck)
    m.fighter=True
    key=tool_for(r)
    if key:
        grasp(m)
        if hasattr(m,'shield_offset'):
            m.knuckle_fit['l']=m.knuckle_fit['r']
            m.thumb_fit['l']=m.thumb_fit['r']
    if name in SHAFTS:
        m.planted=SHAFTS[name]
    if name in ('Khara','ThirdClaimant'):
        from Principals.field_grip import samples
        m.grip_samples=samples(m)+getattr(m,'grip_samples',[])


def attention(rig,r,t):
    from safar import ground
    name=r['name']
    start,advance,hold,turn,pitch=timing(r)
    back=start+advance+hold
    wave=np.sin(t*np.pi/2.6)
    high=ease((t-start)/advance)*ease((5.14-t)/(5.14-back))
    look=ease((t-start+.48)/(.74*advance))*ease((5.2-t)/(5.08-back))
    bearing=-5.+turn*.19
    spread=20. if name in CHAMPIONS else 14.
    ground(rig,turn=bearing,spread=spread)
    weight=np.zeros(3)
    if name in CAPTAINS or name in GUARDS:
        from footwork import step,STEPS
        v=r['var']
        stride=STEPS.get(name,(.181+.012*(v%5),.068+.011*(v%6),
                               .014+.004*(v%5),.011+.004*(v%6)))
        weight=step(rig,*stride,high,bearing,spread)
    for level,k in enumerate((.101,.157,.162),1):
        rig.worldturn('spine_0'+str(level),euler(k*pitch*high,k*turn*high,-k*2.*high))
    # Brace the shield with the body. The eye line leads the load and
    # the pelvis starts to settle before the upper ribs follow.
    if name in ('Warden','HermitageShield','RakshasaCaptain'):
        braced=ease((t-start-.114)/advance)*ease((5.136-t)/(5.136-back))
        bow,roll={'Warden':(5.6,-5.1),'HermitageShield':(4.1,3.8),
                  'RakshasaCaptain':(9.6,-4.3)}[name]
        for level,k in enumerate((.42,.38,.2),1):
            rig.worldturn('spine_0'+str(level),euler(k*bow*braced,0.,k*roll*braced))
    rig.worldturn('clavicle_r',euler(0.,-4.2*high,-2.4*high))
    rig.worldturn('clavicle_l',euler(0.,5.34*high,3.2*high))
    aim=turn*(look*1.21-.21)+1.74*wave
    rig.worldturn('neck_01',euler(-1.71,.17*aim,-1.3*look))
    rig.orient('Head',mul(euler(1.2+pitch*look-1.48*wave,aim,turn*.083*look),rig.rest['Head'][1]))
    return high,wave,weight


def combat(rig,r,key,t):
    m=rig.M
    name=r['name']
    u,w,weight=attention(rig,r,t)
    v=r['var']
    ward=name in GUARDS
    pole=[-.498,1.062,.024]
    if name in SHAFTS:
        x,z,h,lean,peak,pitch,lift=m.planted
        turn=mul(euler(pitch+lift*u+.69*w,0.,lean+(peak-lean)*u+.54*w),
                 euler(0.,-18.-(v%19)+11.*u,0.))
        centre=np.array([x,.078+SHOE,z])+rotate(turn,[0.,h,0.])
        present(rig,'r',centre,turn,pole)
    elif key=='Mace':
        # Keep the heavy end outside the upper arm. A larger head gets
        # a lower starting point and a shorter lever through the turn.
        travel={'Viradha':(.49,1.041,.273,13.,23.),
                'Dushana':(.386,1.126,.349,27.,12.),
                'Devantaka':(.438,1.119,.288,8.,19.),
                'Mahodara':(.491,1.074,.238,24.,14.)}
        x,y,z,roll,pitch=travel[name]
        present(rig,'r',np.array([-x+.094*u,y+.144*u+.01*w,z+.143*u]),
                euler(pitch-12.*u,-23.,roll-9.*u+1.3*w),[-.536,1.014,-.059])
    elif key=='Sling':
        present(rig,'r',np.array([-.349-.062*u,1.113+.082*u,.319+.046*u]),
                euler(-.3,11.,9.*u),pole)
    elif key:
        lift=(.41+.061*(v%6) if ward else 1.)*u
        x=.36+.008*(v%8)
        if name in ('Prahasta','Prithugriva','Kalakarmuka','RakshasaCaptain','Guard'):
            swing={'Prithugriva':(-9.,11.),'Kalakarmuka':(7.,-8.),
                   'RakshasaCaptain':(8.,-13.)}.get(name,(.0,.0))
            present(rig,'r',weight+np.array([-.404+.058*lift,1.104+.082*lift,
                                             .293+.124*lift]),
                    euler(8.+(17.+swing[0])*lift,-26.+12.*lift,22.+(swing[1]-31.)*lift),
                    weight+[-.56,1.061,-.024],.86)
        else:
            # Keep a reserve of elbow travel as the chest twists away
            # from the sword. A straight reach makes the wrist snap back.
            present(rig,'r',weight+np.array([-x+.143*lift,1.104+.147*lift+.015*w,
                                       .277+.005*(v%6)+.104*lift]),
                    euler(19.+13.*lift,-24.+27.*lift,19.+v%18-49.*lift+1.6*w),
                    weight+[-.571,1.054,-.014],.78)
    else:
        free_hand(rig,[-.279-.086*u,1.055+.177*u,.193+.173*u],
                  [-.443,1.011,.017],[.44,.81,.15],.56-.46*u,.015,'r')
    if hasattr(m,'shield_offset'):
        lift={'Warden':.916,'HermitageShield':.72,'RakshasaCaptain':1.091}.get(name,.61 if ward else 1.)*u
        present(rig,'l',weight+np.array([.359+.024*w-.071*lift,
                                   1.086+.174*lift,.333+.142*lift]),
                euler(9.-7.*lift,31.-11.*lift,-11.+6.*w),weight+[.489,1.074,-.01],.57)
    elif name in ('Yajnashatru','Shyenagami','BannerBearer','Vihangama','HermitageLancer','SpearGuard'):
        # Signal to the next rank with the palm out.
        free_hand(rig,[.333+.119*u,1.087+.289*u+.017*w,.201+.154*u],
                  [.51,1.086,.103],[-.435,.216,.844],.41-.347*u,.064*u)
        if name in ('HermitageLancer','SpearGuard'):
            # The first two fingers lead the signal and the outer pair
            # trail it, with a softer break at the middle knuckle.
            for digit,bend,splay in (('middle',4.,-.8),('ring',10.,.6),('pinky',14.,3.)):
                rig.turn(digit+'_01_l',euler(.38*bend*u,splay*u,0.))
                rig.turn(digit+'_02_l',euler(bend*u,0.,0.))
                rig.turn(digit+'_03_l',euler(.27*bend*u,0.,0.))
    elif name in ('ThirdClaimant','Attendant04','Mahamali','GateSentry','Pramathi'):
        free_hand(rig,[.214+.123*u,1.176+.064*u+.024*w,.235+.117*u],
                  [.436,1.074,.026],[-.214,.856,.319],.313-.181*u,.026*u)
    elif name in ('Subahu','Viradha','MarichaHost','Trishira','Mahakapala','Herald'):
        command=name in ('Herald','MarichaHost','Trishira')
        free_hand(rig,[.304+.051*u,1.102+.212*u+.019*w,.224+.205*u],
                  [.492,1.052,.0],[-.491,.741 if command else -.236,.671],
                  .491-(.427 if command else .262)*u,.031*u)
    else:
        ready=(.284 if ward else .94)*u
        free_hand(rig,[.345-.117*ready,.993+.189*ready+.017*w,.107+.243*ready],
                  [.461,1.063,-.127],[-1.,.033+.287*ready,.122],.48+.261*ready,.009)
