"""The two archers' athletic builds, in the bind coordinates of the Mithila rig.

These fields describe separate muscle groups. The wrapping cloth, chains
and arm bands use the same continuous fit as the moving surface. Their proportions
are artistic choices for this chapter.
"""
from study import np, unit, smooth, gauss, ellipse, mix
from planes import throat


def arm(p):
    x, y, z = p.T
    u = abs(x)
    # In this bind, up points out through the lateral deltoid and positive
    # Z runs forward through the belly of the biceps. Track the elbow
    # and offset the brachioradialis to the outside of the radius.
    h = y - (1444. - 3.4*gauss((u-502.)/85.) + 3.*gauss((u-694.)/45.))
    d = z + (13. + 5.*gauss((u-309.)/70.) - 9.2*gauss((u-468.)/58.))
    shoulder = gauss((u-270.)/83.)
    upper = gauss((u-397.)/76.)
    elbow = gauss((u-507.)/43.)
    fore = gauss((u-580.)/63.)
    wrist = gauss((u-683.)/67.)
    outer = smooth(h, -20., 39.)
    anterior = smooth(d, -31., 40.)
    flex = gauss((u-414.+.206*h)/68.)
    lower = smooth(u, 450., 557.)
    # Deltoid lobes, brachialis, biceps and triceps. A small outward
    # bias at the humerus keeps the inside of the elbow free of the ribs.
    dh = h*(.135 + .213*upper + .081*shoulder + .042*elbow + .176*fore + .243*wrist)
    dh += 6.32*upper + 2.78*fore + 4.91*shoulder
    dh += outer*shoulder*(6.57 + 3.48*gauss((d+5.)/39.))
    dh += (1.-anterior)*gauss((u-347.)/53.)*outer*5.39
    dh += 2.8*gauss((u-538.-.429*d)/67.)*outer
    dh -= 2.62*outer*gauss((u-327.)/27.)*gauss((d-18.)/16.)
    dd = d*(.130 + .116*upper + .158*shoulder + .072*elbow + .172*fore + .229*wrist)
    dd += 6.21*flex*anterior - 5.11*upper*(1.-anterior)
    dd += 1.84*gauss((h-9.)/19.)*gauss((u-405.)/64.)*anterior
    dd += 4.8*shoulder*(anterior-.4)
    dd += lower*fore*(5.88*anterior-1.82)
    dd += 2.14*gauss((u-642.-h*.33)/62.)*outer
    # Do not move the contact pads of the hands. The wrist swelling
    # tapers into the heel of the palm, before the first finger joint.
    influence = smooth(u, 157., 282.)*smooth(y, 1240., 1350.)*(1.-smooth(u, 696., 763.))
    return np.stack([np.zeros_like(x), dh, dd], axis=1)*influence[:, None]


