"""Register the shoulder edge to the animated collar and deltoid."""
from surface import *
from scan import Motion,Skinned
from scipy.ndimage import gaussian_filter
import argparse,time


def read(source,motion,stride):
    cloth=Skinned(source,'RoadIndigo')
    skin=Skinned(source,'Skin')
    x,y,z=cloth.mesh.p.T
    ids=np.flatnonzero((y>1.425)&(x>.088))
    f=skin.mesh.tri
    c=skin.mesh.p[f].mean(1)
    selected=(c[:,1]>1.29)&(c[:,0]>.008)&(c[:,0]<.365)
    row,tri=np.unique(f[selected],return_inverse=True)
    tri=tri.reshape(-1,3)
    seq=np.arange(0,len(motion.samples),stride)
    out=np.zeros((len(seq),len(ids)),dtype='f')
    start=time.monotonic()
    for lo in range(0,len(seq),36):
        batch=seq[lo:lo+36]
        cloud=skin.pose(motion,batch,row,False)[:,tri]
        p,n=cloth.pose(motion,batch,ids)
        for j,idx in enumerate(batch):
            tracer=Tracer(cloud[j])
            hits=tracer.first(p[j]+.037*n[j],-n[j],.109)
            gap=(hits-.037)*1000.
            out[lo+j]=np.where(gap<71.999,gap,np.nan)
        if lo and lo%1080==0:print(lo,round(time.monotonic()-start,2),'seconds',flush=True)
    return dict(gap=out,seq=seq,ids=ids)


def report(source,measure):
    cloth=Skinned(source,'RoadIndigo')
    ids=measure['ids']
    gaps=measure['gap']
    uv=cloth.mesh.uv[ids]
    top=(abs((uv[:,0]+2.)%4.-2.)<.193)
    for group in [(0.,.33),(.33,.66),(.66,.93),(.93,1.01)]:
        take=(uv[:,1]>=group[0])&(uv[:,1]<group[1])&top
        g=gaps[:,take]
        print('panel',group,'n',take.sum(),'gap',np.nanpercentile(g,[0,1,5,50,95,99,100]).round(2),'mm')
    for k in np.where(top&(uv[:,1]>.99))[0]:
        print('edge',ids[k],uv[k].round(3),'gap',np.nanpercentile(gaps[:,k],[0,1,10,50,90,100]).round(1),'mm')


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('wardrobe')
    cli.add_argument('label')
    cli.add_argument('--motion',default='rama-ease3')
    cli.add_argument('--stride',type=int,default=12)
    cli.add_argument('--read',action='store_true')
    opt=cli.parse_args()
    source=Source(CACHE/(opt.wardrobe+'-promise-rama.glb'))
    path=CACHE/(opt.label+'.npz')
    if opt.read:result=np.load(path)
    else:
        result=read(source,Motion(opt.motion),opt.stride)
        np.savez(path,**result)
    report(source,result)
