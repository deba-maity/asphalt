"""Posture and expression tracks for the Kishkindha search and bridge parties."""
from math import pi, sin, cos
import numpy as np

from action import stance, euler, mul
from pavana import settle_girdle, nail_beds, fit_joint_normals
from royal_pose import balance
from vayu import bell, ramp, smooth


# Body shaping, clavicle inset, tail taper, blink times.
profiles = {
    'Sushena': (.881,.039,.217,.819,3.667),
    'Nala': (.793,.038,.196,1.035,4.019),
    'Nila': (.945,.041,.153,.756,3.862),
    'Mainda': (.722,.037,.215,1.193,3.566),
    'Dvivida': (.791,.038,.191,.861,4.034),
    'Rishabha': (.961,.041,.142,1.144,3.727),
    'Rabhasa': (.914,.039,.155,1.247,3.858),
    'VanaraWarrior': (.829,.038,.17,.838,4.067),
    'Shatabali': (.87,.04,.171,.961,3.817),
    'Vinata': (.809,.037,.183,1.062,3.981),
    'PramathiVanara': (.763,.037,.218,1.24,3.644),
    'Gavaya': (.728,.037,.22,.971,3.893),
    'Sharabha': (.807,.039,.201,1.148,4.093),
    'VanaraScout': (.653,.036,.236,.821,3.716),
    'Dadhimukha': (.744,.039,.187,.961,4.117),
    'Gandhamadana': (.982,.041,.138,1.014,3.73),
    'VanaraWorker': (.698,.037,.214,.786,4.038),
}


def framing(r,i,view):
    """Reserve floor under the nearer foot and room over each headdress."""
    if r['name'] not in profiles:
        return
    if r['name']=='Nila' and i==1:
        view.update(x=.117,dist=3.239,y=-.164)
    if r['name']=='Dvivida' and i==1:
        view.update(y=-.163,dist=3.183)
    if r['name']=='Mainda' and i==1:
        view.update(y=-.181,dist=3.336)
    if r['name']=='Rishabha' and i==1:
        view.update(y=-.226,dist=4.177)
    if r['name']=='Rabhasa' and i==1:
        view.update(y=-.241,dist=4.13)
    if r['name']=='VanaraWarrior' and i==1:
        view.update(y=-.205,dist=3.533)
    if r['action']=='club' and i==0:
        view.update(y=.084,dist=1.563)
        if r['name']=='Rishabha':
            view['x'] = .016
    if r['action'] in ('call','rise'):
        if i==0:
            view.update(y=.091,dist=1.533)
        if i==1:
            view.update(y=-.193,dist=3.651)
            if r['name']=='Vinata':
                view.update(y=-.191,dist=3.469,x=-.031)
    if r['action'] in ('watch','scout'):
        if i==0:
            view.update(y=.073,dist=1.48)
        if i==1:
            view.update(y=-.176,dist=3.479)
            if r['name']=='Sharabha':
                view.update(x=-.057,dist=3.687,y=-.19)
    if r['name']=='Dadhimukha' or r['action']=='stone':
        if i==0:
            view.update(y=.081,dist=1.61)
        if i==1:
            view.update(y=-.196,dist=3.559)
            if r['name']=='Gandhamadana':
                view.update(y=-.177,dist=3.63)
    if i==2:
        height = r['h']
        centre = .935 if r['action']=='club' else .968
        view.update(dist=round(5.177*height,3),y=round(centre*height,3))


def prepare(M,r,follower):
    M.expedition = True
    M.surveyor = r['action'] in ('watch','scout')
    M.bare_arm = {'Dadhimukha':-1.,'VanaraWorker':1.}.get(r['name'])
    M.stone = r['action']=='stone'
    M.porter = r['name']=='Dadhimukha' or M.stone
    M.mobile_chest = M.porter or r['action'] in ('club','watch','scout')
    M.turning_shoulder = M.mobile_chest or r['action'] in ('call','rise')
    amount,inset,taper,*_ = profiles[r['name']]
    M.vanara_fit = amount
    attrs = follower['attributes']
    p = M.arr(attrs['POSITION']).reshape(106,45,3)
    mid = p[:,:-1].mean(1,keepdims=True)
    u = np.linspace(.0,1.,len(p))
    diameter = 1.-taper*ramp(u,.018,.24)*(1.-ramp(u,.831,.991))
    M.set(attrs['POSITION'],(mid+(p-mid)*diameter[:,None,None]).reshape(-1,3))


