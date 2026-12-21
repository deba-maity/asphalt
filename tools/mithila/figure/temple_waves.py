"""Shape Sita's hair around the fitted portrait and cut both sleeves.

Start from the two existing bodies in ae03f63. Run court_gold first and
use the resulting two GLBs as this script's input. Distances in mm.
"""
from pathlib import Path
from scipy.spatial import cKDTree
import sys

from scipy.ndimage import gaussian_filter1d, map_coordinates
from scipy.interpolate import CubicSpline
from study import (np, ART, dot, PIVOT, Surface, Source, copy_scene, parts, reader, save,
                   smooth, gauss, gradient, normals, shape_quality, warp, unit)
from surface import Tracer
from drape_scan import connected
from drape_balance import retain_seams
from sita_dress import Layer, lock
from court_gold import strip
from sita_cuffs import fit


def set_roots(hair, groups, face):
    """Seat each fine ribbon in the actual portrait, independent of the cap."""
    chart, positions, normal = face.uv, face.p*1000., face.n
    skin = ((chart[:,0]>.22) & (chart[:,0]<.78) & (chart[:,1]<.52)
            & (positions[:,1]>3.) & (positions[:,2]>0.))
    root = np.flatnonzero(np.bincount(groups)[groups]==14).reshape(-1,7,2)
    assert len(root)==258
    pts = hair.data['POSITION'][0]
    centre = (pts[root].mean(axis=2)-PIVOT)*1000.
    distance, index = cKDTree(positions[skin]).query(centre[:,0],k=6)
    w = np.exp(-(distance/6.5)**2)
    w /= w.sum(1,keepdims=True)
    surface = normal[skin][index]
    outward = unit((surface*w[...,None]).sum(1))
    depth = (w*dot(surface,centre[:,0,None,:]-positions[skin][index])).sum(1)
    # Preserve a gradual transition over the temple. A floating ribbon
    # leaves a small gap in profile, a buried one gives a painted edge.
    anchor = np.clip(-depth-.23,-3.72,2.12)
    fall = np.array([1.,.886,.684,.406,.151,.038,0.])
    across = (pts[root[:,:,1]]-pts[root[:,:,0]])*.5
    x,y,z = centre[:,0].T
    drift = np.cos(x*.42+z*.19)+.52*np.sin(y*.779-z*.125)
    axis = unit(np.cross(outward,unit(centre[:,-1]-centre[:,0])))
    roll = np.array([0.,.21,.59,.83,.75,.34,0.])
    roll = axis[:,None,:]*(drift[:,None,None]*roll[None,:,None])*.24
    cue = (outward*anchor[:,None])[:,None,:]*fall[None,:,None]+roll
    centre = PIVOT+.001*(centre+cue)
    pts[root[:,:,0]]=centre-across
    pts[root[:,:,1]]=centre+across
    tint=hair.data['COLOR_0'][0]
    grade = np.array([.791,.636,.42,.266,.163,.066,.012])
    tint[root,0] = np.clip(1.+.152*drift[:,None,None],.79,1.2)*grade[None,:,None]


