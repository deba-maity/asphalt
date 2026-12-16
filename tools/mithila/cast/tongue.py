"""Contact between the original tongue and the individually sculpted dental arches."""
from surface import *
from scipy.sparse.csgraph import connected_components
from scipy.sparse import csr_matrix
from portrait import expression_delta
def actor(role):
    filename='road-rama-head.glb' if role=='rama' else role+'-portrait.glb'
    source=Source(ART/filename)
    pr=next(parts(source))[1]
    g=Surface.read(source,pr)
    names=source.doc['meshes'][0]['extras']['targetNames']
    movement=np.stack([expression_delta(source,t['POSITION']) for t in pr['targets']])
    weights=np.fromfile(CACHE/(role+'-mouth.bin'),'<f4').reshape(-1,len(names))
    return filename,source,g,names,movement,weights

def components(g):
    tri=g.tri
    A=csr_matrix((np.ones(tri.size),(tri.ravel(),np.roll(tri,-1,axis=1).ravel())),shape=(len(g.p),len(g.p)))
    return connected_components(A,directed=False)[1]

from argparse import ArgumentParser

def edges(tri):
    return np.unique(np.sort(np.c_[tri.ravel(),np.roll(tri,-1,axis=1).ravel()],axis=1),axis=0).T

def contact(p,a,b):
    # Both tests matter. The narrow cutting edge can enter and leave the
    # wider tongue triangle with no intersections along its three sides.
    count=0
    for pair,tri in ((a,b[1]),(b,a[1])):
        u,v=pair[0]
        span=p[v]-p[u]
        hit=Tracer(p[tri]).first(p[u],span,limit=1.)
        count+=np.sum((hit>=0.)&(hit<.99998))
    return count

def pair(tri):
    return edges(tri),tri

def masks(g,names,d):
    groups=components(g)
    oral=np.unique(groups[(d[names.index('Mouth03'),:,2]>.006)&(g.uv[:,0]>0.)])
    tongue=np.isin(groups,oral)
    assert 78<=tongue.sum()<=157,tongue.sum()
    rows=[tongue,np.isclose(g.uv[:,0],-1.3),np.isclose(g.uv[:,0],-1.4)]
    return rows

def trial(g,names,d,weights,actual=True):
    rows=masks(g,names,d)
    tongue,top,bot=[pair(g.tri[m[g.tri[:,0]]]) for m in rows]
    cases=np.vstack((np.zeros((1,len(d))),np.eye(len(d))[8:22]))
    for label,group in [('pose',cases),('spoken',weights)]:
        if label=='spoken' and not actual:continue
        unique=np.unique(group,axis=0,return_inverse=True)
        fails=np.zeros((len(unique[0]),2),dtype=int)
        for k,w in enumerate(unique[0]):
            p=g.p+np.einsum('i,ijk->jk',w,d)
            fails[k]=[contact(p,tongue,row) for row in (top,bot)]
        error=fails[unique[1].ravel()]
        bad=np.flatnonzero(np.max(error,axis=1))
        print(label,len(group),'contacts',np.sum(error>0,axis=0),'peak',error.max(axis=0),'first',bad[:12])
        if label=='spoken' and len(bad):
            worst=error.sum(axis=1).argmax()
            print('weights',worst,np.round(group[worst,8:22],2))
        if label=='pose' and len(bad):print('by shape',error[bad].T)

def articulate(g,names,d,role,front=-4.,lift=2.55):
    d=d.copy()
    tongue=masks(g,names,d)[0]
    edge=np.max(g.p[tongue,2])
    alpha=smooth(g.p[:,2]-edge,-.032,-.003)*tongue
    # On the way to the backs of the upper incisors, clear the lower
    # row before the tip reaches its forward extent.
    for label,dy,dz in [('Mouth03',lift,front),('Mouth02',.67,-1.87 if role in ('sita','malini') else -.81)]:
        v=d[names.index(label)]
        v[:,1]+=.001*dy*alpha
        v[:,2]+=.001*dz*alpha
    if role=='malini':
        # The piper opens the jaw more steeply on a long open vowel.
        v=d[names.index('Mouth10')]
        v[:,1]+=.00038*alpha
        v[:,2]-=.00103*alpha
    return d

if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('roles',nargs='+')
    parser.add_argument('--stride',type=int,default=1)
    parser.add_argument('--pose',action='store_true')
    parser.add_argument('--fit',action='store_true')
    parser.add_argument('--front',type=float,default=-4.)
    parser.add_argument('--lift',type=float,default=2.55)
    parser.add_argument('--out')
    args=parser.parse_args()
    for role in args.roles:
        filename,src,g,names,d,weights=actor(role)
        print(role)
        if args.fit:
            d=articulate(g,names,d,role,args.front,args.lift)
            if args.out:
                b=copy_scene(src)
                for tar,v in zip(b.doc['meshes'][0]['primitives'][0]['targets'],d):
                    tar['POSITION']=b.array(v)
                save(b,CACHE/(args.out+'-'+filename))
        trial(g,names,d,weights[::args.stride],not args.pose)
