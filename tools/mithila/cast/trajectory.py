"""Refine the upper limb performance in SO(3), preserving fingertip blocking.

The authored take fixes the hand marks, while an ambiguous elbow pole can
spin the upper arm and flip an auxiliary twist joint. Optimise the absolute
orientations simultaneously across both takes. Output is regular local
quaternion tracks, with no per-frame IK or dependencies in the player.
"""
import json
from argparse import ArgumentParser
from time import monotonic
from surface import CACHE,np,unit,dot
from scipy.spatial.transform import Rotation
from scipy.linalg import solveh_banded
from scipy.ndimage import gaussian_filter1d


def cross(v):
    x,y,z=np.moveaxis(v,-1,0)
    a=np.zeros_like(x)
    return np.stack((a,-z,y,z,a,-x,-y,x,a),axis=-1).reshape(*v.shape[:-1],3,3)


def angles(m):
    return np.rad2deg(np.arccos(np.clip((np.trace(m,axis1=-2,axis2=-1)-1.)*.5,-1.,1.)))


def transpose(m):
    return m.swapaxes(-2,-1)


def matrices(q):
    return Rotation.from_quat(q.reshape(-1,4)).as_matrix().reshape(*q.shape[:-1],3,3)


def exp(v):
    return Rotation.from_rotvec(v.reshape(-1,3)).as_matrix().reshape(*v.shape[:-1],3,3)


def project(m):
    u,s,vt=np.linalg.svd(m)
    u[:,:,:,-1]*=np.linalg.det(u@vt)[:,:,None]
    return u@vt


def vapply(r,x):
    return np.einsum('...ij,...j->...i',r,x)


def banded(diag,first,second,damp):
    # Pack the block pentadiagonal normal equation without dense allocation.
    n,r=diag.shape[:2]
    ab=np.zeros((3*r,n*r))
    for k,block in enumerate((diag,first,second)):
        i,j=np.tril_indices(r) if k==0 else np.indices((r,r)).reshape(2,-1)
        col=np.arange(n-k)[:,None]*r+j
        ab[k*r+i-j,col]=block[:,i,j]
    ab[0]+=damp
    return ab


