"""A centre part, swept hair gathered at the nape, and a three-strand plait.

In the combed section the splines run from the temple to the fastening.
The narrow side locks have closed roots, free tips and a tangential frame
for the reflected light. All strands use one opaque skinned material.
"""
from surface import *
from hip_silk import TAU
from scipy.interpolate import CubicSpline
from scan import Skinned
from argparse import ArgumentParser


class Locks:
    def __init__(self,src):
        self.bones=[src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
        self.channels=[self.bones.index(name) for name in ['Head','BraidNape','BraidMiddle','BraidEnd']]
        self.verts=[]
        self.tris=[]
        self.count=0

    def weight(self,y):
        a=smooth(-y,-22.,34.)
        b=smooth(-y,13.,94.)
        c=smooth(-y,173.,289.)
        return np.stack((1.-a,a-b,b-c,c),-1)

    def strip(self,points,outer,uv,colour,lift=0.,weight=None,roundtrip=False):
        h,w=points.shape[:2]
        r=np.arange(h*w).reshape(h,w)
        a,b,c,d=(f.ravel() for f in [r[:-1,:-1],r[1:,:-1],r[1:,1:],r[:-1,1:]])
        tri=np.column_stack([a,b,c,a,c,d]).reshape(-1,3)
        along,cross=np.gradient(points,axis=(0,1))
        if roundtrip:
            cross[:,0]=cross[:,-1]=.5*(points[:,1]-points[:,-2])
        n=unit(np.cross(along,cross))
        if np.median(dot(n,outer))<0.:
            n=-n
            tri=tri[:,::-1]
        tangent=unit(np.cross(along,n))
        q=np.ones((h,w))
        weight=self.weight(points[:,:,1]) if weight is None else weight
        j=np.tile(self.channels,(h,w,1))
        shade=np.maximum(.28,np.minimum(1.,colour*q))
        fields=dict(POSITION=points*.001+PIVOT,NORMAL=n,TANGENT=np.dstack((tangent,q)),
            TEXCOORD_0=uv*[.81,.614],TEXCOORD_1=uv,JOINTS_0=j,WEIGHTS_0=weight,
            COLOR_0=np.stack((shade,shade,shade,1.-lift*q),-1))
        self.verts.append({k:f.reshape(h*w,-1) for k,f in fields.items()})
        self.tris.append(tri+self.count)
        self.count+=h*w

    def lock(self,trace,rx,rz,axis,n,shade,seed,flutter=.0,weight=None):
        # Transport the wider axis along the path and generate one watertight
        # perimeter per station. The flattened elliptical section turns with it.
        forward=unit(np.gradient(trace,axis=0))
        across=unit(np.cross(forward,np.broadcast_to(axis,trace.shape)))
        normal=unit(np.cross(across,forward))
        a=np.linspace(.0,TAU,n+1)
        t=np.linspace(.0,1.,len(trace))
        x=np.cos(a)[None,:,None]*across[:,None,:]
        z=np.sin(a)[None,:,None]*normal[:,None,:]
        outer=x*np.asarray(rx)[...,None,None]+z*np.asarray(rz)[...,None,None]
        wobble=.033*np.sin(3.*a+seed+4.5*t[:,None])
        points=trace[:,None,:]+(1.+wobble[:,:,None])*outer
        length=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(trace,axis=0),axis=-1))]
        width=np.median(np.linalg.norm(np.diff(points,axis=1),axis=-1).sum(1))
        v=length[:,None]/112.+seed*.17
        u=a[None,:]/TAU*max(.052,width/64.)+seed*.411+.009*np.sin(seed+5.3*v)
        uv=np.stack(np.broadcast_arrays(u,v),axis=-1)
        if weight is not None:weight=np.broadcast_to(weight[:,None,:],(*u.shape,4))
        self.strip(points,outer,uv,np.asarray(shade)[...,None],
                   np.asarray(flutter)[...,None],weight,True)

    def seating(self,src,b):
        # Redistribute the three links along the longer hairstyle without
        # changing their axes or their parentage. Update both bind spaces.
        skin=b.doc['skins'][0]
        bind=src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1).copy()
        basis=np.linalg.inv(bind).astype(float)
        marks=np.array([[.006,.047,-.077],[.018,-.093,-.116],[.029,-.232,-.121]])+PIVOT
        for i,joint in enumerate(self.channels[1:]):
            obj=b.doc['nodes'][skin['joints'][joint]]
            basis[joint,:3,3]=marks[i]
            m=np.linalg.inv(basis[self.channels[i]])@basis[joint]
            obj['matrix']=m.T.ravel().tolist()
            bind[joint]=np.linalg.inv(basis[joint])
        skin['inverseBindMatrices']=b.array(bind.transpose(0,2,1).reshape(-1,16),'MAT4')

    def apply(self,b):
        attr=dict(parts(reader(b)))['Hair']
        for key in self.verts[0]:
            data=np.vstack([a[key] for a in self.verts])
            assert np.isfinite(data).all(),key
            if key in ['NORMAL','TANGENT']:assert np.linalg.norm(data[:,:3],axis=1).min()>.9
            if key=='WEIGHTS_0':assert np.min(data)>-.00001
            attr['attributes'][key]=b.array(data,component=5123 if key=='JOINTS_0' else 5126)
        tri=np.vstack(self.tris)
        assert tri.max()<65536
        attr['indices']=b.array(tri.ravel(),component=5123)
        print('locks',len(self.tris),'points',self.count,'triangles',len(tri))

