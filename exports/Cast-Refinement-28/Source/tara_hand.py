"""Pose the two hands separately and settle the jasmine cord in the fingers."""

from action import Skeleton, rotate
from atelier import norm
from deformation import pose
from vayu import ramp
import numpy as np


def stem(M):
    """Transform a point on the stems into the coordinate system of the right hand."""
    grip=M.j['nodes'][M.nameid('Held Jasmine')]
    fitting=M.j['nodes'][M.nameid('hand_rFitting')]
    frame=np.array(fitting['matrix']).reshape(4,4).T
    joint=np.eye(4)
    joint[:3,:3]=np.stack([rotate(np.array(grip['rotation']),a) for a in np.eye(3)],1)
    joint[:3,3]=grip['translation']
    return frame@joint


def thumbs(M):
    rig=Skeleton(M)
    out={}
    anim=M.j['animations'][0]
    for ch in anim['channels']:
        t=ch['target']
        if t['path'] not in ('rotation','translation'):
            continue
        name=M.j['nodes'][t['node']]['name']
        accessor=anim['samplers'][ch['sampler']]['output']
        arr=M.arr(accessor)
        if t['path']=='rotation':
            rig.rot[name]=arr[0]
            out[name]=accessor
        else:
            rig.lengths[name]=arr[0]
    # The thumbs brace the index fingertips. Measure the target in the
    # oblique frame of each handle so both stay in place through the lift.
    wrist,rot=rig.global_pose('hand_r')
    fitting=stem(M)
    centre=wrist+rotate(rot,fitting[:3,3])
    frame=np.column_stack([rotate(rot,a)for a in np.eye(3)])@fitting[:3,:3]
    for side,sign in (('r',-1.),('l',1.)):
        Y=norm(np.array([.0,1.,.362]))
        X=np.array([1.,.0,.0])
        axes=np.column_stack([X,Y,np.cross(X,Y)])
        points=([11.,16.,-46.],[-20.,28.,-31.],[-33.,34.+sign,-7.])
        for i,value in enumerate(points):
            key='thumb_0'+str(i+1)+'_'+side
            child='thumb_0'+str(i+2)+('_leaf' if i==2 else '')+'_'+side
            target=(np.array([.1325,.0,-.0129])+axes@(np.array(value)*.001))*[sign,1.,1.]
            rig.align(key,child,centre+frame@target)
            p=rig.rot[key]
            a=out[key]
            M.set(a,np.broadcast_to(p,M.arr(a).shape).copy())
            M.j['nodes'][M.nameid(key)]['rotation']=p.tolist()


class Surface:
    """Share the fairing displacement across sewn seams and painted UV islands."""

    def __init__(self,p,tri,selection):
        self.ids,index=np.unique(tri[selection[tri].any(1)],return_inverse=True)
        _,first,alias=np.unique(np.round(p[self.ids],6),axis=0,return_index=True,return_inverse=True)
        self.alias=alias.ravel()
        self.refs=self.ids[first]
        self.faces=self.alias[index.reshape(-1,3)]
        e=self.faces[:,[[0,1],[1,2],[2,0]]].reshape(-1,2)
        self.a,self.b=np.unique(np.vstack([e,e[:,::-1]]),axis=0).T
        self.N=len(first)
        self.degree=np.bincount(self.a,minlength=self.N).clip(min=1)[:,None]
        self.active=selection[self.refs]

    def mean(self,x):
        return np.column_stack([np.bincount(self.a,weights=c[self.b],minlength=self.N)
                                for c in x.T])/self.degree

    def normals(self,x):
        a,b,c=x[self.faces].transpose(1,0,2)
        area=np.cross(b-a,c-a)
        n=np.zeros_like(x)
        for idx in self.faces.T:
            np.add.at(n,idx,area)
        return norm(n)

    def relax(self,p,amount,passes):
        v=p.copy()
        for _ in range(passes):
            n=self.normals(v)
            delta=self.mean(v)-v
            # Preserve most of the convex profile over each joint.
            limit=np.maximum(.0,-(delta*n).sum(1))
            v+=amount[:,None]*(delta+.65*limit[:,None]*n)
        return v

    def iron(self,q,passes=11):
        """Open folded facets against the local tangent plane."""
        v=q.copy()
        for _ in range(passes):
            normals=self.normals(v)
            normals=norm(normals+1.7*self.mean(normals))
            a,b,c=v[self.faces].transpose(1,0,2)
            n=norm(normals[self.faces].mean(1))
            signed=(np.cross(b-a,c-a)*n).sum(1)
            grad=np.stack([np.cross(b-c,n),np.cross(c-a,n),np.cross(a-b,n)],1)
            grad*=self.active[self.faces,None]
            scale=np.sum(grad**2,(1,2))
            target=.036*scale
            take=np.flatnonzero((signed<target)&(scale>1e-12))
            if not len(take):
                break
            move=(target[take]-signed[take])/scale[take]
            vec=move[:,None,None]*grad[take]
            np.add.at(v,self.faces[take].reshape(-1),vec.reshape(-1,3))
        return v


