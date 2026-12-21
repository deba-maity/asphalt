"""Finish the fitted figures. All measurements use the neutral pose in metres."""
from functools import partial
from math import tau
from study import gauss
from drape_scan import connected
from drape_balance import (ART, WORK, ROLES, Surface, Source, body_name, copy_scene,
                           np, reader, parts, save, smooth, warp, retain_seams,
                           shape_quality)


def wrist(skin, x):
    # Intersect the actual arm with the plane of the bracelet, including
    # the long edges that cross the gap between loops at the wrist.
    q = skin.p[skin.tri]
    a = q.reshape(-1, 3)
    b = np.roll(q, 1, 1).reshape(-1, 3)
    cut = (a[:, 0] < x) & (b[:, 0] >= x)
    a, b = a[cut], b[cut]
    section = (a + (b-a)*((x-a[:, 0])/(b[:, 0]-a[:, 0]))[:, None])[:, 1:]
    centre = .5*(section.min(0)+section.max(0))
    r = .5*np.ptp(section, axis=0)
    return centre, r * np.max(np.linalg.norm((section-centre)/r, axis=1))


def bracelets(src, out, role):
    skin = Surface.read(src, dict(parts(src))['Skin'])
    jewel = dict(parts(reader(out)))['Jewellery']
    data = {name: [src.array(index)] for name, index in jewel['attributes'].items()}
    indices = [src.array(jewel['indices']).ravel().astype(int)]
    count = len(data['POSITION'][0])
    names = [src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
    rings = [( .647, .0027, 0), (.658, .0035, 1), (.669, .0027, 0)]
    if role == 'malini':
        rings = [(.653, .0025, 0), (.661, .0024, 0)]
    for side, suffix in ((-1, 'r'), (1, 'l')):
        joint = names.index('lowerarm_' + suffix)
        for distance, wire, stone in rings:
            x = side * distance
            centre, radius = wrist(skin, x)
            radius += wire + .0019
            # Closed oval section. Local u travels around the wrist and
            # v around the wire. The metal and enamel share one draw call.
            steps = 32
            sides = 8
            i, j = np.mgrid[:steps, :sides].reshape(2, -1)
            u, v = tau*i/steps, tau*j/sides
            normal = np.stack((np.sin(v), np.cos(v)*np.cos(u), np.cos(v)*np.sin(u)), 1)
            p = np.stack((np.full(len(u), x), centre[0]+radius[0]*np.cos(u),
                          centre[1]+radius[1]*np.sin(u)), 1)
            p += normal*wire
            shade = .874 + .113*np.cos(u*16.) if not stone else np.ones(len(u))
            data['POSITION'].append(p)
            data['NORMAL'].append(normal)
            data['TEXCOORD_0'].append(np.stack((u/tau, np.full(len(u), -stone)), 1))
            data['COLOR_0'].append(np.stack((shade, shade, shade, np.ones(len(u))), 1))
            data['JOINTS_0'].append(np.tile((joint, 0, 0, 0), (len(u), 1)))
            data['WEIGHTS_0'].append(np.tile((1., 0., 0., 0.), (len(u), 1)))
            a = i*sides+j
            b = (i+1)%steps*sides+j
            c = i*sides+(j+1)%sides
            d = (i+1)%steps*sides+(j+1)%sides
            tri = np.stack((a,b,c,c,b,d), 1).reshape(-1,3)
            assert shape_quality(p, normal, tri).min() > 0
            indices.append(count+tri.ravel())
            count += len(u)
    for key, arrays in data.items():
        jewel['attributes'][key] = out.array(np.vstack(arrays), component=5123 if key=='JOINTS_0' else 5126)
    jewel['indices'] = out.array(np.concatenate(indices), component=5123 if count < 65536 else 5125)


def silk(p, role):
    x, y, z = p.T
    fall = smooth(y, 1110., 1250.) * (1.-smooth(y, 1387., 1495.))
    offset = (11. if role=='malini' else 8.) * fall * smooth(z, 27., 126.)
    q = p.copy()
    if role == 'malini':
        back = smooth(-z, 8., 80.)
        offset -= back*(7.1*gauss((y-1055.)/82.) + 6.4*gauss((y-1517.)/63.))
        q[:, 1] += 6.2*gauss((y-1535.)/41.)*smooth(-z, 2., 41.)
        q[:, 1] += 1.4*gauss((y-1516.)/26.)*gauss((z-27.)/35.)
        offset += .96*smooth(z,48.,105.)*(gauss((y-1060.)/36.)+gauss((y-1420.)/41.))
    else:
        # A little ease at the rear tuck on the right turn at the fire.
        # This hem lifts over the choli during the weight transfer.
        offset -= 4.97*gauss((y-1043.)/57.)*smooth(-z, 14., 81.)
        offset -= .95*gauss((y-1479.)/52.)*smooth(-z, 8., 68.)
    q[:, 2] += offset
    return q


def crossing(p, role, leather):
    # Skinning at the clavicle and when bending forward takes some of
    # the slack out of the shoulder sling. Ease it round the deltoid.
    x, y, z = p.T
    sign = -1 if leather else 1
    front = smooth(z, -5., 78.)
    crown = gauss((y-1514.)/83.)*smooth(sign*x, 84., 169.)
    corner = gauss((y-1451.)/52.)*smooth(sign*x, 125., 184.)
    below = gauss((y-1191.)/58.)*smooth(-sign*x, 54., 107.)
    centre = gauss((y-1320.)/65.)
    width = gauss((y-1040.)/67.)*smooth(-sign*x, 79., 143.)
    q = p.copy()
    if leather:
        dz = 8.3*crown + 7.*corner + 8.7*below + 4.9*centre
        dz += width*2.1
    else:
        bow = role in ('rama','lakshmana')
        dz = (5.6 if bow else 2.)*crown + (10.7 if bow else 1.6)*corner
        if role == 'rama':
            dz += 14.4*corner*gauss((y-1449.)/34.)
        dz += 5.6*below + (10.3 if bow else 4.7)*centre + width*5.2
    q[:, 0] -= sign*(6.1*width + 5.1*corner*front)
    q[:, 1] += crown*(1.-smooth(z, 42., 121.))*4.8
    q[:, 2] += front*dz
    return q


def court_silk(p):
    # Leave room for the inner brocade at the diagonal crossing, tapering
    # to the original shoulder fold and belt tuck on the outer mantle.
    _, y, z = p.T
    q = p.copy()
    q[:, 2] += 9. * smooth(z, 50., 130.) * smooth(y, 1050., 1175.) * (1. - smooth(y, 1325., 1435.))
    return q


def boundary(mesh):
    # Locate open edges independently of the UV islands in the skin.
    _, unique, inverse = np.unique(np.round(mesh.p, 5), axis=0, return_index=True, return_inverse=True)
    face = inverse.reshape(-1)[mesh.tri]
    pairs = np.stack((face, np.roll(face, -1, 1)), 2).reshape(-1, 2)
    _, index, count = np.unique(np.sort(pairs, axis=1), axis=0, return_index=True, return_counts=True)
    return unique[pairs[index[count == 1]]]


def line_of_leg(points):
    # Return the centreline towards the planted heel. The same translation
    # must affect the leg, the cuff and the loose end of the lower wrap.
    x,y,z = points.T
    q = points.copy()
    q[:,2] -= 22.*smooth(y, 113., 349.)*(1.-smooth(y, 462., 702.))
    return q


def calf(src, out, pr):
    # The old hidden-surface cut removed alternate triangles all along
    # the inner knee. Close each V, then carry one tapered ring up under
    # the garment. All corners here are rigidly bound to the same shin.
    mesh = Surface.read(src, pr)
    p = mesh.p
    edges = boundary(mesh)
    middle = p[edges].mean(1)
    data = {name: src.array(idx) for name,idx in pr['attributes'].items()}
    # Centre the top of the calf under the opening, including the narrow
    # rear folds. Ease from a planted ankle so the feet remain registered.
    def under_cuff(points):
        x,y,z = points.T
        strength = smooth(y, 156., 385.)
        q = points.copy()
        q[:,0] -= (15.*np.sign(x)+.126*(x-175.*np.sign(x)))*strength
        q[:,2] += (42.-.117*(z+53.))*strength
        fullness = gauss((y-287.)/70.)
        q[:,2] += 4.5*fullness*np.tanh((z+51.)/48.)
        q[:,0] += 3.7*fullness*np.tanh((abs(x)-174.)/45.)*np.sign(x)
        return line_of_leg(q)
    shin = p[:,1] < .52
    moved,normal = warp(under_cuff,p[shin],mesh.n[shin])
    data['POSITION'][shin] = moved
    data['NORMAL'][shin] = normal
    p = data['POSITION']
    additional = []
    for sign in (-1, 1):
        region = (middle[:, 1] > .215) & (middle[:, 1] < .47) & (middle[:, 0]*sign > 0.)
        steps = dict(edges[region])
        ring = [next(iter(steps))]
        for _ in range(len(steps)-1):
            ring.append(steps[ring[-1]])
        assert len(set(ring)) == len(steps) and steps[ring[-1]] == ring[0]
        b = np.asarray(ring)
        a, c = np.roll(b, 1), np.roll(b, -1)
        pit = (p[b,1] + .002 < np.minimum(p[a,1], p[c,1])) & (
            p[b,1] + .02 < np.maximum(p[a,1], p[c,1]))
        additional.extend(np.stack((b, a, c), 1)[pit])
        rim = b[~pit]
        origin = np.array((.16*sign, .0, -.033))
        centre = np.array((.154*sign, .0, -.028))
        high = (p[rim]-origin)*.76 + centre
        high[:,1] = .473
        offset = len(data['POSITION'])
        for key in data:
            extra = high if key=='POSITION' else data[key][rim]
            data[key] = np.vstack((data[key],extra))
        for j,i in enumerate(rim):
            k = (j+1)%len(rim)
            additional.extend([(rim[k],i,offset+j), (rim[k],offset+j,offset+k)])
    new = np.asarray(additional)
    # Never interpolate skin colour through an unrelated atlas island
    # when spanning a former UV cut. Duplicate just the new seam corners.
    atlas = data['TEXCOORD_0'][new]
    seam = np.flatnonzero(np.ptp(atlas,axis=1).max(1)>.075)
    ids = new[seam].ravel()
    new[seam] = len(data['POSITION'])+np.arange(len(ids)).reshape(-1,3)
    for key,current in data.items():
        extra = current[ids].copy()
        if key == 'TEXCOORD_0':
            patch = np.median(atlas[seam],axis=1)
            nearest = np.linalg.norm(atlas[seam]-patch[:,None],axis=2).argmin(1)
            uv = atlas[seam, nearest]
            extra[:] = np.repeat(uv,3,axis=0)
        data[key] = np.vstack((current,extra))
    quality = shape_quality(data['POSITION'], data['NORMAL'], new)
    if quality.min() < .0001:
        raise ValueError(('Calf facing', quality.min(), new[quality.argmin()]))
    for key,v in data.items():
        pr['attributes'][key] = out.array(v, component=5123 if key=='JOINTS_0' else 5126)
    pr['indices'] = out.array(np.vstack((mesh.tri, new)).ravel(), component=5123)


def cloth_light(src, out, pr, label, role):
    # Some vertices previously covered by a pendant or buckle are exposed
    # in these costumes. Reconstruct the local shade along the same folds
    # from nearby unobstructed threads. Retain the wedding pendant shadow.
    if role == 'bride':
        return
    attrs = pr['attributes']
    p = src.array(attrs['POSITION'])
    x, y, z = p.T
    if label == 'Drape':
        affected = (y > 1.16) & (y < 1.455) & (z > .105)
    elif label == 'RoadJourneyBrocade' and role not in ('rama', 'lakshmana'):
        affected = (z > .107) & (abs(x) < .068)
    else:
        return
    colour = src.array(attrs['COLOR_0'])
    from scipy.spatial import cKDTree
    for channel in colour[:, :3].T:
        mask = affected & (channel < .59)
        if not mask.any():
            continue
        good = (channel >= .61) & (z > .071)
        dist, index = cKDTree(p[good]).query(p[mask], k=10)
        weights = 1./(.0001 + dist**2)
        fill = np.sum(weights*channel[good][index], axis=1)/weights.sum(1)
        channel[mask] = np.maximum(channel[mask], fill*.936)
    attrs['COLOR_0'] = out.array(colour)


def mantle(out, role):
    # Janaka's court mantle supplies a pattern with a moving train. The
    # prince and the preceptor have different chest depths and folds.
    source = Source(WORK/'cast19'/'fitted'/body_name('janaka'))
    pr = dict(parts(source))['CourtSilk']
    sheet = Surface.read(source, pr)
    assert len(sheet.p) == 134*61
    skin = source.doc['skins'][0]
    cast = reader(out)
    target = cast.doc['skins'][0]
    assert [source.doc['nodes'][i]['name'] for i in skin['joints']] == [
        cast.doc['nodes'][i]['name'] for i in target['joints']]
    assert np.allclose(source.array(skin['inverseBindMatrices']), cast.array(target['inverseBindMatrices']))
    sage = role == 'vishvamitra'
    # Keep the centre of the pattern in the same place under the collar.
    # Take in more from each selvedge for the narrow, plain cotton version.
    rows = np.arange(134 if not sage else 118)
    base = np.arange(134*61).reshape(134,61)
    subset = base[rows, 6:55:2] if sage else base[rows, ::2]
    data = {key: source.array(idx)[subset] for key,idx in pr['attributes'].items()}
    xyz = data['POSITION'].copy()
    x,y,z = np.moveaxis(xyz, 2, 0)
    upper = smooth(y, .972, 1.211)*(1.-smooth(y, 1.356, 1.577))
    z -= (.043 if sage else .035)*upper*smooth(z, .01, .157)
    x *= 1.-(.066 if sage else .031)*smooth(abs(x), .125, .227)
    z += .011*smooth(-z,.05,.132)
    # Draw the tucked portion close to the waist, then blend the load
    # from the upper fold into the plain cloth above the belt.
    from scipy.ndimage import gaussian_filter1d
    z -= .022*np.exp(-((y-1.091)/.106)**2)*smooth(z,.04,.154)
    z += .016*smooth(-z,.041,.112)*smooth(y,.79,1.02)*(1.-smooth(y,1.344,1.519))
    x += .025*smooth(-z,.018,.082)*smooth(y,.73,.962)*(1.-smooth(y,1.334,1.483))
    y -= .009*smooth(y,1.469,1.559)*smooth(-x,.105,.228)
    z[4:46] = gaussian_filter1d(z,1.92,axis=0)[4:46]
    z += .011*np.exp(-((y-1.15)/.080)**2)*smooth(z,.083,.15)
    h,w = subset.shape
    u,v = np.meshgrid(np.linspace(0., 1., w), np.linspace(0., 1., h))
    data['TEXCOORD_0'] = np.stack((u,v),2)
    data['POSITION'] = xyz
    vertical, across = np.gradient(xyz, axis=(0,1))
    n = np.cross(across, vertical)
    data['NORMAL'] = n/np.maximum(np.linalg.norm(n,axis=2,keepdims=True),1.e-8)
    indices = np.arange(h*w).reshape(h,w)
    a = indices[:-1,:-1].ravel()
    tri = np.stack((a,a+1,a+w,a+1,a+w+1,a+w),1).reshape(-1,3)
    attrs = {k: out.array(val.reshape(h*w, -1),component=5123 if k=='JOINTS_0' else 5126)
             for k,val in data.items()}
    doc = out.doc
    index = len(doc['materials'])
    material = source.doc['materials'][pr['material']].copy()
    material['name'] = 'HouseholdMantle'
    doc['materials'].append(material)
    primitive = dict(material=index, attributes=attrs, mode=4, indices=out.array(tri.ravel(),component=5123))
    name = 'HouseholdMantle'
    main = next(i for i,item in enumerate(doc['nodes']) if item.get('mesh')==0)
    rig = next(node for node in doc['nodes'] if main in node.get('children',[]))
    rig['children'].append(len(doc['nodes']))
    doc['nodes'].append(dict(name=name, mesh=len(doc['meshes']), skin=0))
    doc['meshes'].append(dict(name=name, primitives=[primitive]))


def pleats(p, amount):
    x, y, z = p.T
    # Keep folds on the bias while the inner seam and waistband stay put.
    bend = (smooth(y, 401., 527.) * (1.-smooth(y, 787., 966.))
            * smooth(abs(x), 36., 102.))
    edge = (abs(x)-146.)/104.
    path = y*.068 - edge*2.64 + z*.015 + .58*np.sin(.025*y+.016*z)
    wave = amount*bend*(np.sin(path)+.238*np.cos(path*2.1))
    q = p.copy()
    q[:, 0] += np.sign(x)*wave*np.tanh(edge*1.47)
    q[:, 2] += wave*np.tanh((z+7.)/62.)
    return line_of_leg(q)


def lower_silk(src, out, pr, role):
    # Subdivide the older low-density cotton panels only. Every triangle
    # uses its neighbours' edge vertices. Do not weld across UV seams.
    g = Surface.read(src, pr)
    t = g.tri
    edges, mid = np.unique(np.sort(np.stack((t, np.roll(t, -1, 1)), 2).reshape(-1, 2),1),
                           axis=0,return_inverse=True)
    i,j = edges.T
    a,b,c = t.T
    d,e,f = mid.reshape(-1,3).T+len(g.p)
    tri = np.stack((a,d,f,d,b,e,f,e,c,d,e,f),1).reshape(-1,3)
    data = {key: src.array(idx) for key,idx in pr['attributes'].items()}
    weights = data['WEIGHTS_0']
    joints = data['JOINTS_0']
    # Combine influences at the new corners and retain the strongest four.
    all_weights = np.zeros((len(i),len(src.doc['skins'][0]['joints'])))
    for k in (i,j):
        np.add.at(all_weights,(np.arange(len(k))[:,None],joints[k]),weights[k])
    best = np.argsort(-all_weights,axis=1)[:,:4]
    influence = np.take_along_axis(all_weights,best,axis=1)
    influence /= influence.sum(axis=1,keepdims=True)
    for key,old in data.items():
        if key == 'JOINTS_0':
            extra = best
        elif key == 'WEIGHTS_0':
            extra = influence
        else:
            extra = (old[i]+old[j])*.5
            if key == 'NORMAL':
                extra /= np.maximum(np.linalg.norm(extra,axis=1,keepdims=True),1.e-9)
        data[key] = np.vstack((old,extra))
    amplitude = dict(rama=2.7,ketu=2.1,vishvamitra=2.6,janaka=1.7,dasharatha=1.9)
    p, n = data['POSITION'].astype(float), data['NORMAL'].astype(float)
    field = partial(pleats,amount=amplitude[role])
    q, normals = warp(field,p,n)
    g.tri = tri
    retain_seams(g,p,n,q,normals)
    data['POSITION'],data['NORMAL'] = q,normals
    for key,val in data.items():
        pr['attributes'][key] = out.array(val, component=5123 if key=='JOINTS_0' else 5126)
    pr['indices'] = out.array(tri.ravel(),component=5123)


def finish(role):
    from lotus_silk import tailored, folds, support_shins, upper, bind_ribbons
    fitted = WORK/'cast19'/'fitted'/body_name(role)
    src = Source(fitted)
    out = copy_scene(src)
    if role in ('videha', 'malini'):
        bracelets(src, out, role)
    for label, pr in parts(reader(out)):
        if role in ('bride','videha','malini'):
            tailored(role,src,out,pr,label)
        if label == 'CourtSilk' and role == 'janaka':
            g = Surface.read(src, pr)
            p, n = g.p.astype(float), g.n.astype(float)
            corrected, normals = warp(court_silk, p, n)
            retain_seams(g, p, n, corrected, normals)
            pr['attributes']['POSITION'] = out.array(corrected)
            pr['attributes']['NORMAL'] = out.array(normals)
        if label == 'RoadSaffron':
            if role != 'lakshmana':
                lower_silk(src, out, pr, role)
            else:
                g = Surface.read(src, pr)
                p, n = warp(line_of_leg, g.p, g.n)
                pr['attributes']['POSITION'] = out.array(p)
                pr['attributes']['NORMAL'] = out.array(n)
        if label == 'Skin' and role not in ('videha', 'bride', 'malini'):
            calf(src, out, pr)
        if label in ('Drape', 'RoadJourneyBrocade'):
            cloth_light(src, out, pr, label, role)
        if label not in ('Drape', 'Leather', 'RoadIndigo'):
            continue
        g = Surface.read(src, pr)
        p, n = g.p.astype(float), g.n.astype(float)
        area = connected(g)
        selected = area == {'Drape': 1, 'Leather': 5, 'RoadIndigo': 0}[label]
        field = (partial(silk, role=role) if label == 'Drape' else
                 partial(crossing, role=role, leather=label=='Leather'))
        corrected, normals = p.copy(), n.copy()
        corrected[selected], normals[selected] = warp(field, p[selected], n[selected])
        if label == 'Drape':
            folds(g,corrected,normals,role)
            support_shins(src,out,pr,role)
        if label == 'RoadIndigo':
            corrected, normals = warp(line_of_leg, corrected, normals)
        retain_seams(g, p, n, corrected, normals)
        pr['attributes']['POSITION'] = out.array(corrected)
        pr['attributes']['NORMAL'] = out.array(normals)
    if role in ('ketu', 'vishvamitra'):
        mantle(out,role)
    if role in ('videha','bride','malini'):
        upper(out,role)
        bind_ribbons(role,out)
    target = ART/body_name(role)
    save(out, target)
    print(role, target.name, target.stat().st_size)


if __name__ == '__main__':
    for name in ROLES:
        finish(name)
