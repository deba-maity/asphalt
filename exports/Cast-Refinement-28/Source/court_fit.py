"""Individual fit and support for the courts of Kosala, Videha and Lanka."""
from dataclasses import replace

import numpy as np

from action import add, blend, euler, norm, rotation
from Principals.proportions import (
    Figure, ramp, displacement, rebind_arms, sculpt, triceps,
)
from Principals.radius import setup, distribute


# Additional socket offsets are relative to the character's existing posture.
# Keep the regent's bony landmarks the same as the younger Bharata.
PRINCES = {
    'Bharata': Figure(.035, .004, .023, .125, .047, .064, -.055),
    'BharataRegent': Figure(.032, .003, .023, .103, .046, .052, -.050),
    'Shatrughna': Figure(.037, .003, .025, .150, .083, .078, -.086),
    'Janaka': Figure(.028, .005, .020, .051, .019, .035, -.051),
    'Dasharatha': Figure(.025, .006, .018, .048, .025, .031, -.042),
    'Vibhishana': Figure(.031, .004, .021, .079, .041, .048, -.062),
    'Suparshva': Figure(.019, .004, .015, .036, .022, .027, -.043),
    'Matali': Figure(.029, .004, .023, .107, .053, .062, -.061),
    'Indra': Figure(.037, .006, .026, .135, .079, .088, -.096),
    'Agni': Figure(.034, .005, .023, .095, .048, .063, -.083),
    'Ocean': Figure(.026, .005, .02, .069, .035, .046, -.049),
    'Brahma': Figure(.029, .004, .021, .041, .021, .031, -.041),
    'Mainaka': Figure(.021, .004, .019, .066, .039, .033, -.051),
    'Tumburu': Figure(.032, .006, .025, .121, .068, .074, -.046),
}


def ribcage(p, fig):
    # The court bodies already have a raised sternum. Apply the limb and
    # abdomen treatment without doubling the chest projection under the gems.
    x,y,z = p.T
    d = displacement(p,fig)
    chest = (1.-ramp(abs(x),.110,.149))*ramp(y,1.298,1.349)*ramp(z,.035,.083)
    d[:,2] *= 1.-chest
    return d


def upper_limb(p):
    x,y,z = p.T
    u = abs(x)
    # Retain the visible head of the deltoid as the arm turns in front of
    # the torso. The ulna is narrower than the belly of the brachialis.
    head = np.exp(-((u-.287)/.063)**2)
    elbow = np.exp(-((u-.472)/.051)**2)
    arm = np.exp(-((u-.542)/.071)**2)
    power = ramp(y,1.277,1.372)*ramp(u,.176,.236)
    lift = (.15*head-.068*arm-.039*elbow)*(y-1.446)+.004*head
    depth = (.16*head-.142*elbow-.047*arm)*(z+.011)+.007*head
    return np.column_stack((x*0,lift*power,depth*power))


def shoulder(p):
    x,y,z = p.T
    cap = ramp(y,1.384,1.523)
    drop = np.exp(-((abs(x)-.125)/.036)**2)
    rise = np.exp(-((abs(x)-.218)/.060)**2)
    return np.column_stack((x*0,cap*(.017*rise-.007*drop),.115*cap*rise*(z+.012)))


def collar(m, pr):
    # The old upper-arm helper pulled the edge of the neck away from the
    # trapezius by up to 43 mm. Let the collar bone carry that region.
    a = pr['attributes']
    p,j = (m.arr(a[k]) for k in ('POSITION','JOINTS_0'))
    bones = m.j['skins'][0]['joints']
    for side,sign in (('l',1),('r',-1)):
        helper = bones.index(m.nameid('Bend_upperarm_'+side))
        clavicle = bones.index(m.nameid('clavicle_'+side))
        clear = (p[:,0]*sign<.213)&(p[:,1]>1.25)
        j[(j==helper)&clear[:,None]] = clavicle
    m.set(a['JOINTS_0'],j)


