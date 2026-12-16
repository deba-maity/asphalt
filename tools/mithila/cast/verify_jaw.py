"""Test incisor edges against the deformed exterior of the face.

Run after verify_speech.gd exports the actor's actual 60 Hz morph weights.
Include each isolated mouth shape at full strength to guard the extremes.
"""
import argparse
import time
from surface import np, Source, Surface, Tracer, parts, ART, CACHE
from scipy.sparse.csgraph import connected_components
from scipy.sparse import csr_matrix
from portrait import expression_delta


def test(role, stride=1):
    scene=Source(ART/('road-rama-head.glb' if role=='rama' else role+'-portrait.glb'))
    pr=next(parts(scene))[1]
    geo=Surface.read(scene,pr)
    p,tri,uv=geo.p,geo.tri,geo.uv
    morphs=scene.doc['meshes'][0]['extras']['targetNames']
    delta=np.array([expression_delta(scene,tar['POSITION']) for tar in pr['targets']])
    A=csr_matrix((np.ones(tri.size),(tri.ravel(),np.roll(tri,-1,axis=1).ravel())),shape=(len(p),len(p)))
    _,groups=connected_components(A,directed=False)
    cheek=groups==groups[np.argmin(np.linalg.norm(uv-[.499994,.403258],axis=1))]
    skin=tri[cheek[tri[:,0]]&(p[tri,2].max(1)>.046)&(p[tri,1].min(1)<.064)]
    rows=np.flatnonzero((uv[:,0]<-1.15)&(uv[:,0]>-1.55))
    if not len(rows):raise ValueError('Missing dental arches')
    ids=np.isin(tri[:,0],rows)
    edges=np.unique(np.sort(np.stack([tri[ids].ravel(),np.roll(tri[ids],1,axis=1).ravel()],axis=1),axis=1),axis=0)
    a,b=edges.T
    jaw=uv[a,0]<-1.35
    weights=np.fromfile(CACHE/(role+'-mouth.bin'),'<f4').reshape(-1,len(delta))[::stride]
    stress=np.eye(len(delta),dtype='f')[[i for i,k in enumerate(morphs) if k.startswith('Mouth')]]
    start=time.monotonic()
    for title,values in [('extremes',stress),('dialogue',weights)]:
        count=np.zeros(2,int)
        peak=0
        worst=None
        for i,w in enumerate(values):
            q=p+np.einsum('i,ijk->jk',w,delta)
            skin_shell=Tracer(q[skin])
            t=skin_shell.first(q[a],q[b]-q[a],limit=1.)
            intersects=t<.9999
            if not np.any(intersects):continue
            count+=np.array([np.any(intersects&~jaw),np.any(intersects&jaw)])
            if intersects.sum()>peak:
                k=intersects.nonzero()[0]
                peak=len(k)
                worst=(i,np.round(q[a[k[0]]]*1000.,2),(w*100).round().astype(int).tolist())
        print(role,title,len(values),'frames, upper/lower intersections in',count,
              'peak',peak,'at',worst,'elapsed',round(time.monotonic()-start,1),flush=True)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('--stride',type=int,default=1)
    args=parser.parse_args()
    test(args.role,args.stride)
