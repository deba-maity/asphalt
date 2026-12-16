"""Ribbed and stitched costume band, following the shoulder musculature.

Use smoothed centre and width splines with a rolled edge. Solve a soft
standoff against moving skin over the actual test motion, retaining the
registration at the crossing with the upper garment and behind the arm.
"""
from hip_silk import *
from scan import Motion,Skinned
from deformation import farthest
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter1d
from time import monotonic


def ribbon(src):
    f,g=source_layer(src,'Leather')
    a=268
    assert len(g.p)-a==256 and len(g.tri[g.tri.min(1)>=a])==378
    t=np.linspace(.0,1.,64)
    u=np.linspace(.0,1.,153)
    def smooth_length(v,scale):
        return CubicSpline(t,gaussian_filter1d(v,scale,axis=0,mode='nearest'))(u)
    field=g.p[a:].reshape(64,4,3)
    w=dense(f['JOINTS_0'][a:],f['WEIGHTS_0'][a:]).reshape(64,4,-1)
    origin=smooth_length(field.mean(1),1.37)
    along=unit(np.gradient(origin,axis=0))
    edge=unit(smooth_length(field[:,3]-field[:,0],2.02))
    across=unit(edge-dot(edge,along)[:,None]*along)
    n=unit(np.cross(along,across))
    ref=smooth_length(g.n[a:].reshape(64,4,3).mean(1),1.39)
    n[dot(n,ref)<0.]*=-1.
    # Broader and slightly curved over the collarbone. The coloured seam
    # and gold stepped piping use the same continuous coordinates.
    width=.0147+.0029*smooth(u,.28,.505)*(1.-smooth(u,.737,.931))
    cuts=np.array([.0,.001,.009,.024,.047,.082,.123,.195,.316,.485,.65,.805,.877,.918,.953,.976,.991,.999,1.])
    p=origin[:,None]+across[:,None]*width[:,None,None]*(cuts[None,:,None]*2.-1.)
    bias=np.minimum(cuts,1.-cuts)
    bevel=.00122*np.cos(np.maximum(.0,.117-bias)*11.)-.00291*np.exp(-bias/.009)
    ridge=.00055*np.exp(-((bias-.078)/.022)**2)+.00041*np.exp(-((bias-.134)/.058)**2)
    cover=.0014+.0035*np.exp(-((u-.653)/.125)**4)
    p+=n[:,None]*(cover[:,None,None]+(bevel+ridge)[None,:,None])
    binding=np.zeros((*p.shape[:2],w.shape[-1]))
    for i in range(2):
        amt=cuts if i else 1.-cuts
        controls=smooth_length(w[:,i*2:(i+1)*2].mean(1),1.76)
        binding+=np.maximum(.0,controls)[:,None]*amt[None,:,None]
    shade=smooth_length(f['COLOR_0'][a:].reshape(64,4,4).mean(1),.864)
    arc=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(origin,axis=0),axis=1))]
    s=np.tile(arc[:,None],(1,len(cuts)))
    v=np.tile(cuts,(len(u),1))
    fields,tri=panel(p,pattern(.008+.481*v,8.+s*4.97),binding,np.repeat(n,len(cuts),0))
    fields['COLOR_0']=np.clip(np.repeat(shade,len(cuts),axis=0),.0,1.)
    return fields,tri,n,p.shape[:2]


def store(src,band,faces):
    b=copy_scene(src)
    f,g=source_layer(src,'Leather')
    pr=dict(parts(reader(b)))['Leather']
    old=g.tri[g.tri.max(1)<268]
    for key,extra in band.items():
        data=np.concatenate((f[key][:268],extra))
        pr['attributes'][key]=b.array(data,component=5123 if key=='JOINTS_0' else 5126)
    pr['indices']=b.array(np.vstack([old,faces+268]).ravel(),component=5123)
    return b


def choose(motion):
    road=np.flatnonzero(motion.areas=='road')
    bones=['spine_03','upperarm_r','Bend_upperarm_r','clavicle_r','neck_01','spine_01']
    mat=motion.matrices(road,bones)
    shape=np.einsum('bji,bnjk->bnik',mat[:,0,:,:3],mat[:,:,:,:3]).reshape(len(road),-1)
    return road[farthest(shape,92)]


def measure(src,motion,ids,normal,dimensions):
    band=Skinned(src,'Leather')
    body=Skinned(src,'Skin')
    g=body.mesh
    x,y,z=g.p[g.tri].mean(1).T
    take=(x<.241)&(x>-.323)&(y>.903)&(y<1.628)
    which,tri=np.unique(g.tri[take],return_inverse=True)
    tri=tri.reshape(-1,3)
    strip=np.arange(268,len(band.mesh.p))
    band.mesh.n[strip]=np.repeat(normal,dimensions[1],0)
    result=[]
    for lo in range(0,len(ids),23):
        seq=ids[lo:lo+23]
        p,n=band.pose(motion,seq,strip)
        shell=body.pose(motion,seq,which,False)[:,tri]
        for a,b,c in zip(p,n,shell):
            t=Tracer(c).first(a+.034*b,-b,.123)
            result.append(np.where(t<.12299,t-.034,np.nan))
    q=np.array(result).reshape(-1,*dimensions)
    # Some vertices behind the shoulder project past the torso in
    # every pose. Retain their reference curve, without an inferred hit.
    valid=np.isfinite(q).any(0)
    score=np.full((3,*valid.shape),np.nan)
    score[:,valid]=np.nanpercentile(q[:,valid],[1.,16.,50.],axis=0)
    print('ribbon',len(ids),'frames near mm',np.nanpercentile(score[0]*1000.,[0,1,10,50,90,100]).round(2),
          'median',np.nanmedian(score[2]*1000.).round(2),flush=True)
    return score


def fit(src,motion,output,steps=4):
    f,tri,n,size=ribbon(src)
    seq=choose(motion)
    original=f['POSITION'].reshape(*size,3).copy()
    move=np.zeros(size)
    for k in range(steps):
        p=f['POSITION'].reshape(*size,3)
        temp=store(src,f,tri)
        near,middle,typical=measure(reader(temp),motion,seq,n,size)
        if k==steps-1:break
        # The moving band is tangent to the shoulder over most of the
        # stride. Weight the outer side of the strip a little more.
        shift=np.where(near<.0017,.0017-near,np.minimum(.0,.0039-(.65*near+.35*middle)))
        shift=np.nan_to_num(shift).clip(-.007,.011)
        alpha=smooth(np.linspace(.0,1.,len(move)),.073,.209)*(1.-smooth(np.linspace(.0,1.,len(move)),.842,.944))
        move+=gaussian_filter(shift,(1.26,1.86))*alpha[:,None]
        move=gaussian_filter(move,(.747,.578))
        p=original+n[:,None]*move[:,:,None]
        f['POSITION']=p.reshape(-1,3)
        rise,fall=np.gradient(p,axis=(0,1))
        adjusted=unit(np.cross(rise,fall))
        if np.median(dot(adjusted,n[:,None]))<0.:adjusted*=-1.
        f['NORMAL']=adjusted.reshape(-1,3)
    save(temp,output)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('source')
    cli.add_argument('motion')
    cli.add_argument('out')
    args=cli.parse_args()
    ext='-promise-'+args.role+'.glb'
    fit(Source(CACHE/(args.source+ext)),Motion(args.motion),CACHE/(args.out+ext))
