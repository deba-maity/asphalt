"""Fit articulated prayer strands against the moving skin and shoulder cloth.

Gather contact planes in the player's final poses. Solve for four weight
channels per bead and its centre in bind space. Penalise intersections,
stretch and sudden changes in the local attachment, keeping a circular
thread through the holes. Bake the result back to the Chapter I costume.
"""
import argparse
from time import monotonic
from scipy.optimize import minimize
from scipy.spatial import cKDTree
from scan import Motion,Skinned
from surface import np,ART,CACHE,Source,unit,dot,parts,reader,copy_scene,save,smooth,Tracer
from drape_scan import Shell,connected
from deformation import farthest


class Chain:
    def __init__(self,source):
        self.source=source
        self.samples={}
        pts=[];bones=[];weights=[]
        for name in ['Rudraksha','KnotBinding']:
            if name not in dict(parts(source)):continue
            part=Skinned(source,name)
            self.names=part.names
            group=connected(part.mesh)
            eligible=[]
            unique={}
            for i in np.unique(group):
                ids=np.where(group==i)[0]
                p=part.mesh.p[ids]
                if name=='Rudraksha':
                    if len(ids)!=66:continue
                elif (len(ids)!=88 or p[:,1].max()>1.61 or p[:,1].min()<1.276
                      or abs(p[:,0]).max()>.18):continue
                # Both sides of a seam have identical skin influences.
                unique[len(pts)]=ids
                center=(p.reshape(-1,11,3)[:,:10].mean((0,1)))
                pts.append(center)
                bones.append(part.joints[ids[0]])
                weights.append(part.weights[ids[0]])
            self.samples[name]=unique
        self.p=np.asarray(pts)*1000.
        self.j=np.array(bones)
        self.w=np.array(weights)
        thread=Skinned(source,'MalaThread')
        # Both brothers wear the same arm and wrist strands. Only Rama
        # has a second circle across the chest. Ignore the short arm loops.
        self.strands=int(np.sum(np.bincount(connected(thread.mesh))==117*7))
        assert self.strands in (1,2)
        loops=thread.mesh.p[:self.strands*117*7].reshape(self.strands,117,7,3)
        self.curve=loops[:,:,:6].mean(2)*1000.
        self.thread=thread
        self.radius=np.zeros(len(pts))
        ids=np.arange(len(pts))
        self.loops=[]
        self.next=np.zeros(len(pts),int)
        disks=self.curve[:,1:]-self.curve[:,:-1]
        steps=np.linalg.norm(disks,axis=2)
        cum=np.c_[np.zeros(self.strands),np.cumsum(steps,axis=1)]
        diff=self.p[:,None,None]-self.curve[None,:,:-1]
        u=np.clip(dot(diff,disks[None])/(steps[None]**2),0.,1.)
        d=np.linalg.norm(diff-u[:,:,:,None]*disks,axis=3)
        best=np.argmin(d.reshape(len(pts),-1),axis=1)
        path=best//116
        ix=best%116
        err=d[ids,path,ix]
        # Scale the registration tolerance with the length of this loop.
        if np.max(err/cum[path,-1])>.0017:raise ValueError('Unexpected clasp '+str(err.max()))
        self.order=cum[path,ix]+steps[path,ix]*u[ids,path,ix]
        self.length=np.empty(len(pts))
        self.knot=np.empty(len(pts),int)
        self.cum=cum
        for k in range(self.strands):
            loop=np.flatnonzero(path==k)
            loop=loop[np.argsort(self.order[loop])]
            self.loops.append(loop)
            self.next[loop]=np.roll(loop,-1)
            self.length[loop]=cum[k,-1]/len(loop)
            self.radius[loop]=self.length[loop]*.479
            self.knot[loop]=k
        self.prev=np.argsort(self.next)
        tangent=unit(self.p[self.next]-self.p[self.prev])
        # Above the clavicle the shoulder normal turns from front to back.
        x,y,z=(self.p*.001).T
        horizontal=np.column_stack([x*1.2,.15*np.ones(len(x)),np.ones(len(x))])
        radial=unit(np.column_stack([x*.53,y-1.468,z+.015]))
        h=smooth(y,1.485,1.549)
        direction=unit(horizontal*(1.-h[:,None])+radial*h[:,None])
        self.out=unit(direction-.89*tangent*dot(direction,tangent)[:,None])

    def reports(self,x):
        dist=np.linalg.norm(x[:,self.next]-x,axis=2)
        return np.round(np.percentile(dist/self.length[None],[0,1,50,99,100]),3)

    def result(self,target,points,joints,weights):
        b=copy_scene(self.source)
        for name,groups in self.samples.items():
            part=Skinned(self.source,name)
            q=part.mesh.p.copy()
            j=part.joints.copy()
            w=part.weights.copy()
            # Move each carving as a rigid body along the adjusted thread.
            old=unit(self.p[self.next]-self.p[self.prev])
            new=unit(points[self.next]-points[self.prev])
            for i,ids in groups.items():
                axis=np.cross(old[i],new[i])
                delta=q[ids]-self.p[i]*.001
                tilt=np.cross(axis,delta)
                q[ids]=points[i]*.001+delta+tilt+np.cross(axis,tilt)/(1.+np.dot(old[i],new[i]))
                j[ids]=joints[i]
                w[ids]=weights[i]
                n=part.mesh.n[ids]
                tilt=np.cross(axis,n)
                part.mesh.n[ids]=unit(n+tilt+np.cross(axis,tilt)/(1.+np.dot(old[i],new[i])))
            self.put(b,name,q,part.mesh.n,j,w)
        self.new_thread(b,points,joints,weights)
        save(b,target)

    @staticmethod
    def put(b,name,points,normals,joints,weights):
        target=dict(parts(reader(b)))[name]['attributes']
        target['POSITION']=b.array(points)
        target['NORMAL']=b.array(normals)
        target['JOINTS_0']=b.array(joints,'VEC4',5123)
        target['WEIGHTS_0']=b.array(weights,'VEC4')

    def new_thread(self,b,p,j,w):
        all_p=[];all_j=[];all_w=[];all_n=[]
        theta=np.linspace(0.,np.pi*2.,7)
        for k,loop in enumerate(self.loops):
            # Resample the new string, reusing the seam and face connectivity.
            along=self.order[loop]
            knots=np.r_[along[-1]-self.cum[k,-1],along,along[0]+self.cum[k,-1]]
            keys=np.r_[loop[-1],loop,loop[0]]
            at=self.cum[k].copy()
            at[-1]=at[0]
            idx=np.searchsorted(knots,at,side='right')-1
            a=keys[idx];b_=keys[idx+1]
            t=(at-knots[idx])/(knots[idx+1]-knots[idx])
            center=p[a]+(p[b_]-p[a])*t[:,None]
            path=center[:-1]
            tangent=unit(np.roll(path,-1,axis=0)-np.roll(path,1,axis=0))
            tang=np.vstack([tangent,tangent[:1]])
            ref=self.out[a]+(self.out[b_]-self.out[a])*t[:,None]
            u=unit(np.cross(ref,tang))
            v=unit(np.cross(tang,u))
            radial=np.cos(theta)[None,:,None]*u[:,None]+np.sin(theta)[None,:,None]*v[:,None]
            all_p.append((center[:,None,:]+1.62*radial)*.001)
            all_n.append(radial)
            mass=np.zeros((len(keys)+117,len(self.names)))
            rows=np.arange(len(at))
            for cuts,coefficient in [(a,1.-t),(b_,t)]:
                np.add.at(mass,(rows[:,None],j[cuts]),w[cuts]*coefficient[:,None])
            ix=np.argsort(-mass[rows],axis=1)[:,:4]
            bind=np.take_along_axis(mass[rows],ix,axis=1)
            bind/=bind.sum(1,keepdims=True)
            all_j.extend(np.repeat(ix,7,axis=0))
            all_w.extend(np.repeat(bind,7,axis=0))
        rem=self.strands*117*7
        item=self.thread
        self.put(b,'MalaThread',np.vstack([np.vstack(all_p).reshape(-1,3),item.mesh.p[rem:]]),
                 np.vstack([np.vstack(all_n).reshape(-1,3),item.mesh.n[rem:]]),
                 np.vstack([np.asarray(all_j),item.joints[rem:]]),np.vstack([np.asarray(all_w),item.weights[rem:]]))


def examples(chain,motion,width=176):
    label='contacts1.npz'
    data=np.load(CACHE/label)
    base=data['Rudraksha']
    worst=np.nanargmin(base,axis=0)
    count=np.sum(base<0.,axis=1)
    spikes=np.flatnonzero(count>np.quantile(count,.989))
    seq=np.arange(len(motion.samples))
    names=['Head','spine_03','neck_01','clavicle_l','clavicle_r','MalaInner','MalaOuter']
    mat=motion.matrices(seq,names)
    axis=mat[:,1,:,:3]
    rest=np.einsum('bji,bnjk->bnik',axis,mat[:,:,:,:3])
    choices=farthest(rest.reshape(len(seq),-1),width)
    return np.unique(np.r_[choices,worst,spikes[::4]]).astype(int)
