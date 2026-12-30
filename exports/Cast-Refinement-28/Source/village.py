"""Boat crews, drivers, visitors, artisans and musicians in the rehearsal cast."""
import numpy as np
from action import ease, euler, mul, rotate
from ashrama import body, grasp, free_hand, SHOE
from haft import present
from Principals.proportions import Figure

# Hand above the rounded shoe, grip roll through the turn, fore/aft lean.
# Leave the outer edge of each wooden blade clear as the oar rolls.
PADDLES={
    'Guha':(-.518,.296,1.133,-4.15,-1.8,2.1,1.5),
    'Ferryman':(-.376,.261,1.133,.8,3.47,1.8,.63),
    'Boatman':(-.479,.186,1.133,-3.3,-4.82,4.1,2.4),
}
STAFFS={
    'Trijata':(-.384,.263,1.118,-2.6,1.67,1.2,.19),
    'Bearer':(-.458,.259,1.174,-1.8,-3.25,.51,3.65),
}
PLANTED={**PADDLES,**STAFFS}
DRIVERS={
    # Rest centre and travel of the hand through the lift.
    'Sumantra':((-.307,1.129,.307),(.094,.213,.096)),
    'Mahout':((-.322,1.235,.296),(-.104,.165,.132)),
    'Charioteer':((-.366,1.127,.264),(.095,.163,.207)),
    'LankaDriver':((-.302,1.193,.376),(-.138,.155,.078)),
}
GUESTS={'Elder','Guest03','Guest05','IslandElder'}
WORKERS={'WaterBearer','Coppersmith','Pilot','Miller','Carrier','Venu'}
DRUMS={'Ketu','FestivalDrummer','SiegeDrummer'}
VILLAGE=set(PLANTED)|set(DRIVERS)|GUESTS|WORKERS|DRUMS
LANKA=('SiegeDrummer','LankaDriver')
# Supporting shoulder, second panel, length, width, border thread and bead drops.
SCARVES={
    'Guha':(1,0,.801,.089,'e6b96e',(.107,.168,.235)),
    'Ferryman':(-1,0,.642,.061,'bb8a48',(.167,)),
    'Boatman':(1,0,.683,.061,'cfa65b',(.126,.184)),
    'Sumantra':(-1,1,.787,.074,'d7a45a',(.158,.215)),
    'Mahout':(1,0,.651,.083,'dda151',(.121,.182)),
    'Charioteer':(1,1,.698,.069,'f1ce7a',(.127,)),
    'LankaDriver':(1,0,.635,.073,'cca251',(.126,.184)),
    'Trijata':(1,0,.799,.074,'c59b6c',(.161,.229)),
    'Bearer':(-1,1,.71,.068,'dba461',(.123,)),
    'Elder':(-1,1,.818,.086,'b2704a',(.181,)),
    'Guest03':(1,1,.756,.076,'f0d787',(.171,.222)),
    'Guest05':(-1,0,.704,.078,'b8ad58',(.117,.185)),
    'IslandElder':(1,0,.849,.082,'c28749',(.159,.206)),
    'WaterBearer':(-1,0,.713,.068,'ce9c5f',(.149,)),
    'Miller':(1,1,.759,.087,'ce995a',(.124,)),
    'Carrier':(-1,0,.742,.061,'daa15c',(.129,)),
    'Venu':(1,0,.697,.066,'bf9875',(.113,.162)),
    'Pilot':(-1,0,.63,.09,'e3aa6e',(.128,)),
    'Coppersmith':(1,0,.724,.079,'cd8052',(.148,)),
    'Ketu':(-1,0,.663,.063,'f0ae47',(.109,.142)),
    'FestivalDrummer':(1,0,.719,.085,'ebb571',(.138,)),
}
# Start, time to lift, hold, angle of the answering glance, pitch, weight shift.
BEATS={
    'Guha':(.663,1.147,1.216,22.,-2.7,.041),
    'Ferryman':(.84,1.463,.631,-19.,6.1,-.023),
    'Boatman':(1.196,.82,1.16,24.,4.,.026),
    'Sumantra':(1.107,1.31,.96,15.,6.4,.021),
    'Mahout':(.731,.797,1.38,-16.,-7.6,-.036),
    'Charioteer':(.623,.918,.93,29.,-1.3,.028),
    'LankaDriver':(1.08,.746,1.64,-22.,3.1,-.036),
    'Trijata':(.85,1.326,1.033,13.,11.,-.019),
    'Bearer':(1.074,1.097,.78,-23.,-3.67,.031),
    'Elder':(1.08,1.61,.687,-19.,7.,-.016),
    'Guest03':(.816,1.48,1.05,21.,-3.2,.013),
    'Guest05':(.748,.914,.78,-14.,-1.2,-.024),
    'IslandElder':(1.21,1.115,.86,23.,7.2,.018),
    'WaterBearer':(.901,1.265,.713,17.,5.1,.021),
    'Miller':(1.177,1.09,.932,-14.,9.,-.016),
    'Carrier':(.675,1.196,1.344,-17.,-3.8,.018),
    'Venu':(1.023,.813,1.491,23.,1.7,.033),
    'Pilot':(.789,1.12,1.311,-19.,6.4,-.022),
    'Coppersmith':(.832,1.267,.691,14.,11.,.025),
    'Ketu':(.654,.927,1.817,23.,-4.2,.032),
    'FestivalDrummer':(1.28,.842,.872,-26.,3.7,-.027),
    'SiegeDrummer':(.712,1.208,1.104,15.,-7.1,.034),
}
def timing(r):
    return BEATS.get(r['name'],(.84,1.129,.92,17.,3.,.022))


