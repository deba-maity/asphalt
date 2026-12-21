"""Orthographic Embree bake of the procedural models in botany.py.

Stratify primary coverage over each texel. Trace a broad key through the
individual petals and a cosine-weighted hemisphere for open-sky light.
Only the colour and coverage of the rendered branch are needed at runtime.
"""
from botany import Model, unit, v, np, Path
from surface import Tracer
import argparse
import time

CACHE=Path(__file__).resolve().parents[2]/'cache/grove19'
SUN=unit(v(-.52,.86,.63))

def sample(scene,colours,origin,rng,count):
    result=scene.scene.run(origin,np.broadcast_to([0.,0.,-1.],origin.shape).astype('f'),output=1)
    valid=np.flatnonzero(result['primID']>=0)
    indices=result['primID'][valid]
    u=result['u'][valid,None]
    t=result['v'][valid,None]
    n=unit(result['Ng'][valid])
    n[n[:,2]<0]*=-1
    p=origin[valid].copy()
    p[:,2]-=result['tfar'][valid]
    diffuse=colours[indices,0]*(1.-u-t)+colours[indices,1]*u+colours[indices,2]*t
    direct=n@SUN
    gleam=np.maximum(0.,n@unit(SUN+v(z=1.)))**24
    key=np.empty(len(p))
    sky=np.empty(len(p))
    for j in range(0,len(p),8192):
        sl=slice(j,j+8192)
        normal=n[sl]
        pts=p[sl]
        rays=normal[:,None,:]+unit(rng.standard_normal((len(pts),count,3)))
        rays=unit(rays.reshape(-1,3))
        starts=np.repeat(pts+.00008*normal,count,axis=0)
        cover=scene.first(starts,rays,.382).reshape(len(pts),count)
        sky[sl]=np.mean(.312+.688*np.sqrt(cover/.382),axis=1)
        rays=unit(SUN+rng.normal(0.,.178,(len(starts),3)))
        offset=np.where(direct[sl,None]>.0,.00012,-.00012)
        distance=scene.first(np.repeat(pts+normal*offset,count,axis=0),rays,1.26)
        key[sl]=np.mean((distance.reshape(len(pts),count)>1.25),axis=1)
    wrap=np.maximum(direct*.75+.25,0.)+.52*np.maximum(-direct,0.)
    bounce=(.182+.319*sky+.058*n[:,1])[:,None]*np.array([.881,.958,1.109])
    light=bounce+((.152+.733*key)*(.297+.83*wrap))[:,None]*np.array([1.115,1.052,.866])
    value=diffuse*diffuse*light+(.047*gleam*key)[:,None]+(.038*diffuse)*sky[:,None]
    return valid,value

def render(tile,size,spp,rays):
    p,tri,c=Model(tile).build()
    scene=Tracer(p[tri])
    colours=c[tri].astype('f')
    rng=np.random.default_rng(26712+tile)
    mid=np.mgrid[:size,:size].reshape(2,-1).T[:,::-1]
    accum=np.zeros((size*size,4),dtype='f')
    offset=rng.random((len(mid),2))
    for i in range(spp):
        shift=(offset+np.array([.7548776662,.56984029])*i)%1.
        xy=((mid+shift)/size-.5)*[1.,-1.]
        pos=np.column_stack([xy,np.ones(len(mid))*1.6]).astype('f')
        valid,radiance=sample(scene,colours,pos,rng,rays)
        accum[valid,:3]+=radiance
        accum[valid,3]+=1.
    accum[:,:3]=np.sqrt(accum[:,:3]/np.maximum(1.,accum[:,3,None]))
    accum[:,3]/=spp
    print('Tile',tile,'triangles',len(tri),'fill',round(float(accum[:,3].mean()),3),flush=True)
    return np.uint8(np.clip(accum*255.+.5,.0,255.)).reshape(size,size,4)

def main(args):
    CACHE.mkdir(exist_ok=True,parents=True)
    start=time.monotonic()
    atlas=np.empty((4*args.size,4*args.size,4),dtype=np.uint8)
    for i in range(16):
        path=CACHE/f'{args.name}-{i:02d}.tile'
        if args.resume and path.exists():
            data=np.fromfile(path,dtype=np.uint8).reshape(args.size,args.size,4)
        else:
            data=render(i,args.size,args.samples,args.rays)
            data.tofile(path)
            print('Time',round(time.monotonic()-start,1),'s',flush=True)
        x=(i%4)*args.size
        y=(i//4)*args.size
        atlas[y:y+args.size,x:x+args.size]=data
    atlas.tofile(CACHE/(args.name+'.bin'))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--name',default='sprays')
    parser.add_argument('--size',type=int,default=512)
    parser.add_argument('--samples',type=int,default=24)
    parser.add_argument('--rays',type=int,default=12)
    parser.add_argument('--resume',action='store_true')
    main(parser.parse_args())
