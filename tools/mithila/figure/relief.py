"""Anatomical relief for the archer UV layout.

Sculpt in a common rest space, then store the two partial derivatives
of height in metres per UV unit. The shader combines them with gradients
of the moving world position. This keeps the crease on the inside of each
arm through twists and across the left/right texture charts.
"""
from study import (np, ART, Source, Surface, parts, body_name, original, WORK,
                   dot, unit, smooth, gauss, ellipse)
from surface import Atlas, Image
from argparse import ArgumentParser
from time import monotonic


def arms(p):
    x, y, z = p.T
    u = abs(x)
    h = y-1443.
    d = z+13.
    sign = np.sign(x)
    front = smooth(d, -23., 27.)
    outside = smooth(h, -16., 24.)
    back = 1.-front
    # The humeral head is covered by three lobes, rising to the acromion.
    # Offset the short anterior head from the lower biceps and long triceps.
    crown = gauss((u-255.)/65.)
    height = 2.68 * gauss((d+5.)/33.)*crown*outside
    height += 2.37*gauss((u-257.-.46*h)/39.)*gauss((h-8.)/45.)*front
    height -= 1.42*gauss((d-22.+.085*(u-231.))/11.)*crown*outside
    height -= 1.31*gauss((d+26.-.066*(u-253.))/9.3)*crown*outside
    height -= 1.15*gauss((u-198.-.18*h)/12.)*gauss((h-7.)/47.)*front
    # The deltoid insertion descends in a V. Keep a quiet saddle below it.
    break_at = 337.-.67*np.sqrt(4.+d*d)
    height -= 1.36*gauss((u-break_at)/16.)*outside
    height += 1.23*gauss((u-239.)/38.)*gauss((d+29.)/24.)*back
    # Two heads of the biceps and the elbow flexor passing behind them.
    upper = gauss((u-398.)/77.)
    groove = 13. - .086*(u-372.)
    height += 2.99*gauss((h-1.)/29.)*front*upper
    height += 1.48*gauss((d-9.)/19.)*gauss((u-429.)/62.)*outside
    height -= 1.76*gauss((d-groove)/8.)*upper*outside
    height += 2.46*gauss((d+28.)/25.)*gauss((u-363.)/76.)*outside
    height -= 1.48*gauss((d+16.-.19*(u-402.))/9.)*upper*outside
    height += 1.41*gauss((h+12.)/26.)*back*gauss((u-388.)/81.)
    # Elbow and the crossing axes of flexors and extensors. A diagonal
    # skin crease remains softer than the radius and the ulnar edge.
    height += 1.46*gauss((u-512.)/21.)*gauss((h+4.)/18.)*back
    height -= .47*gauss((u-508.-h*.19)/5.2)*front*gauss(h/25.)
    ext = gauss((u-566.)/68.)
    height += 1.98*gauss((d-12.+.225*(u-562.))/17.)*ext*outside
    height -= 1.23*gauss((d-3.+.19*(u-570.))/8.)*ext*outside
    height += 1.82*gauss((h+16.+.122*(u-560.))/18.)*ext*front
    height -= 1.29*gauss((h+4.+.178*(u-551.))/7.6)*ext*front
    height += .98*gauss((h-8.)/15.)*back*gauss((u-623.)/76.)
    height += .68*gauss((h+7.8-.11*(u-673.))/5.6)*gauss((u-666.)/58.)*front
    height += .56*gauss((h+6.3)/4.8)*gauss((u-685.)/61.)*back
    # The cephalic vein turns towards the deltopectoral groove. Deliberate
    # left/right deviations keep the branches from being mirror images.
    line = 6.2 + 7.9*np.sin((u-262.)*.026) + 1.9*np.sin(.088*u+sign)
    line += 15.*gauss((u-340.)/37.) + .112*(u-437.)
    trace = gauss((d-line-2.9*sign)/3.1) * outside
    trace *= smooth(u, 261., 309.) * (1.-smooth(u, 469., 502.))
    path = 12.12-13.*np.sin((u-535.)*.023)+3.*np.sin(.118*u+sign)
    vein = gauss((h-path)/2.35) * front
    vein += gauss((d-11.+8.3*np.sin(.044*u+sign))/2.71)*outside*.64
    vein *= gauss((u-597.)/67.)
    height += .33*trace + .221*vein
    gate = smooth(u, 141., 211.)*(1.-smooth(u, 673., 733.))*smooth(y,1270.,1350.)
    return gate*height


