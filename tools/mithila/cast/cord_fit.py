"""Minimise strain and contact errors of the two moving bead strings."""
from cord import (Chain,examples,Shell,Tracer,Source,CACHE,Motion,np,dot,unit,minimize,
                  monotonic,argparse)


class Fit:
    def __init__(self,chain,motion,seq,close=False):
        self.close=close
        self.chain=chain
        self.seq=seq
        self.m=motion
        self.now=monotonic()
        group,lookup=np.unique(chain.j,return_inverse=True)
        names=[chain.names[k] for k in group]
        bone=motion.matrices(seq,names).astype(float)
        bone[:,:,:,3]*=1000.
        self.mats=bone[:,lookup]
        self.delta_w=42.
        self.body=[Shell(chain.source,name) for name in ['Skin','RoadIndigo']]
        self.shell=[]
        for i in range(0,len(seq),32):
            slice_=seq[i:i+32]
            obstacles=np.concatenate([o.poses(motion,slice_) for o in self.body],axis=1)
            self.shell.extend(Tracer(t*1000.) for t in obstacles)
        self.shell_count=len(self.shell)
        self.x=chain.p.astype(float)
        self.w=chain.w.astype(float)
        self.ref=self.pose(self.x,self.w)[0]
        self.out=unit(np.einsum('bnij,nj->bni',self.pose(self.x,self.w)[1][:,:,:,:3],chain.out))
        self.anchor=chain.radius+.43
        self.base=chain.length
        self.a,self.b=self.chain.next,self.chain.prev

    def unpack(self,v):
        delta=v.reshape(-1,7)
        p=self.x+delta[:,:3]
        q=self.w+delta[:,3:]/self.delta_w
        s=np.maximum(.12,q.sum(1,keepdims=True))
        return p,q/s,s

    def pose(self,p,w):
        merged=np.einsum('bnkij,nk->bnij',self.mats,w)
        return np.einsum('bnij,nj->bni',merged[:,:,:,:3],p)+merged[:,:,:,3],merged

    def contact(self,q):
        tangent=unit(q[:,self.a]-q[:,self.b])
        v=unit(np.cross(self.out,tangent))
        u=unit(np.cross(v,self.out))
        ring=np.arange(6)[None,:,None]*(np.pi/3)
        reach=self.chain.radius[:,None,None]*.68
        # Seven readings per seed, including the edges of the curved surface.
        shift=np.cos(ring)*reach
        across=np.sin(ring)*reach
        margin=np.tile(.732*self.chain.radius[:,None],(1,7))
        margin[:,0]=self.chain.radius
        normals=np.empty_like(q)
        distance=np.empty(q.shape[:2])
        axis=np.arange(len(self.x))
        for i,tracer in enumerate(self.shell):
            around=shift*u[i,:,None]+across*v[i,:,None]
            points=q[i,:,None]+np.concatenate((np.zeros_like(around[:,:1]),around),axis=1)
            start=points+128.*self.out[i,:,None]
            paths=tracer.scene.run(np.ascontiguousarray(start.reshape(-1,3),dtype='f'),
                np.ascontiguousarray(np.repeat(-self.out[i],7,axis=0),dtype='f'),output=1,dists=228.)
            depth=paths['tfar'].reshape(-1,7)-128.
            n=unit(paths['Ng'].reshape(-1,7,3))
            orient=dot(n,self.out[i,:,None])
            n*=np.where(orient<0.,-1.,1.)[:,:,None]
            n=unit(n+self.out[i,:,None]*np.maximum(.12,.70-abs(orient))[:,:,None])
            cos=dot(n,self.out[i,:,None])
            gap=cos*depth-margin
            gap[depth>95.]=80.
            lowest=np.argmin(gap,axis=1)
            distance[i]=gap[axis,lowest]
            normals[i]=n[axis,lowest]
        valid=distance<60.
        return distance,normals,valid

    def prepare(self,v,phase):
        p,w,_=self.unpack(v)
        self.refine,_=self.pose(p,w)
        d,n,valid=self.contact(self.refine)
        self.planes=n
        self.d=d
        self.valid=valid
        self.phase=phase
        print('support',np.percentile(d[valid],[0,1,5,50,95]).round(2),
              'strain',self.chain.reports(self.refine),
              'intrusion',int((d<(-self.anchor+.5)).sum()),flush=True)

    def evaluate(self,v):
        p,w,s=self.unpack(v)
        q,dq=self.pose(p,w)
        b=self.shell_count
        step=self.phase
        off=q-self.refine
        gap=self.d+dot(self.planes,off)
        inside=np.minimum(.0,gap-.31)*self.valid
        # One deeply buried bead matters even if it happens in a single turn.
        alpha=np.sqrt(np.sum(inside**4,axis=0)+1.e-12)
        dg=inside*(inside**2/alpha+1.3/b)*(1.+.17*min(step,4))
        loss=np.sum(inside*dg)
        above=np.maximum(0.,gap-(2.4 if self.close else 6.))*self.valid
        factor=(.313 if self.close else .046)/b
        loss+=factor*np.sum(above**2)
        dq_world=self.planes*(dg+factor*above)[:,:,None]
        diff=q[:,self.a]-q
        dist=np.maximum(np.linalg.norm(diff,axis=2),.01)
        strain=dist-self.base
        stretch=np.maximum(0.,strain-1.14)
        squeeze=np.minimum(0.,strain+.56)
        stress=1.92*squeeze+.68*stretch
        rms=np.sqrt(np.sum(stress**4,axis=0)+1.e-12)
        deriv=stress*(.19*stress**2/rms+.78/b)
        loss+=np.sum(deriv*stress)+.45*np.sum(strain**2)/b
        force=deriv*np.where(stress<.0,1.92,.68)+.45/b*strain
        vector=diff*(force/dist)[:,:,None]
        dq_world+=vector[:,self.b]-vector
        hold=.052 if step<2 else .027
        result=q-self.ref
        loss+=hold*np.sum(result**2)/b
        dq_world+=result*(hold/b)
        damp=.39 if step<2 else .195
        loss+=damp*np.sum(off**2)/b
        dq_world+=off*(damp/b)
        dp=np.einsum('bnij,bni->nj',dq[:,:,:,:3],dq_world)
        lifted=np.einsum('bnkij,nj->bnki',self.mats[:,:,:,:,:3],p)+self.mats[:,:,:,:,3]
        dw=np.einsum('bnki,bni->nk',lifted,dq_world)
        disp=p-self.x
        second=disp[self.a]+disp[self.b]-2*disp
        loss+=.028*np.sum(disp**2)+1.27*np.sum(second**2)
        dp+=.028*disp+1.27*(second[self.a]+second[self.b]-2.*second)
        prior=(w-self.w)
        loss+=145.*np.sum(prior**2)
        dw+=145.*prior
        dw=(dw-np.sum(dw*w,axis=1,keepdims=True))/s
        return .5*loss,np.column_stack((dp,dw/self.delta_w)).ravel()

    def solve(self,part,passes=5):
        v=np.zeros(7*len(self.x))
        d=np.full_like(self.x,21. if self.close else 13.)
        lo=np.column_stack((-d,-np.minimum(.13,self.w)*self.delta_w))
        hi=np.column_stack((d,np.minimum(.13,1.-self.w)*self.delta_w))
        # A spare ROOT slot cannot be recruited as a moving attachment.
        empty=self.chain.j==self.chain.names.index('root')
        hi[:,3:][empty]=.0
        bounds=list(zip(lo.ravel(),hi.ravel()))
        for step in range(passes):
            self.prepare(v,step)
            res=minimize(self.evaluate,v,method='L-BFGS-B',bounds=bounds,jac=True,
                         options={'maxiter':98 if step==0 else 66,'ftol':.0000008})
            v+=.76*(res.x-v)
            center,w,_=self.unpack(v)
            print('pass',step,res.nit,round(res.fun,1),'movement',
                  np.percentile(np.linalg.norm(center-self.x,axis=1),[50,100]).round(2),
                  'seconds',round(monotonic()-self.now,1),flush=True)
            np.savez(CACHE/(part+'.npz'),points=center,weights=w,seq=self.seq,joints=self.chain.j)
        self.prepare(v,passes)
        p,w,_=self.unpack(v)
        self.chain.result(CACHE/(part+'.glb'),p,self.chain.j,w)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('motion')
    cli.add_argument('target')
    cli.add_argument('--samples',type=int,default=176)
    cli.add_argument('--passes',type=int,default=5)
    a=cli.parse_args()
    motion=Motion(a.motion)
    chain=Chain(Source(CACHE/'stride-promise-rama.glb'))
    seq=examples(chain,motion,a.samples)
    Fit(chain,motion,seq).solve(a.target,a.passes)