def crown(hair, g, groups, bride):
    """Fit the crown to the parting, keeping the plait and veil attachments."""
    def sweep(point):
        x, y, z = point.T
        a = abs(x)
        side = np.tanh(x/13.)
        # A broad, uneven wave travels from the centre part to the
        # tucked ends. Diminish the rolls before they reach the ears.
        top = smooth(y, 76., 122.)*(1.-smooth(-z, 36., 87.))
        bank = smooth(a, 48., 86.)
        lift = smooth(y, 140., 189.) * (1.-smooth(a, 25., 81.))
        front = smooth(z, -2., 76.)*smooth(y, 89., 144.)
        curl = np.sin(.13*a-.117*z+.061*y+.79*side)
        ripple = np.cos(.094*a+.128*z+.064*y+.48*side)
        # The covered style sits closer to the scalp beneath the veil.
        volume = (.21 if bride else 1.)
        dx = side*(-.86+.92*curl)*bank*top
        dx += 2.85*side*bank*gauss((y-122.)/24.)*smooth(z,0.,53.)
        dx += 1.13*side*front*gauss((a-31.)/19.)*ripple
        dy = (5.6+1.42*side+.73*curl)*lift
        dy += (1.88*curl+.74*ripple)*front*smooth(a, 3., 28.)
        dy += (2.96+.51*side)*gauss((a-34.)/18.)*gauss((y-147.)/20.)*front
        dz = front*(1.71+1.19*curl-.42*ripple)
        dz += 2.56*lift*smooth(z, 22., 74.)
        # Cut a visible centre part. Each half emerges at a shallow
        # angle instead of climbing straight up from the scalp.
        dz += gauss(a/8.)*smooth(z, 18., 70.)*smooth(y, 140., 160.)*4.3
        dy += 4.52*gauss(a/11.)*smooth(y,174.,200.)
        return point+volume*np.column_stack((dx,dy,dz))

    scalp = (groups < 28) | (np.bincount(groups)[groups] == 14)
    mm = (g.p[scalp].astype(float)-PIVOT)*1000.
    change = gradient(sweep, mm)
    if np.linalg.det(change).min() < .18:
        raise ValueError('Fold in the crown')
    g.p[scalp] = PIVOT+.001*sweep(mm)
    g.n[scalp] = normals(change, g.n[scalp])
    hair.data['POSITION'][0][scalp] = g.p[scalp]
    hair.data['NORMAL'][0][scalp] = g.n[scalp]
    tangent = hair.data['TANGENT'][0]
    tangent[scalp,:3] = unit((change@tangent[scalp,:3,None]).squeeze(-1))
    if not bride:
        # The parting carries a narrow strip of scalp in the blue
        # channel. It fades as the two swept sections overlap.
        for island in (0,14):
            edge = np.flatnonzero(groups==island).reshape(32,51)[:17,0]
            tone = hair.data['COLOR_0'][0]
            tone[edge,1] = 1.-smooth(np.arange(len(edge)), 10., 16.)
            tone[edge,2] = .5


