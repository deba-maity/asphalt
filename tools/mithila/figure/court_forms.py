"""Distinct rest forms for the court, the travellers and the players.

The continuous fits here apply to their costumes and shoulder straps too.
The instruments, the wrist action and the staff each have independent
rigs. Their contact points at the fingers need to stay in place.
"""
from study import np, smooth, ellipse, gauss


# Shoulder, upper arm, forearm, wrist, upper ribs, depth, waist, leg.
# Values are sculpt influences, measured against the archers' rest shape.
FORMS = {
    'vishvamitra': (.76, .831, .893, .86, .81, .83, .85, .591),
    'janaka':      (.724, .689, .874, .84, .716, .827, .398, .722),
    'dasharatha':  (1.01, .952, .961, .97, .993, 1.04, .574, .94),
    'ketu':        (.818, .755, .958, .934, .846, .846, .829, .782)
}


def form(p, role, thorax, arm, legs):
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x/38.)
    deltoid, upper, forearm, bracelet, ribs, depth, waist, calf = FORMS[role]
    reach = deltoid + (upper-deltoid)*smooth(u, 275., 359.)
    reach += (forearm-upper)*smooth(u, 433., 530.)
    reach += (bracelet-forearm)*smooth(u, 608., 682.)
    breadth = waist+(ribs-waist)*smooth(y, 1123., 1332.)
    chest = thorax(p)
    chest[:,0] *= breadth
    chest[:,1] *= .5*(breadth+deltoid)
    chest[:,2] *= waist+(depth-waist)*smooth(y, 1088., 1328.)
    ventral = smooth(z, 8., 87.)
    dorsal = 1.-smooth(z, -77., -19.)
    stomach = gauss((y-1187.)/176.)*(1.-smooth(u, 83., 198.))
    loin = ellipse(u, y, 111., 1180., 68., 149.)*side
    shoulders = ellipse(u, y, 128., 1462., 88., 72.)
    alteration = np.zeros_like(chest)
    if role == 'dasharatha':
        # More body through the lower back, a thick neck and a deeper
        # shoulder girdle. He still carries himself like a charioteer.
        alteration[:,0] = 4.72*loin+side*2.37*shoulders
        alteration[:,1] = 4.91*shoulders
        alteration[:,2] = (10.1*ventral-4.2*dorsal)*stomach-7.34*dorsal*shoulders
    elif role == 'janaka':
        # A softer abdominal wall flowing into the double court sash.
        alteration[:,0] = 2.57*loin
        alteration[:,2] = (11.72*ventral-2.1*dorsal)*stomach
        alteration[:,2] += 2.95*ventral*ellipse(u, y, 72., 1332., 78., 49.)
    elif role == 'vishvamitra':
        # Less bulk at the waist and trap, still a capable walker. Bring
        # out the planes along the spine and under his resting staff arm.
        alteration[:,2] = -5.37*dorsal*ellipse(u, y, 48., 1317., 26., 211.)
        alteration[:,1] = -3.9*shoulders
        alteration[:,0] = -1.6*loin
    elif role == 'ketu':
        # A long, rounded brachioradialis under the drum strap. It dies
        # away before the cuff so that the palm strike stays accurate.
        radius = gauss((u-581.)/57.)*smooth(y, 1396., 1461.)
        chest[:,1] += 2.97*radius
        chest[:,2] += 2.29*radius*np.tanh((z+14.)/19.)
        alteration[:,2] = -5.83*dorsal*shoulders
    gate = smooth(y, 950., 1091.)*(1.-smooth(y, 1503., 1571.))
    return chest + alteration*gate[:,None] + arm(p)*reach[:,None] + calf*legs(p)



# Jaw turn, chin width, pad at the corner of the mouth, cheek, tip,
# brow lift, forward chin. The location and curve of the beard root
# are re-evaluated on this new surface for each of the four men.
FEATURES = {
    'vishvamitra': (-3.03, 1.32, 4.01, 3.22, -.49, 1.9, 2.36),
    'janaka':      (-3.95,  .87, 4.79, 4.32, -1.6, 2.2, 1.36),
    'dasharatha':  (-2.91, 1.98, 4.13, 4.71,  .68, 1.4, 1.87),
    'ketu':        (-5.41, -.75, 3.51, 3.39, -1.8, 2.1, -.63)
}


