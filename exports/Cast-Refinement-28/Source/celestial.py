"""Gesture, head and eye timings for the celestial court."""
import numpy as np
from math import cos,sin,pi
from action import R_GRIP,rotate,mul,euler,ease
from ashrama import free_hand,SHOE

# Entry and settled head angles and a small turn of the rib cage.
GAZE={
    'Agni':((9.,-19.,-1.7),(-3.7,13.,1.3),7.),
    'Indra':((.8,18.,-2.8),(5.1,-6.,-.2),-11.),
    'Ocean':((7.,-14.,1.6),(-1.4,9.3,-2.6),-5.),
    'Brahma':((4.8,7.,1.6),(-.4,-6.,.5),3.1),
    'Mainaka':((12.,-18.,-1.),(-6.,12.,4.),-6.1),
    'Matali':((-4.,13.,-2.4),(5.,-14.,.9),-9.5),
    'Tumburu':((19.,-17.,-4.7),(2.4,12.,-2.7),3.4),
}


def cue(t):
    return ease((t-.43)/1.61)*ease((4.94-t)/1.51)


def turn(rig,r,t):
    name=r['name']
    a=t*pi/2.6
    start,stop,tilt=GAZE[name]
    lift=cue(t-.176)
    yaw=tilt*(lift-.24)
    rig.worldturn('spine_01',euler(1.64*cos(a),.39*yaw,.83*sin(a)))
    rig.worldturn('spine_02',euler(-.68*lift,.57*yaw,.59*sin(a)))
    heading=np.array(start)*(1.-lift)+np.array(stop)*lift
    heading+=np.array([1.62*sin(a),.91*sin(a*2.),.48*cos(a)])
    rig.worldturn('neck_01',euler(*(heading*[.31,.21,.281])))
    rig.orient('Head',mul(euler(*heading),rig.rest['Head'][1]))
    if name in ('Indra','Matali'):
        from safar import ground
        ground(rig,-8.2 if name=='Indra' else 5.,15.3)
    else:
        for side,h in [('l',.00119),('r',.00137)]:
            if name=='Mainaka':h=.000747 if side=='r' else .000681
            rig.shift('calf_'+side,[.0,h,.0])


def gesture(rig,r,t):
    name=r['name']
    if name not in GAZE:return
    turn(rig,r,t)
    if name=='Tumburu':return
    u=cue(t)
    v=cue(t+.24)
    w=sin(t*pi/2.6)
    # Motions share a grip pivot, with pitch and cant independent of the
    # small rotation about each handle that brings the forearm into line.
    if name=='Mainaka':
        # The hands open at different times. The wing roots travel with the spine.
        for d,s,amt in [(-1.,'r',u),(1.,'l',v)]:
            free_hand(rig,[d*(.344+.205*amt),1.123+.214*amt+d*.047*w,.224+.048*amt],
                      [d*.49,1.026,-.037],[-d*.53,.81,.32],.321-.279*amt,.021,s)
        return
    if name=='Agni':
        centre=[-.351-.06*v,1.19+.109*v,.29+.074*v]
        pitch,roll,twist=.9*w,1.73+2.1*w,-14.+2.1*v
        free_hand(rig,[.252+.116*u,1.138+.162*u,.219+.115*v],
                  [.42,1.022,-.073],[-.17,.954,.351],.235-.184*u,.021)
    elif name=='Brahma':
        centre=[-.366-.039*u,1.199+.099*u,.302+.067*u]
        pitch,roll,twist=-.71-.95*w,-2.8-2.32*w,-13.-5.*u
        free_hand(rig,[.266+.012*v,1.252+.164*v,.245+.054*v],
                  [.398,1.094,.041],[-.115,.12,1.],.161-.122*v,.042)
    elif name=='Indra':
        centre=[-.36-.111*v,1.229+.123*v,.31+.083*v]
        pitch,roll,twist=4.-6.2*v,17.+11.*v,-8.-7.2*v
        free_hand(rig,[.255+.113*u,1.132+.089*u,.18+.122*v],
                  [.434,1.021,-.082],[-.81,.61,.13],.294+.314*u)
    elif name=='Ocean':
        base=np.array([-.417,.078+SHOE,.281])
        pitch,roll,twist=1.43+1.61*w,2.81,-33.6-3.9*u
        centre=base+rotate(euler(pitch,0.,roll),[0.,1.086,0.])
        free_hand(rig,[.198+.261*u,1.169+.108*v,.233+.099*v],
                  [.391,1.013,.032],[-.16,-.836,.51],.217-.164*u,.018)
    elif name=='Matali':
        centre=[-.367+.068*u,1.194+.073*v,.305+.104*v]
        pitch,roll,twist=5.+2.8*u,-6.-6.1*v,-11.+9.2*u
        free_hand(rig,[.282+.067*u,1.112+.182*v,.201+.168*v],
                  [.422,1.031,-.033],[-.52,.58,.481],.249-.156*u,.019)
    else:
        raise KeyError(name)
    axis=mul(euler(pitch,0.,roll),euler(0.,twist,0.))
    cuff=mul(axis,R_GRIP)
    rig.arm('r',np.asarray(centre)-rotate(cuff,rig.M.shaft_offset),[-.5,1.06,-.083])
    rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))


def regard(r,names,base,profile=0):
    name=r['name']
    # Each face of Brahma watches a different line, with a staggered blink.
    first=.407+.101*(r['var']%6)+.184*profile
    beats=[first,3.214+.87*first]
    f=np.unique(np.round(np.r_[np.linspace(0.,5.2,51),.974,1.143,2.721,2.911,
                   [x+h for x in beats for h in (-.161,-.059,0.,.082,.19)]],3))
    weights=np.tile(np.asarray(base),(len(f),1))
    def key(mark,amp):
        if mark in names:weights[:,names.index(mark)]=amp
    stage=np.array([cue(t) for t in f])
    a=GAZE[name][0][1]
    eye=np.interp(f,[0.,.81,.974,1.143,2.721,2.911,4.11,4.303,5.2],
                  [-.047,-.068,.145,.152,.091,.063,-.151,-.087,-.047])
    eye*=(-1 if a>0. else 1) if not profile else profile*.41
    key('Blink',sum(np.exp(-((f-x)/np.where(f<x,.047,.071))**2) for x in beats))
    key('LookLeft',np.maximum(0.,eye))
    key('LookRight',np.maximum(0.,-eye))
    key('Breath',.092+.069*np.sin(f*pi/2.6))
    key('LookDown',(.693 if name=='Tumburu' else .113)*(1.-stage)+.02)
    if name=='Tumburu' and 'Blink' in names:
        blink=weights[:,names.index('Blink')]
        key('Blink',blink+.163*(1.-stage)*(1.-blink))
    key('Mouth01',.057+.041*stage)
    if name=='Indra':
        key('Focus',.192+.233*stage)
        key('Squint',.092+.093*stage)
        key('Steady',.28+.135*stage)
        key('Mouth06',.097*stage)
    elif name in ('Agni','Ocean'):
        key('Steady',.147+.086*stage)
        key('Concern',(.217 if name=='Ocean' else .093)*(1.-stage))
        key('Mouth02',.029+.108*stage)
        key('Squint',.072+.052*stage)
    elif name=='Matali':
        key('Concern',.19+.21*stage)
        key('Focus',.22+.14*stage)
        key('Mouth02',.021+.149*stage)
    else:
        key('Smile',.094+.154*stage)
        key('Welcome',.121+.124*stage)
        key('Squint',.077+.052*stage)
    weights[-1]=weights[0]
    return f,weights