def front_waves(hair, head, tracer, side, bride):
    """Sweep a few broken clumps across the forehead and over the temples.

    Keep the short flyaways registered to both the fitted scalp and the
    face. Sample the actual front surface so that both ends taper into
    the moving head, without relying on the silhouettes in a still.
    """
    def place(controls, width, reach, rise, spread, seed, sides):
        t = np.linspace(0., 1., 35)
        points = CubicSpline(np.linspace(0.,1.,len(controls)), controls,
                             bc_type='natural')(t*reach)
        pulse = t*7.+seed*5.11
        wave = np.sin(pulse)*smooth(t, 0., .29)
        points[:,0] += .62*wave+spread*.42
        points[:,1] += .85*np.cos(pulse*.93)+spread
        # Open the soft arc above each brow a little farther on the
        # uncovered style. Under the veil it follows the pearl chain.
        high = gauss((points[:,0]-34.)/19.)*gauss((points[:,1]-147.)/22.)
        points[:,1] += (1.52 if bride else 3.21)*high*(1.+.19*side)
        points[:,0] *= side
        start = np.column_stack((points, np.full(len(t),215.)))
        z = 215.-tracer.first(start, np.broadcast_to([0.,0.,-1.],start.shape), 240.)
        if z.min() < 12.:
            raise ValueError('Unseated hair root')
        show = smooth(t, 0., .22)*(1.-smooth(t, .69, 1.))
        path = np.column_stack((points,gaussian_filter1d(z,1.34)))
        axis = unit(path-[0.,105.,15.])
        lift = show*(rise+.59*np.sin(pulse*1.12))-(1.-show)*2.89
        path += axis*lift[:,None]
        path = gaussian_filter1d(path, 1.03, axis=0, mode='nearest')
        # Tight bends at the hairline need a finer elliptical section.
        tangent = np.gradient(path,axis=0)
        bend = np.linalg.norm(np.gradient(unit(tangent),axis=0),axis=1)
        limit = .38*np.linalg.norm(tangent,axis=1)/(bend+.01)
        size = width*(.09+.91*show)*(.97+.16*wave)
        lock(hair, head, path, np.minimum(size,limit), .53, seed,
             sides=sides, surface=axis)

    # Two different returns at the outer brow. The raised side travels
    # farther across the temple while the other turns into the part.
    fans = [
        [[2,151], [8,157], [21,161], [35,160], [50,153], [61,155]],
        [[9,158], [21,165], [37,166], [53,160], [62,148], [69,139]],
        [[22,156], [36,151], [43,145], [50,143], [63,143], [72,137]],
        [[45,136], [53,136], [60,131], [62,124], [68,117], [74,115]],
        [[53,119], [59,115], [64,106], [65,96], [69,86], [73,83]],
    ] if side>0 else [
        [[2,151], [13,159], [24,160], [36,154], [43,149], [58,151]],
        [[5,156], [15,165], [25,169], [37,167], [55,153], [64,144]],
        [[29,153], [39,148], [45,142], [52,137], [64,135], [72,132]],
        [[45,131], [54,131], [61,126], [65,117], [69,112], [74,111]],
        [[55,121], [62,116], [65,108], [67,95], [69,90], [73,83]],
    ]
    for i, controls in enumerate(fans):
        if bride and i<2:
            continue
        for j,(width,reach,rise) in enumerate(((1.96,1.,1.01),(.81,.92,1.31),(.28,.97,1.96))):
            seed = .39*i+.64*j+side*.18
            place(controls,width,reach,rise,j*1.44,seed,6 if j==0 else 4)
    # Tiny filaments emerging in loose pairs. Leave the first few
    # millimetres of the centre part visible in the garden.
    flyaways = [
        [[1,145],[4,151],[11,155],[18,156],[27,155],[37,159]],
        [[9,147],[14,152],[21,154],[32,151],[41,148],[52,151]],
        [[30,148],[38,146],[44,141],[53,140],[61,136],[70,131]],
        [[46,136],[54,131],[58,127],[59,120],[63,113],[70,109]],
        [[54,119],[59,112],[62,104],[66,96],[70,87],[73,83]],
    ]
    for i, controls in enumerate(flyaways):
        for j in range(2):
            place(controls,.32-.117*j,.97-.07*j,1.14+.44*j,.91*j,
                  1.07*i-.69*j+.39*side,4)


