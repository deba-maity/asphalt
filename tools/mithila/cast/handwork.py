"""Hand blocking and the objects carried by Mithila's supporting players.
Metres in the local +Z forward frame used by our visitor shader.
"""
import numpy as np
from surface import smooth, unit
from visitor_finery import GOLD, IVORY, ROSE, WOOD, TWO_PI, lattice, sphere, strand

# Baskets, water jar, palm leaves, unladen greeter, gate warden,
# bead counter and a woman offering a lotus. One set of grips per pose.
MARKS = {
    0: [(.036, 1.049, .312), (.016, 1.098, .345), (-.035, 1.139, .363), (-.055, 1.17, .398)],
    1: [(.062, 1.044, .303), (.043, 1.13, .331), (-.003, 1.206, .34), (-.008, 1.247, .367)],
    2: [(.042, 1.093, .302), (.012, 1.155, .343), (-.038, 1.204, .353), (-.016, 1.259, .34)],
    4: [(-.327, 1.04, .232), (-.327, 1.074, .232), (-.327, 1.139, .232), (-.327, 1.153, .232)],
    5: [(.135, 1.097, .295), (.085, 1.17, .316), (.031, 1.207, .314), (.019, 1.26, .294)],
    6: [(-.198, 1.013, .26), (-.162, 1.165, .332), (-.085, 1.306, .425), (-.037, 1.39, .512)],
}


def carrying(kind, side):
    return kind in (0, 1, 2) or (kind == 5 and side == 1) or (kind in (4, 6) and side == -1)


def frame(axis, outward):
    x = unit(axis)
    z = unit(np.cross(x, outward))
    return np.stack([x, np.cross(z, x), z], 1)


def take_hold(kind, poses, names):
    """Solve shoulder, elbow and grip using both segment lengths. Keep
    original clavicle and upper spine acting. The staff slides through the
    warden's hand without leaving its foot while he points out the road.
    """
    for suffix, s in [('_r', -1), ('_l', 1)]:
        if not carrying(kind, s):
            continue
        shoulder = np.array([s*.245, 1.445, -.01])
        elbow = np.array([s*.515, 1.445, -.015])
        wrist = np.array([s*.719, 1.445, -.01])
        reach = {0: .164, 1: .118, 2: .154, 4: .043, 5: .042, 6: .039}[kind]
        for pose, mark in zip(poses, np.array(MARKS[kind])):
            origin = pose[names.index('upperarm'+suffix)] @ np.r_[shoulder, 1.]
            raised = kind in (4, 5, 6)
            underneath = {0: .021, 1: .042, 2: .016}.get(kind, .0)
            target = mark + [s*reach, -underneath, -.059]
            direction = unit(target-origin)
            span = np.clip(np.linalg.norm(target-origin), .13, .472)
            target = origin + span*direction
            along = (.27**2-.204**2+span**2)/(2*span)
            pole = np.array([s*.56, -.72, -.79])
            mid = origin+along*direction+np.sqrt(.27**2-along**2)*unit(pole-direction*np.dot(direction, pole))
            hand = frame(np.array([-.32, .06*s, .94*s]), [s, -.08 if raised else -.48, .0])
            upper = frame((mid-origin)*s, [s, .25, .25])
            lower = frame((target-mid)*s, hand[:, 1]*.8+upper[:, 1]*.2)
            for j, label in enumerate(names):
                if not label.endswith(suffix):
                    continue
                if 'upperarm' in label:
                    joint, pivot, basis = shoulder, origin, upper
                elif 'lowerarm' in label:
                    joint, pivot, basis = elbow, mid, lower
                elif label.split('_')[0] in ('hand','index','middle','ring','pinky','thumb') or 'Bend_hand' in label:
                    joint, pivot, basis = wrist, target, hand
                else:
                    continue
                pose[j, :, :3] = basis
                pose[j, :, 3] = pivot-basis@joint


def fingers(kind, rest, p):
    for s in (-1, 1):
        if not carrying(kind, s):
            continue
        # Close the outside fingers after contact, keeping the thumb opposed.
        x, y, z = rest.T
        curl = smooth(x*s, .801, .877)*(1.-smooth(.0-z, .057, .068))
        weight = .051 if kind in (4, 5, 6) else .022
        p[:, :, 0] -= s*weight*curl
        p[:, :, 2] -= weight*.59*curl


