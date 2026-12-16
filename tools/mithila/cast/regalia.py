"""Mithila ornaments in millimetres. Shared fittings, separate moving drops."""
from surface import *
from scan import Skinned
from scipy.interpolate import CubicSpline
from argparse import ArgumentParser

X,Y,Z=np.eye(3)
TAU=2.*np.pi
GOLD,JADE,RED,PEARL,AMBER=range(5)
EAR={'BellL':np.array([74.32,30.25,32.6]),'BellR':np.array([-69.52,29.84,19.2])}


def post(b,src):
    """Both drops hang from the lower edge of a fixed lobe stud."""
    skin=b.doc['skins'][0]
    indices=skin['joints']
    nodes=b.doc['nodes']
    names=[nodes[i]['name'] for i in indices]
    bind=src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
    head=names.index('Head')
    socket=nodes[indices[head]]
    for name,ear in EAR.items():
        centre=ear+[np.sign(ear[0])*4.,-4.,1.64]
        mat=np.eye(4)
        mat[:3,3]=PIVOT+centre*.001
        if name not in names:
            names.append(name)
            indices.append(len(nodes))
            socket.setdefault('children',[]).append(len(nodes))
            nodes.append(dict(name=name))
            bind=np.concatenate((bind,np.eye(4)[None]),axis=0)
        index=names.index(name)
        data=nodes[indices[index]]
        data['matrix']=(bind[head]@mat).T.ravel().tolist()
        bind[index]=np.linalg.inv(mat)
    skin['inverseBindMatrices']=b.array(bind.transpose(0,2,1).reshape(-1,16),'MAT4')
    return names


def filter_faces(b,src,which,kept):
    pr=dict(parts(reader(b)))[which]
    s=Skinned(src,which)
    ids,index=np.unique(s.mesh.tri[kept],return_inverse=True)
    for key,ref in pr['attributes'].items():
        data=src.array(ref)[ids]
        pr['attributes'][key]=b.array(data,component=5123 if key=='JOINTS_0' else 5126)
    pr['indices']=b.array(index.ravel(),component=5123)


class Gold:
    def __init__(self,names):
        self.names=names
        self.fields=[]
        self.faces=[]
        self.size=0
        self.joint='Head'
        self.along=None

    def grid(self,p,n,kind=GOLD,shine=1.,mark=None):
        h,w=p.shape[:2]
        first=self.size
        k=np.arange(h*w).reshape(h,w)
        a,b,c,d=[v.ravel() for v in (k[:-1,:-1],k[1:,:-1],k[1:,1:],k[:-1,1:])]
        t=np.column_stack([a,b,c,c,d,a]).reshape(-1,3)
        xyz=p.reshape(-1,3)
        normal=unit(n.reshape(-1,3))
        a,b,c=xyz[t].transpose(1,0,2)
        if np.sum(dot(np.cross(b-a,c-a),normal[t[:,0]]))<.0:t=t[:,::-1]
        light=np.broadcast_to(shine,(h,w)).ravel()
        u=np.tile(np.linspace(0.,1.,w),h)
        v=np.repeat(np.linspace(0.,1.,h),w)
        uv=np.column_stack([u,-kind-.243*v]) if mark is None else mark
        joints=np.zeros((h*w,4),dtype=int)
        mass=np.zeros((h*w,4))
        if self.along is None:
            joints[:,0]=self.names.index(self.joint)
            mass[:,0]=1.
        else:
            ij,iw=self.along
            joints[:]=np.repeat(np.broadcast_to(ij,(h,4)),w,axis=0)
            mass[:]=np.repeat(np.broadcast_to(iw,(h,4)),w,axis=0)
        self.fields.append(dict(POSITION=xyz*.001+PIVOT,NORMAL=normal,TEXCOORD_0=uv,
            COLOR_0=np.column_stack([light,light,light,np.ones(h*w)]),JOINTS_0=joints,WEIGHTS_0=mass))
        self.faces.append(t+first)
        self.size+=h*w

    def path(self,points,radius,sides=7,kind=GOLD,axis=Z,exposure=1.,closed=False):
        q=np.asarray(points)
        along=np.gradient(q,axis=0)
        if closed:along[0]=along[-1]=.5*(q[1]-q[-2])
        along=unit(along)
        perp=unit(np.cross(along,axis))
        other=unit(np.cross(along,perp))
        theta=np.linspace(.0,TAU,sides+1)
        radial=np.cos(theta)[None,:,None]*perp[:,None,:]+np.sin(theta)[None,:,None]*other[:,None,:]
        p=q[:,None,:]+radial*np.asarray(radius)[...,None,None]
        self.grid(p,radial,kind,exposure)

    def circle(self,c,right,up,r,wire,kind=GOLD,steps=20,sides=6):
        theta=np.linspace(.0,TAU,steps+1)
        q=c+np.cos(theta)[:,None]*right*r+np.sin(theta)[:,None]*up*r
        self.path(q,wire,sides,kind,unit(np.cross(right,up)),closed=True)

    def bead(self,c,r,kind=GOLD,sides=8,bands=5,frame=None):
        u,v=np.meshgrid(np.linspace(.0,TAU,sides+1),np.linspace(-1.547,1.547,bands+1))
        n=np.stack([np.sin(u)*np.cos(v),np.sin(v),np.cos(u)*np.cos(v)],2)
        p=n*np.asarray(r)
        n=unit(n/np.asarray(r))
        if frame is not None:p,n=p@frame,n@frame
        self.grid(c+p,n,kind,.923+.067*np.sin(v))

    def export(self,b):
        pr=dict(parts(reader(b)))['Jewellery']
        for key in self.fields[0]:
            data=np.concatenate([e[key] for e in self.fields])
            assert np.isfinite(data).all()
            if key=='NORMAL':assert np.linalg.norm(data,axis=1).min()>.9
            if key=='WEIGHTS_0':assert np.allclose(data.sum(1),1.)
            pr['attributes'][key]=b.array(data,component=5123 if key=='JOINTS_0' else 5126)
        t=np.vstack(self.faces)
        assert t.max()<65535
        pr['indices']=b.array(t.ravel(),component=5123)
        print('gold',self.size,'points',len(t),'triangles')

