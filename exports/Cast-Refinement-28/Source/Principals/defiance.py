"""Ravana's asymmetric invitation and the withdrawal of his smile."""
import numpy as np
from atelier import norm


def sculpt(m,parts):
    from face import expression_delta
    from proportions import ramp
    # Displace the muscle groups as a field and carry the surface normals
    # with them. The cheek pushes up into the lower lid on the lifted side.
    def shape(p,smirk):
        x,y,z = (p*1000.).T
        a = abs(x)
        side = np.tanh(x/9.)
        front = ramp(z,37.,74.)
        def pad(u,v,w,h):
            return np.exp(-((a-u)/w)**2-((y-v)/h)**2)*front
        cheek = pad(38.,62.,20.,19.)
        brow = pad(32.,112.,22.,10.)
        lid = pad(34.,83.5,19.,5.)
        corner = pad(23.,24.,12.,8.)
        nose = pad(12.,53.,9.,8.)
        if smirk:
            pull = .48+.52*side
            dx = pull*(2.67*corner+.82*cheek+.65*nose)
            dy = (pull*(2.71*corner+1.55*cheek+.94*lid+.66*nose)
                  +(1.-pull)*3.21*brow-.86*pull*brow)
            dz = pull*(1.78*cheek-1.54*corner+.62*lid)+.65*brow
        else:
            inner = pad(14.,108.,13.,8.)
            jaw = pad(53.,22.,14.,17.)
            dx = side*(1.45*jaw-1.32*inner+1.26*nose-.32*corner)
            dy = -.78*brow-1.39*inner+.772*lid-.94*corner+.96*nose
            dz = .951*jaw+.676*cheek+.72*nose+.96*inner-.67*corner
        return np.stack([dx,dy,dz],1)*.001

    for part in parts:
        a = part['attributes']
        p = m.arr(a['POSITION']).astype(float)
        n = m.arr(a['NORMAL'])
        for soft in (True,False):
            # Leave the cornea spherical and let the skin slide over it.
            if m.j['materials'][part['material']]['name']=='Cornea':
                disp = dn = np.zeros_like(p)
            else:
                disp = shape(p,soft)
                h = .00005
                jac = np.stack([u+(shape(p+u*h,soft)-shape(p-u*h,soft))/(2*h)
                                for u in np.eye(3)],axis=1)
                dn = norm(np.linalg.solve(jac,n[:,:,None])[:,:,0])-n
            part['targets'].append(dict(POSITION=expression_delta(m,'POSITION',disp),
                                        NORMAL=expression_delta(m,'NORMAL',dn)))


def expression(t,blink):
    from action import pulse,ease
    # Let his attention move first, then the mouth, then the open palm.
    offer = ease((t-2.29)/1.21)*ease((5.7-t)/.67)
    threat = ease((t-5.22)/1.17)*ease((9.51-t)/1.43)
    inhale = pulse(t,.03,1.92,3.02)
    eye = pulse(t,2.21,2.52,3.98)
    glance = pulse(t,5.19,5.68,6.96)
    return dict(Blink=blink,Breath=.028+.042*inhale,Focus=.226-.122*offer+.142*threat,
                Squint=(.468-.163*offer+.076*threat)*(1.-blink),
                Steady=.354-.182*offer+.116*threat,Smile=.036+.203*offer,
                LookUp=.073*(1.-threat),LookLeft=.33*eye+.066*offer,
                LookRight=.37*glance,LookDown=.114*threat,
                Mouth04=.17*offer+.076*pulse(t,3.33,4.27,4.93),
                Mouth01=.074*threat,Notice=.035+.143*inhale,
                WrySmile=.845*offer,JawTension=.146+.738*threat)


def beard(m,times):
    from action import rotate,euler
    # The lower beard rotates with the jaw. The waxed ends of the
    # moustache follow the two mouth corners to different heights.
    for name,s in [('Beard',0),('Left curl',1),('Right curl',-1)]:
        key = m.nameid(name)
        turns,shifts = [],[]
        for t in times:
            row = expression(t,0.)
            if s:
                lift = row['WrySmile']*(2.13 if s>0 else .66)-row['JawTension']*.4
                q = euler(0.,0.,s*lift)
                move = np.array([s*.00028,.00037,-.00011])*lift
            else:
                drop = row['Breath']*14.+row['Mouth04']*9.-row['Steady']*1.41
                q = euler(.675*drop,0.,0.)
                pivot = np.array([0.,.043,.018])
                move = pivot-rotate(q,pivot)
            turns.append(q)
            shifts.append(move)
        for name,values in [('rotation',turns),('translation',shifts)]:
            m.j['nodes'][key][name] = values[0].tolist()
            m.track(key,name,times,np.array(values))


def pendants(m,times,head):
    from action import rotate,inverse
    # A damped hinge, driven by gravity and the acceleration of each stud.
    # Periodic differences keep the swing continuous across the loop.
    down = np.array([0.,-1.,0.])
    dt = times[1]-times[0]
    for side in (1,-1):
        key = m.nameid('Pendant '+str(side))
        stud = m.j['nodes'][key]['translation']
        path = np.array([x+rotate(q,stud) for x,q in head[:-1]])
        acc = (np.roll(path,1,0)+np.roll(path,-1,0)-2.*path)/dt**2
        gravity = np.array([rotate(inverse(q),down-a/9.81)
                            for (x,q),a in zip(head,acc)])
        # Limit the excursion where the hinge meets the cheek.
        target = np.clip(gravity[:,[0,2]],[-.128,-.085],[.128,.172])
        swing = target[-1].copy()
        speed = np.zeros(2)
        for _ in range(3):
            turns = []
            for goal in target:
                for k in range(6):
                    speed += (168.*(goal-swing)-11.*speed)*(dt/6.)
                    swing += speed*(dt/6.)
                axis = norm([swing[0],-1.,swing[1]])
                turns.append(norm(np.r_[np.cross(down,axis),1.+down@axis]))
        turns.append(turns[0])
        m.j['nodes'][key]['rotation'] = turns[0].tolist()
        m.track(key,'rotation',times,np.array(turns))
