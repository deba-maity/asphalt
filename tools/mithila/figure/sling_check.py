"""Probe Ketu's carrying strap against his moving shoulder, beads and sash."""
from argparse import ArgumentParser
from study import ART, WORK, np, Source, unit
from surface import Tracer
from instruments import Craft, sling
from scan import Motion, Skinned

AXIS=np.array([[np.cos(1.33),-np.sin(1.33),0.],
               [np.sin(1.33), np.cos(1.33),0.],
               [0.,0.,1.]])
ORIGIN=np.array([.04,.94,.294])


def ribbon():
    craft=Craft()
    sling(craft)
    panel=craft.p[2].reshape(-1,7,12)
    # Use the inner surface. Follow local normals from the outer face.
    p=craft.p[0].reshape(-1,7,12)[:,:,:3]@AXIS.T+ORIGIN
    n=panel[:,:,3:6]@AXIS.T
    return p,unit(n),panel[:,:,10:12]


def bounce(samples):
    result=[]
    for item in samples:
        offset=0.
        if item[1]=='promise/PaceDrummer':
            offset=.0115*np.cos(item[7]*4.*np.pi/1.28187192)
        elif len(item)>8 and item[1].startswith('take/'):
            offset=item[8]
        result.append([0.,offset,0.])
    return np.array(result)


def travel(m,seq):
    p,n,c=ribbon()
    lift=bounce([m.samples[i] for i in seq])
    def anchor(name,local,world):
        return (m.matrices(seq,[name])[:,0]@[*local,1.]-world-lift)[:,None,:]
    chest=anchor('spine_03',[.040,1.468,.205],[.010,1.320,.195])
    top=anchor('clavicle_r',[-.147,1.564,-.040],[-.129,1.487,-.057])
    blade=anchor('spine_03',[-.164,1.397,-.090],[-.133,1.344,-.143])
    back=anchor('spine_02',[-.176,1.361,-.034],[-.152,1.286,-.109])
    waist=anchor('spine_01',[-.174,1.234,.099],[-.174,1.162,.0])
    t=np.linspace(0.,1.,len(p))[None,:,None]
    def blend(u,v,a,b):
        k=np.clip((t-a)/(b-a),.0,1.)
        return u+(v-u)*k*k*(3.-2.*k)
    change=blend(chest,top,.29,.531)
    change=blend(change,blade,.564,.687)
    change=blend(change,back,.688,.774)
    change=blend(change,waist,.763,.891)
    shift=lift[:,None,None,:]+c[None,:,:,:1]*change[:,:,None,:]
    return p[None]+shift,np.broadcast_to(n,(len(seq),*n.shape))


def check(m,seq,label):
    body=Source(ART/'promise-ketu.glb')
    obstacles=[]
    for name in ['Skin','RoadIndigo','RoadSaffron','RoadJourneyBrocade','Rudraksha']:
        s=Skinned(body,name)
        x,y,z=s.mesh.p.T
        good=(abs(x)<.261)&(y>.897)&(y<1.62)
        t=s.mesh.tri[good[s.mesh.tri].any(1)]
        if len(t)==0:continue
        ids,tri=np.unique(t,return_inverse=True)
        obstacles.append((name,s,ids,tri.reshape(-1,3)))
    path,n=travel(m,seq)
    gaps=[]
    hits=[]
    index=np.arange(path.shape[1]*path.shape[2]).reshape(path.shape[1:3])
    u=np.r_[index[:-1].ravel(),index[:,:-1].ravel()]
    v=np.r_[index[1:].ravel(), index[:,1:].ravel()]
    for offset in range(0,len(seq),20):
        batch=seq[offset:offset+20]
        poses=[obj.pose(m,batch,ids,False) for _,obj,ids,_ in obstacles]
        for j in range(len(batch)):
            clouds=[posture[j,tri] for posture,(_,obj,ids,tri) in zip(poses,obstacles)]
            tracer=Tracer(np.vstack(clouds))
            axis=n[offset+j].reshape(-1,3)
            surface=path[offset+j].reshape(-1,3)
            d=tracer.first(surface+axis*.109,-axis,.218)-.109
            gaps.append(1000.*d.reshape(-1,7))
            dist=tracer.first(surface[u],surface[v]-surface[u],1.)
            hits.append(np.bincount(u[(dist>.00001)&(dist<.99999)]//7,minlength=len(index)))
    gaps=np.stack(gaps)
    hits=np.array(hits)
    print('Surface crossings',np.sum(hits>0), 'in rows',np.where(hits.sum(0)>0)[0])
    np.savez_compressed(WORK/(label+'.npz'),seq=seq,p=path,n=n,gap=gaps,hits=hits)
    print(label,len(seq),'poses')
    report(path,gaps)


def report(path,gaps,skip=4):
    for k in range(0,gaps.shape[1],skip):
        x,y,z=(np.median(path[:,k,3,:],axis=0)*1e3).round().astype(int)
        print(k,x,y,z,'mm',np.percentile(gaps[:,k].min(1),[0,10,50,90,100]).round(1))


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('label')
    parser.add_argument('--stride',type=int,default=113)
    options=parser.parse_args()
    m=Motion(options.motion)
    check(m,np.arange(0,len(m.samples),options.stride),options.label)
