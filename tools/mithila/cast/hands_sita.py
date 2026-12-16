"""Inspect the actual hand paths in conversation, including moving to a mark."""
from scan import *
from argparse import ArgumentParser

def edges(t):
    return np.unique(np.sort(np.c_[t.ravel(),np.roll(t,-1,axis=1).ravel()],axis=1),axis=0).T

def contact(p,edge,mesh):
    a,b=edge
    d=p[b]-p[a]
    t=mesh.first(p[a],d,1.)
    ix=(t>.00001)&(t<.99999)
    return np.sum(ix)

def touch(hand_a,hand_b,ia,ib):
    # Clip both lists to the overlapping bounding boxes first.
    low=np.maximum(hand_a.min(0),hand_b.min(0))
    high=np.minimum(hand_a.max(0),hand_b.max(0))
    if np.any(low>high):return 0
    u,v=ia
    edge_a=hand_a[u];edge_b=hand_a[v]
    keep=np.all(np.maximum(edge_a,edge_b)>=low,1)&np.all(np.minimum(edge_a,edge_b)<=high,1)
    if not keep.any():return 0
    b=hand_b[ib]
    b=b[np.all(b.max(1)>=low,1)&np.all(b.min(1)<=high,1)]
    if not len(b):return 0
    return contact(hand_a,ia[:,keep],Tracer(b))

def test(label,step,source,fold=False):
    src=Source(source)
    m=Motion(label)
    seq=np.arange(0,len(m.samples),step)
    skin=Skinned(src,'Skin')
    def select(mesh,mask):
        tri=mesh.mesh.tri[mask[mesh.mesh.tri].all(axis=1)]
        vertices,cells=np.unique(tri,return_inverse=True)
        t=cells.reshape(-1,3)
        return mesh,vertices,t,edges(t)
    def hand(s):
        return select(skin,skin.mesh.p[:,0]*s>.625)
    hands=[hand(1.),hand(-1.)]
    pieces=[]
    for mat in ([] if fold else ['Choli','Drape','WovenBorder']):
        cloth=Skinned(src,mat)
        mask=cloth.mesh.p[:,1]>.834
        pieces.append(select(cloth,mask))
    counts=np.zeros((len(seq),7),int)
    start=time.monotonic()
    for k in range(0,len(seq),24):
        poses=seq[k:k+24]
        h=[model.pose(m,poses,verts,False) for model,verts,t,e in hands]
        panels=[mesh.pose(m,poses,vertices,False) for mesh,vertices,t,e in pieces]
        for i,frame in enumerate(poses):
            for z,(panel,(_,vertices,tri,e)) in enumerate(zip(panels,pieces)):
                for j in (0,1):counts[k+i,z*2+j]=touch(h[j][i],panel[i],hands[j][3],tri)
            counts[k+i,6]=touch(h[0][i],h[1][i],hands[0][3],hands[1][2])
    np.savez_compressed(CACHE/(label+'-contact.npz'),frames=seq,counts=counts)
    print(label,'L/R choli drape border, hands',len(seq),'samples contacts',np.sum(counts>0,axis=0),'worst',counts.max(axis=0),'sec',round(time.monotonic()-start,1))
    for j in range(counts.shape[1]):
        if not np.any(counts[:,j]):continue
        bad=np.flatnonzero(counts[:,j]>0)
        key=seq[np.argmax(counts[:,j])]
        print(' ',j,'at',key,m.samples[key][:2],round(m.times[key],3),'seconds',flush=True)

if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('motion',nargs='+')
    parser.add_argument('--step',type=int,default=9)
    parser.add_argument('--asset',type=Path,default=ART/'promise-videha.glb')
    parser.add_argument('--fold',action='store_true')
    args=parser.parse_args()
    for label in args.motion:test(label,args.step,args.asset,args.fold)