def groom(out, bride, portrait):
    src = reader(out)
    joints = src.doc['skins'][0]['joints']
    head = [src.doc['nodes'][j]['name'] for j in joints].index('Head')
    hair = Layer(out, 'Hair')
    g = Surface.read(src, hair.pr)
    groups = connected(g)
    # Keep both halves of the original groom, the three skinned lengths of
    # braid, and the tie. Replace the old front comb and wisps in full.
    assert groups.max() == 337
    crown(hair, g, groups, bride)
    model = Source(portrait)
    face = Surface.read(model, dict(parts(model))['Portrait'])
    set_roots(hair, groups, face)
    shell = np.isin(groups[g.tri[:,0]], [0,14])
    scalp = (g.p[g.tri[shell]]-PIVOT)*1000.
    tracer = Tracer(np.concatenate([scalp,face.p[face.tri]*1000.]))
    strip(hair, groups, [(10, 11), (24, 25), (302, 337)])
    for side in (-1., 1.):
        shell = groups == (14 if side < 0 else 0)
        base = (g.p[shell]-PIVOT)*1000.
        normal = g.n[shell]

        def comb(array, rows):
            chart = array.reshape(32, 51, 3).transpose(2, 0, 1)
            return np.stack([map_coordinates(v, rows, order=3, mode='nearest')
                             for v in chart], 1)

        # Broad asymmetrical sweeps under finer locks. Roll hair towards
        # the ear, letting it disappear into the nape in the garden.
        for j, (start, width) in enumerate((
                (1.7, 2.25), (3.4, 1.24), (4.5, 3.1), (7.67, 1.85),
                (8.82, .91), (9.7, 2.32), (10.8, 1.38), (12., 3.85),
                (13.3, .76), (14.7, 2.41), (16.1, 2.91), (17.8, 1.12),
                (19., 2.26), (20.9, 2.45), (22.8, 1.35), (24.4, 3.6),
                (25.2, 1.36), (26.6, 2.), (29.7, 2.46), (31.9, 1.87))):
            t = np.linspace(0., 1., 24 if bride else 31)
            drift = (.92+.28*np.cos(j*2.6+side)) if j>6 else .57
            reach = (12.18 if bride else 18.4)+2.11*np.sin(j*.85+side)
            pitch = 1.42*np.sin(start*.38+side*.64)-.48
            pitch += (1.-smooth(start, 3., 17.))*(8.62 if not bride else 5.29)
            phase = t*6.1+j*.42+side*.9
            rows = np.stack([.64+t*reach, start+pitch*t+drift*np.sin(phase)])
            path = comb(base, rows)
            axis = unit(comb(normal, rows))
            embedded = 1.-smooth(t, 0., .143)*(1.-smooth(t, .74, 1.))
            radius = width*(1.-.83*embedded)*(1.+.19*np.cos(phase*1.37))
            rise = .31+.55*np.sin(phase*1.65)+.22*np.cos(t*17+j*1.72)
            rise += (.21 if bride else .95)*smooth(t, .02, .4)
            path += axis*(rise-2.55*embedded)[:, None]
            path = gaussian_filter1d(path, .824, axis=0, mode='nearest')
            axis = unit(gaussian_filter1d(axis, .993, axis=0, mode='nearest'))
            lock(hair, head, path, radius, .435, .21*j+.079*side,
                 sides=6 if width>1.9 else 5, surface=axis)

        # A second layer of flyaways, grouped in small uneven fans.
        # Wind over the larger locks and fade into the crown at both ends.
        for j, start in enumerate([3., 6.8, 7.6, 11.5, 15., 19., 24., 27.]):
            for k, width in enumerate([.56, .31, .19]):
                t = np.linspace(0., 1., 36)
                reach = (12. if bride else 20.)+.91*np.sin(4.*j+.56*k)
                angle = j*.97+k*.48+t*9.1+.75*side
                # Fine ends lift away from the outer silhouette in daylight.
                fan = .21 if bride else (.73 if start<15. else .37)
                across = start+.41*k+(.86+.21*fan)*np.cos(angle)+1.89*t
                rows = np.stack([.75+t*reach, across])
                axis = unit(gaussian_filter1d(comb(normal, rows), 1.21, axis=0))
                w = smooth(t, 0., .23)*(1.-smooth(t, .62, 1.))
                height = w*(4.96+.64*np.sin(angle*1.91)+.47*k)-1.33
                height += fan*w*(1.41+.81*k+.68*np.cos(1.69*angle))
                path = comb(base, rows)+axis*height[:,None]
                path = gaussian_filter1d(path, 1.12, axis=0, mode='nearest')
                lock(hair, head, path, width*(.32+.68*w), .624,
                     j*.41+k*.28+side*.21, sides=5, surface=axis)

        # From the valley of the parting, each loop rises and falls
        # over the temple arc before slipping into the comb underneath.
        for j, start in enumerate([3.5, 4.72, 6.2, 8.86, 11.1, 13.2, 14.93]):
            if bride and j>3:
                continue
            for inset, width in [(.0,1.96),(.38,.53),(-.42,.24)]:
                t = np.linspace(0., 1., 26)
                w = smooth(t, 0., .23)*(1.-smooth(t, .67, 1.))
                phase = 7.6*t+.48*j+.39*side
                row = start+inset+(.88+.94*np.cos(phase))*w+4.28*t
                col = .27+(12.56+.37*j)*t+.56*w*np.sin(phase*1.61)
                rows = np.stack((row,col))
                axis = unit(gaussian_filter1d(comb(normal, rows), .88, axis=0))
                rise = w*((2.56 if bride else 4.27)+.95*np.sin(phase)+inset)-1.64
                path = comb(base, rows)+axis*rise[:,None]
                path = gaussian_filter1d(path,.9,axis=0,mode='nearest')
                size = width*(.06+.94*w)*(.951+.19*np.sin(phase*1.81))
                lock(hair, head, path, size, .43,
                     .26*j+inset+.13*side, sides=5, surface=axis)

        front_waves(hair, head, tracer, side, bride)

        # One side turns in towards the cheek, the other tucks behind
        # the ear. Both keep the moving pearl and its gold post clear.
        tuck = [[66,126,68],[71,111,69],[72,98,63],[71,88,58],
                [73,79,54],[74,72,48],[73,64,43]]
        wave = [[62,126,65],[67,114,73],[68,105,70],[66,96,68],
                [69,84,65],[72,77,62],[70,69,61],[66,61,58],[65,54,52]]
        curl = [[60,126,71],[64,114,76],[63,106,78],[60,96,76],
                [63,85,72],[68,76,65],[67,68,63],[63,59,62],
                [62,51,64],[63,46,64],[65,44,62]] if side<0 else [
                [63,125,71],[65,117,75],[63,108,77],[62,98,76],
                [65,90,69],[67,83,65],[66,74,66],[63,69,64],[61,63,59]]
        for band,(path,widths) in enumerate((
                (tuck, [2.74,1.38,.69]), (wave, [1.69,.76,.46]),
                (curl, [.98,.58,.39,.21,.13]))):
            arc = CubicSpline(np.linspace(0., 1., len(path)), path, bc_type='natural')
            for j,width in enumerate(widths):
                t = np.linspace(0.,1.,31)
                phase = j*1.52+.84*side
                grow = smooth(t, 0., .37)
                length = 1.-j*.066+.033*np.sin(phase)
                line = arc(t*length)
                line[:,0] += grow*(1.5*np.cos(t*8.+phase)+.81*j)
                line[:,0] *= side
                line[:,2] += 1.52*np.cos(phase+t*9.)-.92*j
                radius = width*(1.-.951*smooth(t,.22,1.))*(.32+.68*grow)
                lock(hair, head, line, radius, .638, .57*band+.23*j+.128*side,
                     flex=.064+.081*band+.017*j, sides=7 if j==0 else 5)
                if band:
                    # The fine ends over the cheek transmit skin light.
                    # Use the same tint as the shorter root ribbons.
                    tip = 1.-smooth(radius, .18, .92)
                    tint = hair.data['COLOR_0'][-1].reshape(len(t),-1,4)
                    tint[:,:,0] = (.071+.63*tip*(.48+.52*grow))[:,None]
                    tint[:,:,1:3] = [0.,1.]
    # New locks are checked as they are swept. Check the older
    # shell and seated hairline again with the adjusted normal field.
    shell_tri = hair.faces[0].reshape(-1,3)
    quality = shape_quality(hair.data['POSITION'][0], hair.data['NORMAL'][0], shell_tri)
    if np.any(quality <= 0.):
        raise ValueError('Fold in the hairline')
    hair.finish()