def chest(p):
    x, y, z = p.T
    u = abs(x)
    front = smooth(z, 12., 94.)
    back = 1.-smooth(z, -12., 47.)
    # The clavicle starts beside the sternum, arches outwards and dips
    # towards the shoulder. The broad plane below supports the mala.
    collar = 1470.+27.*np.sin((u-13.)*.012)-.09*u
    clavicle = gauss(((u-89.)/86.)**2)
    upper = 2.38*gauss((y-collar)/14.8)-1.09*gauss((y-collar+20.)/13.)
    upper += .54*gauss((y-collar)/6.1)
    plane = clavicle*upper
    plane -= 1.92*ellipse(u,y,0.,1474.,18.,12.)
    high = 19.+.34*(y-1491.)
    plane += 1.93*gauss((u-high)/11.)*gauss((y-1522.)/45.)
    plane -= 1.06*gauss((u-high-16.)/12.)*gauss((y-1528.)/52.)
    # Fan towards the insertion under the anterior deltoid. The edge
    # softens as it crosses the chest, leaving a narrow line at the centre.
    low = 1338.+.0014*(u-64.)**2+.074*x
    fan = gauss(((u-78.)/78.)**2)
    plane += fan*(2.71*gauss((y-low-57.)/38.)-1.63*gauss((y-low)/15.6))
    plane -= 1.56*ellipse(u,y,6.,1403.,12.,68.)
    plane += 1.05*ellipse(u,y,24.,1425.,18.,49.)
    plane += .362*gauss((y-1425.-.16*u)/10.)*fan
    # External oblique along the sidewall and the digitations above it.
    rib = smooth(y,1232.,1331.)*(1.-smooth(y,1350.,1389.))
    for offset in [1245.,1280.,1314.,1345.]:
        height = offset + .41*(u-120.) - .23*(z-117.) + .03*x
        plane += .48*gauss((y-height)/15.)*gauss((u-117.)/37.)*rib
    oblique = u-109.-.248*(y-1194.)
    plane += (1.47*gauss(oblique/22.)-.89*gauss((oblique+26.)/11.))*gauss((y-1185.)/105.)
    for level in (1124.,1195.,1258.,1311.):
        row = y-level-.04*x+.13*u
        plane += 1.86*gauss(row/28.)*gauss((u-41.)/34.)
        plane -= .70*gauss((row+29.)/12.)*gauss((u-43.)/29.)
    plane -= 1.38*ellipse(u,y,0.,1211.,10.,124.)
    # Spinous line, lumbar columns and moving shoulder blades.
    rear = -1.83*ellipse(u,y,0.,1348.,13.,152.)
    rear += 1.32*ellipse(u,y,27.,1260.,20.,157.)
    scapula = u-88.-.31*(y-1388.)
    rear += 2.34*gauss((scapula-14.)/40.)*gauss((y-1388.)/78.)
    rear -= 1.21*gauss((scapula+24.)/13.)*gauss((y-1392.)/84.)
    rear += 1.29*gauss((y-1482.+.27*(u-100.))/15.)*gauss((u-107.)/65.)
    gate = smooth(y,1019.,1099.)*(1.-smooth(y,1544.,1589.))*(1.-smooth(u,152.,222.))
    return (front*plane+back*rear)*gate


def relief(p):
    x,y,z = p.T
    dx = abs(x)-184.
    calf = (.91*gauss((dx+5.)/15.)-.72*gauss((dx+18.)/8.))*smooth(z,-68.,-23.)
    calf += 1.49*gauss((dx+21.)/29.)*(1.-smooth(z,-100.,-23.))
    calf *= gauss((y-323.)/91.)
    return arms(p)+chest(p)+calf


def derivatives(atlas, p):
    # Convert an increment along the 3D muscle surface into texture space.
    # This is continuous around each arm even at the borders of UV patches.
    a,b,c = atlas.surface.tri.T
    tex = atlas.surface.uv.astype(float)
    q = atlas.surface.p.astype(float)
    ab, ac = q[b]-q[a], q[c]-q[a]
    u, v = tex[b]-tex[a], tex[c]-tex[a]
    d = u[:,0]*v[:,1]-u[:,1]*v[:,0]
    d = np.where(abs(d)>1.e-11, d, 1.)[:,None]
    pu = (v[:,1,None]*ab-u[:,1,None]*ac)/d
    pv = (u[:,0,None]*ac-v[:,0,None]*ab)/d
    # Recover the triangle index from the vertex triplet.
    index = {tuple(t): i for i,t in enumerate(atlas.surface.tri)}
    face = np.fromiter((index[tuple(t)] for t in atlas.ids),np.int32)
    grad = np.zeros((len(p),2), dtype='f')
    for k in range(0, len(p), 65536):
        subset = slice(k,k+65536)
        ids = face[subset]
        def first(axis):
            h = .46
            direction = axis[ids]
            scale = np.linalg.norm(direction,axis=1)
            delta = h*unit(direction)
            return (relief(p[subset]+delta)-relief(p[subset]-delta))*scale/(2.*h)
        grad[subset] = np.stack([first(pu),first(pv)],axis=1)
    return grad


def bake(size=1536, output=None):
    start = monotonic()
    src = Source(original(body_name('rama')))
    geo = Surface.read(src, dict(parts(src))['Skin'])
    atlas = Atlas(geo,size)
    print('height samples',len(atlas.p),flush=True)
    p = atlas.p.astype(float)*1000.
    gradient = derivatives(atlas,p)
    gradient = .82*gradient+.18*atlas.blur(gradient, .87*size/1536.)
    print('slopes',np.percentile(abs(gradient),[50,90,95,99,99.9,100]),flush=True)
    # In physical metres. Leave room in the range for the clavicle and
    # the narrow charts on either side of the elbow. Blue encodes depth.
    image = np.zeros((len(p),3),dtype='f')
    image[:,:2] = gradient/.785
    image[:,2] = relief(p)/5.8
    rgb = atlas.raster(np.float32(np.clip(image,-1.,1.)),padding=16)
    path = output or (ART/'road-rama-complexion-normal.webp')
    Image.fromarray(np.clip(np.rint(127.*rgb+128.),0,255).astype('uint8')).save(
        path, quality=100, lossless=True, method=5)
    print(path.name, path.stat().st_size, 'bytes in', round(monotonic()-start,2), 's')


if __name__ == '__main__':
    cli = ArgumentParser()
    cli.add_argument('--size', type=int, default=1536)
    cli.add_argument('--test', action='store_true')
    args = cli.parse_args()
    bake(args.size, WORK/'muscle.webp' if args.test else None)
