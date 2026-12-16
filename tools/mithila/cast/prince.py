"""Lakshmana. Transfer the younger brother's original face onto the new
Mithila facial rig. Match the frontal turnaround across cheeks and brow.

Both actors' original facial meshes share landmark UVs. Use the measured
differences to map identity over the fine lid surfaces, dental arches and
all expression poses, without changing the connection to the torso.
"""
from surface import *
from portrait import expression_delta
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
import argparse


def read_face(name):
    s=Source(ACTORS/(name+'-head.glb'))
    return Surface.read(s,next(parts(s))[1])


class Prince:
    def __init__(self):
        a,b=read_face('rama'),read_face('lakshmana')
        d,index=cKDTree(b.uv).query(a.uv)
        shift=b.p[index]-a.p
        core=(a.p[:,2]>.038)&(np.abs(a.p[:,0])<.072)&(a.p[:,1]<.162)
        select=(d<.00049)&core&(np.linalg.norm(shift,axis=1)<.014)
        self.landmarks=a.p[select].astype(float)*1000.
        self.landmarks[:,0]=np.abs(self.landmarks[:,0])
        self.shift=shift[select].astype(float)*1000.
        self.shift[:,0]*=np.sign(a.p[select,0])
        # Reflections of the shared surface must give the same map.
        self.tree=cKDTree(self.landmarks)
        print('Paired facial landmarks',len(self.shift))

    def field(self,p):
        q=p.copy()
        q[:,0]=abs(q[:,0])
        d,idx=self.tree.query(q,k=88)
        w=np.exp(-np.minimum(90.,d*d/210.))
        w*=1.-smooth(d,.61*d[:,-1:],d[:,-1:])
        w/=np.maximum(w.sum(1,keepdims=True),.00000001)
        v=np.einsum('nk,nki->ni',w,self.shift[idx])
        v[:,0]*=np.tanh(p[:,0]/10.)
        return v

    def sculpt(self,points):
        p=np.asarray(points,dtype=float)*1000.
        x,y,z=p.T
        u=abs(x)
        def oval(cx,cy,rx,ry,power=2):
            return np.exp(-abs((u-cx)/rx)**power-abs((y-cy)/ry)**power)
        gate=smooth(z,39.,80.)*(1.-smooth(u,54.,75.))
        gate*=smooth(y,-25.,-6.)*(1.-smooth(y,127.,149.))
        # A constant displacement around the oral closure keeps the two
        # margins together. Preserve the independent tongue and inner arch.
        mouth=oval(0.,25.,33.,18.,4)*smooth(z,63.,102.)
        eye=oval(31.,90.,24.,16.,4)
        field=self.field(p)
        field*=np.column_stack([.86+.24*smooth(u,18.,48.),
                                .59+.32*smooth(-y,-41.,-13.),np.full(len(u),.786)])
        shift=mix(field,[0.,1.16,-3.04],mouth)
        shift=mix(shift,[.0,-.16,.19],eye)
        # Narrower mandible and a softer tip at the nose. The
        # younger brother holds his chin level and has a softer cheek pad.
        shift[:,0]+=x*(-.040*oval(43,48,25,34)-.065*oval(48.,17.,26.,28.))
        shift[:,0]+=x*(.014*oval(0,27,36,17,4)-.004*oval(10,57,18,19))
        shift[:,0]+=.83*np.tanh(x/14.)*eye
        shift[:,1]+=.73*oval(40,69,24,17)+1.24*oval(9,1,35,15)
        shift[:,1]+=eye*((y-90.)*.087-.079*(u-31.))
        shift[:,1]+=-1.09*oval(23.,27.,10.,11.)+.11*(x/23.)*mouth
        shift[:,1]+=3.79*oval(9.,108.,22.,12.)-1.21*oval(52.,107.,13.,10.)
        shift[:,2]+=3.16*oval(38.,67.,17.,16.)-1.14*oval(42.,19.,21.,26.)
        shift[:,2]-=.90*eye+.71*oval(0.,6.,22.,13.)
        shift[:,2]-=3.12*oval(0.,57.,18.,23.)*smooth(z,96.,123.)
        shift[:,1]+=1.68*oval(0.,56.,15.,16.)*smooth(z,95.,117.)
        shift[:,2]+=.71*oval(7.,32.,15.,6.)-.36*oval(14.,23.,10.,7.)
        shift[:,2]+=.38*np.sin(x*.085)*oval(46,37,23,31)
        return (p+gate[:,None]*shift)*.001

    def normals(self,p,n):
        eps=.00018
        v=np.stack([(self.sculpt(p+eps*axis)-self.sculpt(p-eps*axis))/(2*eps) for axis in np.eye(3)],axis=2)
        result=np.linalg.solve(v.transpose(0,2,1),n[:,:,None])[:,:,0]
        return unit(result)

    def build(self):
        src=Source(ART/'road-rama-head.glb')
        b=copy_scene(src)
        pr=next(parts(reader(b)))[1]
        surface=Surface.read(src,pr)
        p=surface.p
        fitted=self.sculpt(p)
        n=self.normals(p,surface.n)
        attrs=pr['attributes']
        attrs['POSITION']=b.array(fitted)
        attrs['NORMAL']=b.array(n)
        for label,morph in zip(b.doc['meshes'][0]['extras']['targetNames'],pr['targets']):
            offset=expression_delta(src,morph['POSITION'])
            delta=self.sculpt(p+offset)-fitted
            # Keep the lips capable of a firm closure even when the brows
            # rise. Give Lakshmana an inquisitive, asymmetric expression.
            if label in ('Concern','Welcome','Notice','Focus','Steady','Loss'):
                x,y,z=fitted.T
                side=np.tanh(x/.016)*smooth(y,.094,.114)*smooth(z,.047,.09)
                side*=1.-smooth(y,.122,.145)
                delta*=1.+side[:,None]*(.36 if label in ('Notice','Welcome') else -.198)
                if label=='Focus':delta[:,1]-=.00079*abs(side)*np.exp(-((abs(x)-.02)/.018)**2)
            morph['POSITION']=b.array(delta)
        b.doc['meshes'][0]['name']='LakshmanaPortrait'
        save(b,ART/'lakshmana-portrait.glb')
        print('Motion',len(pr['targets']),'shapes. Largest displacement mm',(np.linalg.norm(fitted-p,axis=1).max()*1000.).round(2))


if __name__=='__main__':
    Prince().build()