def tailor(out, bride, cuffs):
    def cap(p):
        # Shorten the projecting ends and draw the puffed silk back towards
        # the arm. Leave the stitched inner corner and cuff pins untouched.
        x,y,z = p.T
        u = abs(x)
        high = smooth(y, 1385., 1430.)*(1.-smooth(y,1490.,1520.))
        front = smooth(z, 35.,96.)*smooth(u,174.,244.)*high
        outer = smooth(u,187.,246.)*high
        q=p.copy()
        q[:,0] -= np.sign(x)*outer*(10.12+2.32*gauss((y-1453.)/28.))
        q[:,2] -= front*(6.3+1.94*gauss((y-1444.)/21.))
        q[:,2] += 4.82*outer*(1.-smooth(z,-63.,-13.))
        return q

    def bracelet(p):
        # At 626, 645 and 685 mm on the forearm the moving skin reaches
        # 36.6, 33.3 and 30.5 mm, respectively, from the bracelet axis.
        x,y,z=p.T
        axis_z=-15.+.061*(abs(x)-645.)
        scale=(.909 if bride else .952)+.014*smooth(abs(x),672.,689.)
        q=p.copy()
        q[:,1]=1445.+(y-1445.)*scale
        q[:,2]=axis_z+(z-axis_z)*scale
        return q

    src=reader(out)
    bands=('WeddingGold','Pearl','Lac') if bride else ('Jewellery',)
    for part in ('Choli',)+bands:
        pr=dict(parts(src))[part]
        g=Surface.read(src,pr)
        kind=connected(g)
        sleeves = part=='Choli'
        affected=np.isin(kind,[157,158]) if sleeves else abs(g.p[:,0])>.57
        if sleeves:
            assert affected.sum()==2580
        else:
            assert affected.any() and not np.any(np.ptp(affected[g.tri].astype(int),axis=1))
        p,n=g.p.copy(),g.n.copy()
        p[affected],n[affected]=warp(cap if sleeves else bracelet,p[affected],n[affected])
        retain_seams(g,g.p,g.n,p,n)
        pr['attributes']['POSITION']=out.array(p)
        pr['attributes']['NORMAL']=out.array(n)
        if sleeves:
            joints,weights=fit(out,affected,cuffs)
            # Preserve the original soft roll on the stationary underarm.
            # These triangles do not move in the new cut. The nearby
            # gathered sleeve engages the new weights farther around.
            original = reader(out)
            indexing = original.array(pr['attributes']['JOINTS_0'])
            previous = original.array(pr['attributes']['WEIGHTS_0'])
            inside = affected & (abs(p[:,0])<.173)
            assert np.array_equal(joints[inside],indexing[inside])
            blend = smooth(abs(p[inside,0]),.141,.171)[:,None]
            weights[inside] = previous[inside]+blend*(weights[inside]-previous[inside])
            pr['attributes']['JOINTS_0']=out.array(joints,component=5123)
            pr['attributes']['WEIGHTS_0']=out.array(weights)


