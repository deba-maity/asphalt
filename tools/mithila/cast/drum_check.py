"""Distances from Ketu's posed hand surfaces to the walls and drumheads.
The sound of the drum is tied to the instant the near fingers decelerate.
"""
from scan import *
import sys

axis=np.array([-.97114837792,.23847605343,.0])
top=np.array([axis[1],-axis[0],.0])
origin=np.array([.04,.94,.294])

def inspect(which,step=1):
    f=Motion(which)
    skin=Skinned(Source(ART/'promise-ketu.glb'),'Skin')
    seq=np.arange(0,len(f.samples),step)
    types=np.array([f.samples[i][1] for i in seq])
    clock=np.array([f.samples[i][7] if len(f.samples[i])>7 else f.samples[i][2] for i in seq])
    centre=np.repeat(origin[None],len(seq),0)
    delta=.0115*np.cos(clock*4.*np.pi/1.28187192)
    if len(sys.argv)>2:centre[:,1]+=np.where(types=='promise/PaceDrummer',delta,.0)
    if len(sys.argv)>2:
        centre[:,1]+=np.array([f.samples[i][8] if len(f.samples[i])>8 and types[k].startswith('take/') else .0 for k,i in enumerate(seq)])
    cast={}
    for side,sign in [('l',1.),('r',-1.)]:
        ids=np.flatnonzero(sign*skin.mesh.p[:,0]>.656)
        group=np.array(skin.names)[skin.joints[ids][np.arange(len(ids)),skin.weights[ids].argmax(1)]]
        dist=[]
        minpoint=[]
        for start in range(0,len(seq),64):
            batch=seq[start:start+64]
            q=skin.pose(f,batch,ids,False)-centre[start:start+len(batch),None]
            y=q@top
            z=q[:,:,2]
            u=-sign*(q@axis)
            r=np.sqrt(y*y+z*z)
            barrel=np.interp(u,[.0,.17,.224,.25,.262],[.204,.194,.179,.158,.152])
            gap=np.maximum(u-.262,r-barrel)
            nearest=gap.argmin(1)
            take=np.arange(len(batch)),nearest
            minpoint.extend(np.stack([u[take],r[take],y[take],z[take],nearest],1))
            dist.append(gap.min(1)*1e3)
        dist=np.concatenate(dist)
        p=np.array(minpoint)
        for clip in np.unique(types):
            sel=types==clip
            hit=dist[sel]<-.07
            i=np.flatnonzero(sel)[np.argmin(dist[sel])]
            print(side,clip,'mm',np.percentile(dist[sel],[0,10,90,100]).round(1),'contact',hit.sum(),'closest',group[int(p[i,4])],round(clock[i],3),np.round(p[i,:4]*1e3,2))
            if clip=='promise/Pulse':
                ids_=np.flatnonzero(sel)
                half=len(ids_)//2
                beat=ids_[half:]
                extreme=beat[(dist[beat]<np.roll(dist[beat],1))&(dist[beat]<np.roll(dist[beat],-1))]
                print('hits',list(zip(clock[extreme].round(3).tolist(),dist[extreme].round(2).tolist()))[:12])
        cast[side]=dist
        cast[side+'_closest']=p
    np.savez(CACHE/(which+'-drum.npz'),time=clock,clip=types,**cast)

if __name__=='__main__':inspect(sys.argv[1])
