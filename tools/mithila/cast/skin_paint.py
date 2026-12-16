"""Paint the new skin islands in bind space and resample the normal field.

Projection is from the character's own original pigment. Reconstruct the
tangent frame of each island before transferring the surface relief.
"""
from surface import np, CACHE, ACTORS, Image, Atlas, unit, dot, smooth, mix
from neck import image_sample, ATLAS, BODY_ROWS
from skin import tone
from torso_paint import project


def load(path):
    return np.asarray(Image.open(path).convert('RGB'),np.float32)


def frame(p,uv,n):
    dx,dy=(p[:,1]-p[:,0],p[:,2]-p[:,0])
    u,v=uv[:,1]-uv[:,0],uv[:,2]-uv[:,0]
    sign=np.where(u[:,0]*v[:,1]-v[:,0]*u[:,1]<0.,-1.,1.)
    t=dx*v[:,1:2]-dy*u[:,1:2]
    t=unit(t-dot(n,t)[:,None]*n)*sign[:,None]
    b=np.cross(n,t)*sign[:,None]
    return t,b


def rhythm(p,n):
    # Warm transitions on mobile creases. Vary the hue along the arm and
    # fingers in space, never across a UV seam.
    x,y,z=p.T
    w=abs(x)
    arm=smooth(y,1.28,1.41)*smooth(w,.202,.27)
    elbow=np.exp(-((w-.494)/.063)**2)*arm
    wrist=np.exp(-((w-.715)/.039)**2)*arm
    extremity=smooth(w,.736,.842)*arm
    knee=np.exp(-((y-.486)/.096)**2)*smooth(z,.0,.096)
    cheek=elbow*.89+wrist*.66+extremity+knee*.84
    variation=(np.sin(28.5*w-42.*z+7.*y)+.62*np.cos(108.*z+84.*y)+.35*np.cos(280.*w+196.*z))
    return cheek[:,None]*[3.8,-1.72,-1.26]+variation[:,None]*[1.37,.83,.48]


def paint(body,former,role,side=1536):
    if role!='rama':raise ValueError('Provide the matching pigment source for '+role)
    atlas=Atlas(body,side)
    print('Paint samples',len(atlas.p),flush=True)
    donor=load(ACTORS/'skin.webp')
    relief=load(ACTORS/'skin-normal.webp')
    join=load(CACHE/'prior-road-rama-skin.webp')
    shade=np.empty_like(atlas.p)
    normal=np.empty_like(atlas.p)
    height=np.zeros(len(shade),np.float32)
    for i in range(0,len(height),160000):
        rows=slice(i,i+160000)
        v=atlas.ids[rows]
        p=atlas.p[rows]
        n=atlas.n[rows]
        old=former[v].copy()
        coord=np.einsum('ij,ijk->ik',atlas.w[rows],old)
        y=p[:,1]
        collar=(old[:,:,1].min(1)>.844)
        old[:,:,1]=(old[:,:,1]*ATLAS-.5)/(BODY_ROWS-1.)
        lookup=np.column_stack([coord[:,0],(coord[:,1]*ATLAS-.5)/(BODY_ROWS-1.)])
        err=old-np.roll(old,1,axis=1)
        edge=body.p[v]-np.roll(body.p[v],1,axis=1)
        ratio=np.linalg.norm(err,axis=2)/np.maximum(.0001,np.linalg.norm(edge,axis=2))
        valid=1.-smooth(ratio.max(1),.97,2.46)
        rgb=image_sample(donor,lookup)
        # Give the irregular pieces of the old mirrored layout the same base
        # tone as their neighbours, without dragging a strip of chest or palm.
        flesh=np.clip((rgb-[200,157,131])*[.69,.64,.58],-35.,40.)*valid[:,None]
        target,weight=project(p)
        contour=np.clip(tone(p),-14.,13.)*(1.-smooth(y,1.53,1.57))*smooth(y,.95,1.10)
        pigments=[153.,96.,57.]+flesh+weight[:,None]*target+rhythm(p,n)
        pigments+=contour[:,None]*[1.60,1.32,1.07]
        height[rows]=contour+target[:,0]*weight*.17
        seam=image_sample(join,coord)
        inherited=smooth(y,1.535,1.564)*valid
        inherited[collar]=1.
        shade[rows]=mix(pigments,seam,inherited)
        grain=image_sample(relief,lookup)/127.5-1.
        t,b=frame(body.p[v],old,n)
        tx,ty=frame(body.p[v],body.uv[v],n)
        world=grain[:,0:1]*t+grain[:,1:2]*b
        amount=(~collar)*valid
        normal[rows]=np.column_stack((dot(world,tx)*amount,dot(world,ty)*amount,np.ones(len(n))))
    # Propagate the anatomy gradients through each padded island, including
    # the muscle insertions at the shoulder, without a screen-space edge.
    pigment=atlas.blur(shade,.46)
    field=atlas.raster(atlas.blur(height,1.77),padding=6)
    gy,gx=np.gradient(field)
    normal[:,:2]-=.059*np.column_stack([gx[atlas.used],gy[atlas.used]])
    pigment=atlas.raster(pigment,padding=18,background=116.)
    surface=atlas.raster(unit(normal),padding=18,background=0.)
    surface[:,:,2]=np.where(atlas.used,surface[:,:,2],1.)
    for name,pixels,quality in [('skin',pigment,96),('skin-normal',surface*127.5+127.5,94)]:
        dest=CACHE/('clean-road-rama-'+name+'.webp')
        Image.fromarray(np.uint8(np.clip(pixels+.5,0.,255.))).save(dest,quality=quality,method=5)
        print(dest.name,dest.stat().st_size,flush=True)
