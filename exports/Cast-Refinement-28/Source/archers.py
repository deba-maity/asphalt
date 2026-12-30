"""Make the shaft, string and drawn stave one performance for the field archers."""
import numpy as np
from action import euler,rotate,mul,ease,norm,inverse,rotation
from Principals.proportions import Figure
from Principals.action import archery,LEFT_CENTER

# Bow length relative to the royal bow, raised inlay, lift, line of aim,
# cant at full draw, draw start and hold. Courtiers keep the point down.
CHARACTERS={
    'Indrajit':(1.038,5,1.,48.,3.,.63,1.16),
    'Atikaya':(1.079,3,.974,57.,5.,1.43,.86),
    'Jambumali':(.948,2,.80,44.,-16.,.91,.66),
    'EarlierPrince':(.909,1,.18,54.,-28.,1.1,.43),
    'RivalPrince':(.971,2,.38,56.,-16.,1.33,.61),
    'Guest02':(.874,0,.113,46.,-23.,1.61,.34),
    'Prince':(.913,1,.56,49.,-7.,1.41,.83),
    'Durjaya':(.983,3,.84,52.,-6.,1.08,.62),
    'Sarpasya':(.924,2,.92,52.,11.,.631,1.05),
    'RakshasaArcher':(.971,1,.98,51.,-4.,1.26,.65),
    'Attendant03':(.912,0,.293,45.,-21.,1.57,.43),
}

def profile(r):
    name=r['name']
    width,vanes,*_=CHARACTERS[name]
    metal='c8813f' if name in ('Indrajit','Atikaya') else 'b27744'
    return dict(length=width,vanes=vanes,title=name+' composite bow',
                wood='212034' if vanes>=2 else '553329',metal=metal,
                stone=r['gem'],inlay=r['sash'])


def sight(r,names,base):
    # LookLeft is positive head-space X on the human meshes. Acquire the
    # mark before raising the bow, stay open through the hold, blink after.
    _,_,lift,_,_,start,hold=CHARACTERS[r['name']]
    first=.319+.161*(r['var']%8)/7.
    last=min(4.961,start+1.63+hold)
    # Merge keys at millisecond precision before the glTF float32 export.
    keys=np.unique(np.round(np.r_[np.arange(0.,5.2,.13),5.2,start-.274,start,start+.91,
                         start+1.12,start+1.12+hold,
                         [t+delta for t in [first,last] for delta in [-.13,-.05,0.,.069,.16]]],3))
    v=np.broadcast_to(base,(len(keys),len(base))).copy()
    def put(k,x):
        if k in names:
            v[:,names.index(k)]=x
    acquire=np.interp(keys,[0.,start-.328,start+.064,start+1.12+hold,last+.252,5.2],[0.,.0,.74,1.,.29,0.])
    draw=np.array([ease((t-start)/1.12)*ease((start+hold+2.46-t)/1.34) for t in keys])
    blink=sum(np.exp(-((keys-t)/np.where(keys<t,.052,.079))**2) for t in [first,last])
    breathe=np.sin(keys*np.pi/2.6)
    put('Blink',blink)
    put('LookLeft',(.094+.278*lift)*acquire+.022*(1.+breathe))
    put('LookRight',.06*(1.-acquire))
    put('LookDown',(.164-.114*lift)*(1.-acquire)+.055*(1.-lift))
    put('Steady',.141+.107*lift+.187*draw)
    put('Squint',.09+.058*lift+(.096+.117*lift)*draw)
    put('Breath',(.085+.065*breathe)*(1.-.86*draw))
    put('Mouth01',.076*(1.+breathe)*(1.-draw))
    put('Mouth02',.147*np.exp(-((keys-last)/.344)**2))
    v[-1]=v[0]
    return keys,v

def detail(g,limb,side,style,gold,edge,enamel,gem):
    # Raised vanes on the outer curve. Keep the inside clear of the string.
    n=style['vanes']
    for k in range(n):
        t=.136+.076*k
        rise=(.042-.004*k)*(1.08 if side==1 else .73)
        for s in (-1,1):
            start=limb(t,.78,s*.75)
            tip=limb(t+.145,1.02,0.)+[rise,0.,.025*side]
            for sign in (-1,1):
                u=np.linspace(0,1,24)
                ridge=np.sin(np.pi*u)[:,None]
                wire=start+(tip-start)*u[:,None]+ridge*np.array([.008*sign,s*.005,-side*.006])
                g.wire(gold if sign==1 else enamel,wire,.0064*(1.-u)**.76+.0002,9)
            g.oval(gem,start+[0,.003*s,0],[.006,.004,.009],10,6)


