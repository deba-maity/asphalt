"""Contour work on the live cast portrait meshes.

The same smooth map is evaluated on the open mouth, blink, thought, brow
and gaze poses. This retains the individual convergence of the two lips
and the fit of the eyelid to the cornea. The lower edge is shared with
the body and must use the identical map on both meshes.
"""
from study import (ART, PIVOT, Source, Surface, original, head_name, body_name, wardrobe,
                   copy_scene, reader, save, warp, gauss, ellipse, mix, dot, unit, np,
                   smooth, parts, shape_quality, prefix, WORK)
from portrait import expression_delta
from drape_scan import connected
from scipy.spatial import cKDTree
from argparse import ArgumentParser
from functools import partial
import court_forms


def throat(points, role):
    """Local head coordinates, also used on the upper body and the beads."""
    x, y, z = points.T
    u = abs(x)
    sign = np.tanh(x / 13.)
    scale = {'rama': .78, 'lakshmana': .712, 'sita': .916, 'malini': .904,
             'janaka': .716, 'dasharatha': .928, 'vishvamitra': .714, 'ketu': .753}[role]
    inside = (1.-smooth(u, 64., 116.)) * (1.-smooth(abs(z), 68., 115.))
    height = smooth(y, -173., -95.) * (1.-smooth(y, -31., 17.))
    # From under the ear down to the inner end of the clavicle.
    track = 23. + .328*(y+92.)
    tendon = gauss((u-track)/12.) * smooth(z, -4., 36.)
    dx = .194*x + 1.23*sign*tendon
    dz = .126*(z+8.) + 2.72*tendon
    dz += 1.58*gauss(x/11.)*gauss((y+55.)/15.)*smooth(z, 12., 39.)
    dy = -1.37*gauss(x/24.)*gauss((z-41.)/38.)
    if role in ('sita', 'malini'):
        # Round the join between the atlas and the nape, including the
        # edge ring shared with the costume. Preserve the angular tendons
        # on the front and fill out the hollow behind the larynx.
        side=1.-smooth(z,4.,31.)
        crest=gauss((y+21.)/15.)*side
        hollow=gauss((y+57.)/19.)*side
        dx+=x*(-.077*crest+.027*hollow)
        dz+=(7.99*crest-6.21*hollow)*(1.-smooth(z,-34.,-9.))
    return np.stack([dx, dy, dz], 1) * (inside*height*scale)[:, None]


def rama(p):
    x, y, z = p.T
    u = abs(x)
    sign = np.tanh(x / 12.)
    cheek = smooth(z, 15., 57.)
    front = smooth(z, 57., 97.)

    def patch(cx, cy, rx, ry):
        return ellipse(u, y, cx, cy, rx, ry)

    # Soften the angle of the mandible behind the mouth. Let the underside
    # turn into a rounded chin rather than continuing a straight diagonal.
    corner = patch(55., 13., 18., 21.) * smooth(z, 11., 38.)
    line = patch(46., 6., 19., 21.) * smooth(z, 36., 70.)
    tip = patch(7., -6., 23., 15.) * smooth(z, 71., 101.)
    jaw = patch(26., 3., 14., 15.) * smooth(z, 54., 87.)
    cheek_pad = patch(43., 43., 23., 26.) * cheek
    apple = patch(37., 66., 21., 14.) * smooth(z, 51., 88.)
    dx = -4.31*corner - 1.92*line + 1.94*jaw + .61*tip
    dy = 2.67*corner + 1.08*line - 1.18*jaw + 1.1*tip
    dz = -.78*line + 1.88*jaw + 2.74*tip
    dx += 1.99*cheek_pad + 1.24*apple
    dy += .61*apple - 1.27*cheek_pad
    dz += 3.16*cheek_pad + 1.98*apple
    # Philtrum, alae and a small change of angle between bridge and tip.
    # Keep the lip corners mobile and both dental arches inside the mouth.
    alar = patch(14., 48., 8., 8.)*front
    nose = patch(3., 48., 10., 11.) * smooth(z, 110., 132.)
    ridge = patch(0., 73., 11., 21.) * smooth(z, 105., 124.)
    oral = patch(7., 25., 26., 11.)*front
    dx += -.82*alar + .45*nose + .59*oral
    dy += .87*alar + 1.46*nose + .42*oral
    dz += .97*alar - 1.92*nose - .72*ridge + .58*oral
    # Gentle arc up to the outer brow. Leave a rigid zone around each eye.
    brow = patch(31., 108., 29., 10.)*front
    dx += .51*brow
    dy += (1.43-.035*(u-31.))*brow
    dz += .87*brow
    lid = gauss(((u-31.)/21.)**2)*gauss(((y-89.)/11.)**2)*smooth(z, 60., 90.)
    area = (1.-smooth(u, 60., 71.)) * (1.-lid)
    area *= smooth(y, -31., -13.) * (1.-smooth(y, 121., 143.))
    return np.stack([sign*dx, dy, dz], 1) * area[:, None]