def jhumka(g,name,bride):
    p=EAR[name]
    side=np.sign(p[0])
    out=unit(np.array([side*.73,.028,.78]))
    u=unit(np.cross(Y,out))
    v=unit(np.cross(out,u))
    frame=np.array([u,v,out])
    g.joint='Head'
    button=p+1.59*out
    g.bead(button,[5.83,6.03,2.53],GOLD,12,6,frame)
    g.circle(button+1.94*out,u,v,4.76,.797,GOLD)
    g.bead(button+2.62*out,[3.671,3.51,1.68],RED if bride else JADE,12,5,frame)
    for i in range(9):
        phi=i*TAU/9.
        g.bead(button+1.21*out+(5.83 if bride else 5.29)*(np.sin(phi)*u+np.cos(phi)*v),
               1.33 if bride else .97,PEARL if bride else GOLD,6,3)
    # A tiny returning pin and a visible hinge below it.
    origin=p+np.array([side*4.,-4.,1.64])
    g.circle(origin,u,v,2.25,.79,steps=12,sides=5)
    g.joint=name
    anchor=origin+np.array([side*4.57,-7.25,1.1])
    chain=np.array([origin,origin+[1.36*side,-3.41,.13],anchor])
    g.path(chain,.91,7)
    g.bead(anchor+[.0,.61,.0],[2.32,2.03,2.25],GOLD)
    scale=1. if bride else .757
    # Fluting and the ridge along the lip are part of the turned bell.
    theta=np.linspace(.0,TAU,33)
    y=np.array([.0,-.7,-1.7,-3.5,-5.7,-7.7,-8.,-8.65,-9.76,-10.26,-9.42,-7.31,-3.1])
    radius=np.array([1.,3.24,5.17,7.09,8.38,8.74,9.34,9.98,9.86,8.87,8.27,7.77,.7])
    band=np.array([.12,.34,.74,1.,1.,.58,.04,.0,.0,.0,.0,.0,.0])
    r=radius[:,None]+.376*np.cos(12.*theta)*band[:,None]
    x,z=r*np.sin(theta),r*np.cos(theta)
    shell=np.dstack([x,y[:,None]+np.zeros_like(x),z])
    dh,da=np.gradient(shell,axis=(0,1))
    da[:,0]=da[:,-1]=.5*(shell[:,1]-shell[:,-2])
    n=unit(np.cross(dh,da))
    if dot(n[4],shell[4]).mean()<0:n=-n
    ao=np.array([.64,.83,.91,.95,.97,.79,.86,1.,.981,.849,.58,.45,.29])
    g.grid(anchor+scale*shell,n,GOLD,ao[:,None])
    g.circle(anchor-7.42*Y*scale,X,Z,8.83*scale,.568,RED,steps=24,sides=5)
    for i in range(10):
        ang=i*TAU/10.
        a=anchor+scale*(8.82*(np.sin(ang)*X+np.cos(ang)*Z)-11.31*Y)
        g.bead(a,scale*np.array([1.48,1.87,1.48]),PEARL,6,4)
    g.bead(anchor-scale*12.51*Y,scale*np.array([3.25,4.14,3.25]),JADE if bride else RED,9,5)
    g.bead(anchor-scale*16.66*Y,scale*1.09,GOLD,6,4)
    g.joint='Head'

