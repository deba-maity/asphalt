"""Sita's animated portrait from her original Chapter I scan.

Lengths in the sculpt are in millimetres, head local. The temple, jaw,
lids and mouth use the actor's own landmarks. The two costumes share this
mesh, including the rigid ring at the top of the skinned throat.
"""
from surface import *
from portrait import expression_delta
from sculpt import refine,extend_expression
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline
import neck,eyes,lids,speech_surface
from argparse import ArgumentParser

UPPER=([624,615,614,616,693,617,618],[1060,1051,1050,1052,1129,1053,1054])
LOWER=([625,623,622,685,620,621,619,612],[1061,1059,1058,1121,1056,1057,1055,1048])
LIP=[876,857]


def throat(points,ring):
    original=points[ring]
    angles=neck.polar(original)
    query=neck.polar(points)
    root=np.column_stack([np.interp(query,angles,c,period=2.*np.pi) for c in original.T])
    face=.5+.5*np.cos(query)
    profile=np.column_stack([.0422*np.sin(query),-.0195-.019*face,
                             -.001+(.042+.0009*face)*np.cos(query)])
    relative=(points[:,1]-root[:,1])/np.maximum(.02,.006-root[:,1])
    weight=1.-smooth(relative,-.001,.995)
    return mix(points,points-root+profile,weight)


def cap(p):
    """Ease the painted wedge into a skull underneath the combed locks."""
    x,y,z=p.T*1.e3
    back=1.-smooth(z,-16.,34.)
    ear=smooth(abs(x),49.,72.)*(1.-smooth(y,59.,75.))*smooth(z,3.,23.)
    growth=smooth(y,-12.,13.)
    side=smooth(abs(x),55.,79.)*(1.-smooth(z,40.,78.))
    top=smooth(y,123.,168.)
    low=1.-smooth(y,25.,71.)
    region=np.maximum.reduce([back,side,top])*(1.-ear)*growth
    dx=-x*(.113+.051*back+.098*low)*region
    dy=(-10.*top+4.7*low*back)*region
    dz=(-.104*z+4.2*back)*region
    # Carry the forehead backward into the part. The captured hair
    # included an abrupt lip above the central widow's peak.
    radius=abs(x)
    frontal=smooth(y,114.,135.)*(1.-smooth(y,155.,171.))
    frontal*=smooth(z,54.,81.)*(1.-smooth(radius,27.,52.))
    arch=102.-.149*(y-102.)-.0043*(y-115.)**2-.0098*radius**2
    dz+=(arch-z-dz)*.921*frontal
    return p+.001*np.stack([dx,dy,dz],1)


def shape(points):
    p=points.astype(float)*1000.
    x,y,z=p.T
    u=abs(x)
    def local(a,b,w,h,k=2):
        return np.exp(-abs((u-a)/w)**k-abs((y-b)/h)**k)
    active=smooth(z,14.,74.)*(1.-smooth(u,57.,75.))*smooth(y,-27.,-5.)
    side=np.tanh(x/7.5)
    ocular=local(28.,82.,18.,12.,4)
    mouth=local(0.,27.,27.,14.,4)
    chin=local(0.,4.,26.,14.)
    bridge=local(.0,65.,10.,21.)
    tip=local(.0,53.,14.,12.)*smooth(z,100.,116.)
    # A continuous cheek to chin transition and the small turning plane
    # beside the mouth. Retain the asymmetry of the left and right cheeks.
    dx=x*(-.046*local(47.,26.,22.,30.)-.024*local(29.,7.,22.,16.))
    dx+=side*1.29*local(44.,65.,18.,14.)
    dx+=side*.37*ocular-.26*side*bridge
    dx+=x*.019*mouth
    dy=.43*local(19.,3.,23.,16.)+.37*side*local(44.,63.,16.,17.)
    dy+=2.15*local(10.,99.,14.,10.)-3.6*local(44.,103.,18.,11.)
    dy+=.78*local(32.,68.,18.,11.)+.13*side*ocular
    dy+=.52*local(23.,28.,9.,10.)-.54*chin+1.24*tip
    dz=2.08*local(40.,62.,18.,14.)-1.1*local(42.,30.,13.,23.)
    dz-=2.42*chin+.32*local(17.,9.,16.,12.)+.97*bridge+2.23*tip
    dz+=1.24*local(46.,85.,13.,21.)+.58*local(14.,25.,13.,7.)
    dz+=.27*side*local(11.,53.,28.,23.)
    return (p+active[:,None]*np.stack((dx,dy,dz),1))*.001


def normals(p,tri,original,amount=.45):
    # The clinical source has UV cuts along the backs of both ears.
    # Share normals across UV copies before refining the silhouette.
    ids=np.unique(np.rint(p*1e6),axis=0,return_inverse=True)[1]
    a,b,c=p[tri].transpose(1,0,2)
    n=unit(np.cross(b-a,c-a))
    if np.median(dot(n,original[tri].mean(1)))<.0:n=-n
    v=np.zeros((ids.max()+1,3))
    for i,triangle in enumerate([(a,b,c),(b,c,a),(c,a,b)]):
        o,s,t=triangle
        angle=np.arccos(np.clip(dot(unit(s-o),unit(t-o)),-1.,1.))
        np.add.at(v,ids[tri[:,i]],n*angle[:,None])
    return unit(mix(original,unit(v[ids]),amount))


