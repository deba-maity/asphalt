"""Bake motion-tested contact shading for the three Chapter I outfits.

Each channel of the output corresponds to one assembly. The body uses
the same neck boundary as the face, so both bakes approach the same
visibility at the seam. Temporary movement shadows are rejected by taking
a robust upper estimate of ambient light across the performed poses.
"""
import argparse
import json
import time
from surface import ART, CACHE, PIVOT, Source, Surface, Atlas, Tracer, Image, np, unit, parts, smooth, dot


def posed(source, pose):
    rig = source.doc['skins'][0]
    nodes = source.doc['nodes']
    names = [nodes[i]['name'] for i in rig['joints']]
    basis = np.array([pose['bones'][n] for n in names], np.float32).transpose(0,2,1)
    for label, primitive in parts(source):
        if label in ('Leather','Fletching') and pose['scene']!='road':
            continue
        if label=='TiedFlowers' and pose['scene']!='wedding':
            continue
        geo = Surface.read(source,primitive)
        a = primitive['attributes']
        bones = source.array(a['JOINTS_0']).astype(int)
        w = source.array(a['WEIGHTS_0'])
        m = np.einsum('nkij,nk->nij',basis[bones],w)
        geo.p = np.einsum('nij,nj->ni',m[:,:,:3],geo.p)+m[:,:,3]
        geo.n = unit(np.einsum('nij,nj->ni',m[:,:,:3],geo.n))
        yield label,geo


def assembly(source, portrait, pose):
    head = Surface.read(portrait,next(parts(portrait))[1])
    matrix = np.asarray(pose['bones']['Head'],dtype='f').T
    head.p = (head.p+PIVOT) @ matrix[:,:3].T+matrix[:,3]
    cast = dict(posed(source,pose))
    triangles = [head.cloud()] + [item.cloud() for item in cast.values()]
    if pose['clip'].endswith(('Drummer','Pulse')):
        # The instrument shades the fingers, the lower forearm and the sash.
        with open(CACHE/'drum-prop.bin','rb') as f:
            n,count=np.fromfile(f,'<u4',2)
            points=np.fromfile(f,'<f4',3*n).reshape(n,3)
            f.seek(int(n)*9*4,1)
            ids=np.fromfile(f,'<i4',count).reshape(-1,3)
        theta=1.33
        x,y,z=points.T
        rise=.0115*np.cos(pose['time']*4.*np.pi/1.28187192) if pose['clip'].endswith('PaceDrummer') else .0
        world=np.stack([.04+x*np.cos(theta)-y*np.sin(theta),.94+rise+x*np.sin(theta)+y*np.cos(theta),.294+z],1)
        triangles.append(world[ids].astype('f'))
    return cast, Tracer(np.concatenate(triangles))


def sample(atlas, model, tracer, rays, seed):
    p = atlas.interpolate(model.p)
    n = unit(atlas.interpolate(model.n))
    a,b,c = model.p[atlas.ids].transpose(1,0,2)
    geometric = unit(np.cross(b-a,c-a))
    geometric[dot(n,geometric)<0]*=-1.
    n = unit(.82*n+.18*geometric)
    visibility = tracer.irradiance(p+.00023*geometric,n,rays,reach=.229,seed=seed,lift=.00029)
    return .76*visibility[:,0]+.24*visibility[:,4]


def bake(size=1024,rays=256,role='rama',label='Skin',outfile='road-rama-contact.webp',limit=0,source_path=None,head_path=None):
    start = time.monotonic()
    source = Source(ART/(source_path or 'promise-'+role+'.glb'))
    portrait = Source(ART/(head_path or 'road-rama-head.glb'))
    poses = json.loads((CACHE/(role+'-poses.json')).read_text())
    geo = Surface.read(source,dict(parts(source))[label])
    atlas = Atlas(geo,size)
    print('Baking contact across',len(atlas.p),'texels at',rays,'rays each',flush=True)
    target = ART/outfile
    readings = {scene:[] for scene in ['road','janaka','wedding']}
    wedding = Source(ART/'promise-bride.glb') if role=='sita' else source
    if role=='sita':
        readings['road']=readings['janaka']
    if role not in ('rama','lakshmana','sita'):
        used={row['scene'] for row in poses}
        for key in readings:
            if key not in used:readings[key]=readings[poses[0]['scene']]
    # Start with one representative of each wardrobe before testing extremal poses.
    order = [1,23,41, 4,27,50, 9,32,47, 16,29,54, 7,35,44, 12,37,52, 20,25,55]
    if role!='rama':
        order=[0,9,18,3,12,21,4,13,22]
    if role=='sita':
        # Sample the handoff, one open arm, and the fingers folded in
        # front of the waist before repeating a similar rest or footfall.
        order=[0,9,29,4,15,22,1,19,32,6,25,30,5,10,20,7,24,31,3,17,27]
    order=[k for k in order if k<len(poses)]
    order.extend(k for k in range(len(poses)) if k not in order)
    order = order[:limit or len(order)]
    y = atlas.p[:,1]
    join = smooth(y,1.541,1.59)
    for k,i in enumerate(order):
        pose = poses[i]
        cast,tracer = assembly(wedding if pose['scene']=='wedding' else source,portrait,pose)
        visibility = sample(atlas,cast[label],tracer,rays,113+i)
        readings[pose['scene']].append(visibility)
        print('frame',k+1,'of',len(order),pose['scene'],pose['clip'],round(time.monotonic()-start,1),'s',flush=True)
        if (k+1 in (3,12,21) or k+1==len(order)) and all(readings.values()):
            layers = []
            for scene, measured in readings.items():
                stable = np.asarray(measured)
                contact = .40*stable.mean(0)+.60*np.quantile(stable,.68,axis=0)
                # Keep the jaw/collar union identical for all three assemblies.
                contact = contact*(1.-join)+.90*join
                soft = atlas.blur(contact,size*.0029)
                layers.append(.58*soft+.42*atlas.blur(contact,size*.00085))
            texture = atlas.raster(np.stack(layers,axis=-1),padding=11,background=1.)
            stage = target.with_suffix('.stage')
            Image.fromarray(np.uint8(np.clip(texture*255,0,255))).save(stage,format='WEBP',quality=98,method=5)
            stage.replace(target)
            print('Stored',target.name,flush=True)


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--size',type=int,default=1024)
    parser.add_argument('--rays',type=int,default=256)
    parser.add_argument('--limit',type=int,default=0)
    parser.add_argument('--output',default='road-rama-contact.webp')
    parser.add_argument('--source')
    parser.add_argument('--head')
    parser.add_argument('--role',default='rama')
    parser.add_argument('--label',default='Skin')
    args=parser.parse_args()
    bake(args.size,args.rays,args.role,args.label,args.output,args.limit,args.source,args.head)