def proportion(M,body):
    # Carry the obliques and lower back all the way down to the girdle, and
    # feather the deltoid insertion above the lifted elbow.
    a = body['attributes']
    p = M.arr(a['POSITION']).copy()
    x,y,z = p.T.copy()
    back = bell(y-1.128,.17)*(1.-ramp(abs(x),.062,.21))
    p[:,2] -= .049*back*(1.-ramp(z,-.019,.02))
    shoulder = bell(abs(x)-.279,.084)*bell(y-1.451,.092)
    p[:,1] += .006*shoulder
    p[:,2] += .041*shoulder*(z+.008)
    if M.turning_shoulder:
        from vanara_pectoral import plane
        plane(p)
        if M.surveyor or M.porter:
            # Blend the lower edge of the deltoid into the raised axilla.
            pad = bell(abs(x)-.239,.063)*bell(y-1.35,.062)
            pad *= np.where(x>.0,1.,.827)
            p[:,1] += .024*pad
            p[:,0] -= np.sign(x)*.012*pad
            from vanara_pectoral import underarm
            underarm(p,M.arr(body['indices']).reshape(-1,3))
    if M.bare_arm:
        from vanara_flex import line
        line(p,M.bare_arm)
    if M.porter:
        # Compress the heel of each supporting hand under the load.
        pressure = bell(abs(x)-.744,.019)*bell(y-1.401,.011)*bell(z-.011,.016)
        p[:,1] += np.where(x>.0,.00082 if M.stone else .0,.00036)*pressure
    tri = M.arr(body['indices']).reshape(-1,3)
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],smooth(p,tri,M.arr(a['NORMAL'])))
    if M.turning_shoulder:
        from vanara_pectoral import fan
        fan(M,body,travel=M.mobile_chest)
        if M.surveyor or M.porter:
            from vanara_pectoral import nape
            nape(M,body)
    from vanara_radius import mount
    mount(M,body)
    return p


