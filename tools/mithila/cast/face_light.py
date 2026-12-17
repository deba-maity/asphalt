"""Bake near-field sky visibility in a head's own coordinate system.

Source images are diffuse pigment only. Occlusion changes with the
orientation of the face in Godot. The main texture records the first
angular moment and the length stores the escape probability.
"""
import argparse
import time
from surface import (
    Source, Surface, Atlas, Tracer, ART, CACHE, PIVOT, Image, parts, unit,
    dot, mix, smooth, np
)
from eyes import groups


def groom_surface(path):
    # The groom is animated separately from the head. Registered roots
    # shade the temples, hairline and skin beneath the beard. Discard
    # the swinging ends so they cannot paint a shadow across a moving lip.
    with open(path, 'rb') as f:
        count, size = map(int, np.fromfile(f, '<u4', 2))
        positions = np.fromfile(f, '<f4', 3*count).reshape(-1,3)
        f.seek(count*9*4, 1)
        swing = np.fromfile(f, '<f4', 2*count).reshape(-1,2)[:,1]
        f.seek(count*4*4, 1)
        tri = np.fromfile(f, '<i4', size).reshape(-1,3)
        assert (tri>=0).all() and tri.max()<count
        keep = swing[tri].max(1)<.257
        return positions[tri[keep]]


def bake(head, body, out, size=768, rays=512, obstacles=None, groom=None):
    start = time.monotonic()
    head_scene, body_scene = Source(head), Source(body)
    face = Surface.read(head_scene,next(parts(head_scene))[1])
    # A mobile eye turns under the eyelid. Its light response has to follow
    # the lid opening and cannot be painted into the turning pupil.
    base = face.uv[face.tri,0].min(axis=1)>=0.
    left, right = groups(face.p,face.tri[base])
    keep = base & ~(left|right)[face.tri].any(axis=1)
    atlas = Atlas(face, size, keep)
    solids = [face.cloud()[base]]
    for name, primitive in parts(body_scene):
        if obstacles is not None and name not in obstacles:
            continue
        if obstacles is None and name in {'TiedFlowers','Leather','Fletching'}:
            continue
        geo = Surface.read(body_scene,primitive)
        cloud = geo.cloud(-PIVOT)
        solids.append(cloud[cloud[:,:,1].max(1)>-.19])
    if groom is not None:
        solids.append(groom_surface(groom))
    tracer = Tracer(np.concatenate(solids))
    print('Lighting',head.name,len(atlas.p),'samples per direction,',rays,'rays per sample',flush=True)
    # Geometric lift avoids shading the underside of the very polygon
    # from which an oblique sample originates.
    p = atlas.p + .00012*atlas.geometric
    n = unit(.72*atlas.n+.28*atlas.geometric)
    transfer = tracer.irradiance(p,n,rays,reach=.155,lift=.00008)
    opening, bent, near = transfer[:,0], transfer[:,1:4], transfer[:,4]
    # Mild diffusion simulates the skin scatter around the alae, helix and
    # lower lip. Never mix the uncovered, moving eyeball with facial skin.
    open_soft = atlas.blur(opening,size*.0032)
    light = .18*near+.39*opening+.43*open_soft
    normal = unit(atlas.n + 1.55*atlas.blur(bent,size*.0018) / np.maximum(.46,light)[:,None])
    # Support each moving mouth shape by keeping oral contact on the albedo.
    x, y, z = atlas.p.T
    oral = smooth(z,.073,.105)*(1.-smooth(abs(x),.021,.036))*(1.-smooth(abs(y-.026),.004,.014))
    light = light+(np.maximum(.69,light)-light)*oral
    # Lower neck joins a skinned collar, which has its own contact bake.
    neck = 1.-smooth(y,-.038,-.016)
    light += neck * (.90-light)
    data = normal*light[:,None]
    image = atlas.raster(data,padding=18)
    Image.fromarray(np.uint8(np.clip(image*127.+128.,0,255))).save(out,quality=97,method=5)
    np.savez_compressed(CACHE/(out.stem+'-study.npz'),p=atlas.p,n=atlas.n,direction=normal,
                        atlas_y=atlas.index[0],atlas_x=atlas.index[1],access=light,near=near)
    print('Lighting ready', out.name, round(time.monotonic()-start,1), 's',
          np.percentile(light,[10,50,90]).round(3), flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--head',default='road-rama-head.glb')
    parser.add_argument('--body',default='promise-rama.glb')
    parser.add_argument('--output',default='road-rama-scatter.webp')
    parser.add_argument('--size',type=int,default=768)
    parser.add_argument('--rays',type=int,default=512)
    parser.add_argument('--groom')
    a = parser.parse_args()
    bake(ART/a.head,ART/a.body,ART/a.output,a.size,a.rays,groom=a.groom)