def lathe(profile, steps, colour, tag=3, offset=(0., 0., 0.)):
    """Section through a spun pot or basket, from its foot up and inside."""
    radius, height = np.asarray(profile).T
    angle = np.arange(steps)[None, :]*TWO_PI/steps
    sin, cos = np.sin(angle), np.cos(angle)
    v = np.stack([radius[:, None]*sin, height[:, None]+0.*cos, radius[:, None]*cos], -1)
    n = unit(np.cross(np.roll(v, -1, 1)-np.roll(v, 1, 1), np.gradient(v, axis=0)))
    return v.reshape(-1,3)+offset, n.reshape(-1,3), lattice(len(radius), steps), colour, tag


def rim(h, radius, width, steps, col=GOLD, tag=4):
    a = np.linspace(.0, TWO_PI, 5)
    return lathe(np.stack((radius+width*np.cos(a), h+width*np.sin(a)), 1), steps, col, tag)


def basket(lod):
    k = 12 if lod else 26
    yield lathe([(.0,-.062),(.092,-.061),(.128,-.049),(.141,-.023),(.16,.052),(.149,.05),(.134,.01),(.0,.0)],
                k, (.71,.41,.145))
    for h in ([-.041,.047] if lod else [-.041,-.016,.009,.036,.047]):
        yield rim(h,.143+h*.31,.005,k,(.967,.695,.299),3)
    if not lod:
        angle = np.arange(40)*TWO_PI/40
        for a in angle:
            yield sphere([.146*np.sin(a),.0,.146*np.cos(a)], [.0036,.037,.0036], 4)+((.45,.229,.067),3)
    for j in range(11 if lod else 32):
        a = j*2.39996
        r = np.sqrt((j+.5)/(11 if lod else 32))*.136
        pos = (r*np.sin(a),.089-r*.272,.91*r*np.cos(a))
        col = [(.98,.49,.056),IVORY,ROSE,(1.,.73,.111)][j%4]
        size = .049 if lod else .029
        yield *sphere(pos,[size,size*.93,size],4 if lod else 6),col,3


def vessel(lod):
    k = 10 if lod else 26
    yield lathe([(.0,-.114),(.048,-.114),(.09,-.082),(.111,-.032),(.11,.019),(.095,.056),
                 (.049,.092),(.044,.129),(.063,.145),(.053,.147),(.034,.132),(.035,.091),(.0,.011)],
                k, (.722,.312,.134))
    for h,r in [(-.029,.11),(.027,.109),(.125,.045)]:
        yield rim(h,r,.004,k,IVORY,3)
    if not lod:
        for a in np.linspace(.0,TWO_PI,22,endpoint=False):
            yield *sphere([.111*np.sin(a),.0,.111*np.cos(a)],[.005,.014,.005],5),(.36,.12,.055),3


def leaves(lod):
    # Bound palm-leaf folios and the cord passing through them.
    for i in range(2 if lod else 5):
        y = .016*i if lod else .006*i
        leaf = np.array([[-.147,y-.027,-.052],[.147,y-.027,-.052],[-.147,y+.023,.052],[.147,y+.023,.052]])
        yield leaf,np.tile([0.,.89,-.45],(4,1)),lattice(2,2,False),IVORY if i%2==0 else (.711,.457,.16),3
    for x in (-.086,.086):
        curve = np.array([[x,-.029,-.053],[x,.021,.054],[x,.052,.054],[x,.0,-.053]])
        p,n,t = strand(np.tile(curve,(4,1,1)),.005,5)
        yield p[0],n[0],t,ROSE,3

