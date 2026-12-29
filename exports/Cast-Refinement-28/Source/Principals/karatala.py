"""Palm section, bridal bangles and support for the offering plate."""
import numpy as np
from atelier import Metalwork, tint
if __package__:
    from .proportions import ramp, sculpt
else:
    from proportions import ramp, sculpt


def shape(p):
    x,y,z = p.T
    u = np.abs(x)
    forearm = ramp(y,1.337,1.385)*ramp(u,.486,.652)
    palm = ramp(u,.655,.707)
    end = 1.-ramp(u,.725,.761)
    full = forearm * end
    # Keep the wrist narrowest at the crease, fuller toward the thumb.
    # Use the taper of this rig rather than inflating about the scene origin.
    midline = 1.460-.016*palm
    thickness = (y-midline) * full * (.107+.065*palm)
    width = (z+.011) * full * (.060-.029*palm)
    return np.stack([x*0,thickness,width],axis=1)


def hands(m):
    body = m.j['meshes'][0]['primitives'][0]
    sculpt(m,body,shape)
    a = body['attributes']
    p = m.arr(a['POSITION'])
    x,y,z = p.T
    # Add a soft pad on each phalanx while leaving the nails and joint
    # centres in place. Taper at the tip and on the sides facing a neighbour.
    u = abs(x)
    fingers = ramp(u,.727,.757)*(1.-ramp(u,.797,.822))*ramp(y,1.385,1.414)
    normal = m.arr(a['NORMAL'])
    pad = (.00052+.00091*np.maximum(0.,-normal[:,1]))*fingers
    p += normal*pad[:,None]*[.28,1.,.29]
    m.set(a['POSITION'],p)


def bangles(m, stone='006149', enamel='941523'):
    from sections import section
    from jewels import colours
    from math import pi,sin,cos
    old,gold,pale,jade,_,red = colours(m,stone,'8f112a')
    shell = m.material('Seed pearl',tint('ffe6c7'),.12,.36)
    lacquer = m.material('Lac crimson',tint(enamel),.26,.235)
    for side in ('l','r'):
        # Each bracelet follows the rotating radius with the jewellery.
        # Construct each loop on a closed cross-section of the actual wrist.
        arm = section(m,'lowerarm_'+side,np.linspace(.156,.180,10),[0.,.004],.031,.0027)
        g = Metalwork(m)
        def ring(t,v,r=0.):
            return arm(t,v,r)
        for d,w,mat in [(.159,.00144,old),(.1617,.0011,pale),(.1657,.00314,lacquer),
                        (.1696,.00114,gold),(.1767,.0015,gold),(.1783,.00078,pale)]:
            g.wire(mat,[ring(t,d,.0012) for t in np.linspace(0.,2*pi,73)],w,8)
        for i,t in enumerate(np.arange(36)*pi/18):
            color = jade if i%6==0 else shell
            g.oval(color,ring(t,.173,.0018),.0031 if i%6==0 else .00252,9,6)
            g.oval(gold,ring(t+pi/36,.173,.0016),.00112,7,5)
            if not i%3:
                g.oval(pale,ring(t,.1657,.00418),.00115,8,5)
        g.finish(m.attach('Radius3_'+side),'Pearls at the wrist '+side)


def cradle(rig,center,basis,lift,offer):
    from action import rotate, euler, mul, grip
    # Let the palms carry the underside, thumbs following the raised rim.
    # Open one elbow slightly as the plate is lifted. Stagger the two palms
    # along the dish so the fingers can settle without passing through.
    for side,d in [('l',1),('r',-1)]:
        front = .009*d
        wrist = center+rotate(basis,[d*(.137+.001*d),-.0237,-.054+front])
        pole = [d*(.345+.018*offer+.011*lift),1.00,.008+d*.024]
        if getattr(rig.M,'study',None)=='Sita':
            # Bring the elbows nearer the ribs as the lotus approaches the chest.
            pole[0] -= d*(.025+.025*lift-.014*offer)
        rig.arm(side,wrist,pole)
        hand = 'hand_'+side
        q = mul(basis,euler(-2.9,d*34.5-2.9,d*183.4))
        rig.orient(hand,mul(q,rig.rest[hand][1]))
        grip(rig,side,.54)
        for j,digit in enumerate(['index','middle','ring','pinky']):
            for u,angle in enumerate(([10.1,7.5,6.8,8.0][j],12.5+.47*j,8.4+.94*j)):
                key = f'{digit}_0{u+1}_{side}'
                rig.rot[key] = rig.orig[key]
                rig.turn(key,euler(angle,0.,(1.52-j)*1.73 if u==0 else 0.))
        # The right thumb has further to travel round the dish.
        contact = .017 if d>0 else .01555
        if rig.M.edition=='SitaForest':
            contact += .00166
        arc = ((.118,-.001,-.015),(.100,.020,-.008),(.075,contact,-.004))
        if getattr(rig.M,'study',None)=='Sita':
            # Abduct at the base of the thumb before closing the distal
            # joint. Leave room for the raised bead on the plate lip.
            if d>0:
                arc = ((.109,.0116,-.015),(.086,.029,-.006),(.064,.0124,-.002))
            else:
                arc = ((.109,.0083,-.015),(.086,.027,-.006),(.064,.0098,-.002))
        for i,(w,h,depth) in enumerate(arc):
            key = f'thumb_0{i+1}_{side}'
            end = f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
            rig.align(key,end,center+rotate(basis,[d*w,h,depth+front]))


