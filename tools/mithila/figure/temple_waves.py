"""Recomb Sita's existing braid and cut her wedding and garden sleeves.

Start from the two existing bodies in ae03f63. Run court_gold first and
use the resulting two GLBs as this script's input. Distances in mm.
"""
from pathlib import Path
from scipy.spatial import cKDTree
import sys

from scipy.ndimage import gaussian_filter1d, map_coordinates
from scipy.interpolate import CubicSpline
from study import (np, ART, dot, PIVOT, Surface, Source, copy_scene, parts, reader, save,
                   smooth, gauss, warp, unit)
from drape_scan import connected
from drape_balance import retain_seams
from sita_dress import Layer, lock
from court_gold import strip
from sita_cuffs import fit


def set_roots(hair, groups, portrait):
    """Seat each fine ribbon in the actual portrait, independent of the cap."""
    profile = Source(portrait)
    face = dict(parts(profile))['Portrait']['attributes']
    chart = profile.array(face['TEXCOORD_0'])
    positions = profile.array(face['POSITION'])*1000.
    normals = profile.array(face['NORMAL'])
    skin = ((chart[:,0]>.22) & (chart[:,0]<.78) & (chart[:,1]<.52)
            & (positions[:,1]>3.) & (positions[:,2]>0.))
    root = np.flatnonzero(np.bincount(groups)[groups]==14).reshape(-1,7,2)
    assert len(root)==258
    pts = hair.data['POSITION'][0]
    centre = (pts[root].mean(axis=2)-PIVOT)*1000.
    distance, index = cKDTree(positions[skin]).query(centre[:,0],k=6)
    w = np.exp(-(distance/6.5)**2)
    w /= w.sum(1,keepdims=True)
    surface = normals[skin][index]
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
    set_roots(hair, groups, portrait)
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
                across = start+.41*k+.86*np.cos(angle)+1.89*t
                rows = np.stack([.75+t*reach, across])
                axis = unit(gaussian_filter1d(comb(normal, rows), 1.21, axis=0))
                w = smooth(t, 0., .23)*(1.-smooth(t, .62, 1.))
                height = w*(4.96+.64*np.sin(angle*1.91)+.47*k)-1.33
                path = comb(base, rows)+axis*height[:,None]
                path = gaussian_filter1d(path, 1.12, axis=0, mode='nearest')
                lock(hair, head, path, width*(.32+.68*w), .624,
                     j*.41+k*.28+side*.21, sides=5, surface=axis)

        # Distinct lengths. The inner, soft temple wave transitions to the
        # ear; the free curl casts a small silhouette outside the cheek.
        keys = [
            [[65,126,68],[70,112,70],[71,98,64],[69,83,58],
             [72,72,52],[74,64,47],[72,54,44]],
            [[64,123,68],[68,109,71],[67,94,70],[69,78,65],
             [71,66,62],[70,54,65],[65,39,66],[64,27,63],[67,20,58]]
        ] if side<0 else [
            [[65,126,68],[70,111,69],[73,98,63],[72,85,58],
             [73,74,54],[74,66,46],[73,55,43]],
            [[68,122,70],[70,107,70],[69,95,70],[70,79,67],
             [74,68,64],[74,60,63],[71,49,60],[69,39,61]]
        ]
        for band, key in enumerate(keys):
            spline = CubicSpline(np.linspace(0.,1.,len(key)), key, bc_type='natural')
            locks = [(3.18, 1.), (1.37, .93), (1., .82)] if not band else [
                (1.76, .96), (.69, 1.028), (.48, .82)]
            for j,(width, reach) in enumerate(locks):
                t = np.linspace(0., 1., 28)
                path = spline(t*reach)
                turning = smooth(t, .0, .29)
                path[:,0] += (1.55*j-.64)*turning+.98*j*np.sin(t*6.+side*.51)
                path[:,0] *= side
                path[:,2] += 1.12*np.sin(t*6.7+j*.94+side*.64)-.76*j
                radius = width*(1.-.921*smooth(t,.19,1.))*(.71+.29*turning)
                lock(hair, head, path, radius, .67, .24*j+.14*side,
                     flex=(.087 if not band else .254)+.012*j, sides=7 if j==0 else 5)
        # A loose S across the cheek in front of the heavier wave.
        # Separate the last few wisps instead of finishing in a solid point.
        controls = [[62,127,72], [65,117,74], [64,105,77], [61,94,76],
                    [62,83,72], [66,70,66], [66,59,64], [62,48,67],
                    [60,39,69], [62,33,67], [64,30,64]]
        arc = CubicSpline(np.linspace(0., 1., len(controls)), controls)
        for i, width in enumerate((1.59, .95, .61, .34, .22)):
            t = np.linspace(0., 1., 31)
            phase = i * 1.71 + side * .67
            path = arc(t * (.96 - i*.053 + .04*side))
            grow = smooth(t, 0., .32)
            path[:, 0] += grow * (1.79*np.cos(t*8.+phase) + .55*i)
            path[:, 0] *= side
            path[:, 2] += 1.23*np.cos(phase+t*9.) - .58*i
            path[:, 1] += 2.45*side*grow
            size = width * (1.-.95*smooth(t,.25,1.)) * (.54+.46*grow)
            lock(hair, head, path, size, .59, .87+.18*i+.21*side,
                 flex=.19+.015*i, sides=6)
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
