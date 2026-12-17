"""Shape and tessellate Sita's moving portrait, in millimetres in head space."""
from study import np, smooth, unit, dot, shape_quality


def temples(p):
    """Carry the roots of the locks and the ears inwards together."""
    x, y, z = p.T
    side = np.sign(x)*smooth(abs(x), 38., 73.)
    lower = smooth(y, -14., 13.)*(1.-smooth(y, 47., 101.))
    depth = smooth(z, -48., -4.)*(1.-smooth(z, 37., 75.))
    out = p.copy()
    out[:, 0] -= 7.16*side*lower*depth
    return out


def drop_centre(sign):
    return np.array([72.77, 27.76, 33.3] if sign>0 else [-67.21, 27.69, 19.77])


def pendants(p, design):
    # Treat both jhumkas as rigid. The metal runs from a small stud
    # through a hook to the swing bone, with a row of pearls below.
    x, y, z = p.T
    keep = (np.abs(x)>52.) & (y>1.) & (y<62.) & (z>3.) & (z<53.)
    out = design(p)
    for sign in [-1., 1.]:
        where = keep & (x*sign>0.)
        centre = drop_centre(sign)[None]
        out[where] = p[where] + design(centre)-centre
    return out


def hinges(builder, src, design):
    # Head-local offsets in the joint matrices and matching inverse binds
    # keep the pearls attached when the jhumkas accelerate.
    skin = builder.doc['skins'][0]
    binds = src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    rest = np.linalg.inv(binds.astype(float))
    nodes = [builder.doc['nodes'][j] for j in skin['joints']]
    names = [j['name'] for j in nodes]
    parent = binds[names.index('Head')]
    for sign, key in [(1.,'BellL'), (-1.,'BellR')]:
        k = names.index(key)
        point = drop_centre(sign)[None]
        rest[k,:3,3] += (design(point)-point)[0]*.001
        nodes[k]['matrix'] = (parent @ rest[k]).T.ravel().tolist()
    new = np.linalg.inv(rest).transpose(0,2,1)
    skin['inverseBindMatrices'] = builder.array(new.reshape(-1,16))


def swept_hair(p):
    """Take the weight out of the swept waves without exposing the scalp."""
    x, y, z = p.T
    full = smooth(y, 146., 188.)
    high = smooth(y, 131., 190.)
    # Two banks of hair rise from a narrow parting under the gold strand.
    line = (1.-smooth(abs(x), 1., 13.))*smooth(z,-66.,20.)
    arch = np.exp(-((abs(x)-26.)/19.)**2)
    top = p.copy()
    top[:,1] -= high*(5.9+1.34*line-1.62*arch)
    top[:,2] -= 1.06*full*smooth(z,-14.,52.)
    return top


def fine_hair(builder, source, primitive, mesh, field, p, n):
    from study import gradient, PIVOT
    from drape_scan import connected
    islands = connected(mesh)
    local = (mesh.p-PIVOT)*1000.
    attrs = primitive['attributes']
    # Transform tangent and normal as a pair to keep the reflections
    # following each wave. This also preserves the handedness at UV seams.
    original = source.array(attrs['TANGENT'])
    tangent = np.einsum('nij,nj->ni',gradient(field,mesh.p*1000.),original[:,:3])
    tangent = unit(tangent-dot(n,tangent)[:,None]*n)
    attrs['TANGENT'] = builder.array(np.column_stack([tangent,original[:,3]]))
    # Identify the short swept tubes by their construction and location.
    # Thin the last few millimetres and separate each tip at the temple.
    for island in np.unique(islands):
        ids = np.flatnonzero(islands==island)
        if len(ids) not in (90,108):
            continue
        path = local[ids]
        if min(abs(path[:,0]))<55. or min(path[:,2])<40.:
            continue
        rings = ids.reshape(-1,6)
        t = np.linspace(0.,1.,len(rings))
        sign = np.sign(path[0,0])
        centre = p[rings[:,:5]].mean(1)
        radius = p[rings]-centre[:,None,:]
        fade = smooth(t,.14,.86)
        taper = (.79-.23*fade)[:,None,None]
        phase = .38*island + .7*sign
        phase_line = t*7.81+phase
        flow = np.stack([sign*(1.75+.91*np.cos(phase_line)),
                         1.13*np.cos(phase)-1.82*fade,1.15*np.sin(phase_line)],1)
        p[rings] = centre[:,None,:]+radius*taper+.001*(flow*fade[:,None])[:,None,:]


