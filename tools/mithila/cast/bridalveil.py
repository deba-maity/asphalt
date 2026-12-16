"""Fold the wedding veil around the dressed crown and both shoulders."""
from hip_silk import *
from scipy.interpolate import PchipInterpolator,CubicSpline
from scipy.ndimage import gaussian_filter1d,map_coordinates
from dresswork import join,write


def canopy(src):
    old,g=source_layer(src,'WeddingVeil')
    n,m=59,89
    v,u=grid(n,m)
    # arc distance, half-span, height at temple, depth of front cord,
    # rear of head, extra fall at the back and row of the original skin
    profile=np.array([
        [0,0,1853,33,33,0,0],
        [32,32,1849,32,1,1,.04],
        [70,64,1834,30,-38,3,.67],
        [112,87,1803,27,-78,6,1.64],
        [167,99,1756,22,-119,6,2.27],
        [228,104,1696,17,-145,8,2.88],
        [294,113,1635,13,-163,12,3.59],
        [350,139,1582,12,-172,18,4.1],
        [410,189,1544,12,-178,28,4.71],
        [460,226,1520,10,-185,39,5.17],
        [518,253,1469,3,-192,48,5.84],
        [590,262,1401,-7,-196,52,6.32],
        [696,257,1299,-16,-215,62,7.15],
        [824,244,1173,-21,-238,70,8.01],
        [948,238,1053,-35,-255,78,8.77],
        [1080,251,928,-56,-271,89,9.]
    ],float)
    dist=1080.*v
    a,y,z,b,drop=np.moveaxis(CubicSpline(profile[:,0],profile[:,1:-1])(dist),-1,0)
    rows=PchipInterpolator(profile[:,0],profile[:,-1])(dist)
    # Sharper gathers at the nape give way to broader falling columns.
    low=smooth(v,.24,.86)
    phi=(u-.5)*np.pi
    fold=phi+.084*np.sin(5.*phi+3.77*v)*np.sin(np.pi*u)+.061*np.sin(6.2*v+.74)
    cloth=.75*np.cos(14.2*fold+.76*np.sin(4.*phi+v*6.))+.39*np.cos(8.*phi+4.4*v)
    cloth+=.41*np.sin(23.*phi+.71*np.cos(8.*v+2.*phi)+.52)
    cloth*=smooth(v,.018,.154)*(2.37+11.04*low)
    # The hem is turned under a cord. Add a small compression fold above it.
    cloth+=3.6*np.exp(-((v-.974)/.019)**2)
    angle=phi+.019*np.sin(7.2*v+6.7*phi)*smooth(v,.22,.79)*np.sin(np.pi*u)
    x=np.sin(angle)*(a+cloth)
    z=z-(z-b+cloth)*np.cos(angle)
    top=smooth(v,.028,.206)
    y=y-drop*np.cos(phi)**1.395+3.54*low*np.sin(11.*phi+v*3.4)
    # Finish the front edges with a repeated narrow roll along the temples.
    edge=1.-smooth(np.minimum(u,1.-u),.0,.061)
    z+=edge*top*(1.2+3.*np.cos(v*19.+phi*.91))
    x-=np.sign(phi)*top*edge*(1.9+1.5*low)
    # Ease the crown over the highest combed locks and carry the front
    # selvedge just clear of the raised sleeve on either side of the vow.
    pillow=np.exp(-((v-.084)/.053)**2)*np.cos(phi)**1.38*smooth(v,.01,.065)
    y+=4.8*pillow
    z-=5.6*pillow
    sleeve=smooth(abs(phi),.831,1.457)
    lift=np.exp(-((v-.467)/.084)**2)*sleeve
    arm=smooth(v,.418,.52)*(1.-smooth(v,.547,.652))*sleeve
    x+=np.sign(phi)*(lift*(11.8+2.4*np.sin(phi))+arm*(9.3+4.7*np.sin(phi)))
    y+=5.2*lift
    outward=unit(np.stack([np.sin(phi)*top,1.-top+.09,-np.cos(phi)*top],-1))
    p=np.stack((x,y,z),-1)*.001
    p[0]=[.0,1.853,.033]
    old_mass=dense(old['JOINTS_0'],old['WEIGHTS_0']).reshape(10,39,-1)
    mass=np.zeros((*v.shape,old_mass.shape[-1]))
    for j in np.flatnonzero(old_mass.max((0,1))>0.):
        # Linear along the weave, with continuous velocities down the back.
        w=PchipInterpolator(np.arange(10),old_mass[:,:,j])(rows[:,0])
        mass[:,:,j]=map_coordinates(w,[v*(n-1),u*38],order=1,mode='nearest')
    mass=gaussian_filter(mass,(1.19,1.43,0),mode='nearest')
    f,tri=panel(p,pattern(u,v),mass,outward)
    # The crown is one pole. Retain its UV copies without the zero-area faces.
    tri=tri[(tri<m).sum(1)<2]
    f['NORMAL'][:m]=[0.,1.,0.]
    f['COLOR_0'][:,:3]*=(.81+.19*top.ravel())[:,None]
    normal=f['NORMAL'].reshape(*u.shape,3)
    # One continuous cord from the left corner over the crown to the right.
    return (f,tri),join(
        cord(np.vstack([p[::-1,0],p[1:,-1]]),np.vstack([normal[::-1,0],normal[1:,-1]]),
             np.vstack([mass[::-1,0],mass[1:,-1]]),.00261),
        cord(p[-1],normal[-1],mass[-1],.00227))


def cord(p,n,w,radius):
    t,u=grid(len(p),9)
    tangent=unit(np.gradient(p,axis=0))
    edge=unit(np.cross(tangent,n))
    out=unit(np.cross(edge,tangent))
    across=np.cos(TAU*u)[...,None]*out[:,None]+np.sin(TAU*u)[...,None]*edge[:,None]
    q=p[:,None]+radius*across
    f,tri=panel(q,pattern(u,t*6.),np.broadcast_to(w[:,None],(*t.shape,w.shape[1])),across)
    f['NORMAL']=across.reshape(-1,3)
    f['COLOR_0'][:,:3]=[.91,.461,.11]
    return f,tri


def finish(key,out):
    # The leaf print is shared with the original wedding silk. Build a
    # height and thread mask so the gold catches the moving lamp light.
    colour=np.array(Image.open(ART/'kumkum.webp').convert('RGB'),float)
    foil=smooth(colour[:,:,1],46.,144.)
    y,x=np.mgrid[:len(foil),:len(foil[0])]
    height=gaussian_filter(foil,.79)*.63+.142*np.sin(.302*x+.361*y)+.127*np.sin(.457*x-.211*y)
    dy,dx=np.gradient(height)
    cloth=np.stack([.5-.42*dx,.5+.42*dy,foil],axis=2)
    Image.fromarray(np.uint8(np.clip(cloth*255.,.0,255.))).save(ART/'sita-veil-weave.webp',quality=96,method=5)
    src=Source(CACHE/(key+'-promise-bride.glb'))
    b=copy_scene(src)
    fabric,edge=canopy(src)
    write(b,'WeddingVeil',fabric)
    write(b,'VeilGold',edge)
    save(b,CACHE/(out+'-promise-bride.glb'))
    import shutil
    shutil.copyfile(CACHE/(key+'-promise-videha.glb'),CACHE/(out+'-promise-videha.glb'))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('src')
    cli.add_argument('out')
    a=cli.parse_args()
    finish(a.src,a.out)
