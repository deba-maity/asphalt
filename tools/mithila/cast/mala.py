"""Carved prayer beads with gold stops and short sections of exposed thread."""
from cast.surface import ART, Image, Surface, reader, parts, Tracer, dot, unit, np
from cast.gold import roll,granule
from math import tau
from scipy.ndimage import gaussian_filter


def normal_page():
    # The mapping at both sides of the seam is periodic. Warp a five-fold
    # seed structure, adding irregular veins and short woody pits.
    target=ART/'road-seed.webp'
    size=512
    rng=np.random.default_rng(664)
    u,v=np.meshgrid((np.arange(size)+.5)*tau/size,(np.arange(size)+.5)*tau/size)
    def octave(x,y):
        a=gaussian_filter(rng.standard_normal((size,size)),(size*y,size*x),mode='wrap')
        return a/a.std()
    structure=octave(.037,.073)
    irregular=octave(.009,.017)
    pitting=octave(.0034,.0049)
    wave=u*5.+.45*np.sin(v+.56)+.42*structure+.11*irregular
    sockets=np.exp(-3.86*(1.-np.cos(wave)))
    ridges=np.sin(u*23.+v+structure*3.1+.72*irregular)
    valley=(.5+.5*np.cos(v*13.+np.sin(wave)+.6*irregular))**3
    relief=.21*irregular+.15*ridges+.25*structure-.83*sockets-.18*valley+.077*pitting
    pigment=np.clip(.59-.27*sockets+.10*structure+.06*irregular+.08*ridges-.13*valley+.046*pitting,.03,.96)
    slopes=[]
    for axis,gain in [(1,1.05),(0,1.6)]:
        delta=np.roll(relief,1,axis=axis)-np.roll(relief,-1,axis=axis)
        slopes.append(.5+.45*np.tanh(gain*delta*1.47))
    page=np.stack((*slopes,pigment),axis=-1)
    Image.fromarray(np.uint8(255*page)).save(target,quality=96,method=6)


def grain(part,point,tangent,radius,k,small=False):
    axis=unit(tangent)
    guide=np.array([.0,1.,.0]) if abs(axis[1])<.87 else np.array([1.,.0,.0])
    left=unit(np.cross(axis,guide))
    front=unit(np.cross(left,axis))
    sides=7 if small else 10
    theta=np.linspace(0,tau,sides+1)+.413*k
    latitude=np.linspace(-1.36,1.36,5 if small else 6)
    ridge=np.cos(theta[None]*5.+.45*np.sin(latitude)[:,None]+.47*k)
    fleck=np.sin(theta[None]*3.-latitude[:,None]*2.+k*.59)
    radial=left*np.cos(theta)[:,None]+front*np.sin(theta)[:,None]
    turn=radial[None]*np.cos(latitude)[:,None,None]
    normal=unit(turn+axis*np.sin(latitude)[:,None,None])
    width=radius*(1.0+.035*np.cos(.91*k))
    depth=radius*.963
    xyz=point+axis*depth*np.sin(latitude)[:,None,None]+turn*width*(1.+.086*ridge+.055*fleck)[:,:,None]
    # Leave a small opening at the axis. The string passes through it.
    start=len(part.verts)
    roll(part,xyz,normal,theta[None]/tau,(.5+latitude[:,None]/np.pi))
    if not hasattr(part,'attachments'):part.attachments=[]
    part.attachments.extend([point]*(len(part.verts)-start))


def strand(wood,spacers,cord,path,radius,drop):
    points=path.copy()
    cord.tube(points,.00179,0,sides=6)
    length=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    total=length[-1]
    count=int(round(total/(radius*2.117)))
    step=total/count
    def at(distance):
        return np.array([np.interp(distance%total,length,v) for v in points.T])
    for k in range(count):
        index=min(k,count-k)
        xyz=at(k*step)
        along=unit(at(k*step+.0008)-at(k*step-.0008))
        stop=(index in ([0,5,13,21] if drop<.14 else [0,6,14,22]))
        if stop:
            start=len(spacers.verts)
            vertical=[.0,1.,.0] if abs(along[1])<.90 else [1.,.0,.0]
            granule(spacers,xyz,along,vertical,step*.477,radius*(1.13 if k==0 else .946),10)
            if not hasattr(spacers,'attachments'):spacers.attachments=[]
            spacers.attachments.extend([xyz]*(len(spacers.verts)-start))
        else:
            grain(wood,xyz,along,radius,k+int(94*drop))


def warm_occlusion(builder,pr):
    src=reader(builder)
    geo=Surface.read(src,pr)
    casts={'Skin','Rudraksha','BraidedBindings','Indigo','KnotBinding','MalaThread'}
    clouds=[Surface.read(src,p).cloud() for name,p in parts(src) if name in casts]
    ray=Tracer(np.concatenate(clouds))
    ambient=ray.irradiance(geo.p,geo.n,224,reach=.038,lift=.000135)
    cover=.21+.57*ambient[:,0]+.22*ambient[:,4]
    variation=.5+.21*np.cos(geo.p[:,1]*111.+geo.p[:,0]*56.)+.19*np.sin(geo.p[:,2]*172.)
    color=np.column_stack((cover,variation,cover,np.ones(len(cover))))
    pr['attributes']['COLOR_0']=builder.array(color)


if __name__=='__main__':
    normal_page()