# Rows trace the centre part, the sweep over the forehead, the temples
# and the return under the mass at the back of the head, in millimetres.
CROWN=np.array([
 [(0,146,85), (0,164,94), (0,183,75),(0,193,37),(0,193,-3),(0,178,-43),(0,136,-75),(0,92,-89),(0,53,-83)],
 [(8,148,85), (13,166,99),(16,183,79),(18,194,37),(19,192,-7),(19,177,-44),(18,136,-75),(15,92,-88),(6,54,-83)],
 [(20,143,84),(29,161,96),(37,177,72),(42,184,30),(43,179,-11),(41,158,-48),(35,128,-72),(26,89,-86),(10,53,-83)],
 [(32,131,81),(44,149,90),(55,164,63),(59,166,22),(60,156,-17),(55,140,-50),(48,114,-71),(33,82,-82),(15,51,-81)],
 [(41,115,75),(55,134,82),(67,146,54),(72,144,15),(71,134,-21),(65,121,-52),(54,101,-70),(40,76,-80),(21,49,-79)],
 [(51,101,65),(65,114,70),(76,124,44),(80,119,10),(78,111,-23),(71,100,-51),(58,86,-69),(44,68,-77),(24,46,-77)],
 [(57,83,52),(71,94,56),(81,99,32),(84,95,5),(80,89,-25),(72,82,-51),(61,72,-66),(46,59,-74),(27,43,-75)],
 [(59,68,45),(74,76,43),(83,78,23),(84,73,-2),(80,68,-28),(71,63,-49),(59,58,-64),(45,49,-73),(29,40,-74)],
 [(59,58,40),(73,65,33),(82,60,15),(82,53,-8),(76,47,-30),(66,44,-49),(54,42,-64),(42,40,-71),(27,37,-72)],
 [(61,43,22),(73,46,15),(78,42,2),(77,34,-15),(69,28,-35),(57,26,-53),(46,28,-62),(35,31,-69),(20,34,-71)],
 [(56,26,11),(67,23,6),(69,18,-9),(63,14,-24),(54,12,-39),(44,13,-52),(35,17,-62),(26,22,-67),(14,29,-69)],
 [(37,11,1),(44,7,-12),(44,3,-23),(41,2,-34),(36,3,-45),(29,6,-54),(21,12,-60),(14,18,-64),(8,26,-68)],
 [(0,1,-20),(0,-1,-32),(0,-1,-39),(0,1,-46),(0,4,-51),(0,8,-57),(0,13,-62),(0,18,-65),(0,24,-69)]
],float)