def fit(m,r):
    if r['name']=='Indrajit':m.study='Indrajit'
    m.bow_style=profile(r)
    m.bow_center=LEFT_CENTER
    tailor(m,r)


def tailor(m,r,fig=None):
    """Fit the body before attaching guards to its new forearm surface."""
    from Principals.proportions import rebind_arms,sculpt,triceps
    from Principals.mudra import hands
    from Principals.sentinel import mantle
    from Principals.radius import setup
    from myology import olecranon
    from court_fit import collar,skin_detail,ribcage
    from armour import KIT
    from dataclasses import replace
    name=r['name']
    m.offset=np.zeros(3)
    from Principals.keyura import cleanup
    cleanup(m)
    pr=m.j['meshes'][0]['primitives'][0]
    if fig is None:
        fig=Figure(.037,.003,.033,.113,.065,.073,-.067) if name in KIT else Figure(.025,.003,.029,.107,.058,.061,-.039)
    skin_detail(m,pr)
    hands(m,pr,.069)
    olecranon(m,pr)
    mantle(m,pr)
    sculpt(m,pr,lambda p:ribcage(p,fig))
    sculpt(m,pr,triceps)
    collar(m,pr)
    if name=='Indrajit':
        from Principals.proportions import chest_and_elbow,ramp
        # Drop the collarbone inside the rolled lip. Perform the tuck
        # after the hand charts have been split for the fitted fingers.
        def tuck(p):
            x,y,z=p.T
            w=(1.-ramp(abs(x),.114,.197))*ramp(y,1.455,1.502)*(1.-ramp(y,1.544,1.604))
            return np.stack([np.zeros_like(x),-.022*w,-.018*w*ramp(z,.031,.074)],axis=1)
        sculpt(m,pr,tuck)
        def soften(p):
            x,y,z=p.T
            elbow = .72*ramp(y,1.29,1.37)*(1.-ramp(abs(abs(x)-.497),.049,.097))
            cap = .16*ramp(y,1.271,1.353)*ramp(abs(x),.106,.186)*(1.-ramp(abs(x),.320,.396))
            return np.maximum(elbow,cap)
        chest_and_elbow(m,pr,surface=soften)
    cloth=replace(fig,biceps=0.)
    for q in m.j['meshes'][0]['primitives'][1:]:
        piece=q.get('extras',{}).get('garment')
        if piece=='Guard quiver' or (piece=='Cuirass' and name in KIT and KIT[name][0]!='harness'):
            continue
        if 'JOINTS_0' in q['attributes']:
            sculpt(m,q,lambda p:ribcage(p,cloth))
    rebind_arms(m,fig)
    setup(m,soften_web=True)
    # These performers swap between an armed studio pose and bare-handed
    # gestures. Fit both on the same four weights and existing hinge bones.
    captors = ('Attendant01','Attendant02','Attendant03','Attendant04')
    draw = ('EarlierPrince','RivalPrince','Atikaya')
    sky = ('MarichaHost','Subahu','Aksha')
    courtyard = ('Guard','SiegeDrummer','ThirdClaimant')
    if name in captors+draw+sky+courtyard+('Indrajit','Khara','Viradha','Prahasta','Dushana'):
        from Principals.field_arm import ease_joint,crease,ribs,support_palm,HEAVY,PLATE
        from Principals.fingers import campaign_hands,grip_pose
        if name in ('Attendant03','RivalPrince'):
            from Principals.proportions import chest_and_elbow,ramp
            def deltoid(p):
                x,y,_ = p.T
                return .23*ramp(y,1.271,1.353)*ramp(abs(x),.106,.186)*(1.-ramp(abs(x),.320,.396))
            chest_and_elbow(m,pr,surface=deltoid)
        ease_joint(m,pr,PLATE if name=='Indrajit' else HEAVY,
                   collar_hold=.12 if name=='RivalPrince' else 0.)
        ribs(m,pr,high_waist=name in ('EarlierPrince','Attendant02'))
        if name in ('Attendant04','Viradha','Dushana'):
            support_palm(m,pr)
        if name=='Attendant01':
            crease(m,pr,.446,.076,.071)
        elif name in ('Khara','Viradha','Attendant04'):
            crease(m,pr)
        if name!='ThirdClaimant':
            m.grip_samples=campaign_hands(m,name in captors or name in ('Viradha','Dushana'))
        if name in ('EarlierPrince','RivalPrince'):
            # The left thumb crosses the bow limb during the first lift.
            m.grip_samples.append(grip_pose(m,[(-12,3,-32),(26,1,4),(23,5,24)],
                                             [(35,-1,-2),(17,0,0),(27,0,0)],'l'))
        if name in draw or name=='Dushana':
            # Dushana's first pull on the bar uses the draw-hand hook.
            from Principals.field_grip import samples
            m.grip_samples.extend(samples(m))
    from Principals.jewels import guard,colours
    from Principals.keyura import keyura
    metal=colours(m,r['gem'],r['skirt'])
    for s in 'lr':
        if name in KIT:
            guard(m,metal,s,name in ('Indrajit','Atikaya'))
            if s=='l' and KIT[name][2]=='asymmetric':
                keyura(m,metal,s,False,upper_only=True)
        else:
            keyura(m,metal,s,False)