def lakshmana(p):
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x/14.)
    front = smooth(z, 44., 95.)
    cheek = smooth(z, 14., 55.)

    def patch(a,b,c,d):
        return ellipse(u,y,a,b,c,d)

    # Turn the sharp rear corner in and up while bringing the chin
    # forward. The upper cheeks are fuller and the jaw has a long arc.
    angle = patch(55.,12.,18.5,21.) * smooth(z,6.,36.)
    line = patch(44.,6.,19.,18.) * smooth(z,26.,61.)
    chin = patch(7.,-2.,25.,14.) * smooth(z,61.,98.)
    jaw = patch(26.,4.,14.,15.) * smooth(z,51.,81.)
    low = patch(40.,38.,23.,29.) * cheek
    high = patch(37.,64.,23.,16.) * smooth(z,46.,86.)
    dx = -5.86*angle - 2.34*line + 1.69*jaw + 1.26*chin
    dy = 4.76*angle + 1.08*line - 1.06*jaw + .49*chin
    dz = -1.17*angle + 2.51*jaw + 3.44*chin
    dx += 2.73*low+1.81*high
    dy += .56*high-1.43*low
    dz += 3.06*low+3.45*high
    # Carry the cheek down around the mouth. Let it turn back into the
    # neck gradually, keeping the strip against the lower lip mobile.
    sweep = patch(34.,17.,20.,22.) * smooth(z,40.,81.)
    plane = patch(52.,34.,12.,21.) * smooth(z,13.,55.)
    sub = patch(26.,-1.5,19.,10.) * smooth(z,39.,76.)
    dx += 4.13*sweep-.34*plane+1.54*sub
    dy += -.96*sweep+1.51*sub+.42*plane
    dz += 4.39*sweep+.43*plane+.71*sub
    roundness = patch(43.,23.,21.,23.)*smooth(z,21.,56.)
    dx += 1.55*roundness
    dy += .66*roundness
    dz += 1.23*roundness
    # Preserve the younger brother's high forehead and level brow, with
    # a slightly raised left eyebrow and a softer nasal tip.
    brow = patch(32.,111.,28.,10.)*front
    bridge = patch(5.,73.,10.,24.)*smooth(z,95.,119.)
    tip = patch(4.,50.,11.,10.)*smooth(z,105.,125.)
    rim = patch(15.,47.,9.,9.)*front
    lip = patch(8.,24.,25.,11.)*front
    dx += .4*brow-.46*rim+.18*lip+.53*tip
    dy += (.78*side-.33)*brow+1.7*tip+.84*rim+(.68+.48*side)*lip
    dy += 1.76*patch(25.,25.,13.,11.)*front
    dz += .51*brow-2.61*tip-.82*bridge+1.22*rim+1.38*lip
    orbit = np.sqrt(((u-31.)/22.)**2+((y-91.)/10.6)**2)
    lid = (1.-smooth(orbit,.752,1.46))*smooth(z,57.,84.)
    area = (1.-smooth(u,59.,72.))*(1.-lid)
    area *= smooth(y,-31.,-13.)*(1.-smooth(y,122.,143.))
    return np.stack([side*dx,dy,dz],1)*area[:,None]


