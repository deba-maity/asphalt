"""Cut smooth skin-to-fabric seams and fit handwoven draping to the performer's rest surface."""
import math
import numpy as np

def blouse_boundary(p):
    x,y,z=p.T
    t=np.clip(abs(x)/.142,0,1)
    t=t*t*(3-2*t)
    front=np.clip((z+.055)/.11,0,1)
    neckline=1.541+.053*t-.059*front*(1-t)
    return np.minimum.reduce([neckline-y, .356-abs(x), y-.976])

def cut_blouse(v,n,uv,joints,wt,faces,emit,skin,cloth):
    distances=blouse_boundary(v)
    all_values=distances[faces]
    for inside,mat in [(False,skin),(True,cloth)]:
        sign=1 if inside else -1
        full=(sign*all_values>=0).all(1)
        ids,idx=np.unique(faces[full].ravel(),return_inverse=True)
        def coords(p,old):
            if not inside:return old
            return np.stack((p[:,0]*2.2+.1*p[:,2],-p[:,1]*2.0),axis=1)
        emit(v[ids]+n[ids]*(.002 if inside else 0.),n[ids],coords(v[ids],uv[ids]),joints[ids],wt[ids],idx,mat)
        # A triangle crossed by the neckline acquires two exact, shared seam points.
        mixed=(all_values.min(1)<0)&(all_values.max(1)>0)
        P=[];N=[];U=[];J=[];W=[];I=[];eye=np.eye(3)
        for tri in faces[mixed]:
            d=distances[tri]*sign
            poly=[]
            for a,b in [(2,0),(0,1),(1,2)]:
                if (d[a]>=0)!=(d[b]>=0):
                    f=d[a]/(d[a]-d[b]);poly.append(eye[a]*(1-f)+eye[b]*f)
                if d[b]>=0:poly.append(eye[b])
            first=len(P)
            for weights in poly:
                normal=weights@n[tri];normal/=max(1.e-8,np.linalg.norm(normal))
                point=weights@v[tri]
                mass=np.zeros(int(joints.max())+1)
                np.add.at(mass,joints[tri].ravel(),(wt[tri]*weights[:,None]).ravel())
                best=np.argsort(-mass)[:4]
                P.append(point+normal*(.002 if inside else 0.));N.append(normal)
                U.append(coords(point[None],(weights@uv[tri])[None])[0])
                J.append(best);W.append(mass[best]/mass[best].sum())
            for k in range(1,len(poly)-1):I.extend([first,first+k,first+k+1])
        emit(P,N,U,J,W,I,mat)

class Torso:
    def __init__(self,v,faces,mask):
        self.v=v
        self.tri=v[faces[mask[faces].all(1)]]
        self.lower=self.tri[:,:,1].min(1);self.upper=self.tri[:,:,1].max(1)
        self.slices={}

    def section(self,y):
        key=round(y,3)
        if key in self.slices:return self.slices[key]
        tri=self.tri[(self.lower<=key)&(self.upper>=key)]
        if not len(tri):return np.empty((0,2)),np.empty((0,2))
        edges=[]
        for a,b in [(0,1),(1,2),(2,0)]:
            p=tri[:,a];q=tri[:,b]
            hit=(p[:,1]-key)*(q[:,1]-key)<=0
            t=(key-p[:,1])/(q[:,1]-p[:,1]+1.e-10)
            pos=(p+(q-p)*t[:,None])[:,[0,2]]
            pos[:,1]+=.012
            edges.append(np.where(hit[:,None],pos,np.nan))
        e=np.stack(edges,axis=1)
        valid=np.isfinite(e[:,:,0])
        first=e[np.arange(len(e)),np.argmax(valid,axis=1)]
        last=e[np.arange(len(e)),2-np.argmax(valid[:,::-1],axis=1)]
        self.slices[key]=(first,last)
        return first,last

    def wrap(self,y,a,gap):
        ray=np.array([math.sin(a),math.cos(a)])
        perp=np.array([-ray[1],ray[0]])
        first,last=self.section(y)
        fa=first@perp;fb=last@perp
        hit=(fa*fb<=0)&(abs(fa-fb)>1.e-7)
        radius=(first+(last-first)*(fa/(fa-fb+1.e-10))[:,None])@ray
        hit&=(radius>.045)&(radius<.319)
        if hit.any():r=radius[hit].max()
        else:
            # Bridge small gaps in the shoulder at heights outside the closed thorax.
            ry=np.interp(y,[.95,1.12,1.32,1.49,1.58],[.175,.153,.171,.178,.078])
            rx=np.interp(y,[.95,1.12,1.32,1.49,1.58],[.203,.161,.202,.216,.107])
            r=1./math.sqrt((ray[0]/rx)**2+(ray[1]/ry)**2)
        return np.array([(r+gap)*ray[0],y,-.012+(r+gap)*ray[1]])