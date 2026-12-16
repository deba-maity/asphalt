"""Offline hand and cloth clearance check on the rendered animation rig.

Sample elbow, knuckles, thumb tips and palm on both sides. Cast towards the
moving wrap along the shortest radial direction. Limit the test to freely
swinging arms, excluding acted contacts with the chest or the other hand.
"""
from surface import *
from scan import Motion,Skinned
from time import monotonic
import argparse


def sections(source,labels):
    layers=[]
    for name in labels:
        layer=Skinned(source,name)
        g=layer.mesh
        centres=g.p[g.tri].mean(axis=1)
        select=(centres[:,1]>.57)&(centres[:,1]<1.44)
        if name=='Skin':
            select&=abs(centres[:,0])<.196
        ids,inverse=np.unique(g.tri[select],return_inverse=True)
        layers.append((layer,ids,inverse.reshape(-1,3)))
    return layers


def run(source,motion,output,layers,stride,windows=""):
    clip=np.array([row[1].split('/')[-1] for row in motion.samples])
    free=np.array([c.startswith(('Rest','Pace','Jog','Pivot')) for c in clip])
    if motion.name=='lakshmana':
        # These are free gestures with no intentional chest or prop contact.
        free|=np.array([row[1].startswith('take/promise') for row in motion.samples])
    if windows:
        selected=np.zeros(len(free),bool)
        for window in windows.split(","):
            lo,hi=map(float,window.split(":"))
            selected|=(motion.areas=="road")&(motion.times>=lo)&(motion.times<=hi)
        free&=selected
    # Exclude the transition at the first frame of a contact performance.
    seq=np.where(free)[0][::stride]
    skin=Skinned(source,'Skin')
    x=skin.mesh.p[:,0]
    _,unique=np.unique(np.round(skin.mesh.p,6),return_index=True,axis=0)
    close=np.abs(x[unique])>.365
    ids=unique[close]
    land=skin.mesh.p[ids]
    signs=np.sign(land[:,0])
    masks=[(np.abs(land[:,0])>=.708),(np.abs(land[:,0])<.708)]
    groups=[(signs==s)&m for s in [-1.,1.] for m in masks]
    record=np.empty((len(seq),len(groups),4),dtype='f')
    tic=monotonic()
    for lo in range(0,len(seq),28):
        batch=seq[lo:lo+28]
        faces=np.concatenate([m.pose(motion,batch,k,False)[:,idx] for m,k,idx in layers],axis=1)
        p,n=skin.pose(motion,batch,ids)
        base=motion.matrices(batch,['pelvis'])[:,0]
        center=base[:,:,:3]@np.array([.0,1.,-.025])+base[:,:,3]
        outward=p-center[:,None,:]
        outward[:,:,1]=0.
        outward=unit(outward)
        # Only evaluate the half of each landmark facing the body.
        inward=dot(outward,n)<.24
        for j,frame in enumerate(batch):
            ray=Tracer(faces[j])
            take=inward[j]
            points,normal=p[j,take],outward[j,take]
            depth=ray.first(points+.108*normal,-normal,.33)
            gap=(depth-.108)*1000.
            values=np.full(len(ids),270.)
            values[take]=gap
            for i,group in enumerate(groups):
                cuts=values[group]
                k=np.argmin(cuts)
                at=np.flatnonzero(group)[k]
                record[lo+j,i]=[cuts[k],(cuts<0.).sum(),np.abs(land[at,0]),ids[at]]
        if lo%1120==0:
            print('clearance',lo,'of',len(seq),round(monotonic()-tic,2),'s',flush=True)
    np.savez(CACHE/(output+'.npz'),sample=seq,results=record)
    describe(motion,seq,record)


def describe(motion,seq,record):
    clip=np.array([motion.samples[k][1].split('/')[-1] for k in seq])
    for c in sorted(set(clip)):
        r=record[clip==c]
        print(c,'min mm right hand,arm left hand,arm',r[:,:,0].min(0).round(2),
              'frames below -1mm',np.sum(r[:,:,0]<-1.,axis=0),'of',len(r))
        for s in range(4):
            if np.min(r[:,s,0])<-1.:
                k=np.argmin(r[:,s,0])
                frame=seq[clip==c][k]
                print(' worst',s,motion.samples[frame][:2],motion.rates[frame],round(motion.times[frame],3),
                      'x',round(r[k,s,2],3),'count',int(r[k,s,1]))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('take')
    parser.add_argument('--body',default='promise-rama.glb')
    parser.add_argument('--materials',default='Skin,RoadSaffron,RoadIndigo,RoadJourneyBrocade')
    parser.add_argument('--stride',default=1,type=int)
    parser.add_argument('--windows',default='')
    parser.add_argument('--read',action='store_true')
    opts=parser.parse_args()
    m=Motion(opts.take)
    label=opts.take+('-detail' if opts.windows else '-hem')
    if opts.read:
        data=np.load(CACHE/(label+'.npz'))
        describe(m,data['sample'],data['results'])
    else:
        source=Source(ART/opts.body)
        run(source,m,label,sections(source,opts.materials.split(',')),opts.stride,opts.windows)
