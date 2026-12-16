"""A directional strand tile and small skinned locks above the painted hair masses."""
import math
import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates, gaussian_filter1d

TAU = math.tau


def unit(v):
    return v / np.maximum(1.e-12,np.linalg.norm(v,axis=-1,keepdims=True))


def strand_tile(destination, samples=4):
    """Supersample overlapping strands on a periodic 68 x 167 mm patch.

    Each fibre has a frontmost depth, pigment and inclination. Coverage is
    calculated on a subpixel grid before mipmap generation. R represents
    mass and occlusion, G cross-sectional tilt, B local bend along the flow.
    """
    rng=np.random.default_rng(6193)
    h,w=512*samples,1024*samples
    n=2680
    roots=np.sort(rng.uniform(0.,1.,n)).astype('f')
    radius=rng.uniform(.033,.073,n).astype('f')
    phase=rng.uniform(0.,TAU,n).astype('f')
    base_height=rng.uniform(-.142,.137,n).astype('f')
    value=np.clip(rng.normal(.57,.157,n),.21,.91).astype('f')
    pixel=np.arange(-2*samples,2*samples+1)
    result=np.empty((h//samples,w//samples,3),dtype=np.float32)
    for y in range(h):
        v=(y+.5)/h
        group=TAU*roots
        clump=group*7.+1.25*np.cos(group*2.3+v*TAU)
        drift=.38*np.sin(group*5.+TAU*v)+.16*np.sin(group*14.-2.*TAU*v)
        local=.102*np.sin(phase+v*TAU)+.042*np.cos(2.7*phase-v*TAU*2.)
        shift=68.*roots+drift+local+.12*np.cos(clump)
        depth=base_height+.085*np.sin(phase+2.*TAU*v)+.08*np.sin(clump)+.055*np.cos(11.*group-2.*v*TAU)
        # The fibre bows away from the local longitudinal axis. Carry a
        # smaller irregular term so neighbouring strands do not flash in sync.
        tilt=.32*np.cos(group*5.+TAU*v)-.27*np.cos(group*14.-2.*TAU*v)
        tilt+=.27*np.sin(phase*1.3+v*TAU*2.)+.19*np.sin(3.*phase+v*TAU*5.)
        centre=shift*(w/68.)
        columns=np.floor(centre).astype(int)[:,None]+pixel[None]
        t=(columns+.5-centre[:,None])*(68./w)/radius[:,None]
        i,j=np.where(abs(t)<1.)
        across=t[i,j]
        height=depth[i]+radius[i]*np.sqrt(1.-across*across)
        col=columns[i,j]%w
        top=np.full(w,-.50)
        np.maximum.at(top,col,height)
        visible=top[col]==height
        pick=i[visible]
        row=col[visible]
        side=across[visible]
        rgb=np.empty((w,3))
        rgb[:]=[.157,.50,.46]
        pigment=value[pick]-.123*np.abs(side)**2+.65*top[row]-.071
        rgb[row,0]=np.clip(pigment,.09,.998)
        rgb[row,1]=.5+.455*side
        rgb[row,2]=np.clip(.5+.44*tilt[pick],.04,.96)
        if y%samples==0: total=np.zeros((w//samples,3))
        total+=rgb.reshape(-1,samples,3).mean(1)
        if y%samples==samples-1:result[y//samples]=total/samples
    Image.fromarray(np.uint8(np.clip(result*255+.5,0,255))).save(destination,quality=97,method=6)


def flow_coords(rows, section, sweep):
    height,width=rows.shape[:2]
    length=np.linalg.norm(np.diff(rows,axis=0),axis=-1)
    span=np.r_[0.,np.cumsum(length.mean(1))]
    girth=np.linalg.norm(np.diff(rows,axis=1),axis=-1).sum(1)
    repeats=max(1,round(np.quantile(girth,.67)/.068))
    v,u=np.mgrid[0.:1.:complex(height),0.:1.:complex(width)]
    drift=.014*np.sin(u*TAU*3.+v*6.2+section)+.019*np.cos(u*TAU-3.4*v)
    if section==0 and width>100:
        # Combing of the crown follows the primary ridges in the painting.
        from hair_paint import grain_angle
        u=grain_angle(TAU*u,v)
    if np.isscalar(sweep):
        drift-=sweep*v/TAU
    return np.stack(((u+drift)*repeats+.137*section,span[:,None]/.167+0.*u+.29*section),axis=-1)


def sample_strip(rows,v,u):
    # Cubic across the section, continuous around the wrap seam.
    h,w=rows.shape[:2]
    ring=rows[:,:-1]
    padded=np.concatenate((ring[:,-3:],ring,ring[:,:3]),axis=1)
    q=[v*(h-1),np.mod(u,1.)*(w-1)+3.]
    return np.stack([map_coordinates(padded[...,j],q,order=3,mode='nearest') for j in range(3)],axis=1)


def ribbon(part,centre,outer,width,variation,offset,base_tex,drift):
    """A curved, tapered wisp with interleaved vertices. Root and tip enter the parent lock."""
    n=len(centre)
    t=np.linspace(0.,1.,n)
    start=len(part.verts)
    along=unit(np.gradient(centre,axis=0))
    radial=unit(outer-np.sum(outer*along,axis=1,keepdims=True)*along)
    across=unit(np.cross(along,radial))
    scale=(.072+.928*np.sin(np.pi*t)**.69)*(1.-.42*t)
    scale*=1.+.18*np.cos(t*17.+offset*81.)
    section=np.array([-1.,0.,1.]) if width>.0010 else np.array([-1.,1.])
    k=len(section)
    crest=1.-section*section
    local=across[:,None]*section[None,:,None]+radial[:,None]*(.29*crest[None,:,None])
    pos=centre[:,None]+width*scale[:,None,None]*local
    normals=unit(radial[:,None]+.42*across[:,None]*section[None,:,None])
    tangent=unit(np.cross(along[:,None],normals))
    distance=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(centre,axis=0),axis=1))]
    tex=base_tex[:,None,:]+section[None,:,None]*np.array([.002,0.])[None,None,:]
    uv2=np.stack((offset+(width/.068)*section[None,:]+variation*np.sin(7.*t[:,None]+offset),
                  distance[:,None]/.167+0.*section[None,:]),axis=-1)
    part.verts.extend(pos.reshape(-1,3))
    part.normals.extend(normals.reshape(-1,3))
    part.uv.extend(tex.reshape(-1,2))
    part.tangents.extend(np.column_stack((tangent.reshape(-1,3),np.ones(n*k))))
    part.fibre_uv.extend(uv2.reshape(-1,2))
    part.flutter.extend(np.repeat(scale*drift,k))
    for row in range(n-1):
        for col in range(k-1):
            a=start+k*row+col
            part.indices.extend((a,a+1,a+k,a+1,a+k+1,a+k))


def separate(part, crown):
    """Break the outer silhouette where a brush would separate a lock.

    Only the exposed flank gets wisps. They remain on the original head and
    braid bones. The geometry is opaque to keep the WebGL depth pass simple.
    """
    rand=np.random.default_rng(314 if crown else 387)
    part.flutter=[0.]*len(part.verts)
    for slot,(start,rows) in enumerate(part.guides):
        h,w=rows.shape[:2]
        norm=np.asarray(part.normals[start:start+h*w]).reshape(rows.shape)
        tex=np.asarray(part.uv[start:start+h*w]).reshape(h,w,2)
        halo=crown and slot==0
        coil=crown and slot==1
        main=w==13
        if not crown and slot==0: continue
        if halo:count=62
        elif coil:count=27
        elif main:count=6
        else:count=2
        circumference=np.linalg.norm(np.diff(rows,axis=1),axis=-1).sum(1)
        if np.median(circumference)<.014:continue
        for j in range(count):
            phase=rand.uniform(.0,TAU)
            t0=rand.uniform(.03,.45)
            t1=min(.99,t0+rand.uniform(.33,.72))
            drift=rand.uniform(.12,.47)
            width=rand.uniform(.00028,.00089)
            height=rand.uniform(.0006,.0038)
            first=rand.uniform(.0,1.)
            arc=rand.uniform(-.094,.094)
            steps=16
            if halo:
                first=(j+rand.uniform(-.29,.29))/count
                t0=rand.uniform(.0,.31)
                t1=t0+rand.uniform(.34,.65)
                width=rand.uniform(.00027,.00077)
                arc=rand.uniform(-.039,.039)
                height=rand.uniform(.0012,.0047)
                drift*=.16
                steps=22
                if j%4==0:
                    t0=.01
                    width=rand.uniform(.0017,.0038)
                    height=rand.uniform(.0022,.0054)
            elif coil:
                first=j/count
                t0=rand.uniform(.23,.57)
                t1=rand.uniform(.85,.992)
                arc=rand.uniform(.082,.22)
                width*=1.32
                drift*=.05
                steps=17
            elif main:
                if j%3==0:
                    width=rand.uniform(.0016,.0031)
                    t0=rand.uniform(.02,.35)
                    t1=rand.uniform(.83,.991)
                elif j%3==1:
                    height*=1.68
                    drift=rand.uniform(.67,.99)
                # The outward face of the ringlet is the quarter turn in
                # its local section, even as it twists round the shoulder.
                first=.25+rand.uniform(-.30,.30)
                steps=25
            else:
                steps=12
                width*=.82
                height*=.53
                drift*=.26
            k=np.linspace(.0,1.,steps)
            v=t0+k*(t1-t0)
            bow=np.sin(k*np.pi)**.82
            u=first+arc*np.sin(phase+4.8*k)+.12*arc*np.cos(19.*k+phase)
            if coil:u+=.29*k
            path=sample_strip(rows,v,u)
            normal=unit(sample_strip(norm,v,u))
            lift=bow*height*(1.+.29*np.cos(k*10.+phase))-(1.-bow)**3*(.0018+width)
            path+=normal*lift[:,None]
            # Sample the same longitudinal pigment as the adjacent tress.
            # Nearest column at a UV seam avoids crossing unrelated islands.
            uv=tex[np.rint(v*(h-1)).astype(int),np.rint(np.mod(u,1.)*(w-1)).astype(int)]
            ribbon(part,path,normal,width,.0021,rand.uniform(0.,1.),uv,drift)
    if len(part.verts)!=len(part.fibre_uv):raise ValueError('Incomplete strand coordinates')
