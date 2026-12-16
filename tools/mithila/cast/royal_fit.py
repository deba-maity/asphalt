"""Fit the silk over the actual performed skin, collar and waist wrap.
Keep the fine folds while smoothing the surface carrying the embroidery.
"""
from scan import *
from argparse import ArgumentParser
from surface import copy_scene,reader,save,smooth
from scipy.ndimage import gaussian_filter
from scipy.interpolate import PchipInterpolator
from math import pi

H,W=134,61
I,J=np.meshgrid(np.arange(H),np.arange(W),indexing='ij')

def directions(p):
    angle=PchipInterpolator([0,17,26,33,39,46,51,56,58,63,69,84,113,133],
        [.0,.0,.0,.118,.231,.476,.683,1.28,1.78,2.51,2.96,3.06,pi,pi])(I)
    x=(p[:,:,0]/.28)*.417
    x*=1.-.94*smooth(I,43.,55.)*(1.-smooth(I,60.,76.))
    x*=1.-smooth(I,78.,106.)
    return unit(np.stack([x,np.sin(angle),np.cos(angle)],2))

def envelope(s,m,step,save_as):
    coat=Skinned(s,'CourtSilk')
    d=directions(coat.mesh.p.reshape(H,W,3)).reshape(-1,3)
    coat.mesh.n=d
    ids=np.arange(len(d))
    def trim(tag,keep):
        item=Skinned(s,tag)
        test=keep(*item.mesh.p.T)
        tri=item.mesh.tri[test[item.mesh.tri].all(1)]
        v,t=np.unique(tri,return_inverse=True)
        return item,v,t.reshape(-1,3)
    panels=[trim('Skin',lambda x,y,z:(y>.92)&(abs(x)<.224)),
            trim('RoadIndigo',lambda x,y,z:y>.87),
            trim('RoadJourneyBrocade',lambda x,y,z:y>.905),
            trim('RoadSaffron',lambda x,y,z:y>.53),
            trim('Rudraksha',lambda x,y,z:(abs(x)<.147)&(y>1.239))]
    seq=np.arange(0,len(m.samples),step)
    offset=[]
    for k in range(0,len(seq),16):
        chunk=seq[k:k+16]
        cloth,normals=coat.pose(m,chunk,ids)
        posed=[item.pose(m,chunk,v,False) for item,v,t in panels]
        for j in range(len(chunk)):
            shell=Tracer(np.vstack([pts[j,tri] for pts,(_,v,tri) in zip(posed,panels)]))
            hit=shell.first(cloth[j]+normals[j]*.102,-normals[j],.26)
            offset.append(102.-hit*1e3)
    output=np.array(offset).reshape(-1,H,W)
    np.savez(CACHE/(save_as+'-royal.npz'),offset=output,d=d,seq=seq)
    return output,d

def project(s,offset,d,stem,role):
    out=copy_scene(s)
    coat=Skinned(s,'CourtSilk')
    p=coat.mesh.p.reshape(H,W,3).astype(float)*1000.
    axis=d.reshape(H,W,3)
    i=I
    u=J/(W-1.)
    raw=offset.max(0)
    raw[:7]=np.minimum(raw[:7],-3.)
    floor=PchipInterpolator([0,5,12,26,38,51,58,68,79,94,107,123,133],
        [-16,-36,-63,-65,-53,-40,-29,-32,-46,-52,-38,-33,-29])(i)
    bound=np.maximum(floor,raw+2.42)
    move=gaussian_filter(bound,(2.62,7.81))
    ripple=p[:,:,2]*axis[:,:,2]+p[:,:,1]*axis[:,:,1]
    high=ripple-gaussian_filter(ripple,(0.,3.41))
    # Iterated smooth obstacle projection. Each bead under the silk
    # affects a broader region than the one it physically touches.
    for scale in (3.1,2.31,1.84,1.14,.82,.44):
        limit=bound-np.minimum(.0,high)*1.85
        move=gaussian_filter(np.maximum(limit,move),(scale*.86,scale*2.03))
    move=np.maximum(bound+.46,move+1.71+high*1.89)
    move*=1.-smooth(i,85.,116.)*.44
    move*=smooth(i,.0,7.)
    move=np.maximum(move,raw+1.6)*smooth(i,4.,8.)+move*(1.-smooth(i,4.,8.))
    p+=axis*move[:,:,None]
    # Tuck the whole front edge behind the upper braid of the belt.
    p[:,:,2]-=(1.-smooth(i,1.,8.))*(23.+47.*smooth(u,.41,1.))
    p[:,:,1]+=np.maximum(.0,993.-p[:,:,1])*(1.-smooth(i,.0,4.))
    p[:,:,1]-=31.*smooth(u,.42,1.)*(1.-smooth(i,1.,9.))
    p=gaussian_filter(p,(.587,.67,.0))
    n=unit(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))
    attr=dict(parts(reader(out)))['CourtSilk']['attributes']
    attr['POSITION']=out.array(p.reshape(-1,3)*.001)
    attr['NORMAL']=out.array(n.reshape(-1,3))
    print('envelope',np.round(np.percentile(raw,[0,1,50,99,100]),2),'travel',
          np.round(np.percentile(move,[0,1,50,99,100]),2))
    save(out,CACHE/(stem+'-promise-'+role+'.glb'))

if __name__=='__main__':
    a=ArgumentParser()
    a.add_argument('take')
    a.add_argument('source')
    a.add_argument('out')
    a.add_argument('--stride',type=int,default=38)
    a.add_argument('--cached')
    opt=a.parse_args()
    m=Motion(opt.take)
    s=Source(CACHE/(opt.source+'-promise-'+m.name+'.glb'))
    if opt.cached:
        data=np.load(CACHE/(opt.cached+'-royal.npz'))
        offset,d=data['offset'],data['d']
    else:offset,d=envelope(s,m,opt.stride,opt.out)
    project(s,offset,d,opt.out,m.name)