def prepare(m,r):
    name=r['name']
    if name not in VILLAGE:return
    from stature import factors
    from ashrama import bracelets
    arm,waist,offset,*_=factors(r)
    belly=.103-.63*waist
    shoulder=max(.012,.037-.69*offset)
    if name=='Sumantra':shoulder+=.018
    if name in ('Guha','Sumantra'):m.grip_samples=()
    fig=Figure(shoulder,.004,.031,belly,.056-.25*waist,.063-.21*waist,
               np.clip(-.047+.38*(.956-arm),-.11,.083))
    if name=='SiegeDrummer':
        from archers import tailor
        tailor(m,r,fig)
        return
    body(m,fig,.072 if name in ('Guha','Coppersmith') else .067)
    from Principals.proportions import sculpt,chest_and_elbow
    base=m.j['meshes'][0]['primitives'][0]
    sculpt(m,base,deltoid)
    skin=m.j['skins'][0]
    index=skin['joints'].index(m.nameid('lowerarm_l'))
    pivot=np.linalg.inv(m.arr(skin['inverseBindMatrices'])[index].reshape(4,4).T)[0,3]
    sculpt(m,base,lambda p:point_of_elbow(p,pivot))
    chest_and_elbow(m,base,bare_arms=True)
    if name in ('Guha','Sumantra'):
        river_arms(m,base,name,pivot)
    elif name in ('Trijata','Bearer'):
        from Principals.field_arm import ease_joint,ribs,HEAVY
        from Principals.fingers import campaign_hands
        if name=='Trijata':
            ease_joint(m,base,HEAVY)
            ribs(m,base)
        m.grip_samples=campaign_hands(m)
    if name in PLANTED or name in DRIVERS:grasp(m)
    from trade import TOOLS,fit
    if name in TOOLS:fit(m,name)
    if name in PLANTED:m.planted=PLANTED[name]
    if name=='LankaDriver':
        from cuirass import guard_arms
        from jewels import colours
        from atelier import tint
        from Principals.jewels import guard,colours as finish
        mats=colours(m,r['gem'],r['skirt'])
        iron=m.material('Forge | iron',tint('494057'),.536,.377)
        hide=m.material('Forge | strap',tint('412417'),.089,.592)
        guard_arms(m,r,mats,'asymmetric','wing',iron,iron,hide,mats[2])
        from Principals.keyura import keyura
        keyura(m,finish(m,r['gem'],r['skirt']),'l',False,upper_only=True)
        for side in 'lr':guard(m,finish(m,r['gem'],r['skirt']),side,False)
    elif name in ('Guha','Sumantra','Guest03','Charioteer'):
        from Principals.keyura import keyura
        from Principals.jewels import colours
        metal=colours(m,r['gem'],r['skirt'])
        for side in 'lr':keyura(m,metal,side,False)
    else:
        bracelets(m,r)


