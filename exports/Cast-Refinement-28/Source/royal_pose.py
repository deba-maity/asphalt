"""Arm, shoulder and hand solves for the royal family of Kishkindha."""
from math import cos, pi, sin

import numpy as np
from action import R_GRIP, euler, grip, mul, norm, rotate
from kushti import hilt
from pavana import elbow_folds, open_palm, settle_girdle


def fit(M, name):
    M.royal_name = name
    M.vanara_fit = {'Vali': .922, 'Sugriva': .816, 'Angada': .624}[name]
    # Panel, belt cabochon, upper arm stone, panel length.
    M.wardrobe = {
        'Vali': ('772019','a01317','c47627',1.05),
        'Sugriva': ('0f4b52','10927f','1e857e',.914),
        'Angada': ('183363','134797','1475aa',.874)
    }[name]


def hand(rig, side, wrist, pole, radial, curl, fan, extension=0., deviation=0.):
    """Set the radial edge, then articulate the thumb and long fingers."""
    d = 1. if side=='l' else -1.
    rig.arm(side, wrist, pole)
    palm = open_palm(rig, radial, side, extension, deviation)
    rig.orient('hand_'+side, mul(palm,rig.rest['hand_'+side][1]))
    grip(rig,side,curl)
    if hasattr(rig.M,'royal_name'):
        from rajya import gesture
        gesture(rig,side,curl,fan,palm)
        return
    for finger, x, roll, splay in (
            ('index',-4.21,1.47,6.27), ('middle',-.96,1.03,1.5),
            ('ring',1.98,-1.83,-3.7), ('pinky',5.1,-4.78,-10.23)):
        flex = x*(1.-curl)
        rig.turn(finger+'_01_'+side,euler(flex,roll*d*fan,d*splay*fan))
        rig.turn(finger+'_02_'+side,euler(flex*1.67,0.,0.))
        rig.turn(finger+'_03_'+side,euler(flex*.41,0.,0.))
    rig.turn('thumb_01_'+side,euler(-4.+6.*fan,6.*d*fan,3.7*d*fan))
    rig.turn('thumb_02_'+side,euler(2.4,3.4*d*fan,-2.1*d*fan))


def balance(rig,shift):
    """Solve both knees around the planted feet as the centre of mass shifts."""
    sides = [('l',1.),('r',-1.)]
    anchors = {s:rig.global_pose('foot_'+s) for s,_ in sides}
    rig.shift('pelvis',shift)
    for s,d in sides:
        thigh,calf,foot = [k+'_'+s for k in ('thigh','calf','foot')]
        p = rig.global_pose(thigh)[0]
        heel,rot = anchors[s]
        axis = norm(heel-p)
        length = np.linalg.norm(heel-p)
        top,low = [np.linalg.norm(rig.lengths[k]) for k in (calf,foot)]
        if length>=top+low:
            raise ValueError('Unreachable ankle in planted stance',s,length,top+low)
        along = (top*top-low*low+length*length)/(2.*length)
        pole = np.array([.31*d,0.,1.])
        lateral = norm(pole-axis*(pole@axis))
        knee = p+axis*along+lateral*np.sqrt(max(0.,top*top-along**2))
        rig.align(thigh,calf,knee)
        rig.align(calf,foot,heel)
        rig.orient(foot,rot)