def standard(lod):
    # Short parade staff, ferrules, lotus finial, swallow-tail silk pennon.
    k = 6 if lod else 10
    yield lathe([(.019,-1.032),(.015,-.98),(.015,.845),(.017,.871)], k, WOOD)
    for h in [-1.015,.528,.823]:
        yield lathe([(.022,h-.026),(.022,h+.027)], k, GOLD, 4)
    yield *sphere([.0,.896,.0],[.038,.069,.038],k),GOLD,4
    for j in range(3 if lod else 7):
        a=j*TWO_PI/(3 if lod else 7)
        yield *sphere([.03*np.sin(a),.868,.03*np.cos(a)],[.017,.042,.017],4),ROSE,3
    u,t = np.meshgrid(np.linspace(.0,1.,5 if lod else 15),np.linspace(.0,1.,5))
    x = -.382*u+.123*(1.-abs(t*2.-1.))*u**4
    y = .545+.273*t-.08*u*u
    z = .057*np.sin(u*6.2+t*.79)*u
    v = np.stack([x,y,z],-1)
    n = unit(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
    colour = np.where(((t==0)|(t==1)|(u==1))[...,None],GOLD,(.77,.141,.071))
    yield v.reshape(-1,3),n.reshape(-1,3),lattice(*x.shape,False),colour.reshape(-1,3),3


def mala(lod):
    a = np.arange(22)*TWO_PI/22
    loop = np.stack([.034*np.sin(a),.134*np.cos(a)-.103,.021*np.sin(a+.61)],1)
    v,n,t = strand(np.tile(loop,(4,1,1)),.006 if lod else .003,4)
    yield v[0],n[0],t,WOOD,3
    for j,c in enumerate(loop):
        if not lod or j%3==0:
            yield *sphere(c,[.011,.015,.011],4),WOOD if j%4 else GOLD,3
    yield *sphere([.0,-.248,-.012],[.014,.027,.014],5),ROSE,3


def lotus(lod):
    yield lathe([(.005,-.146),(.006,.175)], 5, (.17,.391,.147))
    yield *sphere([.0,.178,.0],[.034,.036,.034],6),(.912,.391,.328),3
    for j in range(5 if lod else 12):
        a = j*TWO_PI/(5 if lod else 12)
        r = .031 if j%2 else .021
        col = (.973,.558,.596) if j%2 else (.877,.172,.25)
        yield *sphere([r*np.sin(a),.177-.012*(j%2),r*np.cos(a)],[.022,.049,.023],5),col,3


def handwork(kind, lod):
    if kind not in MARKS:
        return
    make = {0:basket, 1:vessel, 2:leaves, 4:standard, 5:mala, 6:lotus}[kind]
    for v,n,t,col,tag in make(lod):
        marks = np.array(MARKS[kind])
        if kind == 4:
            marks[:] = marks[0]
        p = marks[:,None]+v
        if kind == 4:
            tip = smooth(-v[:,0],.0,.36)
            p[:,:,2] += np.array([.0,.057,.031,-.044])[:,None]*tip
        if kind == 5:
            p[:,:,0] += np.array([.0,.028,.012,-.022])[:,None]*smooth(-v[:,1],.0,.23)
        yield p[0],p,np.broadcast_to(n,p.shape),t,col,tag



def soles(kind, rest, normal, p, n):
    # The original standing takes have one toe turned almost sideways
    # behind the other foot. Plant both under the cuffs before advancing
    # either ankle, retaining the original toes, heel and sole curvature.
    for side in [-1.,1.]:
        use=(rest[:,0]*side>0.)&(rest[:,1]<.65)
        if not use.any():
            continue
        x,y,z=rest[use].T
        calf=smooth(y,.16,.347)
        a=.181*(1.-calf)
        ca,sa=np.cos(a),np.sin(a)
        v=ca*(y-.1)+sa*z
        depth=-sa*(y-.1)+ca*z
        axis=.145 if kind in (4,5) else .129
        sideway=(x-side*.183)*(.98-.14*calf)+side*(axis+depth*.078)
        depth+=.035*calf
        keep=np.column_stack([sideway,v-v.min()+.0015,depth])
        p[:,use]=keep
        nx,ny,nz=normal[use].T
        n[:,use]=unit(np.column_stack([nx,ca*ny+sa*nz,-sa*ny+ca*nz]))


def fall(kind, p, n):
    # Compress the ballooning backs of the inherited drapes, preserving
    # leg clearance at the cuff and carrying the fold into the waistband.
    x, y, z = p.transpose(2,0,1)
    wide = kind in (4,5)
    amount = smooth(y,.122,.446)*(1.-smooth(y,.768,1.114))
    z_scale = 1.-amount*(.316 if wide else .248)*smooth(-z,.0,.156)
    x_scale = 1.-amount*(.205 if wide else .109)
    x *= x_scale
    z *= z_scale
    z -= .025*smooth(z,.04,.173)*smooth(y,.128,.288)*(1.-smooth(y,.36,.571))
    if wide:
        z+=.064*(1.-smooth(y,.315,.721))*(1.-smooth(x,-.117,.0))
        x*=1.+.072*(1.-smooth(y,.34,.49))
    else:
        # Long hems fall as one panel. Reduce the concave notch at
        # knee height and gather the old bent train into a soft cone.
        radius=np.sqrt((x/.218)**2+((z+.017)/.176)**2)
        crease=(1.-smooth(y,.785,.953))*smooth(radius,.46,.91)
        ideal=1.005+.109*(1.-smooth(y,.033,.47))-.109*smooth(y,.53,.93)
        gather=1.+.76*crease*(ideal/np.maximum(.52,radius)-1.)
        x*=gather
        z[:]=(z+.017)*gather-.017
    n[:,:,0] /= x_scale
    n[:,:,2] /= z_scale
    n[:] = unit(n)
