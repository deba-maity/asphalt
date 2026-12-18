"""Re-tailor Chapter I's named supporting cast from their approved base.
Keep the skin, beading and layers continuous through each fitted section.
"""
import subprocess
from study import (ART, ROOT, WORK, Source, Surface, body_name, copy_scene,
                   gauss, np, parts, reader, save, shape_quality, smooth, warp)

SOURCE = '695c3267fbf22273285bb22aa6f9a41e437a4456'


def fit(mm, role):
    x, y, z = mm.T
    a = abs(x)
    piper = role == 'malini'
    # Match the belt on all its layers. The hanging end of Janaka's silk
    # is allowed a little more air behind the cream dhoti.
    waist = gauss((y-1040.)/157.)
    seat = smooth(y,302.,600.)*(1.-smooth(y,841.,1114.))
    hip = smooth(y,305.,545.)*(1.-smooth(y,821.,1068.))
    back = smooth(-z,16.,146.)
    front = smooth(z,14.,135.)
    rear = {'malini':.171, 'vishvamitra':.194, 'janaka':.16, 'dasharatha':.147, 'ketu':.148}[role]
    fullness = {'malini':.104, 'vishvamitra':.18, 'janaka':.167, 'dasharatha':.137, 'ketu':.117}[role]
    # Shoulders remain broad. Support the underarm seam with a rounder
    # deltoid, reducing the pointed line from breastbone to shoulder.
    chest = smooth(y,999.,1250.)*(1.-smooth(y,1441.,1530.))
    rib = (1.-smooth(a,114.,235.))*front*chest
    sleeve = smooth(a,161.,246.)*(1.-smooth(a,295.,428.))*gauss((y-1448.)/105.)
    silhouette = smooth(a,77.,151.)*(1.-smooth(a,241.,272.))
    side = waist*silhouette*(.047 if piper else .019)
    dx = x*(-fullness*hip+side)+np.sign(x)*sleeve*3.5
    dy = sleeve*(y-1445.)*(.075 if piper else .113)
    dz = z*(-rear*back*seat-.047*front*hip)+.107*sleeve*(z+14.)
    dz -= rib*(.09*z+gauss((y-1417.)/84.)*9.)*(.57 if piper else 1.)
    dz += .059*waist*z*(1.-smooth(a,159.,225.))
    if piper:
        # Keep her pleats vertical and the border clear of her front foot.
        dx -= .045*x*gauss((y-317.)/246.)
        dz -= .067*z*gauss((y-388.)/233.)
    return np.column_stack((x+dx,y+dy,z+dz))


def preserve_folds(geo, rest, n, pos, normal):
    # A long, narrow triangle on a pleat can turn inside out even with a
    # positive continuous Jacobian. Restore its signed area by distributing
    # a minimum-length correction across the three corners and UV copies.
    tri = geo.tri
    before = shape_quality(rest, n, tri)
    fixed = pos.copy()
    for _ in range(12):
        quality = shape_quality(pos, normal, tri)
        bad = tri[(before>0.) & (quality<.0)]
        if not len(bad):
            return
        for face in bad:
            a,b,c = pos[face]
            axis = normal[face].sum(0)
            axis /= max(np.linalg.norm(axis),1.e-9)
            gradient = np.cross(np.stack([b-c,c-a,a-b]),axis)
            area = np.dot(np.cross(b-a,c-a),axis)
            if area>=0.:continue
            change = (2.e-10-1.14*area)*gradient/max(1.e-12,np.sum(gradient**2))
            for i, d in zip(face,change):
                pos[(rest==rest[i]).all(1)] += d
    raise ValueError(('fold did not settle',len(bad),abs(fixed-pos).max()))


def cut(role):
    name = body_name(role)
    file = WORK/('house-' + name)
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(subprocess.check_output(
        ['git','show',SOURCE+':ramayana/mithila/space/art/'+name], cwd=ROOT,
        creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0)))
    src = Source(file)
    body = copy_scene(src)
    for label, part in parts(reader(body)):
        geo = Surface.read(src, part)
        p, n = geo.p.astype(float), geo.n.astype(float)
        pos, normal = warp(lambda v:fit(v,role),p,n)
        if abs(pos-p).max() < 1.e-5:
            continue
        preserve_folds(geo,p,n,pos,normal)
        folds = (shape_quality(pos,normal,geo.tri)<0) & (shape_quality(p,n,geo.tri)>0)
        print(role,label,'max mm',np.rint(abs(pos-p).max(0)*1000),'flipped',folds.sum())
        part['attributes']['POSITION']=body.array(pos)
        part['attributes']['NORMAL']=body.array(normal)
    save(body,ART/name)


if __name__ == '__main__':
    for identity in ('malini','janaka','vishvamitra','dasharatha','ketu'):
        cut(identity)