def equip(m,r):
    from Principals.dhanush import dhanush
    if r['name'] in ('Prince','Guest02'):
        from jewels import colours
        from fletcher import case
        from atelier import tint
        red=m.material('Forge | silk',tint(r['sash']),.172,.518)
        horn=m.material('Forge | bone',tint('c6a583'),.174,.524)
        timber=m.material('Forge | strap',tint('602817'),.017,.59)
        case(m,r,colours(m,r['gem'],r['skirt']),red,timber,horn)
    dhanush(m,r['name'])


def draw(rig,r,t):
    from action import stance
    _,_,lift,yaw,roll,start,hold=CHARACTERS[r['name']]
    ready=ease((t-start)/1.12)*ease((start+hold+2.46-t)/1.34)
    high=lift*ready
    wave=np.sin(t*np.pi/2.6)
    # Spread the load across the thorax. The head follows the target
    # ahead of the string. Keep the wrist free of the angular shoulder scale.
    stance(rig,'Rama',t)
    if any(q.get('name')=='Bound sandals' for q in rig.nodes):
        from safar import ground
        ground(rig)
    rig.worldturn('spine_01',euler(0.,-3.2*high,0.))
    rig.worldturn('spine_02',euler(-2.8*high,-5.3*high,1.34*high))
    rig.worldturn('spine_03',euler(-.77*high,-4.*high,.81*high))
    rig.worldturn('clavicle_l',euler(0.,-8.6*high,4.*high))
    rig.worldturn('clavicle_r',euler(0.,-1.1*high,-9.4*high))
    look=lift*ease((t-start+.58)/.941)*ease((start+hold+2.66-t)/1.12)
    turn=11.+(yaw-15.)*look+2.52*wave
    rig.worldturn('neck_01',euler(-3.2,.32*turn,-1.5*look))
    rig.orient('Head',mul(euler(3.+1.71*wave-4.*look,turn,-3.1*look),rig.rest['Head'][1]))
    angles=(14.-12.4*high-wave,45.+(yaw-45.)*high,-17.+high*(roll+17.)-1.8*wave)
    return archery(rig,9.6*t/5.2,high,angles)

def plates(rig,t):
    # The outer scales should follow the humerus without inheriting its
    # axial roll. Rotate the hinge about the shoulder, then lift it with
    # the elbow. The metal insignia stay on the front face of the arm.
    m=rig.M
    nodes=m.j['nodes']
    if not hasattr(m,'caps'):
        m.caps={}
        for s in 'rl':
            parent=nodes[m.nameid('upperarm_'+s)]
            for j in parent.get('children',[]):
                if nodes[j]['name']!='upperarm_'+s+'Fitting':
                    continue
                for i in nodes[j].get('children',[]):
                    if nodes[i]['name']=='Overlapping arm plates':
                        m.caps[s]=(i,[])
    def axis(k):
        return mul(rig.global_pose(k)[1],inverse(rig.rest[k][1]))
    chest=axis('spine_03')
    for s,(i,frames) in m.caps.items():
        arm=axis('upperarm_'+s)
        v=np.array([1. if s=='l' else -1.,0.,0.])
        raised=rotate(inverse(chest),rotate(arm,v))
        swing=rotation(v,raised)
        cap=mul(chest,swing)
        delta=norm(mul(inverse(arm),cap))
        if frames and np.dot(delta,frames[-1])<0.:
            delta=-delta
        frames.append(delta)


def hinges(m,times):
    for i,frames in m.caps.values():
        frames[-1]=frames[0]
        m.j['nodes'][i]['rotation']=frames[0].tolist()
        m.track(i,'rotation',times,np.array(frames))