class Trajectory:
    def __init__(self,data,clips,side):
        self.data=data
        self.clips=clips
        self.times=[np.array([row[0] for row in data['clips'][clip]]) for clip in clips]
        self.side=side
        self.sign=-1. if side=='r' else 1.
        offset=0 if side=='r' else 5
        rest=np.asarray(data['rest'])
        self.labels=data['names'][offset+1:offset+4]
        self.rest=matrices(rest[offset:offset+4,3:])
        frames=np.array([row[1:] for clip in clips for row in data['clips'][clip]])
        self.n=len(frames)
        self.frames=frames
        self.origin=frames[:,offset+1,:3]
        p=frames[:,offset+1:offset+4,:3]
        r=matrices(frames[:,offset:offset+4,3:])
        basis=r@transpose(self.rest)
        self.upper=basis[:,0]
        self.raw=basis[:,1:]
        # The actor's rig rest offsets differ slightly from the original
        # retarget. Measure them directly on the imported animation.
        local=vapply(transpose(self.raw[:,:2]),p[:,1:]-p[:,:2])
        marker=np.array([.0,.084,.018] if side=='r' else [.054,.081,.001])
        if 'TakeHand' in clips and side=='l':marker=np.array([0.,.073,.016])
        self.edge=np.concatenate((local,np.broadcast_to(self.rest[3]@marker,(self.n,1,3))),axis=1)
        self.goal=self.origin[:,None,:]+np.cumsum(vapply(self.raw,self.edge),axis=1)
        self.target=self.goal.copy()
        self.bridge=np.cumsum([len(x) for x in self.times])[:-1]
        self.emphasis=np.ones(self.n)
        if 'CeremonialLift' in clips:
            # A one-frame switch in the elbow solution otherwise carries a
            # discontinuity into the hand. Keep the quieter beats untouched.
            t=self.times[0]
            sigma=1.78 if side=='r' else 1.
            soft=gaussian_filter1d(self.target[:len(t)],sigma,axis=0)
            a=np.exp(-((t-3.29)/.21)**4)
            self.target[:len(t)]+=(soft-self.target[:len(t)])*a[:,None,None]
        self.frame_index=np.arange(9*self.n).reshape(self.n,9)
        self.rotation_target=gaussian_filter1d(self.raw,2.3,axis=0)
        self.rib=self.frames[:,-1,:3]
        self.centre=self.frames[:,-2,:3]

    def error(self,m,phase,solve=False,damp=1.):
        n=self.n
        vectors=vapply(m,self.edge)
        p=self.origin[:,None]+np.cumsum(vectors,axis=1)
        residual=[]
        jac=[]
        def term(delta,axes,scale):
            f=np.asarray(scale)
            if f.ndim:f=f.reshape(-1,1)
            residual.append(delta*f)
            if solve:
                mat=np.zeros((n,delta.shape[1],9))
                for j,t in axes:
                    if j>=0:mat[:,:,3*j:3*j+3]=t
                jac.append(mat*(f if f.ndim==0 else f[:,:,None]))
        # Position constraints, in metres. The small tolerance at the last
        # marker keeps the original scene registration at a hand-off.
        sigma=[.055,.029,.0040 if self.side=='r' else .0028]
        if phase==0:sigma[2]=.022
        elif phase==1:sigma[2]=.009
        for k in range(3):
            term(p[:,k]-self.target[:,k],[(j,-cross(vectors[:,j])) for j in range(k+1)],1./sigma[k])
        orientation_sigma=[1.7,1.3,.37] if 'TakeHand' not in self.clips else [.8,.8,.20]
        for k in range(3):
            for j in range(3):
                term(m[:,k,:,j]-self.rotation_target[:,k,:,j],[(k,-cross(m[:,k,:,j]))],
                     .707/float(orientation_sigma[k]))
        # Limit the angular distance between each pair of adjacent local
        # frames. The hand should never reach the antipode of its parent.
        for j,bound in enumerate((128.,143.,78.)):
            a=m[:,j-1] if j else self.upper
            b=m[:,j]
            delta=a-b
            length=np.maximum(1.e-8,np.linalg.norm(delta,axis=(1,2)))
            bound_length=np.sqrt(8.)*np.sin(np.deg2rad(bound)*.5)
            tangent=np.cross(a,b,axis=1).sum(2)/length[:,None]
            active=(length>bound_length).astype(float)[:,None]
            u=-(active*tangent)[:,None]
            term(np.maximum(0.,length-bound_length)[:,None],[(j-1,u),(j,-u)],52. if j==2 else 16.)
        # Finite extension at the wrist and a soft limit on the elbow bend.
        for k,limit,weight in ((0,134.,15.),(1,57.,36.)):
            a,b=unit(vectors[:,k]),unit(vectors[:,k+1])
            target=np.cos(np.deg2rad(limit))
            value=dot(a,b)
            grad=np.cross(a,b)[:,None,:]*(value<target)[:,None,None]
            term(np.minimum(0.,value-target)[:,None],[(k,grad),(k+1,-grad)],weight)
        side=self.sign
        clearance=side*(p[:,0,0]-self.origin[:,0])+.073
        if 'CeremonialLift' in self.clips and side<0.:
            t=self.times[0]
            clearance[:len(t)]-=.148*np.exp(-((t-2.66)/.80)**8)
        temp=(-cross(vectors[:,0]))[:,:1]*side
        term(np.minimum(.0,clearance)[:,None],[(0,temp*(clearance<0.)[:,None,None])],93.)
        # The offered hand can have an accurate end point with its elbow
        # still inside the torso. Constrain the entire forearm to clear a
        # padded elliptical section of the ribs, sash and belt.
        if 'TakeHand' in self.clips and side<0.:
            mask=np.clip((self.target[:,2,2]-self.rib[:,2]-.081)/.098,0.,1.)
            coeff=np.array([1.,.0,1.12])
            for t in (0.,.16,.32,.48,.64,.80,1.):
                xz=(p[:,0]+t*vectors[:,1]-self.rib)*coeff
                radius=np.linalg.norm(xz,axis=1)
                diff=radius-(.245-.016*t)
                tangent=(diff<.0)[:,None]*unit(xz)*coeff
                grad=[(0,np.cross(vectors[:,0],tangent)[:,None]),
                      (1,np.cross(vectors[:,1],tangent)[:,None]*t)]
                term(np.minimum(.0,diff)[:,None],grad,383.)
            outside=side*(p[:,0,0]-self.rib[:,0])-.221
            term(np.minimum(.0,outside)[:,None],[(0,temp*(outside<0.)[:,None,None])],mask*139.)
            ahead=p[:,0,2]-self.rib[:,2]-.078
            term(np.minimum(.0,ahead)[:,None],[(0,-cross(vectors[:,0])[:,2:3]*(ahead<0.)[:,None,None])],mask*67.)
        # Broad body collision volumes are used only when the arm comes close.
        for k in (0,1):
            for site,radius in ((self.rib,.192 if k==0 else .142),(self.centre,.137 if k==0 else .104)):
                delta=p[:,k]-site
                length=np.maximum(1.e-7,np.linalg.norm(delta,axis=1))
                slope=(length<radius)[:,None]*(delta/length[:,None])
                term(np.minimum(.0,length-radius)[:,None],
                     [(j,np.cross(vectors[:,j],slope)[:,None]) for j in range(k+1)],98.)
        err=np.concatenate(residual,axis=1)
        value=(err**2).sum()
        if solve:
            mat=np.concatenate(jac,axis=1)
            L=transpose(mat)@mat
            F=np.zeros_like(L[:n-1])
            S=np.zeros_like(L[:n-2])
            g=vapply(transpose(mat),err)
        for k in range(3):
            r=m[:,k]
            axes=slice(k*3,k*3+3)
            da=-np.concatenate([cross(r[:,:,i]) for i in range(3)],axis=1)
            view=transpose(r).reshape(n,9)
            # The second-difference term removes high frequency wobble.
            # Join the paired takes with a nearly stationary hand.
            for stencil,weight in [((-1.,1.),5.),((1.,-2.,1.),43.)]:
                count=n+1-len(stencil)
                factor=np.full(count,weight*.707)
                if len(stencil)==2:factor[self.bridge-1]=155.
                f=sum(s*view[i:i+count] for i,s in enumerate(stencil))*factor[:,None]
                value+=np.sum(f*f)
                if not solve:continue
                for i,si in enumerate(stencil):
                    a=da[i:i+count]*(si*factor[:,None,None])
                    g[i:i+count,axes]+=vapply(transpose(a),f)
                    for j in range(i+1):
                        b=da[j:j+count]*(stencil[j]*factor[:,None,None])
                        (L,F,S)[i-j][j:j+count,axes,axes]+=transpose(a)@b
        if not solve:return value
        step=solveh_banded(banded(L,F,S,damp),-g.ravel(),lower=True,check_finite=False)
        return value,step.reshape(n,3,3)

    def fit(self):
        # Start with a continuous frame away from the ambiguous pole.
        # A turn of more than half a rotation on the right leaves the
        # filtered frames in the wrong homotopy class. Extend the initial
        # resting orientation and let the marked positions drive the pose.
        hard_turn=self.side=='r' and 'CeremonialLift' in self.clips
        m=np.tile(self.raw[0],(self.n,1,1,1)) if hard_turn else project(gaussian_filter1d(self.raw,5.,axis=0))
        best=1.e16
        for phase in range(3):
            damp=6.
            for i in range([43,40,49][phase]):
                value,step=self.error(m,phase,True,damp)
                bound=np.linalg.norm(step,axis=2).max()
                gain=min(.42/max(1.e-9,bound),1.)
                new=exp(step*gain)@m
                loss=self.error(new,phase)
                if loss<value:
                    damp=max(.0008,.54*damp)
                    m=new
                    if (value-loss)/value<.0000001:break
                else:damp=min(1.e8,5.*damp)
            best=self.error(m,phase)
            print('phase',phase,'steps',i+1,'E',round(best,2),'damp',round(damp,4),flush=True)
        return m

    def report(self,m):
        p=self.origin[:,None,:]+np.cumsum(vapply(m,self.edge),axis=1)
        parent=np.concatenate((self.upper[:,None],m[:,:2]),axis=1)
        local=transpose(parent)@m
        speed=angles(transpose(local[:-1])@local[1:])
        bend=angles(local)
        deviation=np.linalg.norm((p-self.goal)*1000.,axis=2)
        print('max angle',bend.max(0).round(2),'step',speed.max(0).round(2),
              'palm mm',np.quantile(deviation[:,2],[.5,.95,1.]).round(2),
              'elbow x',np.round((self.origin[:,0]-p[:,0,0])[129:190].min(),3))
        print('max wrist flex',
              np.rad2deg(np.arccos(np.clip(dot(unit(p[:,2]-p[:,1]),unit(p[:,1]-p[:,0])),-1.,1.))).max().round(2),
              'peak elbow speed',np.linalg.norm(np.diff(p[:,0],axis=0),axis=1).max().round(4))
        return dict(bend=bend.max(0).tolist(),step=speed.max(0).tolist(),
                    palm=np.quantile(deviation[:,2],[.5,.95,1.]).tolist())

    def export(self,m,data):
        full=np.concatenate((self.upper[:,None],m),axis=1)@self.rest
        local=transpose(full[:,:3])@full[:,1:]
        for k,name in enumerate(self.labels):
            q=Rotation.from_matrix(local[:,k]).as_quat()
            for i in range(1,len(q)):
                if q[i]@q[i-1]<0:q[i]*=-1
            offset=0
            for times,clip in zip(self.times,self.clips):
                data.setdefault(clip,{})[name]=np.column_stack((times,q[offset:offset+len(times)])).tolist()
                offset+=len(times)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source')
    parser.add_argument('--clips',default='CeremonialLift,ReturnTheBow')
    parser.add_argument('--output',default='trajectory')
    parser.add_argument('--sides',default='rl')
    args=parser.parse_args()
    tracks=json.loads((CACHE/(args.source+'.json')).read_text())
    corrections={}
    report={}
    t0=monotonic()
    for side in args.sides:
        print('Processing',side,flush=True)
        traj=Trajectory(tracks,args.clips.split(','),side)
        before=traj.report(traj.raw)
        solution=traj.fit()
        after=traj.report(solution)
        traj.export(solution,corrections)
        print('elapsed',round(monotonic()-t0,1),flush=True)
        report[side]=dict(before=before,after=after)
    (CACHE/(args.output+'.json')).write_text(json.dumps(corrections))
    (CACHE/(args.output+'-results.json')).write_text(json.dumps(report,indent=2))
