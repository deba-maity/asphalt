"""Repack the moving skin while preserving the position and four influences
of every triangle corner. Apply only after the pose fitting and silk bakes.
"""
import argparse
import os
import subprocess
import shutil
from surface import np, ART, ACTORS, TOOLS, CACHE, Surface, Source, reader, parts, copy_scene, save
from surface import Atlas, unit, dot, smooth, mix, Image
from scipy.ndimage import gaussian_filter
from neck import image_sample
from skin import tone
from torso_paint import project


def keep_original(role,label):
    file='promise-'+role+'.glb'
    src=Source(ART/file)
    s=Surface.read(src,dict(parts(src))[label])
    np.savez(CACHE/(role+'-uv.npz'),p=s.p,tri=s.tri)
    shutil.copy2(ART/file,CACHE/('prior-'+file))
    if role=='rama':
        for x in ['skin','skin-normal','contact']:
            name='road-rama-'+x+'.webp'
            shutil.copy2(ART/name,CACHE/('prior-'+name))


def unwrap(role):
    python=next((TOOLS/'cache/blender').glob('*/4.5/python/bin/python.exe'))
    subprocess.run([str(python),str(TOOLS/'mithila/cast/islands.py'),str(CACHE/(role+'-uv.npz')),
                    str(CACHE/(role+'-charts.npz'))],check=True)


def chart(role,label):
    name='promise-'+role+'.glb'
    packed=np.load(CACHE/(role+'-charts.npz'))
    origin,t,uv=packed['origin'],packed['tri'],packed['uv']
    src=Source(CACHE/('prior-'+name))
    body=Surface.read(src,dict(parts(src))[label])
    assert np.all(body.tri==origin[t])
    b=copy_scene(src)
    if role=='rama':
        # The original images remain in use by the company. Bind the
        # unique charts to Rama's own mesh without remapping their UVs.
        for item in b.doc.get('images',[]):
            if item.get('uri','').startswith('road-rama-skin'):
                item['uri']=item['uri'].replace('road-rama-skin','road-rama-complexion')
    dest=dict(parts(reader(b)))[label]
    for key,ref in dest['attributes'].items():
        spec=src.doc['accessors'][ref]
        values=uv if key=='TEXCOORD_0' else src.array(ref)[origin]
        dest['attributes'][key]=b.array(values,spec['type'],spec['componentType'])
    dest['indices']=b.array(t.ravel(),'SCALAR',5123)
    save(b,CACHE/('clean-'+name))
    return Surface(body.p[origin],body.n[origin],uv,t),body.uv[origin]


def install(role):
    prefix='road-rama-' if role=='rama' else role+'-'
    files=['promise-'+role+'.glb']+[prefix+x+'.webp' for x in ['skin','skin-normal','contact']]
    for f in files:
        if not (CACHE/('clean-'+f)).is_file():raise FileNotFoundError(f)
    for f in files:
        target=f.replace('road-rama-skin','road-rama-complexion')
        shutil.copy2(CACHE/('clean-'+f),ART/target)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--role',default='rama')
    parser.add_argument('--label',default='Skin')
    parser.add_argument('--do',default='prepare,unwrap,chart,paint')
    args=parser.parse_args()
    jobs=args.do.split(',')
    if 'prepare' in jobs:keep_original(args.role,args.label)
    if 'unwrap' in jobs:unwrap(args.role)
    if 'chart' in jobs or 'paint' in jobs:
        body,former=chart(args.role,args.label)
    if 'paint' in jobs:
        from skin_paint import paint
        paint(body,former,args.role)
    if 'install' in jobs:install(args.role)