def portrait(r,p,x,y,z):
    """Remap the neutral head and every moving shape through the same field."""
    u = abs(x)
    flank = np.tanh(x/12.)
    front = ramp(z,27.,91.)
    brow = bell(y-108.,11.)*bell(u-28.,28.)*front
    eye = bell(y-91.,17.)*bell(u-32.,24.)*front
    nose = bell(y-53.,14.)*bell(u,23.)*front
    cheek = bell(y-58.,23.)*bell(u-53.,29.)*front
    mouth = bell(y-27.,18.)*bell(u,45.)*front
    jaw = bell(y-9.,31.)*bell(u-42.,32.)*front
    if r['name']=='Sushena':
        # Recess the mouth and soften the high lip corners. The physician has
        # a leaner chin, a long sloping brow and a rounded lower eye pad.
        p[:,0] -= flank*(3.7*jaw+3.56*mouth+2.9*nose+1.2*cheek)
        p[:,1] += (4.57-.072*(u-37.))*brow+1.46*eye-.164*u*mouth-.73*jaw
        p[:,1] += .194*(y-92.)*eye+.064*(u-24.)*eye+1.87*brow
        p[:,2] += -1.49*brow+.82*eye+1.08*nose-8.2*mouth-2.35*cheek-2.6*jaw
    elif r['name']=='Nala':
        p[:,0] -= flank*(2.11*jaw+3.17*mouth+4.52*nose+.47*cheek)
        p[:,1] += (3.67-.173*(u-33.))*brow+1.4*eye+1.51*cheek
        p[:,1] += .029*(y-94.)*eye+(-.231*(u-17.)-.118*(y-27.))*mouth-1.65*jaw
        p[:,2] += -1.77*brow+.94*eye+2.7*nose-10.6*mouth-2.78*cheek-5.21*jaw
    elif r['name']=='Nila':
        p[:,0] -= flank*(1.65*jaw+4.31*mouth+1.69*nose+1.13*cheek)
        p[:,1] += (5.06-.134*(u-36.))*brow+1.91*eye+.867*cheek-1.43*nose
        p[:,1] += .201*(y-91.)*eye+(.004*(u-18.)-.067*(y-27.))*mouth-3.91*jaw
        p[:,2] += -2.531*brow+2.41*eye+1.33*nose-9.41*mouth-3.3*cheek-4.29*jaw
    elif r['name'] in ('Mainda','Dvivida'):
        day = r['name']=='Mainda'
        p[:,0] -= flank*((3.4 if day else 2.1)*jaw+4.67*mouth+3.49*nose+1.4*cheek)
        p[:,1] += (5.79-.157*(u-31.))*brow+1.78*eye+1.08*cheek
        p[:,1] += (.117 if day else .073)*(y-91.)*eye
        p[:,1] += ((-.152 if day else -.113)*(u-19.)-.22*(y-28.))*mouth-2.91*jaw
        p[:,2] += -2.77*brow+2.09*eye+2.34*nose-11.94*mouth-2.97*cheek-5.7*jaw
    elif r['name']=='Rishabha':
        p[:,0] -= flank*(2.7*jaw+4.3*mouth+2.3*nose-1.47*cheek)
        p[:,1] += (4.88-.171*(u-30.))*brow+1.84*eye+.93*cheek-2.26*nose
        p[:,1] += .267*(y-91.)*eye+(.029*(u-21.)-.171*(y-27.))*mouth-4.01*jaw
        p[:,2] += -2.97*brow+1.83*eye+2.12*nose-12.59*mouth-3.33*cheek-4.71*jaw
    elif r['name']=='Rabhasa':
        p[:,0] -= flank*(1.9*jaw+2.8*mouth+3.6*nose+1.23*cheek)
        p[:,1] += (5.44-.123*(u-28.))*brow+1.59*eye-.87*cheek
        p[:,1] += .182*(y-92.)*eye+(.018*(u-18.)-.091*(y-27.))*mouth-1.77*jaw
        p[:,2] += -2.134*brow+2.03*eye+1.54*nose-9.06*mouth-2.39*cheek-4.71*jaw
    elif r['name']=='VanaraWarrior':
        p[:,0] -= flank*(4.1*jaw+4.4*mouth+2.7*nose+.19*cheek)
        p[:,1] += (5.14-.138*(u-33.))*brow+1.77*eye+.29*cheek-.87*nose
        p[:,1] += .22*(y-91.)*eye+(.02*(u-23.)-.211*(y-28.))*mouth-2.03*jaw
        p[:,2] += -2.67*brow+2.47*eye+.39*nose-14.26*mouth-3.07*cheek-6.16*jaw
    elif r['name']=='Shatabali':
        p[:,0] -= flank*(1.31*jaw+3.9*mouth+3.0*nose-.74*cheek)
        p[:,1] += (6.14-.163*(u-31.))*brow+2.07*eye-1.8*nose-.4*cheek
        p[:,1] += .183*(y-91.)*eye+(.048*(u-23.)-.169*(y-28.))*mouth-4.02*jaw
        p[:,2] += -2.41*brow+2.19*eye+1.8*nose-13.7*mouth-2.84*cheek-5.92*jaw
    elif r['name']=='Vinata':
        p[:,0] -= flank*(3.84*jaw+3.77*mouth+2.19*nose+.22*cheek)
        p[:,1] += (4.97-.116*(u-30.))*brow+1.41*eye-.817*cheek-.641*nose
        p[:,1] += .117*(y-91.)*eye+(-.051*(u-16.)-.144*(y-27.))*mouth-3.31*jaw
        p[:,2] += -2.23*brow+1.22*eye+1.17*nose-10.66*mouth-2.39*cheek-4.84*jaw
    elif r['name']=='PramathiVanara':
        p[:,0] -= flank*(2.46*jaw+4.03*mouth+2.68*nose+1.83*cheek)
        p[:,1] += (2.053-.228*(u-30.))*brow+2.54*eye+1.73*cheek
        p[:,1] += .193*(y-91.)*eye+(.039*(u-17.)-.182*(y-27.))*mouth-1.731*jaw
        p[:,2] += -2.61*brow+2.11*eye+2.316*nose-13.86*mouth-3.61*cheek-4.35*jaw
    elif r['name']=='Gavaya':
        p[:,0] -= flank*(3.8*jaw+5.2*mouth+3.9*nose-.46*cheek)
        p[:,1] += (5.63-.139*(u-32.))*brow+1.46*eye+.17*nose+.9*cheek
        p[:,1] += .197*(y-91.)*eye+(-.214*(u-19.)-.16*(y-27.))*mouth-2.9*jaw
        p[:,2] += -2.68*brow+1.83*eye+1.91*nose-13.3*mouth-3.28*cheek-4.13*jaw
    elif r['name']=='Sharabha':
        p[:,0] -= flank*(.71*jaw+2.7*mouth+1.18*nose+1.35*cheek)
        p[:,1] += (4.58-.137*(u-31.))*brow+2.11*eye-2.13*nose+1.93*cheek
        p[:,1] += .183*(y-91.)*eye+(-.186*(u-21.)-.187*(y-28.))*mouth-2.39*jaw
        p[:,2] += -2.36*brow+1.47*eye+2.66*nose-10.51*mouth-3.17*cheek-4.67*jaw
    elif r['name']=='VanaraScout':
        p[:,0] -= flank*(1.91*jaw+3.96*mouth+3.41*nose+1.08*cheek)
        p[:,1] += (6.04-.194*(u-34.))*brow+1.34*eye-.33*nose-1.2*cheek
        p[:,1] += .06*(y-91.)*eye+(-.11*(u-24.)-.136*(y-28.))*mouth-2.31*jaw
        p[:,2] += -2.19*brow+2.57*eye+1.89*nose-14.29*mouth-2.13*cheek-6.21*jaw
    elif r['name']=='Dadhimukha':
        p[:,0] -= flank*(2.1*jaw+2.26*mouth+1.71*nose-.81*cheek)
        p[:,1] += (4.17-.092*(u-34.))*brow+.98*eye+1.04*nose-.44*cheek
        p[:,1] += .147*(y-91.)*eye+(.073*(u-23.)-.096*(y-28.))*mouth-.19*jaw
        p[:,2] += -1.46*brow+.37*eye+2.81*nose-8.3*mouth-3.2*cheek-3.16*jaw
    elif r['name']=='Gandhamadana':
        p[:,0] -= flank*(1.53*jaw+3.87*mouth+4.31*nose-.83*cheek)
        p[:,1] += (5.9-.186*(u-32.))*brow+2.37*eye-.57*nose+1.17*cheek
        p[:,1] += .094*(y-91.)*eye+(.041*(u-19.)-.134*(y-28.))*mouth-4.37*jaw
        p[:,2] += -2.74*brow+1.71*eye+1.96*nose-13.93*mouth-4.14*cheek-5.77*jaw
    elif r['name']=='VanaraWorker':
        p[:,0] -= flank*(1.93*jaw+3.21*mouth+2.75*nose-.197*cheek)
        p[:,1] += (4.74-.298*(u-31.))*brow+1.09*eye-.76*nose+.59*cheek
        p[:,1] += (.068*(y-91.)-.144*(u-30.))*eye+(-.063*(u-24.)-.073*(y-28.))*mouth+1.71*jaw
        p[:,2] += -2.67*brow+1.94*eye+1.54*nose-11.74*mouth-2.63*cheek-5.39*jaw
    return p


