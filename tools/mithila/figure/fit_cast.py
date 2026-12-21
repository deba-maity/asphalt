"""Finalise the arm and chest deformation of the newly fitted cast.

Generate live19-<role> with cast/movement.gd before this offline step.
Use the same rig and clip libraries as the release. A sample of poses fits
the joint weights. All recorded frames constrain the remaining creases.
"""
import argparse

from drape_balance import (ART, WORK, Source, body_name, copy_scene, np,
                           parts, reader, save)
from study import unit, dot
from scan import Motion, Skinned
from deformation import Fit, apply_fit
from scipy.optimize import minimize


class Refit(Fit):
    def save(self, x, prefix='sculpt19'):
        super().save(x, prefix=prefix)


def sequence(role):
    identity = 'sita' if role in ('videha', 'bride') else role
    motion = Motion('live19-' + identity)
    indices = np.arange(len(motion.samples))
    if identity == 'sita':
        indices = indices[(motion.areas == 'wedding') == (role == 'bride')]
    return motion, indices


def skin_problem(obj, motion, frames, corners, joints):
    """Area of a triangle is affine in the location of any one corner."""
    repeat = np.isin(obj.mesh.tri, corners)
    faces = obj.mesh.tri[repeat.any(1)]
    if (repeat.sum(1)>1).any():
        return None
    rows = np.argmax(np.isin(faces, corners), axis=1)
    faces = np.take_along_axis(faces, (rows[:,None]+np.arange(3))%3, axis=1)
    ids, inv = np.unique(faces, return_inverse=True)
    i, j, k = inv.reshape(-1,3).T
    p,n = obj.pose(motion, frames, ids)
    p = np.concatenate([obj.mesh.p[None,ids],p]).astype(float)*1000.
    n = np.concatenate([obj.mesh.n[None,ids],n]).astype(float)
    axis = unit(n[:,i]+n[:,j]+n[:,k])
    ab, ac = p[:,j]-p[:,i], p[:,k]-p[:,i]
    # Include the bind pose, then pull the face area gradients back
    # through all four skin weights of the corner.
    action = np.einsum('bfkij,fk->bfij',joints[:,obj.joints[faces[:,0]]],obj.weights[faces[:,0]])
    action = np.concatenate([np.tile(np.eye(3),(1,len(i),1,1)),action])
    gradient = np.einsum('bfi,bfij->bfj',np.cross(ab-ac,axis),action)
    scale = np.maximum(.00001,dot(ab,ab)+dot(ac,ac)-dot(ab,ac))
    bias = np.sqrt(3.)*dot(np.cross(ab,ac),axis)/scale
    grad = np.sqrt(3.)*gradient/scale[:,:,None]
    x = np.zeros(3)
    active=[]
    for _ in range(18):
        score = bias + grad@x
        if score.min()>.0079:
            return x
        worst = (score.argmin(0),np.arange(len(i)))
        active.append(worst)
        mat = np.concatenate([grad[ii] for ii in active])
        offsets = np.concatenate([bias[ii] for ii in active])-.008
        result=minimize(lambda v: dot(v,v),x,jac=lambda v:2.*v,method='SLSQP',
                        constraints=[dict(type='ineq',fun=lambda v:mat@v+offsets,jac=lambda v:mat)])
        if not result.success:
            return None
        x=result.x
    return None


def locate(obj, motion, frames, region):
    selected = np.flatnonzero(region[obj.mesh.tri].any(1))
    vertices, local = np.unique(obj.mesh.tri[selected],return_inverse=True)
    a,b,c = local.reshape(-1,3).T
    minima = np.full(len(selected),1.)
    for start in range(0,len(frames),32):
        p,n=obj.pose(motion,frames[start:start+32],vertices)
        ab,ac=(p[:,b]-p[:,a])*1000.,(p[:,c]-p[:,a])*1000.
        normal=unit(n[:,a]+n[:,b]+n[:,c])
        q=np.sqrt(3.)*dot(np.cross(ab,ac),normal)/np.maximum(.00001,dot(ab,ab)+dot(ac,ac)-dot(ab,ac))
        if not np.isfinite(q).all():
            raise ValueError('Nonfinite deformation')
        minima=np.minimum(minima,q.min(0))
    bad = selected[minima<.0]
    print(len(frames),'frames',len(selected),'faces',len(bad),'folds',float(minima.min().round(6)),flush=True)
    return bad