def bearing(rig,name,t):
    phase = t*pi/2.6
    lift = .5-.5*cos(phase)
    sway = sin(phase)
    # Run a smaller delayed wave from the root to the distal joints.
    offsets = {'Vali': (-5.,-1.,1.,.5,2.,2.,3.,1.),
               'Sugriva': (1.,-.6,-1.,-1.,2.,1.,-.6,-1.),
               'Angada': (4.,3.,-.5,-1.,-2.3,-2.,1.,1.)}[name]
    for i,amount in enumerate(offsets):
        tilt = amount+1.38*sin(phase-.47*i)
        rig.turn('Tail0'+str(i),euler(.86*tilt,.129*tilt,.498*tilt))
    if name=='Vali':
        # The base performance and second stance each shift the calves.
        # Compensate in the local pose before the root scale is applied.
        rig.shift('calf_l',[0.,.0108,0.])
        rig.shift('calf_r',[0.,.0031,0.])
        balance(rig,[.017+.021*lift,-.009-.008*lift,-.012-.021*lift])
        settle_girdle(rig,.038,.004)
        # The mace is raised on the breath. Keep its head out of his face.
        shaft = np.array([-.447+.025*lift,1.123+.099*lift,.245+.041*lift])
        # Roll about the handle as he lowers it, so the wrist can follow
        # the forearm without changing the shaft's line of action.
        swing = euler(17.-6.6*lift,-19.+2.*sway,11.4+3.9*lift)
        angle = mul(mul(swing,euler(.0,-11.9+10.3*lift,.0)),R_GRIP)
        rig.arm('r',shaft-rotate(angle,hilt(rig.M)),[-.537,1.04,-.068])
        rig.orient('hand_r',mul(angle,rig.rest['hand_r'][1]))
        grip(rig,'r',.933)
        # A challenge. The hand opens as he finishes the turn.
        hand(rig,'l',[.398+.022*lift,1.143+.049*lift,.188+.166*lift],
             [.502,1.052,-.09],[.31+.635*lift,.263+.333*lift,1.-.849*lift],
             .427-.188*lift,.396+.305*lift,-1.7+16.8*lift,1.-8.3*lift)
    elif name=='Sugriva':
        balance(rig,[-.005+.023*lift,-.006-.004*lift,.013*lift])
        settle_girdle(rig,.037,.002)
        # Open his left palm as the head turns toward the council.
        hand(rig,'l',[.244+.056*lift,1.146+.134*lift,.292+.125*lift],
             [.484,1.08,-.086],[.64+.35*lift,.547-.463*lift,.152-.141*lift],
             .352-.202*lift,.317+.614*lift,2.+13.*lift,-5.+7.*lift)
        hand(rig,'r',[-.343-.029*lift,1.003+.041*lift,.178+.037*sway],
             [-.467,1.095,-.083],[-.348,.29,1.],
             .195+.031*lift,.353-.067*lift,6.7-1.79*sway,-1.8+3.1*lift)
    elif name=='Angada':
        rig.shift('calf_r',[0.,.0013,0.])
        balance(rig,[-.009-.015*lift,-.003-.007*lift,.024*lift])
        settle_girdle(rig,.041,.004)
        # The young prince leans in and calls for a pause.
        hand(rig,'r',[-.343+.004*lift,1.071+.371*lift,.216+.106*lift],
             [-.449-.012*lift,1.052-.032*lift,-.071+.324*lift],[.184+.776*lift,.689-.569*lift,.79-1.093*lift],
             .409-.312*lift,.316+.58*lift,1.1+14.*lift,-2.-4.*lift)
        # Let the free arm settle below the elbow, thumb forward. Keep a
        # single line from elbow to fingers as the other hand rises.
        hand(rig,'l',[.354+.086*lift,1.028+.075*lift,.151+.013*sway+.044*lift],
             [.425,1.119,-.143],[-.325,.376,1.],
             .386+.027*lift,.457-.081*lift,3.2+1.4*lift,.2-.27*lift)
    from rajya import ready
    ready(rig,name,lift,sway)
    elbow_folds(rig)


def expression(M,name):
    """Lead each gesture with the gaze and restore the mood on release."""
    face = next(m for m in M.j['meshes'] if m['name']==name+' expression mesh')
    keys = face['extras']['targetNames']
    for ch in M.motion['channels']:
        if ch['target']['path']!='weights':
            continue
        sampler = M.motion['samplers'][ch['sampler']]
        source = M.arr(sampler['input']).ravel()
        old = M.arr(sampler['output']).reshape(len(source),-1)
        period = source[-1]
        first,second = {'Vali':(.708,3.36),'Angada':(.921,3.71),'Sugriva':(1.201,4.08)}[name]
        t = np.unique(np.r_[np.linspace(0.,period,86),first,second].astype('<f4'))
        out = np.stack([np.interp(t,source,col) for col in old.T],1)
        def cycle(lead):
            return .5-.5*np.cos(2.*pi*(t+lead)/period)
        def setkey(key,value):
            out[:,keys.index(key)] = np.clip(value,0.,1.)
        blink = np.exp(-((t-first)/.069)**2)+np.exp(-((t-second)/.086)**2)
        lead,hold = cycle(.438),cycle(-.112)
        if name=='Vali':
            # A hard look that holds as the fingers open.
            setkey('Focus',.41+.21*lead)
            setkey('Concern',.053+.127*hold)
            setkey('Steady',.24+.18*hold)
            setkey('Squint',(.11+.17*hold)*(1.-blink))
            setkey('LookDown',.041+.102*lead)
            setkey('Breath',.026+.092*cycle(.219))
            gaze = -.184+.189*lead
        elif name=='Sugriva':
            # An appeal. Lift his brows as he turns toward the other speaker.
            setkey('Focus',.133-.11*lead)
            setkey('Concern',.09+.128*hold)
            setkey('Welcome',.081+.127*lead)
            setkey('Squint',.041*(1.-hold)*(1.-blink))
            setkey('LookUp',.046+.107*lead)
            setkey('Breath',.037+.094*cycle(.251))
            gaze = -.072+.279*lead
        else:
            # Hold the listener's eye and set the jaw before the hand lifts.
            setkey('Focus',.172+.196*lead)
            setkey('Steady',.151+.176*lead)
            setkey('Notice',.098+.097*lead)
            setkey('Squint',(.076+.088*hold)*(1.-blink))
            setkey('LookUp',.043+.046*lead)
            setkey('Breath',.043+.067*cycle(.174))
            gaze = .131-.26*lead
        setkey('LookRight',-gaze)
        setkey('LookLeft',gaze)
        setkey('Blink',blink)
        out[-1] = out[0]
        sampler['input'] = M.put(t)
        sampler['output'] = M.put(out.ravel())