def sita(p):
    x,y,z=p.T
    u=abs(x)
    side=np.tanh(x/11.)
    def patch(a,b,c,d):
        return ellipse(u,y,a,b,c,d)

    # Long, continuous turn under the cheek, with a soft pad on either
    # side of the mouth. Preserve the asymmetry of her original smile.
    front=smooth(z,49.,85.)
    jaw=patch(46.,17.,19.,16.)*smooth(z,11.,34.)
    lower=patch(34.,24.,18.,23.)*smooth(z,30.,63.)
    cheek=patch(43.,44.,22.,22.)*smooth(z,23.,47.)
    apple=patch(36.,61.,20.,17.)*smooth(z,44.,74.)
    chin=patch(9.,2.,19.,14.)*smooth(z,51.,87.)
    turn=patch(23.,7.,16.,15.)*smooth(z,55.,83.)
    dx=-3.27*jaw+5.84*lower+3.72*cheek+2.49*apple+1.85*turn+.91*chin
    dy=3.21*jaw-.72*lower-1.05*cheek+.43*apple-.62*turn+1.21*chin
    dz=-1.04*jaw+3.82*lower+3.06*cheek+3.73*apple+1.24*chin+1.29*turn
    # Mid-face and alar curve. Avoid changing the expression seam
    # between the lips or the round shape of the eyeballs.
    ridge=patch(.0,69.,11.,20.)*smooth(z,97.,111.)
    tip=patch(4.,48.,11.,12.)*smooth(z,95.,117.)
    rim=patch(12.,46.,7.4,7.8)*front
    mouth=patch(6.,25.,21.,12.)*front
    smile=patch(19.,25.,14.,11.)*front
    dx+=.56*rim+.21*tip-.26*smile
    dy+=.71*tip+.94*rim+(2.39+.36*side)*smile
    dz+=1.37*mouth+.36*smile-1.24*tip-1.01*ridge+.56*rim
    # Sweep the brow up towards the outer third. Keep its two roots
    # clear of the bindi and leave the hair part and circlet in place.
    arch=patch(35.,102.,19.,9.)*front
    dy+=1.37*arch-.53*front*patch(15.,101.,8.,8.)
    dz+=.68*arch
    # Keep the narrow rim beside the nose on a single moving plane.
    fold=np.sqrt(((u-14.)/4.6)**2+((y-51.)/5.3)**2)
    anchor=(1.-smooth(fold,.52,1.91))*smooth(z,79.,94.)*(1.-smooth(z,103.,112.))
    dx+=anchor*(.978/np.maximum(.69,np.abs(side))-dx)
    dy+=anchor*(.43-dy)
    dz+=anchor*(1.68-dz)
    socket=np.sqrt(((u-28.4)/21.)**2+((y-82.8)/10.)**2)
    lid=(1.-smooth(socket,.804,1.56))*smooth(z,55.,78.)
    area=(1.-smooth(u,52.,67.))*(1.-lid)
    area*=smooth(y,-19.,-5.)*(1.-smooth(y,107.,123.))
    change=np.stack([side*dx,dy,dz],1)*area[:,None]
    # Turn the bottom of the ear into the jaw and nape. Retain the
    # pierced lobes and the shared ring where the portrait meets the neck.
    patch_side=smooth(y,-19.,-7.)*(1.-smooth(y,3.,22.))
    nape=smooth(u,24.,55.)*patch_side*(1.-smooth(z,8.,34.))
    nape*=smooth(z,-65.,-27.)
    more=1.-.17*side
    change[:,0]-=x*.229*more*nape
    change[:,1]+=2.9*nape
    change[:,2]-=1.22*nape
    # Set each ear closer to the swept hair. Keep the lower edge
    # round behind the pierced studs. Both bells follow their sockets.
    shell=smooth(u,43.,77.)*(1.-smooth(z,30.,54.))*smooth(z,-39.,4.)
    shell*=smooth(y,-4.,16.)*(1.-smooth(y,58.,86.))
    edge=gauss((y-20.)/13.)
    change[:,0]-=side*(5.42+1.18*edge+.91*smooth(y,39.,53.))*shell
    change[:,1]+=2.73*edge*shell
    change[:,2]-=.99*shell
    return change


