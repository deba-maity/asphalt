"""Inspect hand and garment contact on the exact in-between poses on WebGL."""
from visitors import dress, arrange, Motion, np, smooth, CACHE
from hands_sita import touch, edges
import argparse


def samples(p, count):
    steps=np.linspace(.0,3.,count)
    a,b,c=np.clip(steps[None,:]-np.arange(3)[:,None],.0,1.)
    v,w,x=np.diff(p,axis=0)
    q=lambda r:r[:,None,None]
    tangent=lambda x,y:np.sign(x)*np.where(x*y>0,np.minimum(.41*abs(x+y),1.75*np.minimum(abs(x),abs(y))),0.)
    return p[0]+sum(offset*q(smooth(s,.0,1.)) for s,offset in zip((a,b,c),(v,w,x)))+(
        tangent(v,w)*q(a*a*(a-1.)+b*(1.-b)**2)+tangent(w,x)*q(b*b*(b-1.)+c*(1.-c)**2))


def model(kind,lod):
    motion=Motion('company-'+('malini' if kind in (0,3,6) else 'lakshmana'))
    seq=np.flatnonzero([s[1]==str(kind) for s in motion.samples])
    data=list(dress(kind,motion,seq))
    return arrange(kind,data,lod)


def scan(kind,lod=0,count=49):
    rest,p,n,uv,palette,blink,tri=model(kind,lod)
    tags=np.rint(palette[:,3]*8)
    def part(mask):
        vertex,index=np.unique(tri[mask[tri].all(1)],return_inverse=True)
        faces=index.reshape(-1,3)
        return samples(p[:,vertex],count),faces,edges(faces)
    hands=[part((tags==0)&(rest[:,0]*s>.638)) for s in [-1,1]]
    layers=[part(((tags==0)&(abs(rest[:,0])<.245)|(tags>2))&(rest[:,1]>.603)),part(tags==1)]
    scores=np.zeros((count,5),int)
    for i in range(count):
        for j,(hand,f,e) in enumerate(hands):
            for g,(item,cloth,_) in enumerate(layers):
                scores[i,j+2*g]=touch(hand[i],item[i],e,cloth)
        scores[i,-1]=touch(hands[0][0][i],hands[1][0][i],hands[0][2],hands[1][1])
    print(kind,lod,'peak torso R/L, head R/L, hands',scores.max(0),'frames',np.count_nonzero(scores,axis=0),'peak at',scores.argmax(0))
    return scores


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('--kind',type=int,nargs='+',default=list(range(7)))
    cli.add_argument('--lod',type=int,nargs='+',default=[0,1])
    cli.add_argument('--count',type=int,default=49)
    args=cli.parse_args()
    for k in args.kind:
        for lod in args.lod:scan(k,lod,args.count)