def portrait(p, role):
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x/11.)
    def patch(a,b,c,d):
        return ellipse(u,y,a,b,c,d)
    turn, width, weight, flesh, tip, height, thrust = FEATURES[role]
    forward = smooth(z, 57., 89.)
    # Keep the angle of the jaw lower than the hollow under the lobe.
    # Bring the mandible forward on the way to the chin pad.
    corner = patch(48., 17., 21., 17.)*smooth(z, 6., 34.)
    chin = patch(14., 6., 24., 16.)*forward
    under = patch(35., 12., 19., 17.)*smooth(z, 51., 85.)
    mouth = patch(34., 31., 18., 22.)*smooth(z, 45., 85.)
    cheek = patch(48., 52., 19., 27.)*smooth(z, 26., 63.)
    apple = patch(36., 65., 23., 15.)*smooth(z, 65., 92.)
    temple = patch(58., 76., 11., 29.)*smooth(z, 18., 63.)
    dx = turn*corner+width*chin-.76*under
    dx += .65*weight*mouth+flesh*cheek+.63*flesh*apple+.98*temple
    dy = 4.31*corner-.73*under-1.24*mouth-.72*cheek+.81*apple
    dz = -1.11*corner+thrust*chin+1.34*under+weight*mouth
    dz += .94*flesh*cheek+flesh*apple+.57*temple
    # Follow the tip of the nose and the brow pad. Avoid sharp breaks
    # at the nostril rim and leave the eyeball and lash bases in place.
    bridge = patch(5., 62., 12., 21.)*smooth(z, 99., 113.)
    ridge = patch(35., 112., 24., 12.)*forward
    frown = patch(14., 108., 13., 9.)*forward
    dz += tip*bridge+1.09*ridge+.57*frown
    dy += height*ridge-.62*frown+.65*bridge
    if role == 'janaka':
        dy += 1.42*patch(21., 28., 13., 13.)*forward
        dz += 1.13*patch(24., 31., 18., 12.)*forward
    elif role == 'vishvamitra':
        dy += .47*chin-.67*cheek
        dz += .92*patch(0., 89., 14., 36.)*forward
    elif role == 'dasharatha':
        dx += 1.73*under
        dz += 1.21*frown+1.81*patch(55., 38., 17., 21.)*smooth(z, 14., 44.)
    elif role == 'ketu':
        dy += 1.09*chin+(1.59+.39*side)*mouth
        dz += .7*patch(14., 32., 13., 13.)*forward
    # The fine fold alongside the nostril changes direction over one
    # millimetre. Move it as a unit to retain its original inward turn.
    if role == 'ketu':
        distance = np.hypot((u-19.4)/4.54, (y-58.)/6.67)
        weight = (1.-smooth(distance,.73,1.74))*smooth(z,87.,99.)
        dx += weight*(.751/np.maximum(.65,abs(side))-dx)
        dy += weight*(.36-dy)
        dz += weight*(1.13-dz)
    socket = np.hypot((u-31.)/21.3, (y-91.)/10.8)
    lid = (1.-smooth(socket,.91,1.58))*smooth(z,49.,79.)
    area = smooth(y,-19.,-5.)*(1.-smooth(y,110.,128.))
    area *= (1.-smooth(u,54.,69.))*(1.-lid)
    return np.stack([dx*side,dy,dz],1)*area[:,None]


def malini(p):
    x,y,z = p.T
    u = abs(x)
    side = np.tanh(x/10.)
    def patch(a,b,c,d):
        return ellipse(u,y,a,b,c,d)
    forward = smooth(z,62.,89.)
    # The piper has a higher cheek, a short chin and a more level mouth.
    # The middle of the lower lip must retain its seat against the flute.
    jaw = patch(48.,18.,17.,22.)*smooth(z,5.,35.)
    angle = patch(37.,17.,18.,17.)*smooth(z,30.,66.)
    pad = patch(16.,6.,17.,15.)*forward
    cheek = patch(41.,48.,21.,24.)*smooth(z,26.,63.)
    mid = patch(36.,28.,14.,18.)*smooth(z,57.,79.)
    apple = patch(35.,61.,20.,17.)*smooth(z,40.,78.)
    smile = patch(19.,25.,13.,12.)*forward
    dx = -4.72*jaw+1.13*angle+1.91*pad+2.26*cheek+2.7*mid+1.94*apple
    dy = 3.76*jaw-.51*angle+.94*pad-.89*cheek+.69*apple
    dy += (1.92-.74*side)*smile
    dz = -.77*jaw+1.41*angle+1.32*pad+3.41*cheek+3.94*mid+3.64*apple
    nose = patch(4.,47.,11.,15.)*smooth(z,91.,113.)
    brow = patch(38.,102.,16.,10.)*forward
    # Lower the peak over the outer eye and raise the inner root.
    # Her light conversational expression used to look like a frown.
    ridge = patch(17.,99.,13.,13.)*forward
    end = patch(46.,107.,10.,14.)*smooth(z,45.,78.)
    dy += 1.27*brow+.86*nose+4.3*ridge-6.33*end
    dz += .59*brow-2.77*nose+.68*ridge-1.07*end
    dy += 1.57*smile+.73*pad
    dx += 1.47*mid+.73*cheek
    dz += 1.12*mid+.72*apple
    distance = np.hypot((u-15.)/4.34, (y-50.)/5.94)
    weight = (1.-smooth(distance,.83,1.91))*smooth(z,81.,95.)*(1.-smooth(z,104.,111.))
    dx += weight*(.74/np.maximum(.65,abs(side))-dx)
    dy += weight*(.41-dy)
    dz += weight*(.83-dz)
    socket = np.hypot((u-29.)/20.7,(y-82.8)/10.4)
    lid = (1.-smooth(socket,.84,1.53))*smooth(z,53.,76.)
    area = (1.-smooth(u,52.,67.))*(1.-lid)
    area *= smooth(y,-19.,-5.)*(1.-smooth(y,110.,132.))
    change = np.stack([side*dx,dy,dz],1)*area[:,None]
    nape = smooth(u,24.,55.)*smooth(y,-19.,-7.)*(1.-smooth(y,3.,22.))
    nape *= (1.-smooth(z,8.,34.))*smooth(z,-65.,-27.)
    change[:,0] -= x*.212*nape
    change[:,1] += 2.74*nape
    return change
