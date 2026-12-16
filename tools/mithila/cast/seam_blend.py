"""Match skin pigment and light on the two sides of every chart boundary.

The common seam is sampled by physical edge correspondence, including
UV seams split by a packing operation. Work coarse-to-fine. Changes fall
away smoothly into the texture and extend into minification gutters.
"""
import argparse
from surface import ART,CACHE,Image,Surface,Source,np,parts,gaussian_filter
from scipy.sparse import csr_matrix
from scipy.ndimage import distance_transform_edt


class Pair:
    def __init__(self,body,size):
        _,weld=np.unique(np.round(body.p,6),axis=0,return_inverse=True)
        weld=weld.ravel()
        f=body.tri
        ab=np.stack((f.ravel(),np.roll(f,-1,axis=1).ravel()),axis=1)
        flip=weld[ab[:,0]]>weld[ab[:,1]]
        ab[flip]=ab[flip,::-1]
        grouped,ids,count=np.unique(weld[ab],axis=0,return_inverse=True,return_counts=True)
        ids=ids.ravel()
        order=np.argsort(ids)
        start=np.cumsum(count)-count
        start=start[count==2]
        spans=ab[np.stack((order[start],order[start+1]),axis=1)]
        uv=body.uv[spans]
        keep=np.max(abs(uv[:,1]-uv[:,0]),axis=(1,2))>1.e-6
        uv=uv[keep]
        self.spans=spans[keep]
        n=np.maximum(2,np.ceil(size*np.linalg.norm(uv[:,:,1]-uv[:,:,0],axis=2).max(1)*1.73).astype(int))
        segment=np.repeat(np.arange(len(n)),n)
        sub=np.arange(len(segment))-np.repeat(np.cumsum(n)-n,n)
        t=(sub+.50)/n[segment]
        points=uv[segment,:,0]+(uv[segment,:,1]-uv[segment,:,0])*t[:,None,None]
        x,y=(points*size-.5).transpose(2,0,1)
        i,j=np.floor(x).astype(int),np.floor(y).astype(int)
        u,v=x-i,y-j
        self.size=size
        locations=[];weight=[]
        for dy in (0,1):
            for dx in (0,1):
                where=np.clip(j+dy,0,size-1)*size+np.clip(i+dx,0,size-1)
                locations.append(where)
                weight.append((v if dy else 1.-v)*(u if dx else 1.-u))
        self.index=np.concatenate(locations,axis=1)
        rows=np.broadcast_to(np.arange(len(t))[:,None],self.index.shape)
        values=np.concatenate(weight,axis=1)
        sign=np.tile([1.,-1.],4)
        self.operator=csr_matrix(((values*sign).ravel(),(rows.ravel(),self.index.ravel())),shape=(len(t),size*size))
        self.mass=np.bincount(self.index.ravel(),weights=values.ravel(),minlength=size*size).reshape(size,size)
        self.physical=body.p[self.spans[segment,0,0]]
        print(len(self.spans),'chart edges',len(t),'shared samples',flush=True)

    def stats(self,rgb):
        difference=self.operator@rgb.reshape(-1,3)
        value=np.linalg.norm(difference,axis=1)
        p=self.physical
        exposed=(p[:,1]>1.264)&(p[:,2]>.012)&(abs(p[:,0])<.24)
        return np.round(np.percentile(value[exposed],[50.,95.,100.]),2)

    def solve(self,image,kind):
        # Low frequencies first. The sampler is equivalent to bilinear
        # interpolation at the exact seam in both chart coordinate systems.
        size=self.size
        out=image.copy()
        radius=1. if kind=='pigment' else .728
        anchor=np.maximum(0.,self.mass)
        for scale,steps in [(5.7,2),(2.6,2),(1.1,3),(.48,4)]:
            sigma=scale*radius*size/1536.
            density=gaussian_filter(anchor,sigma)
            peak=max(1.e-8,np.percentile(density[anchor>.2],57))
            spread=scale*size/1536.
            for _ in range(steps):
                active=gaussian_filter(out,(max(.0,spread*.29),)*2+(0.,)) if spread>1.5 else out
                delta=self.operator@active.reshape(-1,3)
                change=(self.operator.T@delta).reshape(out.shape)
                smooth=gaussian_filter(change,(sigma,sigma,0.))
                out-=.455*smooth/np.maximum(density[:,:,None],peak*.652)
        return out


def run(role,which):
    source=Source(ART/('promise-'+role+'.glb'))
    surface=Surface.read(source,dict(parts(source))['Skin'])
    for kind in which:
        prefix='road-rama' if role=='rama' else role
        prefix+='-skin' if kind=='pigment' else '-contact'
        original=CACHE/('clean-'+prefix+'.webp')
        dest=CACHE/('even-'+prefix+'.webp')
        src=np.asarray(Image.open(original).convert('RGB'),dtype=np.float64)
        seam=Pair(surface,len(src))
        print(kind,'input error',seam.stats(src),flush=True)
        result=seam.solve(src,kind)
        out=Image.fromarray(np.uint8(np.clip(np.rint(result),0.,255.)))
        out.save(dest,quality=98,method=5)
        disk=np.asarray(Image.open(dest).convert('RGB'),float)
        print('solved',seam.stats(result),'encoded',seam.stats(disk),'bytes',dest.stat().st_size,flush=True)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('--passes',default='pigment,contact')
    args=cli.parse_args()
    run(args.role,args.passes.split(','))