def bearing(rig,r,t):
    name = r['name']
    a = pi*t/2.6
    lift = .5-.5*cos(a)
    sway = sin(a)
    wide = r['w']>1.035 or r['action'] in ('rise','club','call')
    stance(rig,'Ravana' if wide else 'Lakshmana',t)
    if name=='Sushena':
        # The healer stands at ease, one pace in from a fighter's guard.
        # Restore the two calf lengths before the second placement.
        for side in ('l','r'):
            k = 'calf_'+side
            rig.lengths[k] = rig.original_lengths[k]
        stance(rig,'Rama',t)
        rig.shift('calf_l',[.0,.0013,.0])
        rig.shift('calf_r',[.0,-.0023,.0])
    elif r['w']>1.1:
        rig.shift('calf_l',[0.,.0108,0.])
        rig.shift('calf_r',[0.,.0031,0.])
    elif not wide:
        rig.shift('calf_r',[0.,.0013,0.])
    balance(rig,[.008-.016*lift,-.011+.004*cos(a),.009*lift])
    settle_girdle(rig,profiles[name][1],.003)
    if name=='Sushena':
        # Inspect the leaves, then turn back to the patient.
        rig.worldturn('spine_03',euler(2.7+3.6*lift,3.1-4.8*lift,1.12*sway))
        rig.shift('neck_01',[0.,-.009,.003])
        rig.shift('Head',[0.,-.005,.002])
        pitch = 2.4+22.83*(.5-.5*cos(a-.167))
        turn = 8.6-6.6*lift+1.74*sway
        lean = 1.1-4.03*lift
    elif name=='Nala':
        # Leave the full sweep of the lifted elbow visible beside the tail.
        from atelier import quat
        rig.rot['Tail00'] = mul(quat([.0,.95941,-.28203],-.136),rig.rot['Tail00'])
        rig.turn('Tail04',euler(-9.1))
        rig.turn('Tail05',euler(-8.6+1.71*sway))
        rig.worldturn('spine_03',euler(1.6+3.*lift,10.6+7.5*lift,-1.2+1.91*sway))
        rig.shift('neck_01',[.0,-.009,.001])
        rig.shift('Head',[.0,-.003,.003])
        pitch = 2.4+26.97*(.5-.5*cos(a-.067))
        turn = 6.9-1.7*lift+3.91*sway
        lean = .6-3.8*lift
    elif name=='Nila':
        rig.worldturn('spine_03',euler(1.8-2.3*lift,12.7-3.6*lift,-1.3*sway))
        rig.shift('neck_01',[.0,-.013,.004])
        rig.shift('Head',[.0,-.006,.003])
        pitch = 1.7-7.1*lift+.83*sway
        turn = -7.9+12.3*lift-5.4*sway
        lean = .44+1.3*sway
    elif name in ('Mainda','Dvivida'):
        from ashvin import bearing as twins
        pitch,turn,lean = twins(rig,name,lift,sway)
    elif r['action']=='club':
        from garrison import bearing as stand
        pitch,turn,lean = stand(rig,name,lift,sway)
        from vanara_pectoral import roll
        if name=='VanaraWarrior':
            roll(rig,'r',-29.3+1.9*lift)
            roll(rig,'l',7.2-1.4*lift)
        elif name=='Rabhasa':
            roll(rig,'r',-15.1-5.6*lift)
            roll(rig,'l',.91-11.8*lift)
        else:
            roll(rig,'r',-9.3+15.7*lift)
            roll(rig,'l',8.9-5.88*lift)
    elif r['action'] in ('call','rise'):
        from signals import gesture
        from vanara_pectoral import roll
        pitch,turn,lean = gesture(rig,name,lift,sway)
        if name=='Vinata':
            roll(rig,'r',-28.7+3.1*lift)
            roll(rig,'l',9.4+7.4*lift)
        else:
            roll(rig,'r',-21.3-6.7*lift)
            roll(rig,'l',4.67-3.71*lift)
    elif r['action'] in ('watch','scout'):
        from pathfinders import direction
        pitch,turn,lean = direction(rig,name,lift,sway)
    elif rig.M.porter:
        from porter import posture
        pitch,turn,lean = posture(rig,name,lift,sway)
    if r['action'] in ('twin','club','call','rise','watch','scout'):
        from pavana import elbow_folds
        from vanara_radius import follow
        elbow_folds(rig)
        follow(rig)
    rig.orient('Head',mul(euler(pitch,turn,lean),rig.rest['Head'][1]))


