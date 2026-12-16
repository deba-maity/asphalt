"""Jasmine and marigold garlands for the two wedding performances.

Each cluster keeps its shared attachment. Roll a second layer of petals
around the cord so the arc has a readable side silhouette during the vows.
"""
import argparse
from math import tau,cos,sin
from scipy.ndimage import gaussian_filter1d
from surface import CACHE,ART,Source,Surface,Tracer,copy_scene,parts,reader,save,unit,dot,np


class Flowers:
    def __init__(self,fit,seed):
        self.fit=fit
        self.rng=np.random.default_rng(seed)
        self.p=[];self.n=[];self.color=[];self.faces=[];self.bind=[]
        self.knots=fit['p']
        self.along=unit(np.roll(self.knots,-1,0)-np.roll(self.knots,1,0))
        self.u=unit(np.cross(self.along,gaussian_filter1d(fit['out'],1.07,axis=0,mode='wrap')))
        self.axis=unit(np.cross(self.u,self.along))

    def add(self,ids,p,tri,colors,aim):
        start=len(self.p)
        p=np.array(p)
        tri=np.array(tri)
        a,b,c=p[tri].transpose(1,0,2)
        invert=(np.cross(b-a,c-a)@aim)<0
        tri[invert]=tri[invert,::-1]
        a,b,c=p[tri].transpose(1,0,2)
        area=np.cross(b-a,c-a)
        n=np.zeros_like(p)
        for i in tri.T:np.add.at(n,i,area)
        n=unit(n)
        self.p.extend(p)
        self.faces.extend(tri+start)
        self.color.extend(colors)
        self.bind.extend(ids)
        self.n.extend(unit(.82*n+.18*aim))

    def green(self,i,pos,face,u,v,side):
        # A short fold of dark leaf behind each change of flower.
        length=self.rng.uniform(.017,.023)
        tip=pos+length*(u*side*.91-v*.51)+face*.0025
        mid=(pos+tip)*.5
        left=mid-.0058*v
        right=mid+.0047*v
        crest=mid+face*.0032
        self.add([i]*5,[pos,left,crest,right,tip],
            [(0,1,2),(0,2,3),(2,1,4),(2,4,3)],np.array([.162,.321,.117])[None]*np.array([.48,.80,1.09,.65,.87])[:,None],face)

    def petal(self,i,pos,r,s,axis,color,width,span,curl,frill):
        # A raised midrib and asymmetric return at the tip. Use the same
        # winding on both sides of every crease when filtering light.
        root=pos+r*(.0005 if frill else .0012)
        bend=curl*axis
        arc=root+span*.60*r+.59*bend
        mid=arc+axis*.00151+s*.00038
        tip=root+span*r+bend
        push=.00098 if frill else .00041
        points=[root,arc-width*s,mid,arc+width*s,tip-.68*s*width-.11*span*r,
                tip-axis*push+.00036*r,tip+.65*width*s-.095*r*span]
        faces=[(0,1,2),(0,2,3),(1,4,2),(2,4,5),(2,5,6),(2,6,3)]
        lighting=np.array([.51,.872,1.042,.871,1.04,1.12,.983])
        self.add([i]*7,points,faces,lighting[:,None]*color,axis)

    def bloom(self,i,pos,face,u,v,orange,tilt,minor):
        angle=tilt
        axis=unit(face*cos(angle)+u*sin(angle))
        side=unit(np.cross(v,axis))
        face_up=unit(np.cross(axis,side))
        root=pos+axis*(.0057 if minor else .0032)
        pigment=np.array([.96,.409,.051]) if orange else np.array([.943,.873,.721])
        if minor:pigment*=.836
        phase=self.rng.uniform(0.,tau)
        rings=[(5,.0072,.0024,.0031,0.)] if minor else (
            [(9,.0142,.0047,.0041,0.),(7,.0093,.0046,.0054,.0035),(4,.0048,.0027,.0071,.0057)]
            if orange else [(6,.0141,.0052,.0031,0.),(5,.0095,.0040,.0050,.0032),(4,.0045,.0025,.0047,.0051)])
        for tier,(count,span,width,curl,depth) in enumerate(rings):
            for j in range(count):
                turn=phase+tau*j/count+tier*.52+self.rng.uniform(-.09,.09)
                outward=side*cos(turn)+face_up*sin(turn)
                across=face_up*cos(turn)-side*sin(turn)
                tint=pigment*self.rng.uniform(.91,1.02)
                if orange:
                    tint[1]*=self.rng.uniform(.81,1.17)*(1.-.11*tier)
                    tint[0]*=1.-.073*tier
                self.petal(i,root+axis*depth,outward,across,axis,tint,
                           width*self.rng.uniform(.88,1.13),span*self.rng.uniform(.88,1.11),
                           curl*self.rng.uniform(.69,1.26),orange)
        if minor:return
        pistil=root+axis*(.0112 if orange else .0105)
        rim=[pistil+side*cos(a)*.0028+v*sin(a)*.0028 for a in np.arange(6)*tau/6.]
        apex=pistil+axis*.002
        colors=np.tile([.83,.479,.104] if not orange else [.68,.19,.028],(7,1))
        colors[-1]*=1.22
        self.add([i]*7,rim+[apex],[(k,(k+1)%6,6) for k in range(6)],colors,axis)

    def cord(self,i,k):
        def ring(j):
            return [self.knots[j]+.0041*(self.u[j]*cos(a)+self.axis[j]*sin(a))
                    for a in np.arange(6)*tau/6.]
        a,b=ring(i),ring(k)
        for s in range(6):
            t=(s+1)%6
            color=np.array([.465,.272,.078])
            axis=unit(a[t]+a[s]-2*self.knots[i])
            self.add([i,i,k,k],[a[s],a[t],b[t],b[s]],[(0,1,2),(0,2,3)],[color]*4,axis)

    def make(self):
        for i,pos in enumerate(self.knots):
            u,v,face=self.u[i],self.along[i],self.axis[i]
            distance=min(i,len(self.knots)-i)
            orange=distance<3 or 11<=distance<=14 or 23<=distance<=26 or distance>=35
            self.cord(i,(i+1)%len(self.knots))
            if distance in (3,10,15,22,27,34) or distance%6==0:
                self.green(i,pos-face*.001,face,u,v,1. if (i%2) else -1.)
            self.bloom(i,pos,face,u,v,orange,.267*sin(2.49*i),False)
            # Tight side buds fill the gaps visible from a grazing angle.
            for sign in (-1.,1.):
                offset=v*.0042*sign+u*.003*sign
                self.bloom(i,pos+offset,face,u,v,orange,sign*(1.37+.16*sin(i*1.65)),True)

    def bake(self,source,target,rays):
        scene=copy_scene(source)
        flowers=dict(parts(reader(scene)))['TiedFlowers']
        indices=np.array(self.faces)
        p,n=np.asarray(self.p),unit(np.asarray(self.n))
        color=np.array(self.color)
        solids=[p[indices]]
        for name,pr in parts(source):
            if name in ['TiedFlowers','Fletching','Leather']:continue
            cloud=Surface.read(source,pr).cloud()
            pick=(np.min(np.abs(cloud[:,:,0]),1)<.205)&(cloud[:,:,1].max(1)>1.19)
            solids.append(cloud[pick])
        raw=Tracer(np.concatenate(solids)).irradiance(p,n,rays,reach=.034,lift=.00014)
        # Let the lighter blossoms pass warm light to the underside.
        a=raw[:,0]*.62+raw[:,4]*.38
        color*=.51+.56*a[:,None]
        color[:,0]+=np.clip(color[:,0]-.10,.0,.4)*(1.-a)*.118
        j=self.fit['j'][self.bind]
        w=self.fit['w'][self.bind]
        flowers['indices']=scene.array(indices.ravel(),'SCALAR',5123)
        flowers['attributes']={
            'POSITION':scene.array(p),'NORMAL':scene.array(n),
            'COLOR_0':scene.array(np.clip(np.column_stack([color,np.ones(len(p))]),.0,1.),'VEC4'),
            'JOINTS_0':scene.array(j,'VEC4',5123),'WEIGHTS_0':scene.array(w,'VEC4')}
        print('Flowers',len(p),'vertices',len(indices),'petal and thread faces')
        save(scene,target)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('input')
    cli.add_argument('output')
    cli.add_argument('--rays',type=int,default=768)
    a=cli.parse_args()
    src=Source(CACHE/a.input)
    blooms=Flowers(np.load(CACHE/(a.role+'-even.npz')),1977 if a.role=='rama' else 345)
    blooms.make()
    blooms.bake(src,CACHE/a.output,a.rays)