def tika(g,src):
    # Project both edges of the chain onto the part, bridging hollows
    # shorter than a link. Each pearl sits on the same arclength curve.
    head=Source(ART/'sita-portrait.glb')
    skin=Surface.read(head,next(parts(head))[1])
    hair=Skinned(src,'Hair')
    tr=Tracer(np.concatenate([skin.cloud(),hair.mesh.cloud(-PIVOT)]))
    t=np.linspace(.438,1.627,48)
    radial=np.column_stack([np.zeros_like(t),np.sin(t),np.cos(t)])
    offsets=np.array([-2.39,-1.,-.1,.1,1.,2.39])[:,None]*X
    v=np.array([.0,89.,7.])
    origins=v+140.*radial[None]+offsets[:,None]
    d=tr.first(origins.reshape(-1,3)*.001,-np.tile(radial,(len(offsets),1)),.093)
    rho=140.-1000.*d.reshape(len(offsets),-1).min(0)
    from scipy.ndimage import gaussian_filter1d,maximum_filter1d
    rho=gaussian_filter1d(.57*maximum_filter1d(rho,3)+.43*rho,.88)
    path=v+radial*(rho+1.52)[:,None]
    length=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
    g.path(path,1.02,7,GOLD,X)
    interp=CubicSpline(length,path)
    for i,x in enumerate(np.arange(9.8,length[-1],5.47)):
        pos=interp(x)
        g.bead(pos,1.837 if i%2==0 else 1.631,PEARL if i%2==0 else GOLD,7,4)
    n=unit(np.array([.0,.408,1.]))
    up=np.cross(n,X)
    frame=np.array([X,up,n])
    centre=path[0]+.879*n
    g.bead(centre,[9.32,10.4,2.8],GOLD,16,7,frame)
    g.circle(centre+2.25*n,X,up*1.17,6.64,1.,GOLD,28)
    g.bead(centre+2.62*n,[6.04,7.11,2.52],JADE,16,7,frame)
    for i in range(16):
        a=i*TAU/16.
        q=centre+1.34*n+8.64*np.sin(a)*X+10.03*np.cos(a)*up
        g.bead(q,1.243,PEARL if i%2 else GOLD,6,3)
    g.bead(centre-12.93*up+.19*n,[2.3,3.36,2.26],RED,9,5,frame)
    g.bead(centre-16.2*up+.31*n,1.06,GOLD,6,3)


def carve(b,source):
    # The head ornaments are replaced together so the old hinge and
    # pendant cannot remain embedded in the new setting.
    for name in ['WeddingGold','Pearl','Glass','Lac']:
        group=Skinned(source,name)
        free=np.array([k not in {'Head','BellL','BellR'} for k in group.names])
        keep=free[group.joints[group.mesh.tri,0]].all(1)
        filter_faces(b,source,name,keep)


def build(base,output):
    for role in ['videha','bride']:
        bride=role=='bride'
        suffix='-promise-'+role+'.glb'
        src=Source(CACHE/(base+suffix))
        b=copy_scene(src)
        names=post(b,src)
        g=Gold(names)
        for name in EAR:jhumka(g,name,bride)
        if bride:
            carve(b,src)
            tika(g,src)
        from kanthi import set_necklace
        set_necklace(g,src,bride)
        g.export(b)
        save(b,CACHE/(output+suffix))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('base')
    cli.add_argument('output')
    args=cli.parse_args()
    build(args.base,args.output)
