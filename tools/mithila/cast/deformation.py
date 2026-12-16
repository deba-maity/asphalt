"""Regularise a four-joint skin over a library of final performed motion.

Work in a welded domain and put each changed position and weight on all UV
copies. A soft minimum over signed, projected face area catches the posture
that collapses a triangle. The displacement energy penalises changing the
shape in other poses. This is an offline fit: no mesh solver in the player.
"""
from pathlib import Path
import sys
if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import CACHE, ART, Source, unit, dot, np, norm_bytes
from scipy.optimize import minimize
from hashlib import sha256
from time import monotonic
import argparse

ZONES = ('shoulderL','shoulderR','elbowL','elbowR','handL','handR','spine')


def zone(points,name):
    x,y,z=points.T
    if name.endswith('R'):x=-x
    if name.startswith('shoulder'):
        return (x>.112)&(x<.329)&(y>1.271)&(y<1.545)
    if name.startswith('elbow'):
        return (x>.427)&(x<.58)&(y>1.251)
    if name.startswith('hand'):
        return (x>.686)&(y>1.285)
    if name=='spine':
        return (abs(x)<.112)&(y>1.19)&(y<1.503)&(z<0.)
    raise KeyError(name)


def area(a,b,c,n,safe):
    u=b-a
    v=c-a
    cross=np.cross(u,v)
    norm=np.maximum(.00001,dot(u,u)+dot(v,v)-dot(u,v)+safe)
    gain=np.sqrt(3.)/norm
    q=dot(cross,n)*gain
    da=np.cross(v,n)*gain[:,:,None]-(q/norm)[:,:,None]*(2.*u-v)
    db=np.cross(n,u)*gain[:,:,None]-(q/norm)[:,:,None]*(2.*v-u)
    return q,-da-db,da,db


def farthest(vectors,count,first=None):
    # Farthest point sampling in the space of skinned transforms. A slow
    # hand-off and a rapid turn can have arbitrarily different durations.
    if first is None:first=0
    picks=[first]
    r=np.full(len(vectors),np.inf)
    for _ in range(count-1):
        d=vectors-vectors[picks[-1]]
        r=np.minimum(r,np.einsum('ij,ij->i',d,d))
        k=int(np.argmax(r))
        if r[k]<1e-11:break
        picks.append(k)
    return np.array(picks)


def accumulate(face_ids,values,n):
    # Sum the three per-corner derivatives without a dense face-vertex matrix.
    x=np.zeros((values.shape[0],n,3))
    for j in range(values.shape[0]):
        for axis in range(3):
            x[j,:,axis]=np.bincount(face_ids,weights=values[j,:,axis],minlength=n)
    return x


