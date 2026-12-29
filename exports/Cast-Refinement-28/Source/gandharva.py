"""Two-point carrying harness and independent finger motion for the veena."""
from math import pi, sin, cos
import numpy as np
from action import Metalwork, tint, mul, inverse, rotation, rotate, norm, euler, grip
from armour import arc
from jewels import colours, signet
from couture import open_sheet


def equipment(m,r,key):
    from wares import equipment as make
    frame=make(m,r,key)
    chest=m.attach('spine_03')
    drum=key in ('Dholak','Dhol','War drum')
    if drum:
        # Suspend the shell from the torso instead of the right wrist.
        hand=m.j['nodes'][m.nameid('hand_r')]
        nodes=m.j['nodes']
        old=next(k for k in hand['children'] if nodes[k].get('children')==[frame])
        hand['children'].remove(old)
        if not hand['children']:del hand['children']
        nodes[old]={'name':'Drum suspension','children':[frame]}
        nodes[chest].setdefault('children',[]).append(old)
        m.barrel=(frame,[],[])
    g=Metalwork(m)
    fittings=Metalwork(m)
    mats=colours(m,r['gem'],r['sash'])
    old,gold,_,stone,_,_=mats
    leather=m.material('Veena | stitched edge',tint('612826'),.108,.632)
    trim=m.material('Silk highlight',tint('cc8639'),.413,.51)
    m.sling=[]
    for side,anchor in [(-1.,[-.117,-.021,-.124]),(1.,[.067,.014,-.046])]:
        if drum:
            anchor=[side*.158,.115+side*.009,-.024]
        anchor=np.array(anchor)
        fittings.oval(old,anchor,[.012,.014,.017])
        fittings.wire(gold,[anchor+[.009*sin(a),.009+.009*cos(a),0.] for a in np.linspace(.0,2.*pi,29)],.0022,8)
        shoe=np.array([side*.131,.104,.162 if side<0. else .15])
        if drum:
            shoe[0]=side*.128
            shoe[2]=.209 if key=='War drum' else .155
        g.oval(leather,shoe-[0,.0,.009],[.028,.025,.019],24,11)
        signet(g,mats,shoe,.021,9)
        # The shoulder loop and its button turn with the upper thorax.
        edge=[shoe,shoe+[.0,.037,-.017],[side*.129,.173,.082],
              [side*.133,.192,.019],[side*.143,.175,-.067],
              [side*.124,.128,-.117],[side*.103,.029,-.134],[side*.047,-.036,-.127],[0.,-.039,-.13]]
        arc(g,leather,edge,[.013,.012,.012,.013,.011,.011,.012,.012,.014],12,55)
        arc(g,gold,[np.array(p)+[0.,.009,.006] for p in edge],
            [.003,.003,.003,.003,.002,.001],7,48)
        m0=m.node('Instrument sling '+str(int(side)),None,frame,translation=anchor.tolist())
        strap=Metalwork(m)
        def braid(u,d):
            return np.array([.009*d+.006*side*sin(pi*u),.354*u,.0065*sin(pi*u)+.0011*(1.-abs(d))])
        path=np.linspace(.0,1.,43)
        open_sheet(strap,leather,[[braid(u,d) for d in (-1.,.0,1.)] for u in path])
        for d in (-1.,1.):
            strap.wire(trim,[braid(u,d) for u in path],.00144,8)
            for u in path[1:-3:2]:
                strap.wire(gold,[braid(t,d*.67) for t in [u,u+.018]],.00073,6)
        for u in [.083,.123,.761,.8]:
            strap.oval(old,braid(u,0.),[.012,.005,.004],14,8)
            strap.oval(stone,braid(u,0.)+[.0,.0,.004],.003,10,7)
        strap.finish(m0,'Woven support')
        m.sling.append((m0,anchor,shoe,[],[]))
    label='Drum' if drum else 'Veena'
    g.finish(chest,label+' clasps')
    fittings.finish(frame,label+' anchors')
    return frame


