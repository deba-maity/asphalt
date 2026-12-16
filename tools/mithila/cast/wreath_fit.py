"""Pose-dependent fitting for the wedding garland.

Use the knots on the original animated garland as the ordered rest curve,
sample the body and wrap from outside in at each knot, then regularise the
offset along the string. The solver runs offline on the recorded takes.
"""
from surface import ART,CACHE,Source,Tracer,np,unit,smooth,mix,dot
from drape_scan import Shell
from scan import Skinned,Motion
from scipy.optimize import minimize
from scipy.ndimage import gaussian_filter1d
from scipy.spatial import cKDTree
import argparse


class Wreath:
    def __init__(self,source):
        layer=Skinned(source,'TiedFlowers')
        self.source=layer
        k=np.arange(74)
        self.ids=75*k+4*((k+4)//5)
        q=layer.mesh.p
        if len(q)!=5610:
            raise ValueError('Run this step from the prior 74-knot garland')
        outward=unit(q[self.ids+30]-q[self.ids])
        self.p=q[self.ids]-.001*outward
        self.j=layer.joints[self.ids]
        self.w=layer.weights[self.ids]
        self.out=outward
        self.side=unit(np.cross(self.tangent(self.p),outward))
        L=self.tangent(self.p)
        # The rib cage curves under the string. Regularise the ray field
        # near a shoulder to keep probes clear of the higher strand.
        normals=unit(np.column_stack([self.p[:,0]*2.5,3.7*(self.p[:,1]-1.53).clip(-.02,.19),self.p[:,2]*5.6]))
        smooth_dir=unit(gaussian_filter1d(self.out,1.72,axis=0,mode='wrap'))
        self.ray=unit(mix(smooth_dir,normals,.296))
        self.ray=unit(self.ray-L*(dot(self.ray,L)*.84)[:,None])

    @staticmethod
    def tangent(points):
        return unit(np.roll(points,-1,axis=0)-np.roll(points,1,axis=0))

    def lifts(self,motion,seq):
        group,lookup=np.unique(self.j,return_inverse=True)
        frames=motion.matrices(seq,[self.source.names[i] for i in group])
        return np.einsum('bnkij,nk->bnij',frames[:,lookup],self.w)


def evaluate(garland,source,motion,tags,seq):
    obstacles=[Shell(source,tag) for tag in tags]
    matrices=garland.lifts(motion,seq)
    c=np.einsum('bnij,nj->bni',matrices[:,:,:,:3],garland.p)+matrices[:,:,:,3]
    axis=np.einsum('bnij,nj->bni',matrices[:,:,:,:3],garland.ray)
    depth=np.zeros(c.shape[:2])
    beads=np.full_like(depth,np.inf)
    necklace=Skinned(source,'Rudraksha') if 'RoadIndigo' in tags else None
    for start in range(0,len(seq),32):
        batch=seq[start:start+32]
        shells=np.concatenate([ob.poses(motion,batch) for ob in obstacles],axis=1)
        if necklace is not None:
            mark=np.flatnonzero(np.abs(necklace.mesh.p[:,0])<.192)[::5]
            seeds=necklace.pose(motion,batch,mark,False)
        for k,tri in enumerate(shells):
            i=start+k
            v=unit(axis[i])
            trace=Tracer(tri)
            hit=trace.first(c[i]+.117*v,-v,.221)
            depth[i]=np.where(hit<.219,hit-.117,np.nan)
            if necklace is not None:
                beads[i]=cKDTree(seeds[k]).query(c[i])[0]
    return depth*1000.,beads*1000.,c,axis


def place(model,depth,beads,c,axis):
    # A few millimetres of air under a flower preserve the rolled lip of
    # the petal and its shadow without lifting the whole string off the silk.
    q05,q50=np.nanquantile(depth,[.05,.50],axis=0)
    q50=np.nan_to_num(q50,nan=11.)
    q05=np.nan_to_num(q05,nan=8.)
    lower=1.-smooth(model.p[:,1],1.43,1.535)
    guard=np.nanquantile(np.clip(beads,.0,100.),.03,axis=0)
    # Follow a third of the extra height of the spacers around the two
    # prayer bead strands instead of forcing the entire garland outwards.
    want=10.6+4.3*lower+np.clip(26.-guard,0.,16.)*.45
    contact=np.where(guard<.5,0.,np.maximum(0.,guard-9.))
    floor=np.maximum(7.6-q05,-contact)
    desired=want-q50
    def objective(x):
        curvature=np.roll(x,-1)+np.roll(x,1)-2*x
        pinch=np.minimum(x-floor,0.)
        gap=x-desired
        slope=x-np.roll(x,1)
        value=np.sum(gap**2+7.*pinch**2+.072*x*x+4.7*curvature**2+1.87*slope**2)
        grad=gap+7.*pinch+.072*x
        grad+=4.7*(np.roll(curvature,-1)+np.roll(curvature,1)-2*curvature)-1.87*curvature
        return .5*value,grad
    fit=minimize(objective,np.zeros(len(want)),method='L-BFGS-B',jac=True,
                 bounds=[(-24.,13.)]*len(want),options={'maxiter':290})
    center=model.p+fit.x[:,None]*model.ray*.001
    return center,fit.x


def run(label,role,stride,costume):
    motion=Motion(label)
    source=Source(CACHE/costume if costume else (CACHE/('stride-promise-'+role+'.glb') if role=='rama' else ART/'promise-bride.glb'))
    tags=['Skin','RoadIndigo'] if role=='rama' else ['Skin','Choli','Drape','WovenBorder']
    model=Wreath(source)
    seq=np.flatnonzero(motion.areas=='wedding')[::stride]
    d,r,c,v=evaluate(model,source,motion,tags,seq)
    center,x=place(model,d,r,c,v)
    print('Previous clearance mm',np.nanpercentile(d,[.5,5,50,95,99.5]).round(1))
    print('Change in rest mm',np.percentile(x,[0,5,50,95,100]).round(2))
    print('Predicted clearance',np.nanpercentile(d+x,[.5,5,50,95,99.5]).round(1))
    np.savez(CACHE/(role+'-wreath.npz'),p=center,out=model.out,axis=model.ray,depth=d,beads=r,delta=x,
             j=model.j,w=model.w,seq=seq)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('--role',default='rama')
    cli.add_argument('--stride',type=int,default=4)
    cli.add_argument('--costume')
    args=cli.parse_args()
    run(args.label,args.role,args.stride,args.costume)
