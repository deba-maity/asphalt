"""Knot strands and tapered, pierced kundala for the Mithila performer."""
import numpy as np
from math import tau
from beads import seed
from cast.surface import Tracer, Source, Surface, reader, parts, unit


def roll(part,points,normals,u,v):
    rows,cols=points.shape[:2]
    base=len(part.verts)
    a=np.arange(rows*cols).reshape(rows,cols)
    tri=np.stack((a[:-1,:-1],a[1:,:-1],a[:-1,1:],a[:-1,1:],a[1:,:-1],a[1:,1:]),axis=2).reshape(-1,3)
    i,j,k=points.reshape(-1,3)[tri].transpose(1,0,2)
    tests=np.sum(np.cross(j-i,k-i)*normals.reshape(-1,3)[tri[:,0]],axis=1)
    if tests.sum()<0:tri=tri[:,::-1]
    part.verts.extend(points.reshape(-1,3))
    part.normals.extend(normals.reshape(-1,3))
    part.uv.extend(np.stack(np.broadcast_arrays(u,v),axis=-1).reshape(-1,2))
    part.finish.extend([(0.,1.,1.,1.)]*(rows*cols))
    part.indices.extend((tri.ravel()+base).tolist())


def granule(part,centre,tangent,vertical,span,depth,sides=10):
    # Two short, rolled rims at either end of each bead catch separate
    # highlights. A flattened centre avoids the appearance of ball bearings.
    axis=unit(tangent)
    side=unit(np.cross(axis,vertical))
    front=unit(np.cross(side,axis))
    theta=np.linspace(0.,tau,sides+1)
    t=np.array([-1.,-.955,-.73,-.53,.53,.73,.955,1.])
    profile=np.array([.23,.57,.82,.949,.949,.82,.57,.23])
    radius=depth*profile
    slope=np.gradient(radius,t*span)[:,None,None]
    radial=(np.cos(theta)[:,None]*front+np.sin(theta)[:,None]*side)[None]
    n=unit(radial-slope*axis)
    p=centre+t[:,None,None]*span*axis+radial*radius[:,None,None]
    roll(part,p,n,(theta/tau)[None,:],(2.5+t*.5)[:,None])


def bind_knot(part,origin,right,forward,up):
    # Use equal *arc length* on the elliptical knot. The lower strand eases
    # out above the swept curls, keeping both rows visible in profile.
    for row,height in enumerate((-.0202,-.0118)):
        theta=np.linspace(0.,tau,769)
        fraction=np.sqrt(1.-(height/.045)**2)
        major=fraction*.073
        minor=fraction*.058
        radial=np.cos(theta)[:,None]*forward+np.sin(theta)[:,None]*right
        arc=origin+up*height+major*np.cos(theta)[:,None]*forward+minor*np.sin(theta)[:,None]*right
        extra=(.0039 if row else .0086)*np.sin(theta)**6
        path=arc+radial*(.0034+extra*(.25 if row else .87))[:,None]
        path+=.00024*np.sin(4.*theta+float(row))[:,None]*up
        length=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
        count=round(length[-1]/.00945)
        step=length[-1]/count
        def sample(at):
            return np.array([np.interp(at%length[-1],length,x) for x in path.T])
        part.tube(path[::12],.00166,0,sides=6)
        for k in range(count):
            at=step*(k+.44*row)
            direction=sample(at+.0004)-sample(at-.0004)
            factor=1.+.024*np.sin(1.77*k+.49)
            granule(part,sample(at),direction,up,step*.492,.00423*factor)
    part.pivots={}


def kundala(part,ear,sign):
    """Register the pivot in the lobe and keep the lower rim free to swing."""
    centre=ear+np.array([sign*.0017,.0001,-.0008])
    part.pivots['KundalaR' if sign<0 else 'KundalaL']=centre
    # Flatten the hinge into a slim wire at the back where it enters the ear.
    down=unit(np.array([sign*.278,-1.,-.034]))
    along=unit(np.cross(down,[sign,0.,-.088])*sign)
    side=unit(np.cross(along,down))
    a=np.linspace(0.,tau,53)
    phi=np.linspace(0.,tau,17)
    radial=np.sin(a)[:,None]*along-np.cos(a)[:,None]*down
    central=centre+.01245*down+.01245*radial
    bend=.5-.5*np.cos(a)
    # The painting gives the hoop a heavy foot and an almost invisible pin.
    # The chased border is cast into its two faces instead of a second surface.
    width=.00125+.00295*bend**.64+.00017*np.sin(a*3.)*bend
    outer=np.cos(phi)[None,:,None]*radial[:,None,:]
    lateral=np.sin(phi)[None,:,None]*side
    p=central[:,None,:]+width[:,None,None]*(outer+lateral*.84)
    q=np.gradient(p,axis=0)
    q[0]=q[-1]=.5*(p[1]-p[-2])
    r=np.gradient(p,axis=1)
    r[:,0]=r[:,-1]=.5*(p[:,1]-p[:,-2])
    n=unit(np.cross(q,r))
    if np.sum((outer+lateral)*n)<0:n=-n
    roll(part,p,n,(phi/tau)[None,:],(4.+a/tau)[:,None])
    seed(part,centre+.0011*side*sign,(.00252,.00236,.00268),sides=10,bands=6)


def gold_contacts(builder,part,rays=384):
    src=reader(builder)
    mesh=Surface.read(src,part)
    baffles={'Skin','SweptHair','KnotBinding','RoadJourneyBrocade','JourneyBrocade','Indigo','Rudraksha'}
    solids=[Surface.read(src,pr).cloud() for name,pr in parts(src) if name in baffles]
    # The cheek near each earring forms a large, warm reflector.
    from portrait import head_triangles
    solids.append(head_triangles()+[0.,1.64,-.01])
    tracer=Tracer(np.concatenate(solids))
    result=tracer.irradiance(mesh.p,mesh.n,rays,reach=.028,lift=.00011)
    ao=np.clip(.14+.57*result[:,0]+.29*result[:,4],.0,1.)
    rgba=np.column_stack((ao,ao,ao,np.ones(len(ao))))
    part['attributes']['COLOR_0']=builder.array(rgba)