def pleats(mm):
    """Follow the blouse around the ribs and up over both shoulder seams."""
    x,y,z = mm.T
    # Break the radial offset into a broad lift and a narrower return
    # along the low fold. Blend continuously to the stitched ends.
    high = smooth(y,1186.,1282.)*(1.-smooth(y,1373.,1490.))
    front = smooth(z,31.,96.)
    fold = np.exp(-((x-.515*(y-1318.)+1.)/49.)**2)
    lift = front*(high*(5.+3.48*fold)+2.75*np.exp(-((y-1413.)/41.)**2))
    back = (1.-smooth(z,-68.,-29.))
    rear = back*(3.53*np.exp(-((y-1514.)/38.)**2)+3.62*np.exp(-((y-1056.)/45.)**2))
    return mm+np.column_stack((lift*np.tanh(x/109.)*.29,.0*x,lift-rear))


def waist_fold(builder, source, primitive):
    """Let the pelvis carry the fold through the 180-degree return pivot."""
    attrs = primitive['attributes']
    w = source.array(attrs['WEIGHTS_0']).copy()
    joints = source.array(attrs['JOINTS_0']).astype(int)
    names = np.asarray([source.doc['nodes'][j]['name'] for j in source.doc['skins'][0]['joints']])
    # At these three adjacent points the fourth influence changes from
    # the spine to the thigh. Taper the pull across the junction.
    fold = slice(7121,7124)
    assert np.all(names[joints[fold,3]]=='thigh_r')
    assert np.all(names[joints[fold,1]]=='pelvis')
    amount = np.array([.024,.0144,.00504])
    w[fold,3] -= amount
    w[fold,1] += amount
    assert w[fold].min()>=0.
    attrs['WEIGHTS_0'] = builder.array(w)


def shoulder_edge(mesh, p, n):
    """Let the stiff gold selvage relax over the curve of the shoulder."""
    from drape_scan import connected
    panel = np.flatnonzero(connected(mesh)==1).reshape(119,35)
    cloth = p[panel]
    across = unit(cloth[:,-1]-cloth[:,0])
    rise = unit(np.cross(across,np.gradient(cloth.mean(axis=1),axis=0)))
    # The two folded edges roll up sharply along the long pleats.
    # Lay them down slightly on the shoulder, tapering into the fall.
    row = np.arange(len(panel))
    width = smooth(row,44.,54.)*(1.-smooth(row,64.,71.))
    for side in [-1,1]:
        for col,(fall,extend) in enumerate([(7.95,1.35),(4.7,.93),(1.46,.54),(.29,.16)]):
            ids = panel[:,col if side<0 else -1-col]
            p[ids] += (.001*width)[:,None]*(side*extend*across-fall*rise)
    # Turn the weave normals into the new folds, preserving the original
    # pattern along the unmodified centre and at both ends.
    count = np.arange(35)
    outer = (count<=4)|(count>=30)
    tri = mesh.tri[np.isin(mesh.tri[:,0],panel)]
    a,b,c = p[tri].transpose(1,0,2)
    face = np.cross(b-a,c-a)
    normal = np.zeros_like(n)
    for vertex in tri.T:
        np.add.at(normal,vertex,face)
    selected = panel[(width>.0)[:,None]&outer[None,:]]
    n[selected] = unit(normal[selected])


def sleeve_border(mm):
    """Ease the upper roll of each cuff over the gathered silk."""
    x,y,z = mm.T
    u = abs(x)
    # Only the two rigid sleeve trims are above 300 mm in arm space.
    join = smooth(u,309.,324.)*(1.-smooth(u,342.,364.))
    radial = unit(np.column_stack((x*.0,y-1445.74,z+12.19)))
    extra = 7.43+.6*smooth(y,1444.,1494.)
    return mm+(join*extra)[:,None]*radial