FEATURES = {'rama': rama, 'lakshmana': lakshmana, 'sita': sita, 'malini': court_forms.malini}
FEATURES.update({role: partial(court_forms.portrait, role=role) for role in court_forms.FEATURES})


def sculpt(role, p):
    out = p + throat(p, role)
    if role in FEATURES:
        out += FEATURES[role](p)
    return out


def author(role, target):
    src = Source(original(head_name(role)))
    b = copy_scene(src)
    pr = next(parts(reader(b)))[1]
    geo = Surface.read(src, pr)

    # Keep the teeth, tongue and corneas rigid. The oral lining meets
    # the outside at a UV seam. Match the contour at the lip margin.
    islands = connected(geo)
    shell = islands == np.bincount(islands).argmax()
    if role in court_forms.FEATURES:
        # The men with beards have a separate neck strip at the UV seam.
        shell |= np.isin(islands, np.unique(islands[geo.p[:, 1] < -.033]))
    inner = (~shell) & (geo.p[:, 1] < .061) & (abs(geo.p[:, 0]) < .042)
    enamel = geo.uv[:, 0] < -.9
    iris = (abs(geo.uv[:, 0]-.26355) < .05641) & (abs(geo.uv[:, 1]-.9324) < .05753)
    nearest, _ = cKDTree(geo.p[shell]).query(geo.p)
    shell_weight = np.where(inner, 1.-smooth(nearest, .001, .008), 1.)
    shell_weight[enamel | iris] = 0.

    def deform(p, n):
        fitted, lit = warp(lambda mm: sculpt(role, mm), p, n)
        return mix(p, fitted, shell_weight), unit(mix(n, lit, shell_weight))

    rest, normal = deform(geo.p, geo.n)
    # Snap the interface to a shared, single-precision copy. It has 23
    # vertices per actor, including UV copies on the hair side.
    body = Source(original(body_name(wardrobe(role)[0])))
    skin = Surface.read(body, dict(parts(body))['Skin'])
    d, pair = cKDTree(skin.p).query(geo.p + PIVOT)
    boundary = d < .00001
    assert boundary.sum() == 23
    collar = rest[boundary] - geo.p[boundary]
    if np.max(abs(collar-throat(geo.p[boundary]*1e3, role)*.001)) > 1.e-7:
        raise ValueError('Face edits intruded on neck seam')
    np.savez(WORK/(role+'-interface.npz'), ids=pair[boundary], p=rest[boundary]+PIVOT,
             before=geo.p[boundary]+PIVOT, n=normal[boundary])
    pr['attributes']['POSITION'] = b.array(rest)
    pr['attributes']['NORMAL'] = b.array(normal)
    keys = b.doc['meshes'][0]['extras']['targetNames']
    assert len(keys) == 28
    neutral = shape_quality(rest, normal, geo.tri)
    base = shape_quality(geo.p, geo.n, geo.tri)
    print(role, 'vertices', len(rest), 'max shift, mm', np.linalg.norm(rest-geo.p, axis=1).max()*1e3,
          'neutral new inversions', ((neutral < 0.) & (base > 0.)).sum())
    for key, pose in zip(keys, pr['targets']):
        dp = expression_delta(src, pose['POSITION'])
        dn = expression_delta(src, pose['NORMAL'])
        shaped, lit = deform(geo.p+dp, geo.n+dn)
        delta = shaped - rest
        delta[boundary] = 0.
        bend = lit - normal
        bend[boundary] = 0.
        pose['POSITION'] = b.array(delta)
        pose['NORMAL'] = b.array(bend)
        if np.linalg.norm(delta, axis=1).max() > .085:
            raise ValueError(key)
    save(b, target)


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('role', choices=FEATURES)
    parser.add_argument('--test', action='store_true')
    args = parser.parse_args()
    author(args.role, (WORK if args.test else ART) / head_name(args.role))
