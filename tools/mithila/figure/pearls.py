"""Drape the two gold chains and short pearl collar over the moving neck.

Measure in bind millimetres. Project the strand ring by ring, then transfer
the underlying skin influences through the contact patch. Keep the metal
settings, pearls and pendant rigid as the thread bends underneath them.
"""
from scipy.ndimage import gaussian_filter1d
from study import reader, parts, np, dot, unit, smooth
from scan import Skinned
from drape_scan import connected
from surface import Tracer


def rays(p):
    x,y,z=p.T
    radial=unit(np.stack([x,np.maximum(0.,y-1538.)*.67,z-4.],1))
    return unit(radial+[.0,.37,.0])


def along(p,s):
    return gaussian_filter1d(p,s,axis=0,mode='wrap')


def trace(p,n,tri):
    o=np.ascontiguousarray(p+.1e3*n,dtype='f')
    d=np.ascontiguousarray(-n,dtype='f')
    dist=tri.first(o,d,171.)
    index=tri.scene.run(o,d)
    if (index<0).any():raise ValueError('Missed collarbone')
    return dist-100.,index


def influence(body,chart,face,spots):
    a,b,c=(body.mesh.p[face[:,i]]*1e3 for i in range(3))
    uv=np.stack([b-a,c-a],2)
    inv=np.linalg.pinv(uv)
    st=(inv@(spots-a)[:,:,None])[:,:,0]
    bary=np.maximum(.0,np.column_stack([1.-st.sum(1),st]))
    return (chart[face]*bary[:,:,None]).sum(1)


def frame(centres,skin,tri,chart,number):
    p=centres[:-1]
    # Change from a thin wire to a larger radius at the raised settings.
    phase=np.minimum(np.arange(len(p)),len(p)-np.arange(len(p)))
    pearls=number==2
    visible=smooth(phase,18.,28.)
    radius=2.18+(1.39 if pearls else 2.57)*visible
    radius+=.52*number if number<=1 else .0
    if number==0:radius+=.18*smooth(phase,46.,50.)
    n=rays(p)
    c=along(p,1.44)
    for _ in range(5):
        gap,idx=trace(c,n,tri)
        c+=n*(radius-gap)[:,None]
        c=along(c,.91)
    gap,idx=trace(c,n,tri)
    foot=c-n*gap[:,None]
    w=influence(skin,chart,skin.mesh.tri[idx],foot)
    w=along(w,.42)
    # The nape folds when she looks back during the procession.
    # Leave room along the back axis so the wire can settle into
    # that fold, without raising the visible front of the necklace.
    rear=(1.-smooth(phase,10.,17.))
    room=[1.42,1.84,1.26][number]
    c+=room*rear[:,None]*unit((c-[.0,0.,1.])*[.49,.0,1.])
    return c-p,w


def pins(b,src,mesh,p):
    # The two earlobes have slightly different heights and angles.
    # Translate each full bell together with its joint beneath the stud.
    skin=b.doc['skins'][0]
    bind=src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
    head=bind[mesh.names.index('Head')]
    from study import PIVOT
    local=p-PIVOT*1e3
    for side,name,step in [(1,'BellL',[-5.55,1.51,-.94]),(-1,'BellR',[6.31,1.85,-1.07])]:
        j=mesh.names.index(name)
        delta=np.asarray(step)
        fixed=(local[:,0]*side>56.)&(local[:,1]>16.)&(local[:,1]<47.)
        p[(mesh.joints[:,0]==j)|fixed]+=delta
        mat=np.linalg.inv(bind[j])
        mat[:3,3]+=delta*.001
        bind[j]=np.linalg.inv(mat)
        node=b.doc['nodes'][skin['joints'][j]]
        node['matrix']=(head@mat).T.ravel().tolist()
    skin['inverseBindMatrices']=b.array(bind.transpose(0,2,1).reshape(-1,16),'MAT4')


def fasten(b,role):
    src=reader(b)
    jewels=Skinned(src,'Jewellery')
    skin=Skinned(src,'Skin')
    tri=Tracer(skin.mesh.p[skin.mesh.tri]*1e3)
    chart=np.zeros((len(skin.mesh.p),len(skin.names)))
    np.add.at(chart,(np.arange(len(chart))[:,None],skin.joints),skin.weights)
    g=connected(jewels.mesh)
    order=np.bincount(g)
    hoops=np.flatnonzero(order==735)
    if len(hoops) not in ([2] if role=='malini' else [1,3]):
        raise ValueError((role,len(hoops)))
    p=jewels.mesh.p*1e3
    q=p.copy()
    bone=jewels.joints.copy()
    amount=jewels.weights.copy()

    # A small rotation weight on a distant bone (especially the arm
    # in the bind pose) matters more than its numerical value suggests.
    influence_range=np.array([8. if 'upperarm' in name else 1. for name in skin.names])
    def assign(rows,off,weights):
        top=np.argsort(-weights*influence_range,axis=-1)[...,:4]
        w=np.take_along_axis(weights,top,axis=-1)
        bone[rows]=top
        amount[rows]=w/w.sum(axis=-1,keepdims=True)
        q[rows]+=off

    strands={}
    for k,i in enumerate(hoops):
        r=np.flatnonzero(g==i).reshape(-1,7)
        point=p[r[:,:6]].mean(1)
        move,w=frame(point,skin,tri,chart,k)
        strands[k]=point,move,w
        loop=np.arange(len(point))%len(move)
        assign(r,move[loop,None],w[loop,None])
    for i in range(hoops[-1]+1,len(order)):
        r=np.flatnonzero(g==i)
        centre=p[r].mean(0)
        k=2 if order[i]==35 else 0
        line,move,w=strands[k]
        # Project the centre to an edge of the unaltered thread.
        edge=np.diff(line,axis=0)
        vec=centre-line[:-1]
        f=np.clip(dot(vec,edge)/dot(edge,edge),.0,1.)
        dist=np.linalg.norm(vec-f[:,None]*edge,axis=1)
        a=np.argmin(dist)
        if dist[a]>17.:raise ValueError((role,i,centre))
        d=(a+1)%len(move)
        assign(r,move[a]+(move[d]-move[a])*f[a],w[a]+(w[d]-w[a])*f[a])
    if role!='malini':
        pins(b,src,jewels,q)
    a=dict(parts(src))['Jewellery']['attributes']
    a['POSITION']=b.array(q*.001)
    a['JOINTS_0']=b.array(bone,component=5123)
    a['WEIGHTS_0']=b.array(amount)
    print(role,len(hoops),'strands, peak travel',round(float(np.linalg.norm(q-p,axis=1).max()),2),'mm')