def suspend(rig,origin,tilt):
    base,q=rig.global_pose('spine_03')
    rel=mul(q,inverse(rig.rest['spine_03'][1]))
    for _,anchor,shoe,rots,scales in rig.M.sling:
        upper=base+rotate(rel,shoe)
        delta=rotate(inverse(tilt),upper-origin)-anchor
        rots.append(rotation([0.,1.,0.],norm(delta)))
        scales.append([1.,np.linalg.norm(delta)/.354,1.])


def settle(m,times):
    if hasattr(m,'barrel'):
        frame,positions,orientations=m.barrel
        for key,items in [('rotation',orientations),('translation',positions)]:
            items[-1]=items[0]
            m.j['nodes'][frame][key]=items[0].tolist()
            m.track(frame,key,times,np.asarray(items))
    for node,_,_,rots,scales in m.sling:
        for key,items in [('rotation',rots),('scale',scales)]:
            items[-1]=items[0]
            a=np.array(items)
            m.j['nodes'][node][key]=a[0].tolist()
            m.track(node,key,times,a)


def handpose(rig,side,origin,tilt,pos,angles,digits,thumb):
    d=1 if side=='l' else -1
    hand='hand_'+side
    rot=euler(*angles)
    wrist=origin+rotate(tilt,pos*.001)
    rig.arm(side,wrist,[d*.444,1.219 if side=="l" else 1.04,.012])
    rig.orient(hand,mul(mul(tilt,rot),rig.rest[hand][1]))
    grip(rig,side,.216)
    for j,digit in enumerate(('index','middle','ring','pinky')):
        for i,bend in enumerate(digits[j]):
            key=f'{digit}_0{i+1}_'+side
            rig.rot[key]=rig.orig[key]
            rig.turn(key,euler(bend,0.,(1.5-j)*d*2.7 if i==0 else 0.))
    if thumb is not None:
        for i,point in enumerate(thumb):
            key=f'thumb_0{i+1}_'+side
            end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
            rig.rot[key]=rig.orig[key]
            rig.align(key,end,origin+rotate(tilt,.001*np.array(point)))


def carry(rig,r,key,frame,t):
    a=pi*t/2.6
    origin=np.array([.015+.009*sin(a),1.122-.008*cos(a),.36+.008*sin(a)])
    tilt=euler(16.2+1.36*sin(a),-7.3+2.86*sin(a),13.4-1.56*cos(a))
    suspend(rig,origin,tilt)
    # The right thumb rests on the outer string. The lifted pads of
    # the index and middle fingers alternate above the bridge.
    lift=.5-.5*cos(a*4.)
    wrist=np.array([-256.,124.,-82.])
    angles=[4.,134.,0.]
    handpose(rig,'r',origin,tilt,wrist,angles,
             [[16.15-6.3*lift,27.,16.],[13.3-5.*(1.-lift),27.,18.],
              [10.+1.9*lift,26.,18.],[10.-1.3*lift,26.,19.]],
             [[-198.07,97.69,-68.43],[-181.75,90.7,-50.83],[-168.39,83.24,-27.58]])
    if t==0.:
        inv=inverse(euler(*angles))
        rig.M.j['nodes'][frame].update(translation=rotate(inv,-wrist*.001).tolist(),rotation=inv.tolist())
    # Slide along the neck while the opposed thumb follows the rosewood.
    slide=-.5*(1.-cos(a))*37.
    shift=.5+.5*sin(a*2.)
    handpose(rig,'l',origin,tilt,np.array([201.+slide,84.,-113.]),[0.,-109.,19.],
             [[24.+3.*shift,26.,17.],[21.-3.*shift,34.,17.],
              [19.-2.2*shift,34.,18.],[16.-1.7*shift,29.,17.]],
             [[155.13+slide,56.04,-74.99],[146.13+slide,34.06,-61.14],[127.78+slide,1.56,-60.09]])