def centre_part(head,side):
    # Follow changing radius through the part. At the hairline the curves
    # start under the pigmented scalp before they become individual locks.
    t,u=np.meshgrid(np.linspace(0.,1.,32),np.linspace(0.,1.,51),indexing='ij')
    guide=CubicSpline(np.linspace(0.,1.,len(CROWN)),CROWN)(u[0])
    p=CubicSpline(np.linspace(0.,1.,guide.shape[1]),guide,axis=1)(t[:,0]).transpose(1,0,2)
    p[:,:,0]*=side
    p[:,:,0]+=3.2*t**3
    p[:,:,1]+=.9*side*np.sin(u*TAU)*np.sin(t*np.pi)
    # Keep the roots close to the skin and carry the mass backwards.
    # The crown falls in a shallower arc just behind the part.
    front=1.-smooth(t,.123,.446)
    hairline=1.-smooth(u,.258,.681)
    p[:,:,0]*=1.-front*.029
    p[:,:,1]+=front*(7.5-1.98*np.cos(u*18.))*(1.-smooth(t,.0,.133))
    p[:,:,1]-=smooth(t,.01,.21)*(1.-smooth(t,.27,.66))*4.5*hairline
    p[:,:,2]-=front*(3.1+5.44*hairline)
    rim=smooth(u,.13,.38)*(1.-smooth(u,.49,.63))
    p[:,:,2]+=6.13*rim*front
    p[:,:,0]+=side*2.7*rim*front
    p[:,:,2]-=4.75*hairline*front*np.sin(np.minimum(t*5.,1.)*np.pi)
    n=unit(p-[.0,79.,7.])
    flow=u+.009*np.sin(7.*t+12.*u+side)+.015*np.sin(u*11.-4.*t+.3*side)
    flow+=.008*np.sin(u*3.7+t*6.)
    banks=.5+.5*np.cos(TAU*(flow*12.+.181*np.cos(15.*flow)))
    accent=.5+.5*np.cos(TAU*(flow*26.+.155*np.sin(23.*flow)))
    crest=smooth(t,.0,.09)*(1.-smooth(t,.81,1.))
    ridges=1.87*banks**1.36-.864*(1.-banks)**2+.65*accent**1.8
    seam=(1.-smooth(u,.0,.041))*(1.-smooth(t,.24,.53))
    p+=n*(ridges*crest-2.94*seam+1.4*np.sin(u*6.3+t*2.)*crest)[:,:,None]
    shade=(.811+.081*banks+.063*accent+.043*side*np.sin(14.*u))*(.937+.063*crest)
    shade*=1.-.28*seam
    # The comb runs downwards as it returns to the fastening.
    turn=flow*4.39+.019*np.sin(t*13.+u*23.)
    tex=np.stack((turn,t*2.66+.167*side+.118*flow),axis=-1)
    head.strip(p,n,tex,shade,.29*crest*accent*smooth(u,.067,.28))
    # Quietly lift the light reflected at the roots. The large angular
    # highlights only begin where the locks turn towards the crown.
    root=(1.-smooth(t,.033,.214))*(1.-smooth(u,.63,.8))
    head.verts[-1]['COLOR_0'][:,1]=root.ravel()
    head.verts[-1]['COLOR_0'][:,2]=0.
    passing_locks(head,p,n,side)


def passing_locks(head,p,n,side):
    # Break the combed outline at a few places while keeping the roots
    # inside the main hair. Vary the sweep and curl on either side.
    from scipy.ndimage import map_coordinates
    rng=np.random.default_rng(713 if side>0. else 781)
    for i,start in enumerate([3.7,5.4,9.6,14.8,21.4,25.72,31.7,37.4,43.1]):
        start+=rng.uniform(-1.5,1.5)
        u=np.linspace(.0,1.,18)
        row=np.linspace(rng.uniform(.12,3.),rng.uniform(17.,28.),len(u))
        col=start+rng.uniform(5.,11.)*u**1.43+rng.uniform(.43,2.01)*np.sin(u*TAU)
        col=np.clip(col,.5,p.shape[1]-1.1)
        lift=np.sin(u*np.pi)**.794
        def curve(v):return np.column_stack([map_coordinates(k,[row,col],order=3) for k in v.transpose(2,0,1)])
        out=unit(curve(n))
        fine=i in [1,3,5,8]
        amp=rng.uniform(4.8,7.2) if fine else rng.uniform(2.7,4.3)
        trace=curve(p)+out*(-3.9+amp*lift)[:,None]
        radius=.068+lift*(rng.uniform(.31,.68) if fine else rng.uniform(1.07,2.28))
        axis=np.cross(out,unit(np.gradient(trace,axis=0)))
        head.lock(trace,radius*.58,radius,axis,5,.867+.057*np.cos(u*5.7),143+i+side*.3,.66*lift if fine else .16*lift)