def settle_ceremonial_silk(m, name):
    """Set the cloth, trim, upper pendants and girdle against the fitted body."""
    elder = name in ('Janaka','Dasharatha','Vibhishana','Suparshva')
    if not elder and name not in ('Bharata','BharataRegent','Shatrughna'):
        return

    def field(p):
        x,y,z = p.T
        u = abs(x)
        # Run the turned gold edge over the slope of the deltoid.
        # A narrow fold at the front must span the pectoral crease.
        outer = ramp(u,.106,.191)
        high = ramp(y,1.421,1.52)
        cap = high*(1.-ramp(abs(z),.046,.128))
        dx = -np.sign(x)*outer*ramp(y,1.157,1.361)*(.0055 if elder else .0030)
        dy = -cap*(.0035+.0012*outer) if elder else .0003*cap
        back = ramp(-z,.106,.171)*(1.-ramp(y,1.335,1.465))
        dz = .018*back
        forward = ramp(z,.025,.098)*ramp(y,1.203,1.372)
        if elder:
            direction = .003 if name in ('Dasharatha','Suparshva') else -.003
            dz += direction*forward*ramp(u,.076,.139)
            dz -= .004*ramp(-z,.079,.117)*ramp(y,1.405,1.464)*(1.-ramp(y,1.492,1.53))
        else:
            amount = .017 if name=='Shatrughna' else .008
            dz += amount*forward*ramp(u,.069,.121)*ramp(y,1.32,1.413)*(1.-ramp(y,1.484,1.540))

        # Keep the crossed hem under the top of the band as it tapers.
        belt = ramp(y,.891,.972)*(1.-ramp(y,1.054,1.135))
        pinch = .05 if name=='Shatrughna' else .027
        dx -= pinch*x*belt*ramp(u,.082,.160)
        if elder:
            dz += .029*ramp(-z,.039,.133)*belt
        else:
            dz -= .003*ramp(-z,.017,.060)*belt
        lip = ramp(y,1.004,1.053)*(1.-ramp(y,1.063,1.134))*ramp(z,.034,.088)
        dx += .004*np.sign(x)*ramp(u,.065,.140)*lip
        dz += .004*lip*ramp(u,.025,.082)
        # The shoulder blade moves under the folded rear edge as the
        # arms reach forward. Carry the trim along with the cloth.
        crest = ramp(u,.061,.132)*ramp(y,1.414,1.504)*(1.-ramp(z,-.018,.133))
        dy += .0086*crest
        dz -= .0041*crest*ramp(-z,.063,.129)
        if name in ('Dasharatha','Suparshva'):
            # The wider arm on this side rolls forward under the lapel.
            lapel = ramp(x,.092,.151)*ramp(z,.064,.106)*ramp(y,1.34,1.442)
            dz += .0127*lapel*(1.-ramp(y,1.485,1.541))
        return np.column_stack((dx,dy,dz))

    def tuck(p):
        x,y,z = p.T
        # Carry the waist underneath the upper seam of the girdle,
        # allowing extra depth at the front of the elder kings' robes.
        high = ramp(y,.906,.975)*(1.-ramp(y,1.053,1.142))
        side,front,behind = {
            'Shatrughna': (.052,.033,.050),
            'Bharata': (.086,.095,.116),
            'BharataRegent': (.046,.065,.095),
            'Suparshva': (.079,.052,.033)
        }.get(name,(.057,.038,.033))
        depth = behind+(front-behind)*ramp(z,-.03,.097)
        return np.column_stack((-side*x*high,x*0,-depth*(z-.034)*high))

    blend_collar(m,name)
    sculpt(m,m.j['meshes'][0]['primitives'][0],tuck)
    for pr in m.j['meshes'][0]['primitives']:
        if pr.get('extras',{}).get('garment') in ('Uttariya','Pectoral and waistband','Kingly mantle'):
            sculpt(m,pr,field)

    # The hem and its underlying torso should twist as one when the
    # king turns to speak. Leave the gilded buckle and sleeves rigid.
    from Principals.field_arm import ease_joint,HEAVY,ribs
    parts = m.j['meshes'][0]['primitives']
    ease_joint(m,parts[0],HEAVY)
    for part in parts:
        if part is parts[0] or part.get('extras',{}).get('garment') in ('Uttariya','Kingly mantle'):
            if 'JOINTS_0' in part['attributes']:
                ribs(m,part)