def clasp(mesh, p, n):
    """Open the flattened facets on the rigid braid tie, retaining UV seams."""
    from scipy.optimize import minimize
    # The tie is the small separate piece at the back of the waist.
    # A single joint carries it, so the rest-space repair holds in motion.
    x,y,z = p.T
    ids = np.flatnonzero((abs(x)<.1) & (y<1.35) & (z<-.11))
    select = np.isin(mesh.tri,ids).all(1)
    tri = mesh.tri[select]
    assert len(ids)==69 and np.isin(mesh.tri[~select],ids).sum()==0
    q = shape_quality(p,n,tri)
    if q.min()>.02:
        return
    # Treat duplicates as a single point. Only solve for vertices on
    # a narrow facet, checking the whole ring of neighbours each time.
    _,seam = np.unique(p[ids].round(7),axis=0,return_inverse=True)
    seam = seam.ravel()
    active = np.unique(seam[np.isin(ids,tri[q<.06])])
    where, slot = np.where(seam[:,None]==active[None,:])
    work = p.astype(float)
    def score(offset):
        work[ids[where]] = p[ids[where]]+.001*offset.reshape(-1,3)[slot]
        return shape_quality(work,n,tri)-.037
    result = minimize(lambda d:d@d,np.zeros(len(active)*3),jac=lambda d:2.*d,
                      method='SLSQP',constraints=[dict(type='ineq',fun=score)],
                      options={'ftol':1.e-8})
    assert result.success and score(result.x).min()>-.0001
    assert np.linalg.norm(result.x.reshape(-1,3),axis=1).max()<.68
    p[ids] = work[ids]


def palm(builder,src,primitive):
    # Fitted on the court, walking and wedding tracks. Spread load
    # between the two thumb joints and the wrist helper at full flex.
    # The two sides of a texture seam must receive identical weights.
    attrs=primitive['attributes']
    weights=src.array(attrs['WEIGHTS_0']).copy()
    values=[
        ([1393],[.63369264,.36630733,0.,0.]),
        ([1443],[.59283341,.40716656,0.,0.]),
        ([1444],[.55606469,.42977153,.01416376,0.]),
        ([1601],[.68446045,.25273753,.04617064,.01663137]),
        ([1902],[.54389047,.2820369,.13790914,.03616349]),
        ([1891,1905],[.5726487,.39072171,.02071503,.01591456]),
        ([1906],[.51782056,.34064118,.10166406,.03987421]),
        ([1890,1907],[.64009636,.34230399,.01759968,0.]),
        ([2009],[.64533839,.34391155,.00751149,.00323858]),
        ([2119,2131],[.56965751,.41256942,.01777307,0.]),
        ([2120,2139],[.77904148,.19501458,.02594394,0.])]
    for ids,row in values:
        assert np.max(abs(weights[ids]-row))<.08 and abs(sum(row)-1.)<.000001
        weights[ids]=row
    attrs['WEIGHTS_0']=builder.array(weights)


def contour(p):
    """Keep the eyelid, lashes, cornea and tear film in one continuous field."""
    x, y, z = p.T
    u = abs(x)
    side = np.tanh(x/9.)
    def curve(a, b, rx, ry):
        return np.exp(-((u-a)/rx)**2-((y-b)/ry)**2)
    front = smooth(z, 24., 76.)
    # Soften the change of plane just below the malar prominence. Carry
    # the cheek into the jaw and round the underside of the chin.
    jaw = curve(40., 32., 25., 28.)
    chin = curve(4., 1., 22., 12.)
    arch = curve(49., 67., 17., 14.)
    dx = 5.95*jaw-1.46*arch+1.16*curve(26., 9., 16., 14.)
    dy = -1.22*chin+.49*curve(35., 12., 12., 16.)
    dz = 2.29*jaw-.95*arch+.54*chin+1.17*curve(28., 79., 18., 9.)
    # Leave the dental arch and oral lining untouched. Put the small
    # amount of extra fullness on the outer vermilion.
    oral = 1.-(1.-smooth(u, 18., 36.))*smooth(y, 9., 17.)*(1.-smooth(y, 38., 49.))
    # Do not pull apart the nostril margins when filling the cheek.
    dx *= front*oral*smooth(u, 18., 36.)
    dy *= front*oral
    dz *= front*oral*smooth(u, 17., 33.)
    dz += .63*curve(8., 31., 15., 8.)*smooth(z, 109., 115.)
    # Taper at either end of the lid opening. Bring the brow ridge into
    # the upper arch without scaling the nose or moving the temples.
    eye = curve(31., 94., 23., 12.)*smooth(z, 60., 83.)
    dx += (u-31.)*.095*eye
    dy += ((y-94.)*.148+(u-31.)*.034)*eye
    dy += 1.75*curve(42., 114., 16., 8.)*smooth(z, 72., 92.)
    bridge = curve(4., 78., 10., 21.)*smooth(z, 99., 114.)
    dx -= .52*bridge
    dz += 1.15*bridge
    keep = smooth(y, -18., -7.)*(1.-smooth(y, 114., 126.))*(1.-smooth(u, 57., 69.))
    # The dark scalp cap shares the exact displacement of the swept locks.
    return swept_hair(temples(p + keep[:, None]*np.stack((side*dx, dy, dz), axis=1)))