def ease(obj, motion, frames, bad):
    """Refit normals on a turning seam in the space of moving faces.

    Keep UV copies coincident. For a given pose use the area-weighted
    orientation of the moving surface as a constraint on its lighting.
    """
    for face in bad:
        ids = obj.mesh.tri[face]
        corners = np.where((obj.mesh.p[:,None] == obj.mesh.p[ids]).all(2).any(1))[0]
        local = obj.mesh.tri[np.isin(obj.mesh.tri,corners).any(1)]
        unique, order = np.unique(local,return_inverse=True)
        a,b,c = order.reshape(-1,3).T
        p,n = obj.pose(motion,frames,unique)
        p = np.concatenate([obj.mesh.p[None,unique],p]).astype(float)
        n = np.concatenate([obj.mesh.n[None,unique],n]).astype(float)
        area = unit(np.cross(p[:,b]-p[:,a],p[:,c]-p[:,a]))
        joints=motion.matrices(frames,obj.names)[:,:,:,:3]
        rot=np.einsum('bfkij,fk->bfij',joints[:,obj.joints[ids]],obj.weights[ids])
        rot=np.concatenate([np.tile(np.eye(3),(1,3,1,1)),rot])
        source = obj.mesh.n[ids].astype(float)
        mapping = (obj.mesh.p[unique,None]==obj.mesh.p[ids]).all(2)
        mask=mapping.any(1)
        index=mapping[mask].argmax(1)
        def score(x,sel):
            normal=n[sel].copy()
            q=source+x.reshape(3,3)
            normal[:,mask]=unit(np.einsum('bfij,fj->bfi',rot[sel],q))[:,index]
            return dot(area[sel],unit(normal[:,a]+normal[:,b]+normal[:,c]))
        x=np.zeros(9)
        active=np.array([0])
        for _ in range(14):
            q=score(x,slice(None))
            if q.min()>.012:break
            active=np.unique(np.r_[active,q.argmin(0)])
            result=minimize(lambda d:dot(d,d),x,jac=lambda d:2.*d,method='SLSQP',
                            constraints=[dict(type='ineq',fun=lambda d:(score(d,active)-.017).ravel())],
                            options={'maxiter':120,'ftol':1.e-11})
            x=result.x
            if not result.success:break
        print('normal',face,score(x,slice(None)).min(),np.max(abs(x)),flush=True)
        if np.max(abs(x))>.25:raise ValueError('Excessive seam correction')
        obj.mesh.n[unique[mask]]=unit(source+x.reshape(3,3))[index]


def polish(obj,motion,frames):
    x,y,z = obj.mesh.p.T
    arm = (abs(x)>.09)&(abs(x)<.61)&(y>1.23)
    bad = locate(obj,motion,frames,arm)
    if not len(bad):return
    matrices=motion.matrices(frames,obj.names)[:,:,:,:3]
    for f in bad:
        choices=[]
        for point in obj.mesh.tri[f]:
            match=np.flatnonzero((obj.mesh.p==obj.mesh.p[point]).all(1))
            delta=skin_problem(obj,motion,frames,match,matrices)
            if delta is not None:
                choices.append((np.linalg.norm(delta),match,delta))
        if not choices:
            print('skipping',f,obj.mesh.tri[f])
            continue
        length,ids,shift=min(choices,key=lambda row:row[0])
        if length>3.:continue
        print('adjust',f,ids,shift.round(3))
        obj.mesh.p[ids]+=shift*.001
    remaining=locate(obj,motion,frames,arm)
    if len(remaining):
        ease(obj, motion, frames, remaining)
        if len(locate(obj,motion,frames,arm)):
            raise ValueError(('Unresolved creases',remaining))


def finish(role, train, dest):
    motion, ids=sequence(role)
    src=Source(WORK/'cast19'/body_name(role))
    obj=Skinned(src,'Skin')
    if role not in ['videha','bride','malini']:
        if train:
            for side in ('shoulderL','shoulderR'):
                Refit(obj,motion,side,ids[::4]).train(7)
        apply_fit(obj.mesh.p,obj.joints,obj.weights,role,prefix='sculpt19')
    print('check',role,flush=True)
    polish(obj,motion,ids)
    b=copy_scene(src)
    vertex=dict(parts(reader(b)))['Skin']['attributes']
    vertex['POSITION']=b.array(obj.mesh.p)
    vertex['NORMAL']=b.array(obj.mesh.n)
    vertex['JOINTS_0']=b.array(obj.joints,component=5123)
    vertex['WEIGHTS_0']=b.array(obj.weights)
    save(b,dest/body_name(role))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('roles',nargs='+')
    parser.add_argument('--cached',action='store_true')
    parser.add_argument('--preview',action='store_true')
    args=parser.parse_args()
    dest=WORK/'cast19'/'fitted' if args.preview else ART
    dest.mkdir(parents=True,exist_ok=True)
    for role in args.roles:
        finish(role,not args.cached,dest)