def blend_collar(m, name):
    # Keep the inner neck lining inside the shoulder line as the head turns.
    def taper(p):
        x,y,z = p.T
        weight = .143*(1.-ramp(y,.008,.053))
        return np.column_stack((-weight*x,0*x,-weight*(z-.009)))
    for mesh in m.j['meshes']:
        for pr in mesh['primitives']:
            if m.j['materials'][pr['material']]['name']=='Nape':
                # Retain the radial normals of the sleeve as it disappears.
                pos = pr['attributes']['POSITION']
                points = m.arr(pos)
                m.set(pos,points+taper(points))

    if name in ('Bharata','BharataRegent','Shatrughna'):
        from Principals.proportions import chest_and_elbow
        # Ease the notch between the deltoid and the clavicle without
        # disturbing the elbow joint or the cloth's attachment weights.
        def contour(p):
            x,y,z = p.T
            strength = ramp(y,1.284,1.36)*(1.-ramp(y,1.461,1.538))
            strength *= ramp(abs(x),.033,.098)*(1.-ramp(abs(x),.21,.309))
            return strength*ramp(z,.004,.075)
        chest_and_elbow(m,m.j['meshes'][0]['primitives'][0],surface=contour)


def thread(m,role,layer,drop):
    """One continuous thread over both shoulders. Space stones by arc length."""
    from locks import sample
    from Principals.drape_fit import fitted_path
    bottom = 1.520-drop
    u = .084+.015*layer
    y = 1.542
    knots = np.array([
        [0.,bottom,.17],[.040,bottom+.013,.172],[u*.764,bottom+.05,.165],
        [u,.5*(bottom+y)+.014,.13],[u+.003,y-.024,.085],[u,y+.021,.016],
        [u-.012,y+.027,-.049],[.046,y+.011,-.092],[0.,y+.002,-.102]
    ])
    path = sample(np.vstack((knots[:0:-1]*[-1,1,1],knots)),np.linspace(0.,1.,303))
    path = fitted_path(m,path,.006,.003+.0017*layer)
    for _ in range(4):
        path[1:-1] = .5*path[1:-1]+.25*(path[2:]+path[:-2])
    d = np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
    spacing = .0113 if role=='BharataRegent' else (.0119 if layer==1 else .01375)
    # Re-space the original bead strings as the linen and shoulders change.
    strands = {'Vishvamitra':(36,49), 'Parashurama':(31,44,43), 'Vasishtha':(38,51),
               'Guha':(32,44,44), 'Sumantra':(37,49)}
    count = strands[role][layer] if role in strands else round(.5*d[-1]/spacing)
    points = np.array([np.interp(np.linspace(0.,d[-1],count*2+1),d,c) for c in path.T]).T
    return points,count