def river_arms(m,base,name,elbow):
    from Principals.field_arm import ease_joint,ribs
    from Principals.proportions import sculpt,chest_and_elbow,ramp
    from Principals.fingers import grip_pose
    elder = name=='Sumantra'
    def lift(p):
        x,y,z = p.T
        u = abs(x)
        mask = ramp(y,1.291,1.362)*ramp(u,.126,.21)
        cap = np.exp(-((u-elbow+.225)/.061)**2)
        shaft = np.exp(-((u-elbow+.114)/.064)**2)
        joint = np.exp(-((u-elbow+.023)/.037)**2)
        gain = (.068 if elder else .115)*cap-.069*shaft+.052*joint
        height = (.002 if elder else .005)*cap+.006*shaft+.003*joint
        # Leave space in front of Guha's elbow as he shifts the oar.
        inner = 0. if elder else .005*np.exp(-((u-elbow+.057)/.048)**2)*ramp(z,.006,.043)
        return np.column_stack([x*0.,(y-1.441)*gain+height,
                                (z+.009)*gain+.005*cap+.004*joint-inner])*mask[:,None]
    def contour(p):
        x,y,z = p.T
        back = 1.-ramp(z,-.044,.012)
        span = 1.-ramp(abs(abs(x)-elbow),.017,.082)
        return .63*back*span*ramp(y,1.307,1.38)
    sculpt(m,base,lift)
    chest_and_elbow(m,base,surface=contour)
    ease_joint(m,base)
    if not elder:
        ribs(m,base)
        # At maximum pull on the oar, keep the inner biceps over the
        # crease instead of carrying it into the crook of the elbow.
        a = base['attributes']
        x,_,z = m.arr(a['POSITION']).T
        joint,w = (m.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0'))
        skin = m.j['skins'][0]['joints']
        inner = np.exp(-((abs(x)-elbow+.062)/.039)**2)*ramp(z,-.005,.034)
        for side in 'lr':
            arm,fold = (joint==skin.index(m.nameid(k+side))
                        for k in ('upperarm_','Bend_lowerarm_'))
            amount = .13*inner*(w*arm).sum(1)*(w*fold).sum(1)
            w += amount[:,None]*(arm.astype(float)-fold)
        m.set(a['WEIGHTS_0'],w)
    # Sample both letting go of the reins and opening the thumb while
    # speaking. Preserve the cylindrical grip on the handle itself.
    thumb = [(2,-6,20),(3,-3,10),(8,0,7)]
    m.grip_samples = [
        grip_pose(m,thumb,[(6,0,-3),(9,0,0),(5,0,0)],'r'),
        grip_pose(m,thumb,[(15,-1,-4),(22,0,0),(12,0,0)],'r'),
        grip_pose(m,[(-25,28,8),(1,0,0),(3,0,0)],[(4,0,0)]*3,'r'),
    ]


def deltoid(p):
    """Ease the junction between the shoulder, biceps and inside of the elbow."""
    from Principals.proportions import ramp
    x,y,z=p.T
    u=abs(x)
    upper=ramp(y,1.298,1.374)
    edge=np.exp(-((u-.239)/.061)**2)
    peak=np.exp(-((u-.341)/.053)**2)
    gain=(.109*edge-.028*peak)*upper
    return np.column_stack([x*0.,(y-1.441)*gain+.006*edge*upper,
                            (z+.009)*gain+.0038*edge*upper])


def point_of_elbow(p,pivot):
    # In the source body the back of the elbow dips inwards by 12 mm at
    # the joint. Follow the ulna into a single apex under the triceps.
    from Principals.proportions import ramp
    x,y,z=p.T
    d=abs(x)-pivot
    rear=(1.-ramp(z,-.039,.011))*ramp(y,1.313,1.378)
    rise=np.exp(-((d+.009)/.031)**2)
    top=np.exp(-((d+.029)/.025)**2-((y-1.468)/.017)**2)
    ridge=np.exp(-((d+.015)/.017)**2-((y-1.453)/.013)**2)
    pad=.0152*rise-.011*top+.0074*ridge
    trim=.0051*np.exp(-((d-.041)/.061)**2)
    return np.column_stack([0.*x,-.0024*top*rear,-rear*pad-trim*ramp(z,.001,.053)*ramp(y,1.297,1.356)])


def hip(m,attrs):
    from Principals.proportions import ramp
    p,j,w=[m.arr(attrs[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    use=np.flatnonzero(p[:,1]>.841)
    sk=m.j['skins'][0]['joints']
    pelvis=sk.index(m.nameid('pelvis'))
    # A high knee should pull the hanging folds only. The gathers are
    # sandwiched under the belt and follow the hips throughout the step.
    z=np.zeros((len(use),len(sk)))
    fade=ramp(p[use,1],.841,.946)
    np.add.at(z,(np.arange(len(use))[:,None],j[use]),w[use]*(1.-fade[:,None]))
    z[:,pelvis]+=fade
    joints=np.argsort(-z,axis=1)[:,:4]
    weights=np.take_along_axis(z,joints,axis=1)
    j[use]=joints
    w[use]=weights/weights.sum(1,keepdims=True)
    m.set(attrs['JOINTS_0'],j)
    m.set(attrs['WEIGHTS_0'],w)


def attire(m,r):
    from coif import hide_part
    from safar import sandals
    from silks import silk
    from atelier import tint
    from Principals.proportions import sculpt,ramp
    hide_part(m,{'Loom Rower'})
    # Turn the trouser gathers in under the belt, including the high
    # outside folds that rise as the knee bends.
    for piece in m.j['meshes'][0]['primitives']:
        if m.j['materials'][piece['material']]['name']!='RoadSaffron':continue
        def gather(p):
            x,y,z=p.T
            k=ramp(y,.88,.965)
            outer=np.hypot(x/.19,(z-.028)/.127)
            squeeze=np.maximum(.06,1.-.916/np.maximum(outer,.1))
            return np.column_stack((-squeeze*x*k,.0031*k,-squeeze*(z-.028)*k))
        sculpt(m,piece,gather)
        hip(m,piece['attributes'])
    m.sash=Belt(m)
    silk(m,r,SCARVES[r['name']])
    if r['name']=='Coppersmith':
        from trade import apron
        apron(m)
    sandals(m,m.material('Tanned leather',tint('47291c'),.046,.673))


class Belt:
    """Measure the actual waist at successive heights of the woven band."""
    def __init__(self,m):
        q=m.j['meshes'][0]['primitives'][0]
        points=m.arr(q['attributes']['POSITION'])
        tri=points[m.arr(q['indices']).reshape(-1,3)]
        local=tri[(tri[:,:,1].min(1)<1.081)&(tri[:,:,1].max(1)>.963)]
        a,b=local.reshape(-1,3),np.roll(local,1,axis=1).reshape(-1,3)
        ring=np.arange(192)*np.pi/96.
        axis=np.stack((np.sin(ring),np.cos(ring)),1)
        rows=[]
        for y in np.linspace(.977,1.073,9):
            k=(a[:,1]<y)&(b[:,1]>=y)
            u=a[k]
            v=b[k]-u
            pts=(u+v*((y-u[:,1])/v[:,1])[:,None])[:,[0,2]]-[0,.028]
            # Enclose the convex cross-section with a taut cord. A small
            # number of rays would otherwise print the low-poly ribs.
            offset=(pts@axis.T).max(0)+.0094
            dx=(.181+.009*np.clip((1.028-y)*19.,0.,1.))*axis[:,0]
            dz=(.127+.003*np.cos(2*np.pi*(y-.98)/.078))*axis[:,1]
            bound=np.maximum(.001,np.stack([dx,dz],1)@axis.T)
            limit=(offset[None,:]/bound).min(1)
            radii=np.maximum(limit,1.)*np.hypot(dx,dz)
            angles=np.arctan2(dx,dz)%(2*np.pi)
            rows.append(np.interp(ring,angles,radii,period=2*np.pi))
        cloth=np.stack(rows)
        for _ in range(6):
            cloth=.5*cloth+.25*(np.roll(cloth,1,axis=1)+np.roll(cloth,-1,axis=1))
        self.path=np.column_stack((cloth,cloth[:,0]))

    def point(self,t,u):
        y=.959+.107*u-.006*np.cos(t)
        v=float(np.clip((y-.977)/.012,.0,7.999))
        a=(t*96/np.pi)%192
        j,i=int(v),min(191,int(a))
        w=a-i
        lo,hi=self.path[j:j+2,i]*(1.-w)+self.path[j:j+2,i+1]*w
        ridge=.0014+.0024*np.cos(5.*np.pi*u+.47*np.sin(3.*t))
        radius=lo+(hi-lo)*(v-j)+ridge
        return np.array([radius*np.sin(t),y,.028+radius*np.cos(t)])


def pose(rig,r,t):
    from footwork import step
    from safar import ground
    name=r['name']
    v=r['var']
    start,rise,wait,yaw,nod,x=timing(r)
    finish=start+rise+wait
    u=ease((t-start)/rise)*ease((5.12-t)/(5.12-finish))
    look=ease((t-start+.371)/(.78*rise))*ease((5.19-t)/(4.92-finish))
    w=np.sin(t*np.pi/2.6)
    bend=2.4+nod*u*.66
    if name in ('Trijata','Sumantra','IslandElder','Elder'):
        bend+=4.27
    s=1 if yaw>0. else -1
    turn=-4.+s*4.
    spread=13.+v%6
    stride=(.178+.009*(v%6),s*(.046+.012*(v%7)))
    if name in ('Guha','LankaDriver'):stride=(.239,.128*s)
    if name in ('Trijata','Sumantra','Elder'):stride=(.167,.067)
    ground(rig,turn,spread)
    step(rig,*stride,x,.009+.006*(v%4),u,turn,spread)
    # The borrowed rest performance leans over an imaginary bow. Reorient
    # the ribcage before solving the hands. Let the collarbone come forward
    # on the side that reaches, leaving the deltoid to follow part way.
    rig.M.cap_swing=.568
    rig.M.elbow_pad=.0035
    for k,a in enumerate((.29,.64,1.),1):
        joint='spine_0'+str(k)
        arc=euler(a*(bend+7.21+.6*w),turn*.57+a*yaw*.45*u,-a*s*3.16*u)
        rig.orient(joint,mul(arc,rig.rest[joint][1]))
    for side,d in [('l',1.),('r',-1.)]:
        clav='clavicle_'+side
        reach=(name in WORKERS or name in DRUMS or side=='r' and name in ('Guest05','Elder') or
               side=='l' and name in ('Trijata','Sumantra','IslandElder','Boatman'))
        sweep=(3.8+3.2*u if reach else 1.1+2.4*u)
        lift=(-3.9+1.46*u if reach else -4.8+1.29*u)
        rig.rot[clav]=rig.orig[clav]
        rig.worldturn(clav,euler(.0,-d*sweep,d*lift))
    focus=(1.29*look-.29)*yaw-1.73*w
    rig.worldturn('neck_01',euler(nod*.18,.28*focus,-1.6*look))
    rig.orient('Head',mul(euler(1.2+nod*look-1.7*w,focus,s*2.1*look+.86*w),rig.rest['Head'][1]))
    if r.get('mounted'):
        from saddle import sit
        sit(rig,t)
        return
    if name in WORKERS or name in DRUMS:return
    pole=[-.491,1.063,.012]
    if name in PLANTED:
        x,z,h,a,b,p,d=PLANTED[name]
        turn=mul(euler(p+d*u+.43*w,0.,a+(b-a)*u+.49*w),euler(0.,-18.-v%11+14.*u,0.))
        centre=np.array([x,.078+SHOE,z])+rotate(turn,[0.,h,0.])
        present(rig,'r',centre,turn,pole)
    elif name in DRIVERS:
        home,lift=DRIVERS[name]
        centre=np.array(home)+u*np.array(lift)+[.017*w,.013*w,.019*w]
        pitch={'Sumantra':14.-29.*u,'Mahout':-7.-12.*u,
               'Charioteer':16.-17.*u,'LankaDriver':12.-17.*u}[name]
        present(rig,'r',centre,euler(pitch,-13.,4.-8.*u),pole)
    else:
        if name in ('Elder','Guest05'):
            free_hand(rig,[-.155-.053*u,1.113+.21*u,.315+.112*u],pole,
                      [.28,.85,-.26],.303-.22*u,.023,'r')
        else:
            free_hand(rig,[-.301-.058*u,.975+.114*u,.093+.11*u],pole,
                      [.91,.076,.117],.324-.167*u,.0,'r')
    if name in ('Guha','Mahout','Guest03','Charioteer'):
        # A welcome on the riverbank, or an indicating hand from the chariot.
        offer=name in ('Guha','Guest03')
        free_hand(rig,[.167+.196*u,1.141+(.168 if offer else .293)*u,.289+.153*u],
                  [.413,1.097,.072],[-.49,.911,-.198] if offer else [-.92,-.237,.242],
                  .273-.204*u,.027)
    elif name in ('Trijata','Sumantra','IslandElder','Boatman'):
        free_hand(rig,[.173-.119*u,1.152+.191*u,.288-.024*u],
                  [.417,1.163,.039],[-.36,-.077,-.94],.184-.093*u,.014)
    elif name in ('Ferryman','LankaDriver','Guest05'):
        free_hand(rig,[.341+.046*u,.906+.221*u,.126+.201*u],
                  [.378,1.052,.014],[-.74,-.51,.271],.347-.238*u,.006)
    else:
        free_hand(rig,[.317+.022*w,1.003+.057*u,.148+.087*u],
                  [.448,1.115,-.084],[-.88,-.29,.24],.283-.088*u)


def regard(r,names,base):
    name=r['name']
    start,rise,wait,yaw,nod,_=timing(r)
    end=start+rise+wait
    take=start-.422
    blink=(.301+.029*(r['var']%7),end+.248)
    t=np.unique(np.round(np.r_[np.arange(0.,5.2,.119),5.2,take-.03,take+.078,
                  [k+d for k in blink for d in (-.123,-.05,0.,.07,.18)]],4))
    v=np.broadcast_to(base,(len(t),len(base))).copy()
    def weight(k,x):
        if k in names:v[:,names.index(k)]=x
    u=np.array([ease((a-take)/rise)*ease((5.13-a)/(5.13-end)) for a in t])
    gaze=np.interp(t,[0.,take-.03,take+.078,start,start+rise,end,end+.218,end+.383,5.2],
                   [-.14,-.18,.98,1.,.421,.38,.32,-.51,-.14])*yaw*.011
    w=np.sin(t*np.pi/2.6)
    warm=name in ('Guha','Guest03','Guest05','Ketu','FestivalDrummer','Ferryman')
    solemn=name in ('Trijata','IslandElder','Elder','Sumantra')
    weight('LookRight',np.maximum(0.,-gaze))
    weight('LookLeft',np.maximum(0.,gaze))
    weight('LookDown',.044+max(nod,.0)*.017*u)
    weight('Blink',sum(np.exp(-((t-k)/np.where(t<k,.051,.083))**2) for k in blink))
    weight('Breath',.109+.073*w)
    weight('Smile',(.116+.404*u) if warm else .026+.064*u)
    weight('Welcome',(.095+.336*u) if warm else .046+.101*u)
    weight('Focus',(.163+.21*u) if solemn else .024+.155*u)
    weight('Squint',.076+.151*u if name in LANKA else .046+.082*u)
    weight('Mouth05',.047+.03*w+.109*u)
    weight('Mouth02',.12*np.exp(-((t-end-.221)/.312)**2))
    v[-1]=v[0]
    return t,v


def frame(view,r,i):
    name=r['name']
    v=r['var']
    start,rise,wait,yaw,*_=timing(r)
    side=1 if yaw>0. else -1
    tool=name in PLANTED or name in DRIVERS
    view.update(time=[.106,start+rise+.291*wait,4.423][i],
                yaw=[-side*(9.+v%9),side*(11.+v%14),-side*(14.+v%11)][i],
                x=[.013*side,-.044 if tool else .012,-.051 if tool else .0][i],
                y=[.071,-.114,1.01][i],lift=[.016,-.098,-.072][i],tilt=.238*side,
                dist=[1.881,3.441,5.253][i],fov=[18.,20.,25.][i],
                continuous_light=True,modelling=[.697,.514,.437][i],
                key_side=side,blur=[1.521,1.284,.986][i])
    if name in STAFFS and i==1:view.update(dist=3.644,y=-.047)
    if name=='Mahout' and i==1:view.update(yaw=14.)
    if name=='Guha' and i==0:view.update(yaw=16.,x=.038,dist=1.776)
    if name=='Guha' and i==2:view.update(yaw=4.,time=2.456)
    if name=='Guha' and i==1:view.update(yaw=-3.5,dist=3.57)
    if name=='Sumantra' and i==1:view.update(yaw=31.,x=-.066)
    if (name in WORKERS or name in DRUMS) and i==1:
        view.update(yaw=side*12.,lift=-.083,y=-.17,dist=3.61)
    if name in ('Pilot','Venu') and i==1:
        view.update(y=-.306,x=-.098,dist=4.298)
    if name in DRUMS:
        first,last={'Ketu':(1.65,3.90),'FestivalDrummer':(2.30,3.90),'SiegeDrummer':(1.85,2.85)}[name]
        if i==1:view.update(time=first,yaw=28.*side,dist=3.699,lift=-.043,y=-.203)
        if i==2:view.update(time=last,yaw=-21.*side)
        if i==0:view.update(time=1.128 if name=='Ketu' else .163,lift=.031,yaw=-7.*side)
    if name in LANKA:
        view.update(room='night',hallx=.061,hallz=0.,turn=19+i*8)
        if i==2:view.update(dist=5.612,y=1.099)
        if name=='LankaDriver' and i==0:view.update(yaw=4.,turn=0.)
    elif name in PADDLES or name in WORKERS or name in ('Trijata','IslandElder','Mahout'):
        view.update(room='gate',hallx=-.62,hallz=-.64,turn=53+i*13,lamps=False)
        if i==2:
            a=np.deg2rad(view['yaw']-9.)
            view.update(turn=view['yaw']+39.,hallx=-.62*np.cos(a)-.64*np.sin(a),
                        hallz=.62*np.sin(a)-.64*np.cos(a),lift=-.091)
    else:
        view.update(room='court',hallz=1.,hallx=-4.68,turn=53+i*7,hally=.006 if i==2 else .0,lamps=True)