def support(m):
    # Slight compression against the underside. Both palms share the same
    # movement as the dish, so keep this deformation in the bind mesh.
    from contact import apply, bind_shift, matrices
    from deformation import rotate, xyz
    pr = m.j['meshes'][0]['primitives'][0]
    a = pr['attributes']
    pos = m.arr(a['POSITION'])
    labels = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    finger = [i for i,k in enumerate(labels) if k.startswith(('index_', 'middle_', 'ring_', 'pinky_'))]
    rows = np.flatnonzero(np.isin(m.arr(a['JOINTS_0']),finger).any(axis=1))
    mat = matrices(m,pr,rows,0.)
    node = m.j['nodes'][m.flower]
    frame = np.stack([rotate(node['rotation'],e) for e in xyz],axis=1)
    point = (mat[:,:,:3]@pos[rows,:,None])[:,:,0]+mat[:,:,3]
    x,y,z = ((point-node['translation'])@frame).T
    r = np.hypot(x,z)
    if m.edition == 'SitaForest':
        ceiling = np.interp(r,[.001,.044,.066,.078,.087],[-.004,-.003,0.,.003,.013])
    else:
        ceiling = -.00343+.018*(r/.088)**2.4
    delta = np.where(r<.089,y-ceiling+.00014,0.)
    if np.max(delta)>.006:
        raise ValueError('Correct the finger pose before fitting the offering')
    push = np.where(delta<-.0008,0.,np.where(delta<.0008,(delta+.0008)**2/.0032,delta))
    apply(m,pr,rows,bind_shift(mat,-push[:,None]*frame[:,1]))
    if getattr(m,'study',None)=='Sita':
        thumb_contact(m,pr,labels,frame,np.asarray(node['translation']))


def thumb_contact(m,pr,labels,frame,center):
    """Fit the pads to the gilt inner surface without crossing the rolled lip."""
    from contact import apply, bind_shift, matrices
    a = pr['attributes']
    joints = m.arr(a['JOINTS_0'])
    weights = m.arr(a['WEIGHTS_0'])
    thumb = [i for i,k in enumerate(labels) if k.startswith('thumb_')]
    influence = (weights*np.isin(joints,thumb)).sum(1)
    rows = np.flatnonzero(influence>.01)
    mat = matrices(m,pr,rows,0.)
    skin = m.arr(a['POSITION'])[rows]
    p = (mat[:,:,:3]@skin[:,:,None])[:,:,0]+mat[:,:,3]
    x,y,z = ((p-center)@frame).T
    radius = np.hypot(x,z)
    clearance = y+.00183-.018*(radius/.088)**2.4
    pad = (1.-ramp(radius,.076,.085))*ramp(influence[rows],.08,.84)
    pad *= 1.-ramp(clearance,.003,.016)
    offset = np.zeros_like(x)
    for side in (-1,1):
        tip = (radius<.083)&(x*side>0.)&(influence[rows]>.64)
        if not tip.any():
            raise ValueError('No thumb pad above the plate')
        step = clearance[tip].min()-.00021
        if abs(step)>.0025:
            raise ValueError('Repose the thumb before fitting the pad')
        offset[x*side>0.] = step
    delta = np.minimum(offset,np.maximum(clearance-.00020,0.))*pad
    apply(m,pr,rows,bind_shift(mat,-delta[:,None]*frame[:,1]))


def offering_shadow(m):
    """Baked in tray space so the fingers keep the same soft edge at full lift."""
    from contact import matrices
    from deformation import rotate, xyz
    pr = m.j['meshes'][0]['primitives'][0]
    a = pr['attributes']
    stream = pr['extras']['stage']['COLOR_0']
    color = m.arr(stream)
    rows = np.flatnonzero(color[:,1]>0.)
    v = m.arr(a['POSITION'])[rows]
    T = matrices(m,pr,rows,0.)
    p = (T[:,:,:3]@v[:,:,None])[:,:,0]+T[:,:,3]
    node = m.j['nodes'][m.flower]
    frame = np.stack([rotate(node['rotation'],e) for e in xyz],axis=1)
    x,y,z = ((p-node['translation'])@frame).T
    radius = np.hypot(x,z)
    rim = np.hypot(radius-.087,y-.015)
    r = np.minimum(radius,.088)
    bowl = np.hypot(radius-r,y+.0026-.018*(r/.088)**2.4)
    below = 1.-ramp(y,.009,.021)
    d = np.minimum(rim,bowl)
    # COLOR.g isolates the hand chart. Blue regulates light transmission.
    density = .55*np.exp(-(d/.009)**2)+(.13+.26*below)*np.exp(-(d/.024)**2)
    color[rows,2] = 1.-density
    m.set(stream,color)