def eye_motion(p,delta,top=UPPER,bottom=LOWER):
    # The two lid margins meet at a shared curve. On the original mesh
    # the upper edge overshot the lower lid and pulled through the cheek.
    for upper,lower in zip(top,bottom):
        ux=np.abs(p[upper,0])
        lx=np.abs(p[lower,0])
        span=np.clip((ux-ux[0])/(ux[-1]-ux[0]),.0,1.)
        mass=np.maximum(0.,np.sin(span*np.pi))**.68
        low=np.abs(p[lower,0])
        rise=.00124*np.sin(np.linspace(0.,np.pi,len(lower)))**.82
        target=np.interp(ux,lx,p[lower,1]+rise)-.00031
        target_z=np.interp(ux,lx,p[lower,2])+.00042+.00028*mass
        adjust=np.zeros((len(ux),3))
        adjust[:,1]=target-(p[upper,1]+delta[upper,1])
        adjust[:,2]=target_z-(p[upper,2]+delta[upper,2])
        # Transfer the correction to the lining, carrying the eyelid
        # crease less than the leading edge of the lash band.
        dist,k=cKDTree(p[upper]).query(p)
        strength=(1.-smooth(dist,.0017,.0067))*smooth(-delta[:,1],.0003,.001)
        delta+=adjust[k]*strength[:,None]
        delta[lower,1]=rise
        delta[upper,1]=target-p[upper,1]
        delta[upper,2]=target_z-p[upper,2]
        # Roll the skin forward over the dome while the lid slides down.
        # The original samples define the leading edge and the crease.
        gap=np.linalg.norm(p[:,None,:]-p[upper][None,:,:],axis=2).min(1)
        shell=(1.-smooth(gap,.004,.011))*smooth(-delta[:,1],.0003,.002)
        delta[:,2]+=.00149*shell
    return delta


def mouth_seal(p):
    x,y,z=p.T*1.e3
    weight=(1.-smooth(abs(x),6.,23.))*smooth(z,92.,102.)
    weight*=1.-smooth(abs(y-27.),1.,6.)
    v=np.zeros_like(p)
    v[:,1]=-.000464*np.tanh((y-27.052)/.022)*weight
    return v


def build(out,role='sita',sculpt=shape):
    src=Source(ACTORS/'sita-head.glb')
    b=copy_scene(src)
    pr=next(parts(reader(b)))[1]
    g=Surface.read(src,pr)
    p=g.p.astype(float)
    # Trim at the first level cross section underneath the jaw. The
    # original triangular chest patch ran down to the clavicle on
    # one side only and collapsed upon itself when compressed.
    tri=g.tri[p[g.tri,1].min(1)>-.041]
    eye=eyes.groups(p,g.tri)
    mask=eye[0]|eye[1]
    ring=neck.border(p,tri,lambda e:e[:,:,1].max(1)<-.012)
    neutral=cap(throat(sculpt(p),ring))
    # Use physical rather than painted colour to resolve the lid silhouette.
    # The extra breadth is kept on the outer thirds of the lash margin.
    seal=mouth_seal(p)
    neutral+=seal
    n=normals(neutral,tri,g.n,.369)
    n[mask]=g.n[mask]
    n=neck.soften_ring(neutral,n,ring,.020)
    pts,normal,tex,faces,edges=refine(neutral,n,g.uv,tri,mask)
    attrs=pr['attributes']
    attrs['POSITION']=b.array(pts)
    attrs['NORMAL']=b.array(normal)
    attrs['TEXCOORD_0']=b.array(tex)
    attrs['COLOR_0']=b.array(np.ones((len(pts),4)))
    pr['indices']=b.array(faces.ravel(),'SCALAR',5123)
    names=b.doc['meshes'][0]['extras']['targetNames']
    for label,target in zip(names,pr['targets']):
        delta=expression_delta(src,target['POSITION']).astype(float)
        delta=eyes.gaze(label,p,delta,eye)
        morph=sculpt(p+delta)-sculpt(p)
        if label=='Blink':
            morph=eye_motion(neutral,morph)
        if label.startswith('Mouth'):
            morph-=smooth(np.linalg.norm(delta,axis=1),.001,.009)[:,None]*seal
        if label=='Breath':
            # The imported inhalation was authored as a pronounced gasp.
            # Keep it in the nostrils and cheeks while the voice controls
            # the jaw and lip seal, even during a quiet moment.
            oral=smooth(p[:,2],.031,.057)*(1.-smooth(abs(p[:,0]),.032,.052))
            oral*=1.-smooth(p[:,1],.034,.051)
            morph*=1.-.876*oral[:,None]
        if label in ('Welcome','Smile','Concern','Notice','Loss'):
            # Keep the expressive left brow independent and soften a smile
            # towards its quieter side, preserving both lip contacts.
            x,y,z=p.T
            side=np.tanh(x/.021)*smooth(z,.055,.083)
            amount=smooth(y,.086,.098)*(.19 if label in ['Notice','Concern'] else -.13)
            amount-=.12*(1.-smooth(y,.045,.083))*smooth(abs(x),.006,.022)
            morph*=1.+(amount*side)[:,None]
        morph*=smooth(neutral[:,1],-.018,-.002)[:,None]
        morph[ring]=.0
        target['POSITION']=b.array(extend_expression(morph,edges))
    lids.apply(b,pr,names,UPPER,LOWER,scale=1.186)
    speech_surface.apply(b,pr,names,width=.893)
    b.doc['meshes'][0]['name']=role.title()+'Portrait'
    np.savez(CACHE/(out+'-'+role+'-neck.npz'),ids=ring,p=neutral[ring]+PIVOT,n=n[ring])
    save(b,CACHE/(out+'-'+role+'-portrait.glb'))
    print('joined boundary',len(ring),'points, upper/lower centre',
          (neutral[LIP]*1000.).round(2),'mm')


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('output')
    build(cli.parse_args().output)