def wisp(head,side,i,guide,width,dark,freedom):
    q=np.asarray(guide,float)
    q[:,0]*=side
    t=np.linspace(.0,1.,len(q)*3)
    k=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]
    pts=CubicSpline(k/k[-1],q,bc_type='natural')(t)
    pulse=np.sin(t*np.pi)**.54
    pts[:,1]+=.88*side*np.sin(7.4*t)*pulse
    pts[:,2]+=.61*np.cos(16.4*t+i)*pulse
    radius=.067+width*pulse*(1.-.65*t)
    head.lock(pts,radius,radius*.78,[1.,.0,.0],5,dark+.049*pulse,i+.23*side,freedom*t**2)


def braid(head):
    t=np.linspace(.0,1.,98)
    centre=CubicSpline([.0,.128,.29,.58,.89,1.],
        [[4.,64.,-65.],[10.,15.,-95.],[16.,-55.,-112.],[24.,-171.,-121.],[32.,-299.,-119.],[33.,-353.,-113.]])(t)
    weight=head.weight(centre[:,1])
    # The crossings alternate. The third strand goes around the working
    # pair before coming back into the following crossing.
    width=CubicSpline([.0,.078,.28,.62,.88,1.],[29.,31.,26.,21.,16.,11.])(t)
    phase=TAU*(2.446*t+.806*t*t)
    for i in range(3):
        a=phase+i*TAU/3.
        offset=np.column_stack([.561*width*np.sin(a),-.077*width*np.cos(a),
                                .328*width*np.sin(2.*a)])
        span=width*(.511+.051*np.cos(a*2.+.17))
        shade=.781+.094*np.cos(2.*a+.8)
        head.lock(centre+offset,span,span*.955,[.0,.0,-1.],9,shade,i+47.,.0,weight)
    # Five small ends emerge from beneath the tie and taper individually.
    for k in range(5):
        u=np.linspace(.0,1.,14)
        a=k*TAU/5.+.38
        c=centre[-1]+np.stack([np.cos(a+u*.92)*(6.5+5.*u)+12.*u**2-smooth(u,.83,1.)*2.,
             12.-(63.+7.*np.sin(3.*a))*u,np.sin(a+u*.6)*(5.+2.7*u)-9.*u+11.*u**2],axis=-1)
        r=.14+5.73*(1.-u**2.31)
        head.lock(c,r,r*.881,[.0,.0,-1.],6,.78,81.+k,.89*u*u)


def fasten(src,b,head):
    # The circumferential binding used to sit on Head after the plait
    # itself moved. Centre it on the final crossover and use the last bone.
    cloth=Skinned(src,'WovenBorder')
    ids=cloth.joints[:,0]==cloth.names.index('Head')
    assert ids.sum()==69
    pts=cloth.mesh.p.copy()
    mid=(pts[ids].max(0)+pts[ids].min(0))*.5
    pts[ids]=PIVOT+[.033,-.348,-.114]+(pts[ids]-mid)*[1.074,.791,1.032]
    cloth.joints[ids]=head.channels[-1]
    cloth.weights[ids]=[1.,.0,.0,.0]
    attr=dict(parts(reader(b)))['WovenBorder']['attributes']
    attr['POSITION']=b.array(pts)
    attr['WEIGHTS_0']=b.array(cloth.weights)
    attr['JOINTS_0']=b.array(cloth.joints,component=5123)


def build(src,dst):
    for name in ['videha','bride']:
        tail='-promise-'+name+'.glb'
        source=Source(CACHE/(src+tail))
        b=copy_scene(source)
        head=Locks(source)
        for side in [1.,-1.]:
            centre_part(head,side)
            wisp(head,side,1,[[59,98,43],[69,83,53],[67,65,53],[64,54,54],[65,43,56],[63,38,56]],1.71,.757,.933)
            wisp(head,side,2,[[62,81,43],[69,71,52],[65,61,57],[62,54,59],[63,47,60]],.72,.753,.787)
            wisp(head,side,3,[[64,74,29],[78,61,20],[79,43,14],[77,26,9],[71,16,7],[66,11,4],[61,14,-3]],1.04,.729,.864)
            wisp(head,side,4,[[67,63,15],[78,40,-5],[73,16,-12],[62,4,-20],[58,4,-29],[52,11,-35]],.779,.699,.763)
        braid(head)
        head.apply(b)
        fasten(source,b,head)
        head.seating(source,b)
        save(b,CACHE/(dst+tail))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('base')
    cli.add_argument('output')
    args=cli.parse_args()
    build(args.base,args.output)