def skin_detail(m, pr):
    # The older bodies have edges more than 45 mm long in the arm fold.
    # Split only long edges. Keep seam duplicates and interpolate the hand
    # chart plus its colour masks alongside the skin UV on each island.
    from vayu import refine
    a = pr['attributes']
    channels = [k for k in ('TEXCOORD_0','TEXCOORD_1','COLOR_0') if k in a]
    p,n,j,w = (m.arr(a[k]) for k in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0'))
    charts = [m.arr(a[k]) for k in channels]
    if hasattr(m,'hand_chart'):
        mask = m.arr(m.hand_chart)
        if len(mask)!=len(p):
            raise ValueError('The hand mask must follow skin topology')
        charts.append(mask)
    geometry = [p.astype(float),n,np.column_stack(charts),j,w]
    f = m.arr(pr['indices']).reshape(-1,3)
    for limit in (.026,.016):
        geometry,f = refine(geometry,f,limit)
    for limit in (.008,.0051):
        geometry,f = refine(geometry,f,limit,distal=True)
    p,n,combined,j,w = geometry
    split = np.split(combined,np.cumsum([v.shape[1] for v in charts])[:-1],axis=1)
    for key,data in zip(channels,split):
        a[key] = m.put(data)
    if hasattr(m,'hand_chart'):
        pr.setdefault('extras',{}).setdefault('stage',{})['COLOR_0'] = m.put(split[-1])
    a['POSITION'] = m.put(p)
    a['NORMAL'] = m.put(norm(n))
    a['WEIGHTS_0'] = m.put(w)
    a['JOINTS_0'] = add(m.j['accessors'],dict(
        bufferView=m.block(j.astype('<u2').tobytes()),componentType=5123,
        count=len(p),type='VEC4'))
    a.pop('TANGENT',None)
    pr['indices'] = m.put(f.ravel(),True)


def court(m, r):
    name = r['name']
    fig = PRINCES.get(name)
    if not fig:
        return
    from Principals.sentinel import mantle
    mesh = m.j['meshes'][0]
    # The legacy bands double the new upper arm setting.
    mesh['primitives'] = [p for p in mesh['primitives']
                          if m.j['materials'][p['material']]['name']!='BraidedBindings']
    skin = mesh['primitives'][0]
    from myology import olecranon
    from Principals.mudra import hands
    skin_detail(m,skin)
    hands(m,skin,.083 if name=='Shatrughna' else .068)
    olecranon(m,skin)
    mantle(m,skin)
    sculpt(m,skin,lambda p:ribcage(p,fig))
    sculpt(m,skin,triceps)
    sculpt(m,skin,upper_limb)
    sculpt(m,skin,shoulder)
    collar(m,skin)
    from Principals.proportions import chest_and_elbow
    chest_and_elbow(m,skin)
    # The old belt was cut loose. Give the underlying body more room than
    # the already ample kilt and the woven border, especially at the hips.
    cloth = replace(fig,waist=fig.waist*.53,hip=fig.hip*.39)
    for pr in mesh['primitives'][1:]:
        mat = m.j['materials'][pr['material']]['name']
        if mat in ('SweptHair','Hair','Head','KnotBinding'):
            continue
        sculpt(m,pr,lambda p:ribcage(p,cloth))
    rebind_arms(m,fig)
    setup(m,praying=name=='BharataRegent')
    if name in ('Bharata','Shatrughna','Vibhishana','Suparshva'):
        # Include the speech gestures and the grip when the brothers
        # take each other by the arm.
        from Principals.fingers import campaign_hands,release
        m.grip_samples=campaign_hands(m,name!='Suparshva')
        if name!='Shatrughna':
            release(m,(),fitted=True)
    if name in ('Indra','Matali'):
        from Principals.field_arm import ease_joint,ribs,HEAVY
        from Principals.fingers import campaign_hands
        # The hand with the thunderbolt stays raised. Pass the deltoid
        # to the humerus before the edge of its armlet.
        profile = (*HEAVY[:3],.344,*HEAVY[4:]) if name=='Indra' else HEAVY
        ease_joint(m,skin,profile)
        ribs(m,skin)
        m.grip_samples=campaign_hands(m)
    if name in ('Indra','Agni','Brahma','Ocean','Matali'):
        from ashrama import grasp
        grasp(m)
        m.handle_radius=.0193 if name=='Matali' else .0187
    if name=='Shatrughna':
        m.sword = True
        m.handle_radius = .0183
    if name!='BharataRegent':
        from jewels import colours
        from Principals.keyura import keyura
        mats = colours(m,r['gem'],r['sash'])
        for side in 'rl':
            keyura(m,mats,side,False)


def soften(rig, side, limit):
    """Reduce excess wrist flexion without unwinding the palm or the thumb."""
    def at(bone):
        return rig.global_pose(bone+'_'+side)[0]
    wrist = at('hand')
    arm = norm(wrist-at('lowerarm'))
    palm = norm(at('middle_01')-wrist)
    bend = np.degrees(np.arccos(np.clip(arm@palm,-1.,1.)))
    if bend>limit:
        correction = blend(euler(),rotation(palm,arm),1.-limit/bend)
        rig.worldturn('hand_'+side,correction)


def finish(rig,r):
    if r['name'] in ('Bharata','Shatrughna'):
        soften(rig,'l',32. if r['name']=='Bharata' else 19.)
        soften(rig,'r',19. if r['name']=='Bharata' else 34.)
    if r['name'] in ('Janaka','Dasharatha','Vibhishana','Suparshva'):
        for side in 'lr':
            soften(rig,side,24.)
    if getattr(rig.M,'sword',False):
        from Principals.mudra import tighten
        tighten(rig)
        if hasattr(rig.M,'shield_offset'):
            tighten(rig,'l')
    if hasattr(rig.M,'pronation'):
        distribute(rig)
        for side in 'lr':
            upper,elbow,wrist = (rig.global_pose(k+'_'+side)[0]
                                 for k in ('upperarm','lowerarm','hand'))
            rig.shift('Bend_lowerarm_'+side,
                      getattr(rig.M,'elbow_pad',.016)*(norm(elbow-upper)-norm(wrist-elbow)))
