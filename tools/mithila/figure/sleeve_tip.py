"""Keep the small, tapered panel above Malini's left sleeve seam open.

Move one interior point, keeping both copies of the sewn edge fixed.
With the other points and normals constant, signed area is linear in
the point's position. Constrain all six faces over the entire performance.
"""
from argparse import ArgumentParser
from scipy.optimize import minimize

from study import ART, WORK, Source, copy_scene, reader, save, parts, np, unit, dot, body_name
from scan import Skinned, Motion


def fit(src,m,vertex,margin):
    obj=Skinned(src,'Choli')
    g=obj.mesh
    tri=g.tri[np.any(g.tri==vertex,1)]
    tri=np.array([np.roll(row,-np.where(row==vertex)[0][0]) for row in tri])
    ids,local=np.unique(tri,return_inverse=True)
    first,second,third=local.reshape(-1,3).T
    seq=np.arange(len(m.samples))
    p,n=obj.pose(m,seq,ids)
    p=p.astype(float)*1.e3
    d=unit((n[:,first]+n[:,second]+n[:,third]).astype(float))
    bones=[obj.names[k] for k in obj.joints[vertex]]
    action=np.einsum('bnij,n->bij',m.matrices(seq,bones)[:,:,:,:3],obj.weights[vertex])
    ab=p[:,second]-p[:,first]
    ac=p[:,third]-p[:,first]
    base=np.sqrt(3.)*dot(np.cross(ab,ac),d)
    norm=dot(ab,ab)+dot(ac,ac)-dot(ab,ac)
    slope=np.sqrt(3.)*np.einsum('bfi,bij->bfj',np.cross(ab-ac,d),action)
    def constraints(x):
        return (base+np.einsum('bfj,j->bf',slope,x))/norm
    def derivative(x):
        return slope/norm[:,:,None]
    x=np.zeros(3)
    for _ in range(15):
        scores=constraints(x)
        if scores.min()>margin-1.e-5:break
        # Retain the worst pose for each neighbouring face at this step.
        which=np.argmin(scores,axis=0),np.arange(len(tri))
        gradients=derivative(x)[which]
        bias=(base/norm)[which]-margin
        result=minimize(lambda y:dot(y,y),x,jac=lambda y:2.*y,method='SLSQP',
                        constraints=[dict(type='ineq',fun=lambda y:gradients@y+bias,jac=lambda y:gradients)])
        if not result.success:raise ValueError(result.message)
        x=result.x
    print('sleeve',len(seq),'poses',len(tri),'triangles',vertex,
          'offset mm',x.round(4),'margin',round(float(constraints(x).min()),4))
    if np.linalg.norm(x)>4.5 or constraints(x).min()<margin-.0001:
        raise ValueError('Could not clear sleeve')
    g.p[vertex]+=x*.001
    b=copy_scene(src)
    attr=dict(parts(reader(b)))['Choli']['attributes']
    attr['POSITION']=b.array(g.p)
    return b


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('--margin',type=float,default=.012)
    parser.add_argument('--vertex',type=int,default=2901)
    args=parser.parse_args()
    path=ART/body_name('malini')
    save(fit(Source(path),Motion(args.motion),args.vertex,args.margin),path)
