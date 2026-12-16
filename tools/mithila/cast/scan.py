"""Measure triangle orientation, continuity and contact during real movement."""
from surface import ART, CACHE, PIVOT, Source, Surface, np, parts, unit, dot, Tracer
from pathlib import Path
import argparse, json, time


class Motion:
    def __init__(self,label):
        self.header=json.loads((CACHE/(label+'.json')).read_text())
        self.file=CACHE/(label+'.bin')
        self.mem=np.memmap(self.file,dtype='<f',mode='r')
        self.samples=self.header['samples']
        self.times=np.array([s[2] for s in self.samples])
        self.rates=np.array([round(1/s[3]) for s in self.samples])
        self.areas=np.array([s[0] for s in self.samples])
        self.scenes=list(self.header['skeleton'].keys())
        self.name=self.header['identity']

    def frame(self,i):
        s=self.samples[i]
        names=self.header['skeleton'][s[0]]
        start=s[4]//4
        matrices=self.mem[start:start+12*len(names)].reshape(-1,4,3)
        return dict(scene=s[0],clip=s[1],time=s[2],bones=dict(zip(names,matrices)))

    def matrices(self,ids,names):
        result=np.empty((len(ids),len(names),3,4),dtype='f')
        for scene in self.scenes:
            mask=self.areas[ids]==scene
            if not mask.any():continue
            labels=self.header['skeleton'][scene]
            where=np.array([labels.index(n) for n in names])
            offsets=np.array([self.samples[i][4]//4 for i in ids[mask]])
            index=offsets[:,None,None]+where[None,:,None]*12+np.arange(12)[None,None,:]
            result[mask]=self.mem[index].reshape(-1,len(names),4,3).transpose(0,1,3,2)
        return result


class Skinned:
    def __init__(self,source,name):
        pr=dict(parts(source))[name]
        self.mesh=Surface.read(source,pr)
        a=pr['attributes']
        self.joints=source.array(a['JOINTS_0']).astype(int)
        self.weights=source.array(a['WEIGHTS_0']).astype('f')
        self.names=[source.doc['nodes'][i]['name'] for i in source.doc['skins'][0]['joints']]

    def pose(self,motion,seq,ids,normal=True):
        idx,bones=np.unique(self.joints[ids],return_inverse=True)
        matrices=motion.matrices(seq,[self.names[i] for i in idx])
        m=np.einsum('bnkij,nk->bnij',matrices[:,bones], self.weights[ids])
        p=np.einsum('bnij,nj->bni',m[:,:,:,:3],self.mesh.p[ids])+m[:,:,:,3]
        if not normal:return p
        n=unit(np.einsum('bnij,nj->bni',m[:,:,:,:3],self.mesh.n[ids]))
        return p,n


def orientation(body,motion,select,seq,save=None):
    mesh=body.mesh
    indices=np.flatnonzero(select)
    ids,faces=np.unique(mesh.tri[indices],return_inverse=True)
    q=np.zeros((len(seq),len(faces)),dtype='f')
    for start in range(0,len(seq),32):
        batch=seq[start:start+32]
        p,n=body.pose(motion,batch,ids)
        a,b,c=(p[:,j] for j in faces.T)
        normal=unit(sum(n[:,j] for j in faces.T))
        u,v=(b-a)*1e3,(c-a)*1e3
        denom=np.maximum(.001,dot(u,u)+dot(v,v)-dot(u,v))
        q[start:start+len(batch)]=np.sqrt(3.)*dot(np.cross(u,v),normal)/denom
    if save:
        np.savez(CACHE/(save+'.npz'),q=q,indices=indices,ids=ids,faces=faces,seq=seq)
    count=np.sum(q<0,axis=1)
    centres=mesh.p[mesh.tri[indices]].mean(1)
    tags={
        'throat':(np.abs(centres[:,0])<.128)&(centres[:,1]>=1.55),
        'lower':centres[:,1]<1.185,
        'back':(np.abs(centres[:,0])<.155)&(centres[:,2]<-.019)&(centres[:,1]<1.55),
        'chest':(np.abs(centres[:,0])<.155)&(centres[:,2]>.028)&(centres[:,1]<1.55),
        'shoulders':(np.abs(centres[:,0])>.155)&(np.abs(centres[:,0])<.312)&(centres[:,1]>=1.185),
        'arms':(np.abs(centres[:,0])>=.312)&(np.abs(centres[:,0])<.62),
        'hands':np.abs(centres[:,0])>=.62
    }
    summary=dict(samples=len(q),triangles=len(faces),peak=int(count.max()),worst=motion.samples[seq[count.argmax()]][:3])
    for label,zone in tags.items():
        if not zone.any():continue
        a=q[:,zone]
        summary[label]=dict(inverted=int(np.sum(a<0)),peak=int(np.max(np.sum(a<0,axis=1))),
                            affected=int(np.sum(a.min(0)<0)),always=int(np.sum(a.max(0)<0)),
                            minimum=round(float(a.min()),4))
    return summary


def earring_scan(src, motion, seq, head):
    # Trace from outside the silhouette to the visible ear and cheek.
    # Keep the actual piercing out of this clearance test.
    hoops=Skinned(src,'KnotBinding')
    face=Surface.read(head,next(parts(head))[1])
    tracer=Tracer(face.cloud(PIVOT))
    output=[]
    for side,label in [(1.,'KundalaL'),(-1.,'KundalaR')]:
        hit=hoops.joints[:,0]==hoops.names.index(label)
        region=hit&(hoops.mesh.uv[:,1]>3.99)&(hoops.mesh.p[:,1]<1.682)
        ids=np.flatnonzero(region)[::2]
        gap=[]
        for start in range(0,len(seq),128):
            frames=seq[start:start+128]
            p=hoops.pose(motion,frames,ids,False)
            transform=motion.matrices(frames,['Head'])[:,0]
            local=np.einsum('bij,bnj->bni',np.linalg.inv(transform[:,:,:3]),p-transform[:,None,:,3])
            direction=np.zeros_like(local).reshape(-1,3)
            direction[:,0]=-side
            offset=local.reshape(-1,3)-.025*direction
            dist=tracer.first(offset,direction,.06)
            gap.extend((dist.reshape(-1,len(ids))-.025).min(1))
        gap=np.array(gap)
        output.append(dict(side=label,local_min_mm=round(float(gap.min())*1000,3),
                           p05_mm=round(float(np.quantile(gap,.05))*1000,3),contacts=int(np.sum(gap<0)),
                           clip=motion.samples[seq[gap.argmin()]][:3]))
    return output


if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('label')
    p.add_argument('output')
    p.add_argument('--stride',type=int,default=1)
    p.add_argument('--no-gold',action='store_true')
    p.add_argument('--all',action='store_true')
    p.add_argument('--summary',action='store_true')
    a=p.parse_args()
    motion=Motion(a.label)
    costume='videha' if motion.name=='sita' else motion.name
    source=Source(ART/('promise-'+costume+'.glb'))
    seq=np.arange(0,len(motion.samples),a.stride)
    skin=Skinned(source,'Skin')
    centre=skin.mesh.p[skin.mesh.tri].mean(1)
    t0=time.monotonic()
    summary=orientation(skin,motion,centre[:,1]>(-50. if a.all else 1.185),seq,None if a.summary else a.output)
    print(json.dumps(summary),flush=True)
    if not a.no_gold and motion.name in ['rama','lakshmana']:
        portrait='road-rama-head.glb' if motion.name=='rama' else motion.name+'-portrait.glb'
        summary['hoops']=earring_scan(source,motion,seq,Source(ART/portrait))
        print(summary['hoops'],flush=True)
    (CACHE/(a.output+'-results.json')).write_text(json.dumps(summary,indent=2))
    print(round(time.monotonic()-t0,1),'seconds')