class NosePin:
    """A small flower in gold, attached to the left ala through every morph."""
    def __init__(self, p, n, tri):
        point = np.array([13.7, 62., 116.9])*.001
        # Select a local patch on the outward slope. Averaging the normals
        # over this patch damps little flips when the nostril moves.
        d = np.linalg.norm(p-point, axis=1)
        self.ids = np.flatnonzero((d<.0041) & (n[:,2]>.18))
        weight = np.exp(-(d[self.ids]/.00181)**2)
        self.shares = weight/sum(weight)
        assert len(self.ids)>4
        self.v, self.n, self.tex, self.tri = [], [], [], []
        def stone(location, radii, value, sides):
            start = len(self.v)+len(p)
            for z in [-.86,0.,.81]:
                for step in range(sides):
                    angle = step*2.*np.pi/sides
                    r = np.sqrt(1.-z*z)
                    direction = np.array([r*np.cos(angle),r*np.sin(angle),z])
                    self.v.append(location + radii*direction)
                    self.n.append(direction/radii)
                    self.tex.append([-.735,value])
            for layer in range(2):
                for i in range(sides):
                    a = start+i+layer*sides
                    b = start+(i+1)%sides+layer*sides
                    self.tri.extend([(a,b,a+sides), (b,b+sides,a+sides)])
            cap = start+2*sides
            for i in range(1,sides-1):
                self.tri.extend([(start,start+i+1,start+i), (cap,cap+i,cap+i+1)])
        stone([0.,0.,.39], [1.92,1.92,.82], .0, 10)
        for i in range(6):
            theta = i*np.pi/3.
            stone([1.68*np.cos(theta),1.68*np.sin(theta),.68], [.65,.65,.69], .0, 5)
        stone([.0,.0,1.03],[1.09,1.09,.78], 1., 8)
        self.tri = np.vstack([tri, self.tri])

    def attach(self, p, n):
        centre = self.shares@p[self.ids]
        front = unit(self.shares@n[self.ids])
        side = unit(np.cross([0.,1.,0.],front))
        rotation = np.stack([side,np.cross(front,side),front])
        q = np.vstack([p, centre+.001*np.array(self.v)@rotation])
        return q, np.vstack([n,unit(self.n@rotation)])