def bind_edge(out):
    # In the forearm-raised prayer the ornament's inside lip was too
    # shallow for the silk. Roll it under the short sleeve instead of
    # moving the whole band and its separate stone settings.
    src=reader(out)
    pr=dict(parts(src))['WovenBorder']
    g=Surface.read(src,pr)
    p,n=g.p.copy(),g.n.copy()
    groups=connected(g)
    for side in (2,3):
        ids=np.flatnonzero(groups==side).reshape(14,41)
        rim=p[ids].astype(float)*1000.
        axis=unit(rim[-1,:-1].mean(0)-rim[0,:-1].mean(0))
        centre=rim[:,:-1].mean(1,keepdims=True)
        radial=unit(rim-centre)
        radial=unit(radial-(radial@axis)[...,None]*axis)
        turn=1.-smooth(np.arange(14,dtype=float),-.6,2.8)
        rim += turn[:,None,None]*(3.12*axis-10.42*radial)
        along,across=np.gradient(rim,axis=(0,1))
        across[:,0]=across[:,-1]=.5*(rim[:,1]-rim[:,-2])
        normal=unit(np.cross(along,across))
        if np.sum(normal*n[ids])<0.:normal=-normal
        p[ids]=rim*.001
        amount=1.-smooth(np.arange(14,dtype=float),1.4,3.25)
        n[ids]=unit(n[ids]+amount[:,None,None]*(normal-n[ids]))
    retain_seams(g,g.p,g.n,p,n)
    pr['attributes']['POSITION']=out.array(p)
    pr['attributes']['NORMAL']=out.array(n)


def assemble(src, dest, portrait=ART/'sita-portrait.glb'):
    if src.resolve() == dest.resolve():
        raise ValueError("Use separate input and output directories")
    dest.mkdir(exist_ok=True, parents=True)
    cuffs={}
    for body in ['bride', 'videha']:
        name = 'promise-'+body+'.glb'
        out = copy_scene(Source(src/name))
        groom(out, body=='bride', portrait)
        tailor(out, body=='bride', cuffs)
        bind_edge(out)
        save(out, dest/name)


if __name__ == '__main__':
    assemble(*map(Path, sys.argv[1:]))