def performance(M,r):
    name = r['name']
    first,second = profiles[name][-2:]
    face = M.nameid(name+' expression mesh')
    mesh = M.j['meshes'][M.j['nodes'][face]['mesh']]
    keys = mesh['extras']['targetNames']
    if name in profiles:
        iris = mesh['primitives'][1]
        attrs = iris['attributes']
        uv = M.arr(attrs['TEXCOORD_0'])
        x = M.arr(attrs['POSITION'])[:,0]
        if name!='Sushena':
            uv = .5+(uv-.5)*[.924,.944]
        bias = {'Gandhamadana':-.018,'VanaraWorker':-.009}.get(name,.013)
        uv[:,0] += bias*np.sign(x)
        uv[:,1] -= .023
        M.set(attrs['TEXCOORD_0'],uv)
        i = iris['targets'][keys.index('LookDown')]['POSITION']
        shift = M.arr(i)
        shift[:,0] -= .00161*np.sign(x)
        shift[:,1:] *= 1.627
        M.set(i,shift)
        i = mesh['primitives'][0]['targets'][keys.index('LookDown')]['POSITION']
        shift = M.arr(i)
        shift[:,1:] *= .391
        M.set(i,shift)
    for ch in M.motion['channels']:
        target = ch['target']
        if target['node']!=face or target['path']!='weights':
            continue
        sampler = M.motion['samplers'][ch['sampler']]
        source = M.arr(sampler['input']).ravel()
        period = source[-1]
        t = np.unique(np.r_[np.linspace(0.,period,88),first,second].astype('<f4'))
        out = np.zeros((len(t),len(keys)))
        def cycle(lead):
            return .5-.5*np.cos(2.*pi*(t+lead)/period)
        def key(label,v):
            out[:,keys.index(label)] = np.clip(v,.0,1.)
        blink = bell(t-first,.078)+bell(t-second,.083)
        lead,hold = cycle(.374),cycle(-.139)
        key('Blink',blink)
        key('Breath',.167-.13*cycle(.11))
        if name=='Sushena':
            key('Concern',.078+.091*lead)
            key('Welcome',.173+.034*(1.-hold))
            key('Focus',.021+.014*hold)
            key('Squint',(.031+.019*hold)*(1.-blink))
            key('Notice',.029+.082*lead)
            key('LookDown',.007+.992*hold)
            key('Steady',.041+.094*hold)
            gaze = .119-.133*lead
        elif name=='Nala':
            key('Steady',.07+.311*lead)
            key('Focus',.07+.113*hold)
            key('Concern',.063+.074*lead)
            key('Notice',.076+.072*lead)
            key('Squint',(.021+.088*hold)*(1.-blink))
            key('LookDown',.041+.933*hold)
            key('Welcome',.046+.157*(1.-hold))
            gaze = .073*(1.-lead)+.097*np.sin(2.*pi*t/period)
        elif name=='Nila':
            key('Steady',.294+.168*lead)
            key('Focus',.211+.069*hold)
            key('Concern',.084*(1.-lead))
            key('Notice',.096+.118*lead)
            key('Squint',(.074+.045*hold)*(1.-blink))
            key('LookUp',.096*lead)
            gaze = -.126+.371*lead-.056*hold
        elif name=='Mainda':
            key('Steady',.113+.239*lead)
            key('Welcome',.214+.193*hold)
            key('Concern',.117*(1.-lead))
            key('Squint',(.154+.079*hold)*(1.-blink))
            key('Notice',.023+.078*lead)
            key('LookUp',.077*lead)
            gaze = -.046+.135*lead
        elif name=='Dvivida':
            key('Steady',.271+.112*lead)
            key('Concern',.087+.149*lead)
            key('Focus',.123+.093*hold)
            key('Squint',(.108+.019*hold)*(1.-blink))
            key('Notice',.093+.067*lead)
            gaze = .117-.309*lead
        elif r['action']=='club':
            call = name=='Rabhasa'
            challenge = name=='Rishabha'
            key('Steady',.361+.147*hold)
            key('Focus',.172+(.123 if challenge else .048)*lead)
            key('Squint',(.068+.072*hold)*(1.-blink))
            key('Notice',.087+(.146 if call else .067)*lead)
            key('LookUp',.075*lead)
            key('Breath',.084+(.291 if call else .061)*hold)
            gaze = (.15-.361*lead)*(-1. if challenge or call else 1.)
        elif name=='Shatabali':
            key('Steady',.274+.171*hold)
            key('Focus',.187+.094*lead)
            key('Notice',.041+.257*lead)
            key('Concern',.031+.116*hold)
            key('Squint',(.089+.142*hold)*(1.-blink))
            key('Breath',.066+.281*hold)
            gaze = -.089+.292*lead
        elif name=='Vinata':
            key('Steady',.172+.143*lead)
            key('Welcome',.063+.098*hold)
            key('Squint',(.071+.126*hold)*(1.-blink))
            key('Focus',.128+.074*lead)
            key('Notice',.063+.137*lead)
            key('Breath',.147+.274*hold)
            gaze = .115-.34*lead
        elif name=='PramathiVanara':
            key('Steady',.212+.273*lead)
            key('Focus',.129+.269*lead)
            key('Squint',(.084+.113*hold)*(1.-blink))
            key('Concern',.037+.131*hold)
            key('Notice',.074+.147*lead)
            key('LookUp',.056+.171*lead)
            gaze = .013+.153*lead
        elif name=='Gavaya':
            key('Steady',.147+.264*lead)
            key('Focus',.147+.124*hold)
            key('Squint',(.093+.397*hold)*(1.-blink))
            key('Concern',.011+.097*lead)
            key('Notice',.034+.11*lead)
            key('LookUp',.029+.093*lead)
            gaze = -.067-.134*lead-.26*np.sin(2.*pi*t/period+.315)
        elif name=='Sharabha':
            key('Steady',.231+.167*lead)
            key('Focus',.117+.19*lead)
            key('Squint',(.044+.189*hold)*(1.-blink))
            key('Notice',.131+.144*lead)
            key('Breath',.087+.261*hold)
            gaze = -.057-.387*lead
        elif name=='VanaraScout':
            key('Steady',.211+.193*hold)
            key('Squint',(.23+.221*hold)*(1.-blink))
            key('Concern',.017+.063*lead)
            key('Notice',.069+.124*lead)
            key('LookDown',.086+.21*hold)
            gaze = .071+.186*lead-.111*np.sin(2.*pi*t/period+.241)
        elif name=='Dadhimukha':
            key('Steady',.113+.207*hold)
            key('Concern',.047+.234*lead)
            key('Notice',.11+.151*lead)
            key('Squint',(.176+.076*hold)*(1.-blink))
            key('LookDown',.497-.429*lead)
            key('Welcome',.169-.157*lead)
            gaze = .094-.356*lead
        elif name=='Gandhamadana':
            key('Steady',.127+.311*hold)
            key('Focus',.171+.39*lead)
            key('Squint',(.167+.276*hold)*(1.-blink))
            key('Breath',.11+.258*hold)
            key('LookDown',.212-.193*lead)
            gaze = .067+.273*lead
        elif name=='VanaraWorker':
            key('Steady',.213+.193*hold)
            key('Focus',.13+.127*hold)
            key('Squint',(.151+.168*hold)*(1.-blink))
            key('Notice',.156-.111*lead)
            key('LookDown',.157+.383*lead)
            gaze = .149-.167*lead-.116*np.sin(2.*pi*t/period+.47)
        key('LookLeft',gaze)
        key('LookRight',-gaze)
        out[-1] = out[0]
        sampler['input'] = M.put(t)
        sampler['output'] = M.put(out.ravel())
        return
    raise ValueError('Missing face track',name)


def finish(M,r,body,wrap):
    if M.turning_shoulder:
        from vanara_palm import folds
        folds(M,body,'l',96 if r['name'] in ('PramathiVanara','Rishabha') else 5)
        folds(M,body,'r',96 if r['name']=='Sharabha' else 5)
    if M.bare_arm:
        from vanara_flex import bend
        bend(M,body,M.bare_arm)
    nail_beds(M)
    fit_joint_normals(M,body)
    attr = wrap['attributes']
    uv = M.arr(attr['TEXCOORD_0'])
    y = M.arr(attr['POSITION'])[:,1]
    uv[:,1] += ramp(y,.671,.849)*((y-.397)*1.422-uv[:,1])
    M.set(attr['TEXCOORD_0'],uv)
    performance(M,r)
