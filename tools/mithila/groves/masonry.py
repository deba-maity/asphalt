"""Bake sky visibility and quarter-turn shadows on major structures.

Keep the same authored geometry and UVs for sandstone, paint, brass and
textiles. Only the second UV set and the visibility coefficients are new.
The high sampling rate is exclusively for offline production.
"""
from branches3d import ART, CACHE, Source, Path, unit, np
from surface import Tracer, Surface, Atlas
from time import monotonic
import argparse
import subprocess
import struct

TOOLS=Path(__file__).resolve().parents[2]
SITES=dict(Manor=(0,0,2),House=(2,0,2),Arch=(0,2,1),Tower=(1,2,1),
           Dome=(2,2,1),Fountain=(3,2,1),Silks=(0,3,1),
           Pots=(1,3,1),Sweets=(2,3,1),Flowers=(3,3,1))
def charts(src):
    python=next((TOOLS/'cache/blender').glob('*/4.5/python/bin/python.exe'))
    files=[]
    for name,(_,_,size) in SITES.items():
        a=next(m for m in src.doc['meshes'] if m['name']==name)['primitives'][0]
        path=CACHE/('sun-'+name+'.npz')
        p=src.array(a['attributes']['POSITION'])
        t=src.array(a['indices']).reshape(-1,3)
        np.savez(path,pos=p,faces=t,span=size*512)
        files.append(str(path))
    subprocess.run([str(python),'-u',str(Path(__file__).with_name('masonry_uv.py')),*files],check=True)

def radiance(surface,pixels,tracer,count):
    p=pixels.p
    n=pixels.geometric
    sky=tracer.irradiance(p,n,count,2.6,cache=False,lift=.00231)
    exposure=.765*sky[:,0]+.235*sky[:,4]
    exposure*=.761+.239*np.clip((p[:,1]+.062)/.446,.0,1.)
    output=np.empty((len(p),4),dtype='f')
    rng=np.random.default_rng(327)
    sun=unit(np.array([-.491,1.,.756]))
    samples=max(8,count//3)
    for k in range(4):
        cosine=n@sun
        faces=np.flatnonzero(cosine>.001)
        penumbra=np.ones(len(p),'f')
        for j in range(0,len(faces),4096):
            sl=faces[j:j+4096]
            incident=unit(sun+rng.normal(0.,.0318,(len(sl)*samples,3)))
            start=np.repeat(p[sl]+.002431*n[sl],samples,axis=0)
            distance=tracer.first(start,incident,11.).reshape(-1,samples)
            penumbra[sl]=np.mean(distance>10.99,axis=1)
        direct=.389+.611*penumbra
        blend=np.clip(cosine+.12,0.,1.)*.82
        shade=(1.-blend)+blend*direct
        output[:,k]=(.168+.824*exposure**.782)*shade
        sun=np.array([-sun[2],sun[1],sun[0]])
    return pixels.blur(output,.566)

def bake(src,span,samples):
    start=monotonic()
    frame=np.full((span*4,span*4,4),255,dtype=np.uint8)
    with (CACHE/'stonework.bin').open('wb') as dest:
        dest.write(struct.pack('<I',len(SITES)))
        for name,(x,y,factor) in SITES.items():
            side=span*factor
            mapped=np.load(CACHE/('sun-'+name+'.uv.npz'))
            mesh=next(m for m in src.doc['meshes'] if m['name']==name)
            prim=mesh['primitives'][0]
            original=Surface.read(src,prim)
            ids,tri,uv=mapped['original'],mapped['faces'],mapped['uv']
            assert np.array_equal(ids[tri],original.tri)
            colour=src.array(prim['attributes']['COLOR_0'])[ids]
            obj=Surface(original.p[ids],original.n[ids],uv,tri)
            pixels=Atlas(obj,side)
            tracer=Tracer(obj.cloud())
            j,i=span*y,span*x
            values=radiance(obj,pixels,tracer,samples)
            frame[j:j+side,i:i+side]=np.uint8(pixels.raster(values,padding=8,background=1.)*255.+.5)
            address=(uv*factor+[x,y])/4.
            data=np.column_stack((obj.p,obj.n,original.uv[ids],colour,address))
            assert data.shape[1]==14 and np.isfinite(data).all()
            dest.write(struct.pack('<III',len(name),len(ids),len(tri)))
            dest.write(name.encode('ascii'))
            dest.write(data.astype('<f4').tobytes())
            # The source GLB indices are counterclockwise.
            dest.write(tri[:,::-1].astype('<i4').tobytes())
            print(name,side,len(pixels.p),'texels',round(float(values.mean()),4),'visibility',
                round(monotonic()-start,2),'s',flush=True)
    frame.tofile(CACHE/'foreshade.bin')

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--reuse',action='store_true')
    parser.add_argument('--tile',type=int,default=512)
    parser.add_argument('--samples',type=int,default=192)
    args=parser.parse_args()
    source=Source(ART/'promise-kit.glb')
    if not args.reuse:charts(source)
    bake(source,args.tile,args.samples)
