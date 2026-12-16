"""Skin and facial painting for the Mithila younger brother.

Register the game's front painting in neutral. Rebuild the eyelid, mouth
and forehead at atlas resolution so colour follows their motion targets.
"""
from surface import *
from scipy.ndimage import map_coordinates
from eyes import groups


def sample(image,u,v):
    return np.stack([map_coordinates(layer,[v,u],order=1,mode='nearest')
                     for layer in image.transpose(2,0,1)],axis=1)


def atlas(size):
    src=Source(ART/'lakshmana-portrait.glb')
    face=Surface.read(src,next(parts(src))[1])
    base=face.uv[face.tri,0].min(axis=1)>=0.
    a,b=groups(face.p,face.tri[base])
    keep=base&~(a|b)[face.tri].any(1)
    return Atlas(face,size,keep)


def colour(at,data,actor,reference):
    x,y,z=at.p.T*1000.
    u=np.abs(x)
    uv=at.interpolate(at.surface.uv)
    n=at.n
    def oval(cx,cy,rx,ry,k=2.):
        return np.exp(-abs((u-cx)/rx)**k-abs((y-cy)/ry)**k)
    def band(x,a,b,c,d):
        return smooth(x,a,b)*(1.-smooth(x,c,d))
    old=data[at.used]
    own=sample(actor,uv[:,0]*actor.shape[1]-.5,uv[:,1]*actor.shape[0]-.5)
    details=actor-gaussian_filter(actor,(2.82,2.82,0.))
    micro=sample(details,uv[:,0]*actor.shape[1]-.5,uv[:,1]*actor.shape[0]-.5).clip(-12.,12.)
    # Eye line, wings of nose, mouth opening and mandible registered from
    # the turnaround. The brow and markings are cut as separate features.
    sy=np.interp(y,[-36.,-18.,1.,18.,28.6,45.,56.,74.,91.,108.,125.,145.,161.],
                   [197.,187.,181.,170.,162.,151.,144.,135.,124.,115.,102.,89.,79.])
    sx=212.6+x*(.586+.035*oval(12.,30.,24.,16.))
    original=sample(reference,sx,sy)
    colour=old+[8.1,7.3,6.6]
    face=smooth(z,48.,90.)*band(y,-21.,-4.,124.,143.)*(1.-smooth(u,51.,68.))
    shade=(original-[202.,139.,92.]).clip(-28.,33.)
    skin=[179.,116.,72.]+shade*[.69,.62,.58]+micro*.52
    skin+=np.clip(own-[164.,103.,66.],-36.,34.)*[.12,.16,.17]
    source=mix(skin,old+[9.,6.,5.],.275)
    colour=mix(colour,source,face)
    cheeks=oval(48.,61.,20.,17.)*face
    colour+=cheeks[:,None]*[7.,.4,.61]
    side=smooth(u,41.,65.)*smooth(y,4.,42.)*(1.-smooth(y,87.,111.))
    colour-=side[:,None]*[7.9,4.,1.6]
    # Rebuild the forehead pigment under the powder. Keep the roots near
    # the peak of the hairline and a warm half-tone above the eyebrows.
    forehead=smooth(y,97.,103.)*(1.-smooth(y,144.,150.))*smooth(z,66.,96.)
    forehead*=1.-smooth(u,51.,64.)
    relief=2.5*np.sin(x*.23+y*.094)+1.7*np.sin(x*.81-y*.38)
    hue=relief-(u/53.)**2*11.-3.*smooth(y,134.,146.)+3.*np.tanh((y-111.)/12.)
    clean=[182.,119.,73.]+hue[:,None]*[1.,.79,.71]+micro*.49
    colour=mix(colour,clean,forehead)
    # Restore the rounded inner brow ending, sharp descending tail and
    # individual hairs from the hot edge to the cooler temple.
    brow=np.interp(u,[6.,13.,23.,36.,42.,50.,59.,66.],[110.3,111.25,111.95,112.7,112.28,107.49,100.6,100.1])
    brow+=.41*np.sin(x*.092+.83)
    thickness=np.interp(u,[6.,12.,21.,34.,44.,51.,59.,66.],[.5,3.66,4.31,4.19,3.78,2.56,.65,.05])
    stroke=.37*np.cos(3.25*u-1.74*y+.69*np.sin(x*.69))+.31*np.sin(y*2.01-1.04*u)
    distance=abs(y-brow)-thickness+stroke
    density=band(u,6.0,11.,48.,58.)*smooth(z,62.,94.)
    brow_ink=(1.-smooth(distance,-1.05,1.95))*density
    relief=np.sin(3.6*u-3.1*y)+.61*np.cos(4.52*y-u)
    ink=[47.,29.,21.]+relief[:,None]*[6.,5.,4.]+smooth(u,42.,61.)[:,None]*[5.,3.,2.]
    colour=mix(colour,ink,brow_ink*.925)
    # Shadow under the eyelid with its warm waterline. The eye is a
    # separate surface and has its own reflection and iris shader.
    lid=oval(31.,90.,21.,11.,4.)*smooth(z,78.,97.)
    eyes=old+[9.,7.,5.]
    eyes+=.19*micro
    colour=mix(colour,eyes,.73*lid)
    edge=oval(30.,78.,18.,5.2,4.)*smooth(z,71.,94.)
    colour-=edge[:,None]*[3.,4.,1.5]
    # Match the painted nose and upper lip while retaining the nostril
    # apertures and the original inner edge of every moving lip.
    ala=oval(11.,54.,10.,8.,4.)*smooth(z,103.,123.)
    colour=mix(colour,old+[11.,6.,4.],.85*ala)
    lip=oval(0.,28.,30.,11.,4.)*smooth(z,88.,109.)
    lip_ink=(original-[177.,93.,62.]).clip(-31.,42.)
    lips=old*[1.,.92,.87]+[12.,2.,8.]+lip_ink*[.144,.137,.102]
    colour=mix(colour,lips,.95*lip)
    # Central kumkuma on the glabella and three horizontal vibhuti
    # strokes. The corners fall away at the sides of the frontal plane.
    fore=smooth(z,92.,114.)
    pigment=np.zeros(len(x))
    for i,h in enumerate([122.35,129.76,136.94]):
        arch=h+.104*np.sin(.157*x+1.155*i)-.97*(u/36.)**2
        width=1.384+.14*np.cos(x*.59+i)+.11*np.sin(y*1.22+x*.877)
        q=np.hypot(np.maximum(.0,u-32.3+.18*i),y-arch)
        pigment=np.maximum(pigment,(1.-smooth(q,width-.52,width+.55))*fore)
    ash=[247.,222.,187.]+micro*.6+relief[:,None]*[2.,2.,3.]
    colour=mix(colour,ash,.929*pigment)
    height=(y-109.9)/8.07
    width=3.78*(1.-smooth(height,-.061,1.06))+.39
    angle=np.hypot((x-.24)/3.84,np.minimum(y-109.9,.0)/4.68)
    root=(1.-smooth(angle,.83,1.083))*(1.-smooth(y,109.,111.))
    tip=(1.-smooth(abs(x-.24)-width,-.39,.36))*band(y,109.,110.6,117.7,119.6)
    vermilion=[157.,37.,22.]+relief[:,None]*[4.,3.,2.]+micro*.64
    colour=mix(colour,vermilion,np.minimum(1.,root+tip)*fore*.985)
    # Do not illuminate the interior of the mouth with the cheek pigment.
    inside=(uv[:,0]<.21)&(uv[:,1]>.58)&(y<68.)&(y>-16.)
    colour[inside]=old[inside]
    return colour


def paint(size=1280):
    at=atlas(size)
    data=np.array(Image.open(ART/'road-rama-face.webp').convert('RGB').resize((size,size),Image.Resampling.LANCZOS),np.float32)
    actor=np.array(Image.open(ACTORS/'lakshmana-face.webp').convert('RGB'),np.float32)
    reference=np.array(Image.open(TOOLS/'mithila/paint/walk-lakshmana-turn.webp').convert('RGB'),np.float32)
    pigment=colour(at,data,actor,reference)
    page=at.raster(pigment,padding=11)
    valid=at._distance[0]<=10.
    data[valid]=page[valid]
    out=Image.fromarray(np.uint8(np.clip(data+.5,0.,255.)))
    out.save(ART/'lakshmana-pigment.webp',quality=98,method=6)
    print('Painted',len(pigment),'skin texels')


if __name__=='__main__':paint()