class Silhouette:
    """Split only the visible long edges. Share each midpoint across its faces."""
    def __init__(self, surface, rest, normal, seam):
        self.seam = np.flatnonzero(seam)
        tris = surface.tri
        edges = np.sort(tris[:, [[0,1], [1,2], [2,0]]].reshape(-1, 2), axis=1)
        unique, index, count = np.unique(edges, axis=0, return_inverse=True, return_counts=True)
        a, b = unique.T
        length = np.linalg.norm((rest[a]-rest[b])*1000., axis=1)
        x, y, z = ((rest[a]+rest[b])*500.).T
        # Avoid seams, openings, the iris chart and the internal mouth.
        skin = (surface.uv[unique, 0] > .02).all(1) & (surface.uv[unique, 1] < .69).all(1)
        rim = (abs(x)>26.) & (abs(x)<77.) & (z>17.) & (y<95.) & (y> -10.)
        chin = (y<16.) & (y> -11.) & (z>49.)
        threshold = np.where(chin, 4.45, np.where(abs(x)>44., 5., 6.))
        mask = (count==2) & skin & (rim|chin) & (length>threshold)
        mask &= (y<83.) | (abs(x)>53.)
        mask &= (abs(x)>35.) | (z>86.) | (y<16.)
        mask &= dot(normal[a], normal[b]) > .57
        self.a, self.b = unique[mask].T
        marks = np.full(len(unique), -1, dtype=int)
        marks[mask] = len(rest)+np.arange(sum(mask))
        points = marks[index.reshape(-1, 3)]
        new, parent = [], []
        for k, (triangle, mids) in enumerate(zip(tris, points)):
            n = np.count_nonzero(mids>=0)
            if n==0:
                new.append(triangle)
            elif n==3:
                i, j, l = triangle
                m, r, s = mids
                new.extend([(i,m,s), (m,j,r), (r,l,s), (m,r,s)])
            elif n==1:
                offset = int(np.argmax(mids))
                i, j, l = np.roll(triangle, -offset)
                m = mids[offset]
                new.extend([(i,m,l), (m,j,l)])
            else:
                offset = (int(np.argmin(mids))+1)%3
                i, j, l = np.roll(triangle, -offset)
                m, r, _ = np.roll(mids, -offset)
                new.append((m,j,r))
                # Split the remaining quadrilateral on the shorter diagonal.
                if np.linalg.norm(rest[i]-rest[j]) > np.linalg.norm(rest[l]-rest[j]):
                    new.extend([(i,m,r), (r,l,i)])
                else:
                    new.extend([(m,r,l), (l,i,m)])
            parent.extend([k]*(n+1))
        self.tri = np.array(new)
        self.parent = np.array(parent)

    def between(self, data):
        return np.vstack([data, (data[self.a]+data[self.b])*.5])

    def curve(self, p, n):
        # Cubic midpoint with endpoint tangents projected onto the skin.
        # Limit its rise, even on an extreme phoneme or smile.
        a, b = self.a, self.b
        along = p[b]-p[a]
        bend = (dot(n[b], along)[:, None]*n[b] - dot(n[a], along)[:, None]*n[a])*.115
        bend *= np.minimum(1., .00042/np.maximum(np.linalg.norm(bend,axis=1), 1.e-11))[:, None]
        return np.vstack([p, (p[a]+p[b])*.5+bend]), unit(self.between(n))

    def bake(self, builder, source, primitive, mesh, sculpt, expression):
        attrs = primitive['attributes']
        p, n = sculpt(mesh.p, mesh.n)
        before = shape_quality(mesh.p, mesh.n, mesh.tri)
        p, n = self.curve(p, n)
        quality = shape_quality(p, n, self.tri)
        changed = (quality<0.) & (before[self.parent]>0.)
        if changed.any():
            raise ValueError(('Turned face', self.parent[changed].tolist()[:12]))
        pin = NosePin(p, n, self.tri)
        p, n = pin.attach(p, n)
        if np.min(shape_quality(p, n, pin.tri[len(self.tri):]))<0.:
            raise ValueError('Turned setting')
        attrs['POSITION'] = builder.array(p)
        attrs['NORMAL'] = builder.array(n)
        for key in ('TEXCOORD_0', 'COLOR_0'):
            extra = pin.tex if key=='TEXCOORD_0' else np.ones((len(pin.v),4))
            attrs[key] = builder.array(np.vstack([self.between(source.array(attrs[key])),extra]))
        primitive['indices'] = builder.array(pin.tri.ravel(), component=5123)
        for key in primitive['targets']:
            dp = expression(source, key['POSITION'])
            dn = expression(source, key['NORMAL'])
            q, m = sculpt(mesh.p+dp, mesh.n+dn)
            q, m = pin.attach(*self.curve(q, m))
            q[self.seam] = p[self.seam]
            assert np.isfinite(m).all() and np.linalg.norm(q-p,axis=1).max() < .085
            key['POSITION'] = builder.array(q-p)
            key['NORMAL'] = builder.array(m-n)
        print('Portrait', len(p), 'vertices,', len(self.a), 'additional curved edges')
