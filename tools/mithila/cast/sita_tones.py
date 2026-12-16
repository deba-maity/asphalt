"""Material maps for the moving throat and hands. Preserve the character's complexion."""
from surface import *
from neck import image_sample
from collarbones import START
from argparse import ArgumentParser


def save_rgb(path,rgb):
    Image.fromarray(np.uint8(np.clip(rgb+.5,.0,255.))).save(path,lossless=True,method=5)


def dress(src,output,size):
    source=Source(CACHE/(src+'-promise-videha.glb'))
    g=Surface.read(source,dict(parts(source))['Skin'])
    atlas=Atlas(g,size)
    uv=atlas.interpolate(g.uv)/np.array([1.,START])
    pigment=np.array(Image.open(ACTORS/'sita-skin.webp').convert('RGB'),float)
    relief=np.array(Image.open(ACTORS/'sita-skin-normal.webp').convert('RGB'),float)
    raw=image_sample(pigment,uv)
    normals=image_sample(relief,uv)
    x,y,z=atlas.p.T
    hand=smooth(abs(x),.697,.803)
    # Bring neck, shoulder and arm into the same exposure as the portrait.
    # Fingers retain a lighter palm and the knuckles pick up a little warmth.
    c=np.array([187.,119.,81.])+.72*(raw-[215.,169.,136.])
    c+=np.outer(hand,[3.9,-1.9,-1.8])
    c+=np.outer(hand*smooth(-atlas.n[:,1],.05,.95),[6.1,9.2,8.5])
    throat=smooth(y,1.542,1.573)
    luma=.8*np.sin(215.*x+74.*z)+.25*np.sin(593.*x-162.*y)
    c=mix(c,np.array([177.,112.,75.])+luma[:,None]*.57,throat)
    c+=np.outer(smooth(y,1.576,1.604),[-12.,-7.,-6.])
    normals=mix(normals,[128.,128.,255.],throat)
    save_rgb(output/'sita-complexion.webp',atlas.raster(c,padding=14,background=119.))
    save_rgb(output/'sita-relief.webp',atlas.raster(normals,padding=10,background=128.))
    # Temporary access field for fitting, replaced by the posed contact bake.
    access=.94-.18*smooth(y,1.529,1.579)+.136*smooth(y,1.577,1.605)
    save_rgb(output/'sita-contact.webp',atlas.raster(np.column_stack([access]*3)*255.,padding=16,background=246.))
    print('UV charts',len(raw),'samples',size)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('prefix')
    cli.add_argument('--size',type=int,default=1280)
    opts=cli.parse_args()
    dress(opts.prefix,ART,opts.size)