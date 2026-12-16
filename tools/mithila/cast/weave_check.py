"""Sample moving triangle interiors on the visible upper cloth and along its edge."""
from surface import *
from scan import Motion,Skinned
import argparse
import time


def check(source,motion,jump):
    fabric=Skinned(source,'RoadIndigo')
    skin=Skinned(source,'Skin')
    rest=fabric.mesh
    cover=rest.tri[rest.tri.max(axis=1)<2147]
    centre=rest.p[cover].mean(1)
    selected=(centre[:,0]>.117)&(centre[:,1]>1.433)&(centre[:,2]>-.091)&(centre[:,2]<.088)
    ids,where=np.unique(cover[selected],return_inverse=True)
    dst=where.reshape(-1,3)
    tris=skin.mesh.tri
    c=skin.mesh.p[tris].mean(1)
    subset=(c[:,1]>1.282)&(c[:,0]>.016)&(c[:,0]<.366)
    take,index=np.unique(tris[subset],return_inverse=True)
    index=index.reshape(-1,3)
    b=np.array([[1.,0.,0.],[.5,.5,.0],[.0,.5,.5],[.5,.0,.5],[1./3]*3],np.float32)
    uv=np.einsum('sf,nfc->nsc',b,rest.uv[ids[dst]]).reshape(-1,2)
    samples=np.arange(0,len(motion.samples),jump)
    values=np.zeros((len(samples),len(uv)),np.float32)
    start=time.monotonic()
    for lo in range(0,len(samples),20):
        batch=samples[lo:lo+20]
        p,n=fabric.pose(motion,batch,ids)
        cloud=skin.pose(motion,batch,take,False)[:,index]
        pos=np.einsum('sf,bnfc->bnsc',b,p[:,dst]).reshape(len(batch),-1,3)
        normal=unit(np.einsum('sf,bnfc->bnsc',b,n[:,dst])).reshape(len(batch),-1,3)
        for j in range(len(batch)):
            tracer=Tracer(cloud[j])
            hit=tracer.first(pos[j]+.035*normal[j],-normal[j],.080)
            values[lo+j]=np.where(hit<.0799,(hit-.035)*1.e3,np.nan)
    issues=values<0.
    near=np.nanmin(values,axis=0)
    print('contact counts',[(d,int(np.sum(near<d))) for d in [-3.,-1.,-.15,.0,1.]])
    for k in np.argsort(near)[:6]:
        print('min',uv[k].round(3),ids[dst[k//5]],b[k%5].round(2),near[k].round(2))
    np.savez(CACHE/(source.path.stem+'-clearance.npz'),gaps=near,ids=ids[dst],uv=uv,b=b)
    minimum=np.unravel_index(np.nanargmin(values),values.shape)
    print('frames',len(samples),'points',len(uv),'expanded',np.sum(issues),'worst',
          np.max(issues.sum(1)),'below 0 mm, gap percentiles',np.nanpercentile(values,[0,1,50,99,100]).round(3))
    print('worst point',uv[minimum[1]].round(3),motion.samples[samples[minimum[0]]][:3],
          'face',ids[dst[minimum[1]//5]],'s',round(time.monotonic()-start,2))


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('prefix')
    cli.add_argument('--stride',type=int,default=9)
    cli.add_argument('--motion',default='rama-ease3')
    a=cli.parse_args()
    check(Source(CACHE/(a.prefix+'-promise-rama.glb')),Motion(a.motion),a.stride)