def contact(q,sign):
    """Clearance to each of the three helices and the cotton core, in metres."""
    y=np.linspace(-.057,.045,87)
    def core(y):
        x=sign*(.1325+.052*y+.006*ramp(y,.003,.024))
        return np.column_stack([x,y,-.0129+.362*y])
    distance=np.linalg.norm(q[:,None]-core(y),axis=2)
    k=np.argmin(distance,axis=1)
    axis=q-core(y)[k]
    gap=distance[np.arange(len(q)),k]-(.0091-.0011*ramp(y[k],.002,.022))
    t=np.linspace(.0,1.,103)
    y=-.056+.102*t
    for j in range(3):
        a=t*12.*np.pi+j*2.*np.pi/3.
        radius=.0088-.001*ramp(y,.002,.022)
        baseline=core(y)+radius[:,None]*np.column_stack([np.sin(a),-.341*np.cos(a),.911*np.cos(a)])
        # Project to the nearest point along each helical segment.
        r=q[:,None]-baseline[None,:-1]
        g=np.diff(baseline,axis=0)
        along=np.clip(np.sum(r*g,axis=2)/np.sum(g*g,axis=1),.0,1.)
        d=np.linalg.norm(r-along[:,:,None]*g,axis=2)
        gap=np.minimum(gap,d.min(1)-.00156)
    return gap,norm(axis)


def settle(M,q,j,w):
    """Reduce pressure peaks where the cord winds behind the curled fingers."""
    names=[M.j['nodes'][k]['name'] for k in M.j['skins'][0]['joints']]
    key=j[np.arange(len(q)),np.argmax(w,axis=1)]
    for s,sign in (('r',-1.),('l',1.)):
        thumb=np.isin(key,[names.index('thumb_0'+i+'_'+s) for i in ('2','3')])
        # Turn the thumb pad out of the crossing middle fingertip. Leave
        # the thumb in contact with the nails instead of burying its tip.
        gain=np.sum(w*np.isin(j,[names.index('thumb_03_'+s)]),1)
        q[thumb]+=gain[thumb,None]*[-.0038*sign,.0014,-.0025]
        # Nearest pads of the four loaded digits sit on the twisted thread.
        for digit in ('index','middle','ring','pinky'):
            sel=np.isin(key,[names.index(digit+'_0'+i+'_'+s) for i in ('1','2','3')])
            ids=np.flatnonzero(sel)
            p=q[ids]
            gap,direction=contact(p,sign)
            near=np.flatnonzero(gap<.003)
            if not len(near):
                continue
            distance=np.sum((p[near,None]-p)**2,axis=2)
            pressure=np.exp(-distance/.0069**2)
            shift=(np.maximum(.0,-gap[near,None]-.00016)*pressure).max(0)
            closest=gap[near].argmin()
            shift-=max(.0,gap[near[closest]]+.00009)*pressure[closest]
            q[ids]+=shift[:,None]*direction


def pads(M,pr):
    a=pr['attributes']
    p,n,j,w=[M.arr(a[k]) for k in ('POSITION','NORMAL','JOINTS_0','WEIGHTS_0')]
    tri=M.arr(pr['indices']).reshape(-1,3)
    hand=Surface(p,tri,abs(p[:,0])>.659)
    bones=M.j['skins'][0]
    wrist=bones['joints'].index(M.nameid('hand_r'))
    inv=M.arr(bones['inverseBindMatrices']).reshape(-1,4,4)[wrist].T
    T=pose(M,2.517)
    stems=T[wrist]@np.linalg.inv(inv)@stem(M)
    h=hand.refs
    matrices=(T[j[h]]*w[h,:,None,None]).sum(1)
    R=stems[:,:3].T@matrices[:,:,:3]
    shift=(matrices[:,:,3]-stems[:,3])@stems[:,:3]
    original=(R@p[h,:,None])[:,:,0]+shift
    # Eliminate folds from the old sculpt in both the straight and curled pose.
    fade=ramp(abs(p[h,0]),.66,.726)
    q=hand.relax(p[h],.32*fade,3)
    q=(R@q[:,:,None])[:,:,0]+shift
    q=hand.relax(q,.427*fade,6)
    settle(M,q,j[h],w[h])
    q=hand.iron(q)
    delta=np.linalg.solve(R,(q-original)[:,:,None])[:,:,0]
    p[hand.ids]+=delta[hand.alias]
    # Rebuild the palm normals in the folded pose. Fade into the wrist
    # helper before the cuff so the hand still follows the forearm.
    nn=hand.normals(q)
    nn=norm(nn+.46*hand.mean(nn))
    local=norm(np.linalg.solve(R,nn[:,:,None])[:,:,0])
    f=ramp(abs(p[h,0]),.661,.696)[hand.alias,None]
    n[hand.ids]=norm(n[hand.ids]*(1.-f)+local[hand.alias]*f)
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)
