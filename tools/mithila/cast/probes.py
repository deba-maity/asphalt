"""Prefilter seven six-sided views from the actual WebGL sets.

Use the same directions for all sets.  The shader needs one lookup for
lighting on a curved gold surface, independent of scene complexity.
Coordinates are Y-up. The texture includes a folded rim for bilinear taps.
"""
from surface import TOOLS, ART, CACHE, unit, Image, np
from argparse import ArgumentParser
from time import monotonic
import cv2

SETS=('road','ford','city','court','janaka','vigil','wedding')
DIRECTIONS=np.repeat(np.eye(3),2,axis=0)*np.tile([1.,-1.],3)[:,None]
UP=np.array([[0,1,0],[0,1,0],[0,0,-1],[0,0,1],[0,1,0],[0,1,0]],dtype='f')
RIGHT=np.cross(DIRECTIONS,UP).astype('f')
DIM=256
RIM=4


def octahedral():
    coord=2*((np.arange(DIM,dtype='f')+.5-RIM)/(DIM-2*RIM)) - 1.
    u,v=np.meshgrid(coord,coord)
    # Mirror the atlas beyond the edges of the octahedron.
    v=np.where(abs(u)>1.,-v,v)
    u=np.where(abs(u)>1.,np.sign(u)*(2.-abs(u)),u)
    u=np.where(abs(v)>1.,-u,u)
    v=np.where(abs(v)>1.,np.sign(v)*(2.-abs(v)),v)
    y=1.-abs(u)-abs(v)
    return unit(np.stack((np.where(y<0,np.sign(u)*(1.-abs(v)),u),
                          y,np.where(y<0,np.sign(v)*(1.-abs(u)),v)),axis=2))


def grey_lift(tile):
    # The LDR captures don't have the dynamic range of the luminous sky or
    # lit pavilion openings. Re-expand the shoulders before integration.
    x=tile.astype('f')/255.
    light=np.mean(x,axis=2)
    glow=np.maximum((light-.50)/.50,0.)**2
    return x**2.2*(1.+.85*glow[:,:,None])


def load_images(folder):
    images=[]
    for place in SETS:
        cube=[np.array(Image.open(folder/f'{place}-{i}.png').convert('RGB')) for i in range(6)]
        if any(im.shape!=cube[0].shape or im.shape[0]!=im.shape[1] for im in cube):
            raise ValueError("The six cameras require square views")
        dim=len(cube[0])
        images.append(grey_lift(np.vstack(cube)))
    return dim,images


def lookup(omega,side):
    d=omega.reshape(-1,3)
    a=np.abs(d)
    major=a.argmax(1)
    scale=d[np.arange(len(d)),major]
    face=(2*major+(scale<0)).astype('i')
    factor=(side*.5)/abs(scale)
    x=np.einsum('ij,ij->i',d,RIGHT[face])*factor
    y=-np.einsum('ij,ij->i',d,UP[face])*factor
    nu=np.clip(x+side*.5-.5,0.,side-1)
    nv=np.clip(y+side*.5-.5,0.,side-1)+face.astype('f')*side
    shape=omega.shape[:-1]
    return cv2.convertMaps(nu.reshape(shape),nv.reshape(shape),cv2.CV_16SC2)


def filter_world(folder,rays,roughness):
    t0=monotonic()
    side,images=load_images(folder)
    cv2.setNumThreads(2)
    normal=octahedral()
    delta=np.zeros_like(normal)
    delta[:,:,1]=1.
    delta[np.abs(normal[:,:,1])>.9]=(1.,0.,0.)
    x=unit(np.cross(normal,delta))
    z=np.cross(x,normal)
    # Invert the GGX half-vector distribution in the local reflection frame.
    q=(np.arange(rays,dtype='f')+.5)/rays
    angle=(np.remainder(np.arange(rays)*.61803398875,1.)*(2.*np.pi)).astype('f')
    ct2=(1.-q)/(1.-q+(roughness**4)*q)
    weight=np.maximum(0.,2.*ct2-1.)
    projection=np.sqrt(np.maximum(0.,1.-weight*weight))
    vx,vz=projection*np.cos(angle),projection*np.sin(angle)
    total=np.zeros((8,DIM,DIM,3),'f')
    normalizing=weight.sum()
    for j in range(0,rays,16):
        sl=slice(j,min(j+16,rays))
        omega=(normal[None]*weight[sl,None,None,None]+x[None]*vx[sl,None,None,None]+
               z[None]*vz[sl,None,None,None])
        xy=lookup(omega.reshape(-1,DIM,3),side)
        for i,im in enumerate(images):
            light=cv2.remap(im,*xy,cv2.INTER_LINEAR)
            total[i]+=np.einsum('i,ijkl->jkl',weight[sl],light.reshape(-1,DIM,DIM,3))
        if (j+16)%256==0:
            print('filtered',j+16,'of',rays,round(monotonic()-t0,1),'s',flush=True)
    total/=normalizing
    total[-1]=total[:5].mean(0)
    atlas=np.vstack((np.hstack(total[:4]),np.hstack(total[4:])))
    tile=np.uint8(np.clip((atlas*.67)**(1./2.2)*255.+.5,0.,255.))
    out=ART/'road-gold-reflection.webp'
    Image.fromarray(tile).save(out,quality=97,method=6)
    print(out.name,out.stat().st_size,'bytes,',len(SETS)*DIM*DIM*rays,'samples')


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('name')
    p.add_argument('--rays',type=int,default=3072)
    p.add_argument('--roughness',type=float,default=.202)
    args=p.parse_args()
    filter_world(TOOLS/'cache/mithila-portraits'/args.name,args.rays,args.roughness)