def thorax(p):
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x/23.)
    outside = smooth(u, 0., 137.) * (1.-smooth(u, 140., 266.))
    rear = 1.-smooth(z, -13., 84.)
    forward = smooth(z, 67., 146.)
    # The waist is already substantial at the girdle. The old ribs ran
    # almost vertically into the axilla. Open the rib cage and let the
    # latissimus sweep from the waist towards the back of the shoulder.
    lats = gauss((y-1338.-(u-124.)*.36)/144.)
    belly = gauss((y-1150.)/138.)
    dx = outside*(10.44*belly + (27.75 + 8.23*rear)*lats)
    dx += (1.-rear)*ellipse(u, y, 146., 1413., 87., 83.)*7.43
    dx += 4.12*ellipse(u, y, 99., 1230., 61., 129.)
    dx += 3.32*ellipse(u, y, 93., 1491., 39., 60.)
    # Extend the trapezius from the back of the neck. Emphasise both
    # raised shoulders, without tying the collarbones to the head bone.
    dy = (12.1 + 2.4*rear)*ellipse(u, y, 122., 1528., 94., 103.)
    dy += 12.21*ellipse(u, y, 201., 1491., 84., 81.)
    dy += 3.8*ellipse(u, y, 118., 1293., 60., 137.)
    dy += 2.47*gauss((y-1506.+.17*u)/19.)*gauss((u-104.)/81.)
    front = 6.01*belly + 8.47*lats
    # Pectoral fan. A broad upper origin flows into the deltoid. Keep
    # the middle and low edge legible in the overhead light.
    base = 1350. + .00139*(u-65.)**2
    pec = gauss((u-78.)/80.)*gauss((y-1419.-.14*(u-68.))/80.)
    front += 13.18*pec*smooth(y-base, -31., 47.)
    front += 4.21*gauss((y-1490.-.074*u)/13.)*gauss((u-101.)/89.)
    front += 5.83*ellipse(u, y, 73., 1468., 72., 58.)
    front += 6.68*ellipse(u, y, 141., 1427., 41., 48.)
    front -= 5.09*ellipse(u, y, 0., 1419., 12., 101.)
    front -= 3.4*gauss((y-base+12.)/14.)*gauss((u-75.)/74.)
    # The abdominal wall has shallow paired planes with softer lateral
    # obliques. Avoid an etched grid in the breathing poses.
    wall = gauss((u-42.)/37.)
    for level, rise in [(1129., 2.8), (1201., 4.1), (1265., 4.8), (1323., 4.1)]:
        front += rise * wall * gauss((y-level-.09*u-.032*x)/32.)
    front -= 2.98*ellipse(u, y, 0., 1224., 13., 152.)
    front += 6.3*gauss((u-99.+.153*(y-1200.))/37.)*gauss((y-1210.)/132.)
    # Depth under the scapula, the long back muscles and the trap ridge.
    back = 22.7*lats + 11.72*belly + 5.3*gauss((y-1460.)/115.)
    back += 10.76*ellipse(u, y, 103., 1415., 62., 83.)
    back += 4.81*ellipse(u, y, 39., 1245., 26., 184.)
    back -= 4.34*ellipse(u, y, 0., 1342., 22., 185.)
    dz = (front*forward - back*rear)*(1.-smooth(u, 145., 281.))
    dz -= 6.95*gauss((y-1363.)/72.)*gauss((u-38.)/78.)*forward
    dz += 4.11*ellipse(u, y, 113., 1285., 59., 83.)*forward
    dz += 6.71*ellipse(u, y, 196., 1429., 63., 64.)*smooth(z, 24., 69.)
    gate = smooth(y, 917., 1074.) * (1.-smooth(y, 1547., 1596.))
    return np.stack([side*dx, dy, dz], axis=1)*gate[:, None]


def legs(p):
    x, y, z = p.T
    u = abs(x)
    # Gastrocnemius: higher lateral head and longer medial belly.
    # Through the cloth, add volume over knee and thigh while retaining
    # the negative space between the two hems and the old shoe contact.
    core = u - (185. - .044*(y-286.))
    deep = z + 54. - .072*(y-233.)
    inner = 1.-smooth(core, -18., 18.)
    belly = gauss((y-382.+39.*inner)/106.)
    soleus = gauss((y-268.)/79.)
    lateral = (.108 + .159*belly + .097*soleus)*core
    lateral += (1.-inner)*2.06*soleus - 2.48*inner*belly
    depth = (.095 + .15*belly + .046*soleus)*deep
    depth -= (1.-smooth(deep, -42., 3.))*4.43*belly
    depth += 2.18*gauss((core-5.)/13.)*smooth(deep, 3., 39.)*soleus
    calf = smooth(y, 123., 211.)*(1.-smooth(y, 401., 536.))*smooth(u, 10., 117.)
    thigh = gauss((y-720.)/225.) * smooth(y, 415., 590.)*(1.-smooth(y, 851., 1011.))
    lateral = lateral*calf + 12.1*thigh*smooth(u, 96., 268.)
    depth = depth*calf + 8.4*thigh*np.tanh((z+11.)/87.)
    return np.stack([np.sign(x)*lateral, np.zeros_like(x), depth], 1)


def physique(p, role):
    local = p-[0., 1640., -10.]
    if role not in ('rama', 'lakshmana'):
        from court_forms import form
        return p + throat(local, role) + form(p, role, thorax, arm, legs)
    if role == 'lakshmana':
        # Similar shoulders and a strong drawing forearm. The rib cage is
        # more tapered and the upper arms and calves a little less heavy.
        x,y,z = p.T
        shoulder = gauss((abs(x)-266.)/77.)
        bow_arm = gauss((abs(x)-587.)/79.)
        volume = (.863+.074*shoulder+.102*bow_arm)[:,None]
        sternum = gauss((y-1411.)/97.)
        depth = .854+.095*sternum
        ribs = thorax(p)*np.stack([.855+.059*sternum,.837+.067*sternum,depth],1)
        return p+throat(local,role)+ribs+volume*arm(p)+.793*legs(p)
    return p + throat(local, role) + thorax(p) + arm(p) + legs(p)
