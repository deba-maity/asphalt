"""Bake the new crowns against the same light direction as the stonework.

Cast through the gaps in the leaf cutouts. The trunk is an opaque mesh.
R and G carry the two species, four quarter turns per species. A sparse
angular sampling of the sun disc gives penumbrae that broaden with height.
"""
from branches3d import canopy, Source, ART, CACHE, np, v, unit
from surface import Tracer
import argparse
import time

def crown_mesh(source,kind):
    p,t=canopy(source,kind,False)
    a=next(m for m in source.doc['meshes'] if m['name']==kind)['primitives'][0]
    stem=source.array(a['attributes']['POSITION'])
    wood=source.array(a['indices']).reshape(-1,3)
    tri=np.vstack([p[t,:3],stem[wood]])
    uv=p[t,6:8]
    style=np.rint(p[t[:,0],11]*255).astype(int)
    opaque=np.where(style==29,len(t),np.arange(len(t)))
    return Tracer(tri),uv,np.r_[opaque,np.full(len(wood),len(t))]

def light(assembly,alpha,n,samples,k):
    tracer,uv,lookup=assembly
    u=np.arange(n,dtype='f')/n-.5
    # A 14 m swatch around the projected centre. Object local axes are
    # rotated by multiples of pi/2 when planting the assembled crown.
    z,x=np.meshgrid(u*14.-3.12,u*14.+1.934,indexing='ij')
    p=np.column_stack([x.ravel(),x.ravel()*0.+.028,z.ravel()])
    rot=np.linalg.matrix_power(np.float32([[0.,0.,1.],[0.,1.,0.],[-1.,0.,0.]]),k)
    p=p@rot
    albedo=np.zeros(len(p),'f')
    sunlight=unit(v(-.49,1.,.76))@rot
    rng=np.random.default_rng(364+11*k)
    xx=unit(np.cross(sunlight,[0.,1.,0.]))
    zz=unit(np.cross(sunlight,xx))
    # Trace more narrowly near the trunk. For the moving branchwork we
    # need a spatially stable shadow, smooth across a local breeze.
    for j in range(samples):
        phi=2.39996*j
        r=np.sqrt((j+.5)/samples)
        delta=xx*np.cos(phi)*r+zz*np.sin(phi)*r
        axis=unit(sunlight+.014*delta).astype('f')
        origin=p.copy()
        origin[:,[0,2]]+=rng.uniform(-.5,.5,(len(p),2))*(14./n)
        ids=np.arange(len(p))
        trans=np.ones(len(p),'f')
        for layer in range(17):
            if not len(ids):break
            d=np.broadcast_to(axis,(len(ids),3)).copy()
            hit=tracer.scene.run(origin[ids],d,output=1)
            at=np.flatnonzero(hit['primID']>=0)
            ids=ids[at]
            if not len(ids):break
            t=lookup[hit['primID'][at]]
            wood=t==len(uv)
            trans[ids[wood]]=0.
            ids=ids[~wood]
            at=at[~wood]
            t=t[~wood]
            a,b,c=uv[t].transpose(1,0,2)
            st=a+(b-a)*hit['u'][at,None]+(c-a)*hit['v'][at,None]
            ij=(st*(len(alpha)-1)).round().astype(int)
            trans[ids]*=1.-.677*alpha[ij[:,1],ij[:,0]]
            origin[ids]+=axis*(hit['tfar'][at,None]+.00072)
            ids=ids[trans[ids]>.063]
        albedo+=1.-trans
    albedo=albedo.reshape(n,n)/samples
    # Contact at the base of each root. The bank under the bole is
    # considerably darker than a leaf's filtered shadow.
    contact=np.exp(-.91*(x*x+z*z))
    return np.maximum(contact,albedo)

def main(size,samples,name):
    start=time.monotonic()
    source=Source(ART/'promise-kit.glb')
    result=np.zeros((size*2,size*2,4),dtype=np.uint8)
    result[:,:,3]=255
    for slot,kind in enumerate(['Fig','Mango']):
        shape=crown_mesh(source,kind)
        file=CACHE/f'petal-grove-{1-slot:02d}.tile'
        if not file.exists():file=CACHE/f'spring1-{1-slot:02d}.tile'
        pixels=np.fromfile(file,dtype=np.uint8)
        alpha=pixels.reshape(round(np.sqrt(pixels.size/4)),-1,4)[:,:,3].astype('f')/255.
        for k in range(4):
            y,x=divmod(k,2)
            frame=light(shape,alpha,size,samples,k)
            result[y*size:y*size+size,x*size:x*size+size,slot]=np.uint8(frame*255.+.5)
            print(kind,k,'occluded',round(float(frame.mean()),4),round(time.monotonic()-start,2),'s',flush=True)
    result[:,:,2]=np.minimum(result[:,:,0],result[:,:,1])
    result.tofile(CACHE/(name+'.bin'))

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--size',type=int,default=768)
    parser.add_argument('--samples',type=int,default=24)
    parser.add_argument('--name',default='shade')
    args=parser.parse_args()
    main(args.size,args.samples,args.name)