class Fit:
    def __init__(self,skin,motion,part,seq,selected=None):
        self.part=part
        self.motion=motion
        self.seq=seq
        geo=skin.mesh
        self.upper=part.startswith('shoulder')
        self.hand=part.startswith('hand')
        _,first,index=np.unique(np.round(geo.p,5),axis=0,return_index=True,return_inverse=True)
        free=np.unique(index[zone(geo.p,part) if selected is None else selected])
        self.count=k=len(free)
        triangles=index[geo.tri]
        near=np.isin(triangles,free).any(1)
        f=triangles[near]
        order=np.r_[free,np.setdiff1d(np.unique(f),free)]
        renumber=np.full(len(first),-1)
        renumber[order]=np.arange(len(order))
        ids=first[order]
        self.ids=ids
        self.remap=renumber[index]
        self.faces=renumber[f]
        self.i,self.j,self.k=self.faces.T
        self.offset=geo.p[ids].astype(float)*1000.
        self.rest_n=geo.n[ids].astype(float)
        self.bones=skin.joints[ids].copy()
        self.w=skin.weights[ids].astype(float)
        self.w/=np.maximum(self.w.sum(1,keepdims=True),.0001)
        # Fill empty channels with a joint that can influence that part of
        # the body, retaining every joint actually contributing to the skin.
        side='r' if part.endswith('R') else 'l'
        helpers=[]
        if self.upper:helpers=['Bend_upperarm_'+side,'upperarm_'+side,'clavicle_'+side,'spine_03']
        elif part.startswith('elbow'):helpers=['Bend_lowerarm_'+side,'upperarm_'+side,'lowerarm_'+side]
        elif part.startswith('arch'):helpers=['foot_'+side,'ball_'+side,'calf_'+side]
        for loc in range(k):
            for name in helpers:
                free_id=np.flatnonzero(self.w[loc]<1.e-6)
                if not len(free_id):break
                if name not in skin.names:continue
                bone=skin.names.index(name)
                if bone in self.bones[loc]:continue
                self.bones[loc,free_id[0]]=bone
            if part.startswith('arch'):
                free=self.w[loc]<1.e-6
                self.bones[loc,free&(self.bones[loc]==skin.names.index('root'))]=skin.names.index('foot_'+side)
        if part=='silk':
            # Empty channels refer to joint zero, the global root. Never
            # pull the cuff toward the ground to compensate a raised arm.
            remaining=(self.bones==0)&(self.w<1.e-6)
            preferred=self.bones[np.arange(len(self.w)),self.w.argmax(1)]
            self.bones[remaining]=np.broadcast_to(preferred[:,None],self.w.shape)[remaining]
        self.unique,self.by_id=np.unique(self.bones,return_inverse=True)
        self.bone_names=[skin.names[i] for i in self.unique]
        raw=motion.matrices(seq,self.bone_names)
        raw[:,:,:,3]*=1000.
        identity=np.tile(np.eye(4,dtype='f')[:3],(1,len(self.unique),1,1))
        self.matrices=np.concatenate([identity,raw])
        # Rotation is the relevant quantity for skin selection. Remove global
        # spine motion, which cannot fold a ring by itself.
        pivot=self.by_id[np.arange(len(self.w)),self.w.argmax(1)]
        count=np.bincount(pivot,minlength=len(self.unique))
        central=count.argmax()
        axes=self.matrices[:,:,:,:3]
        local=np.einsum('bji,bnjk->bnik',axes[:,central],axes)
        weight=np.sqrt(np.maximum(.02,count/count.max()))
        self.frames=(local*weight[None,:,None,None]).reshape(len(axes),-1)
        self.frames=np.ascontiguousarray(self.frames,'f')
        self.scale=64. if self.upper else (15. if self.hand else 39.)
        self.delta=1.5 if self.hand else (8. if self.upper else 4.6)
        self.change=.20 if self.upper else (.075 if self.hand else .13)
        pairs=np.unique(np.sort(np.vstack((self.faces[:,[0,1]],self.faces[:,[1,2]],
                                           self.faces[:,[0,2]])),axis=1),axis=0)
        self.a,self.b=pairs.T
        self.hash=sha256(norm_bytes(np.hstack((self.offset,self.w,self.bones)))).hexdigest()[:20]

    def prepare(self,choices,previous=None):
        self.training=choices
        self.mat=self.matrices[choices][:,self.by_id].astype(float)
        self.rest_m=np.einsum('bvjik,vj->bvik',self.mat,self.w)
        self.goal=np.einsum('bvik,vk->bvi',self.rest_m[:,:,:,:3],self.offset)+self.rest_m[:,:,:,3]
        orient=self.rest_m
        if previous is not None:
            _,frozen,_=self.unpack(previous)
            orient=np.einsum('bvjik,vj->bvik',self.mat,frozen)
        lifted=unit(np.einsum('bvik,vk->bvi',orient[:,:,:,:3],self.rest_n))
        self.normal=unit(lifted[:,self.i]+lifted[:,self.j]+lifted[:,self.k])
        # Keep the target scaled to the local tessellation. A palm triangle
        # is a fraction of the area of a triangle on the upper chest.
        a,b,c=self.goal[:,self.i],self.goal[:,self.j],self.goal[:,self.k]
        u,v=b-a,c-a
        scale=dot(u,u)+dot(v,v)-dot(u,v)
        self.reference=np.maximum(np.median(scale,axis=0),1.)
        self.start=area(a,b,c,self.normal,0.)[0]
        stable=np.max(self.start,axis=0)
        self.margin=np.clip(stable*.51,.13,.33)
        self.mass=1./np.maximum(.22,np.median(self.start,axis=0))

    def unpack(self,flat):
        x=flat.reshape(self.count,7)
        d=np.zeros_like(self.offset)
        r=self.w.copy()
        d[:self.count]=x[:,:3]
        r[:self.count]+=x[:,3:]/self.scale
        z=np.maximum(.25,r.sum(1,keepdims=True))
        return d,r/z,z

    def evaluate(self,flat,phase):
        d,w,z=self.unpack(flat)
        m=np.einsum('bvjik,vj->bvik',self.mat,w)
        x=self.offset+d
        p=np.einsum('bvik,vk->bvi',m[:,:,:,:3],x)+m[:,:,:,3]
        count=len(p)
        stabilize,safety,regular=phase
        q,da,db,dc=area(p[:,self.i],p[:,self.j],p[:,self.k],self.normal,self.reference*stabilize)
        diff=np.minimum(0.,q-self.margin*safety)
        # Blend the worst poses in a differentiable fourth norm. Include a
        # small average term to keep all other poses away from degeneracy.
        alpha=np.sqrt(np.maximum(1.e-16,(diff**4).sum(0)))
        grad=diff*(diff**2/alpha+.52/count)*self.mass[None]
        e=np.sum(grad*diff)
        grad*=2.
        n=len(x)
        dp=accumulate(self.i,da*grad[:,:,None],n)
        dp+=accumulate(self.j,db*grad[:,:,None],n)
        dp+=accumulate(self.k,dc*grad[:,:,None],n)
        # Regularise the displacement field in the moving surface. The
        # hand's fingernails and the scapular border retain their profile.
        err=p-self.goal
        tendency=.025*regular/self.delta**2/count
        e+=tendency*np.sum(err**2)
        dp+=2.*tendency*err
        gd=np.einsum('bvik,bvi->vk',m[:,:,:,:3],dp)
        lifted=np.einsum('bvjik,vk->bvji',self.mat[:,:,:,:,:3],x)+self.mat[:,:,:,:,3]
        gw=np.einsum('bvji,bvi->vj',lifted,dp)
        hold=.022*regular/self.delta**2
        e+=hold*np.sum(d**2)
        gd+=2.*hold*d
        prior=.023*regular/self.change**2
        shift=w-self.w
        e+=prior*np.sum(shift**2)
        gw+=2.*prior*shift
        gradient=d[self.a]-d[self.b]
        smooth=.043*regular/self.delta**2
        e+=smooth*np.sum(gradient**2)
        np.add.at(gd,self.a,2.*smooth*gradient)
        np.add.at(gd,self.b,-2.*smooth*gradient)
        gw=(gw-np.sum(gw*w,axis=1,keepdims=True))/z
        g=np.hstack((gd,gw/self.scale))[:self.count]
        return e,g.ravel()

    def check(self,x,poses):
        d,w,z=self.unpack(x)
        results=[]
        n=self.offset+d
        for start in range(0,len(poses),64):
            mat=self.matrices[poses[start:start+64]][:,self.by_id]
            m=np.einsum('bvjik,vj->bvik',mat,w)
            p=np.einsum('bvik,vk->bvi',m[:,:,:,:3],n)+m[:,:,:,3]
            y=unit(np.einsum('bvik,vk->bvi',m[:,:,:,:3],self.rest_n))
            normal=unit(y[:,self.i]+y[:,self.j]+y[:,self.k])
            q=area(p[:,self.i],p[:,self.j],p[:,self.k],normal,0.)[0]
            results.append(q)
        return np.concatenate(results)

    def train(self,passes=4):
        t=monotonic()
        x=np.zeros(7*self.count)
        limits=np.full((self.count,3),self.delta)
        lo=np.hstack((-limits,np.maximum(-self.change,-self.w[:self.count])*self.scale))
        hi=np.hstack((limits,np.minimum(self.change,1.-self.w[:self.count])*self.scale))
        bounds=list(zip(lo.ravel(),hi.ravel()))
        valid=np.arange(len(self.frames))
        q=self.check(x,valid)
        print(self.part,self.count,'verts',len(self.faces),'faces',len(valid),'poses',
              'folds',int((q<0).sum()),'worst',round(q.min(),3),flush=True)
        active=farthest(self.frames,21)
        if len(valid)>1800:
            # Verify against a dense set of distinct poses and all the
            # frames where the rest fit has the worst angle on a face.
            valid=np.unique(np.r_[farthest(self.frames,310),q.argmin(0),
                                  np.where((q<0).sum(1)>0)[0][::7],valid[::23]])
        record_score=np.inf
        champion=x
        for phase in range(passes):
            self.prepare(active,x if phase>0 else None)
            settings=[(.18,.65,1.7),(.07,.85,1.),(.03,1.,.87),(.0,1.,.74)][min(phase,3)]
            if phase>=4:
                self.margin.fill(.092 if phase<6 else .056)
                settings=(.02,1.,max(.006,.084*(.48**(phase-4))))
            opt=minimize(self.evaluate,x,args=(settings,),method='L-BFGS-B',jac=True,bounds=bounds,
                         options={'maxiter':190 if phase==0 else 155,'ftol':3.e-10,'gtol':.000007})
            x=opt.x
            q=self.check(x,valid)
            violations=np.minimum(0.,q-.095)
            bad=np.sum(violations**2,axis=1)
            new=[]
            for i in range(10):
                best=bad.argmax()
                if bad[best]<1.e-8:break
                new.append(valid[best])
                dist=np.sum((self.frames[valid]-self.frames[valid[best]])**2,axis=1)
                bad*=1.-np.exp(-dist/.31)
            active=np.unique(np.r_[active,np.asarray(new,dtype=int)])
            d,w,z=self.unpack(x)
            print('pass',phase,'steps',opt.nit,'loss',round(opt.fun,4),'active',len(active),
                  'folds',int((q<0).sum()),'peak',int((q<0).sum(1).max()),'worst',round(q.min(),4),
                  'move mm',np.round(np.quantile(np.linalg.norm(d,axis=1),[.5,1]),3),
                  'seconds',round(monotonic()-t,2),flush=True)
            score=float(np.sum(np.minimum(q-.02,.0)**2)+np.max(np.minimum(q-.02,.0)**2)*8)
            if score<=record_score:
                record_score=score
                champion=x.copy()
                self.save(x)
            if phase>=3 and q.min()>.032:break
        return champion

    def save(self,x,prefix='fit'):
        d,w,z=self.unpack(x)
        path=CACHE/(prefix+'-'+self.motion.name+'-'+self.part+'.npz')
        which=(self.remap>=0)&(self.remap<self.count)
        idx=self.remap[which]
        np.savez(path,indices=np.flatnonzero(which),before=self.offset[idx]*.001,
                 points=(self.offset+d)[idx]*.001,joints=self.bones[idx],weights=w[idx],digest=self.hash)


def apply_fit(points,joints,weights,role,prefix='fit'):
    for part in ZONES:
        path=CACHE/(prefix+'-'+role+'-'+part+'.npz')
        if not path.exists():continue
        with np.load(path) as f:
            ids=f['indices']
            difference=np.max(abs(points[ids]-f['before']))
            if difference>.00005:raise ValueError('Stale motion fit '+part+' '+str(difference))
            points[ids]=f['points']
            joints[ids]=f['joints']
            weights[ids]=f['weights']


if __name__=='__main__':
    from scan import Motion,Skinned
    parser=argparse.ArgumentParser()
    parser.add_argument('label')
    parser.add_argument('--zones',default=','.join(ZONES))
    parser.add_argument('--stride',type=int,default=6)
    parser.add_argument('--passes',type=int,default=4)
    parser.add_argument('--source',type=Path)
    args=parser.parse_args()
    motion=Motion(args.label)
    skin=Skinned(Source(args.source or ART/('promise-'+motion.name+'.glb')),'Skin')
    ids=np.arange(0,len(motion.samples),args.stride)
    for name in args.zones.split(','):
        problem=Fit(skin,motion,name,ids)
        problem.train(args.passes)
