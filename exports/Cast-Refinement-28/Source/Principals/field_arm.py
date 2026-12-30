"""Share the axillary fold across the collarbone, deltoid and humerus."""
import numpy as np

if __package__:
    from .proportions import ramp
else:
    from proportions import ramp


# First and last points on the shoulder blend, followed by the start and
# end of the handover from the cap to the humerus. All distances in metres.
STAFF = (.119,.318,.225,.349,.024,0.)
ELDER = (.119,.374,.238,.372,0.,0.)
HEAVY = (.106,.345,.235,.359,0.,0.)
DRAW = (.087,.286,.235,.366,.018,.041)
PLATE = (.087,.292,.230,.363,.016,.037)
RAVANA = (.087,.292,.255,.366,.016,.051)


def ease_joint(m,part,profile=STAFF,collar_hold=0.):
    lo,hi,inner,outer,crown,lead = profile
    a = part['attributes']
    v,j,w = [m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    sk = m.j['skins'][0]['joints']
    names = [m.j['nodes'][i]['name'] for i in sk]
    x,y,z = v.T
    for side,sign in (('l',1.),('r',-1.)):
        u = x*sign
        alpha = ramp(u,.103,.165)*(1.-ramp(u,.322,.375))*ramp(y,1.265,1.353)
        pick = np.flatnonzero(alpha>0.)
        # The humerus carries axial rotation. The mantle helper underneath
        # the deltoid follows the swing alone. A common four-bone set avoids
        # dropping a different influence at each vertex across the crease.
        # Pass the outer deltoid onto the straight part of the arm
        # sooner, without compressing the front edge of the shoulder.
        top = (1.-ramp(abs(z[pick]),.012,.068))*ramp(y[pick],1.389,1.469)
        front = lead*ramp(z[pick],.014,.098) if lead else 0.
        # Keep Ravana's breastplate broad when his collar turns forward
        # to reach the string. Let the deltoid slide over the edge.
        chest = 0.
        if profile==RAVANA:
            chest = ramp(z[pick],.043,.14)*(1.-ramp(y[pick],1.342,1.521))
        shoulder = ramp(u[pick],lo+.041*chest,hi-crown*top+front)
        turn = ramp(u[pick],inner,outer)
        rise = ramp(y[pick],1.382,1.522)
        collar = ramp(u[pick],.065,.183)*(.529+.403*rise)*(1.-.69*chest)
        if collar_hold:
            # Keep the breastplate seated as the left hand lifts the bow.
            collar *= 1.-collar_hold*ramp(z[pick],.028,.063)*(1.-ramp(u[pick],.175,.216))
        # The heavy rigs use a single upper-arm helper at this pivot.
        cap = 'Mantle_upperarm_'+side
        if cap not in names:
            cap = 'Bend_upperarm_'+side
        dst = [names.index(k) for k in ('spine_03','clavicle_'+side,cap,'upperarm_'+side)]
        amount = np.stack([(1.-shoulder)*(1.-collar),(1.-shoulder)*collar,
                           shoulder*(1.-turn),shoulder*turn],1)
        influence = np.zeros((len(pick),len(sk)))
        np.add.at(influence,(np.arange(len(pick))[:,None],j[pick]),w[pick]*(1.-alpha[pick,None]))
        influence[:,dst] += amount*alpha[pick,None]
        # Fade the low spine into its neighbour before the mantle begins
        # carrying the ribs. Otherwise the fourth slot flips abruptly
        # between spine and arm along the edge of a raised shoulder.
        lower,mid = [names.index(k) for k in ('spine_01','spine_02')]
        share = np.minimum(influence[:,lower],8.*influence[:,dst[2]])
        influence[:,lower] -= share
        influence[:,mid] += share
        sel = np.argsort(-influence,axis=1)[:,:4]
        val = np.take_along_axis(influence,sel,axis=1)
        j[pick] = sel
        w[pick] = val/np.maximum(val.sum(1,keepdims=True),1.e-9)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def ribs(m,part,high_waist=False):
    """Keep the ribcage continuous as the spine twists into a full draw."""
    attr = part['attributes']
    joints,weights = (m.arr(attr[k]) for k in ('JOINTS_0','WEIGHTS_0'))
    x,y,_ = m.arr(attr['POSITION']).T
    u = abs(x)
    amount = ramp(y,.987,1.168)*(1.-ramp(u,.22,.272))*(1.-ramp(y,1.467,1.538))
    pick = np.flatnonzero(amount>0.)
    if not len(pick):
        return
    y,u = y[pick],u[pick]
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    field = np.zeros((len(pick),len(names)))
    np.add.at(field,(np.arange(len(pick))[:,None],joints[pick]),weights[pick])
    spine = [names.index(key) for key in ('pelvis','spine_01','spine_02','spine_03')]
    # A small residual root weight on the back leaves a streak when
    # rolling on the ground. This part of the torso follows the chest.
    root = names.index('root')
    field[:,spine[-1]] += field[:,root]
    field[:,root] = 0.
    if high_waist:
        # These garments pull the belt up the ribcage. Move trace thigh
        # weights above it onto the pelvis to keep lunges from pinching.
        for leg in ('thigh_l','thigh_r'):
            source = names.index(leg)
            transfer = field[:,source]*ramp(y,1.03,1.099)
            field[:,source] -= transfer
            field[:,spine[0]] += transfer
    # Retain the lateral reach of the armpit, but decouple the lower
    # border of the pectoral from the elevation of the arm.
    share = .80*(1.-ramp(y,1.28,1.344))*(1.-ramp(u,.154,.213))*ramp(y,1.2,1.24)
    for side in 'lr':
        arm = [names.index(k+side) for k in ('clavicle_','Mantle_upperarm_',
               'Bend_upperarm_','upperarm_') if k+side in names]
        move = field[:,arm]*share[:,None]
        field[:,arm] -= move
        field[:,spine[-1]] += move.sum(1)
    # Two overlapping pairs keep the transition smooth while leaving
    # enough of the four available weights for the shoulder itself.
    t = ramp(y,1.122,1.374)
    rim = ramp(u,.112,.192)*ramp(y,1.125,1.288)
    lower = (1.-rim)*(1.-ramp(y,1.05,1.254))
    base = ramp(y,.985,1.157)
    target = np.stack([lower*(1.-base),lower*base,(1.-lower)*(1.-t),(1.-lower)*t],1)
    prior = field[:,spine]
    field[:,spine] = prior+amount[pick,None]*(target*prior.sum(1,keepdims=True)-prior)
    ids = np.argsort(-field,axis=1)[:,:4]
    held = np.take_along_axis(field,ids,axis=1)
    joints[pick] = ids
    weights[pick] = held/np.maximum(held.sum(1,keepdims=True),1.e-9)
    m.set(attr['JOINTS_0'],joints)
    m.set(attr['WEIGHTS_0'],weights)


def support_palm(m,part):
    """Let the thenar pad follow the wrist through a deep loaded bend."""
    attr = part['attributes']
    joint,w = (m.arr(attr[k]) for k in ('JOINTS_0','WEIGHTS_0'))
    x,y,z = m.arr(attr['POSITION']).T
    skin = m.j['skins'][0]
    bones = skin['joints']
    bind = np.linalg.inv(m.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    pad = (1.-ramp(y,1.431,1.450))*ramp(y,1.31,1.359)*(1.-ramp(abs(z+.012),.021,.055))
    for side,d in (('l',1.),('r',-1.)):
        palm,bend = (bones.index(m.nameid(k+side)) for k in ('hand_','Bend_hand_'))
        u = d*(x-bind[palm,0,3])
        share = .31*ramp(u,.002,.026)*pad
        src,dst = joint==bend,joint==palm
        move = share*(w*src).sum(1)*dst.any(1)
        w += move[:,None]*(dst.astype(float)-src)
    m.set(attr['WEIGHTS_0'],w)


def crease(m,part,amount=.30,centre=.065,width=.046,depth=.014):
    """Pick up the inside of the biceps as the forearm folds over it."""
    attr = part['attributes']
    joint,w = (m.arr(attr[k]) for k in ('JOINTS_0','WEIGHTS_0'))
    x,_,z = m.arr(attr['POSITION']).T
    skin = m.j['skins'][0]
    bones = skin['joints']
    bind = np.linalg.inv(m.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    for side in 'lr':
        elbow = bind[bones.index(m.nameid('lowerarm_'+side)),0,3]
        u = (x-elbow)*np.sign(elbow)
        fold = np.exp(-((u+centre)/width)**2)*ramp(z,-.005,depth)
        upper,hinge = (joint==bones.index(m.nameid(k+side))
                       for k in ('upperarm_','Bend_lowerarm_'))
        # Preserve the original joint set and total weight. Moving their
        # product leaves rigid bracelets and the outside of the elbow alone.
        transfer = amount*fold*(w*upper).sum(1)*(w*hinge).sum(1)
        w += transfer[:,None]*(hinge.astype(float)-upper)
    m.set(attr['WEIGHTS_0'],w)
