"""Build a seamless pore and roughness field for the Mithila cast.

7 cm of skin in a 512-square tile. R and G are tangent slopes, B holds
local chroma and grease variation. Large folds, lips, brows and scars are
kept on each actor's personal normal and colour atlas.
"""
from surface import ART, Image, np, unit
from scipy.ndimage import gaussian_filter, map_coordinates


def weave(size=512, seed=1737):
    rand = np.random.default_rng(seed)
    y,x = np.mgrid[:size,:size]
    def blur(a,radius):
        return gaussian_filter(a,radius,mode='wrap')
    def variation(radius):
        noise = blur(rand.standard_normal(x.shape),radius)
        return noise/(noise.std()+1.e-8)
    def warp(a,dx,dy):
        return map_coordinates(a,[y+dy,x+dx],mode='grid-wrap',order=3)

    # Separate groups of pores with slightly different widths, depths and rims.
    structure = np.zeros(x.shape, float)
    sebum = variation(5.)*.045+variation(19.)*.070
    for count,width,depth in [(10200,.64,.65),(2830,.89,1.10),(790,1.13,1.35)]:
        wells = np.zeros(x.shape,float)
        origin = rand.integers(0,size,(2,count))
        amplitude = rand.uniform(.52,1.41,count)*depth
        np.add.at(wells,tuple(origin),amplitude)
        main = blur(wells,[width,1.2*width])
        ring = blur(wells,width*1.77)
        structure += (ring*.94-main)*width**2*3.
        sebum -= main*width**2*.63
    # Shallow lines between the pores run in intersecting directions and
    # change orientation over the tile. These do not flatten at tile edges.
    fine = variation((2.65,.81))
    fine2 = variation((.70,2.45))
    dx,dy = variation(14.)*3.,variation(9.)*2.1
    furrow = np.minimum(np.abs(warp(fine,dx,dy)),np.abs(warp(fine2,dy,-dx)))
    structure -= .106*np.exp(-(furrow/.21)**2)
    structure += .088*variation(2.1)+.022*variation(.45)
    structure = warp(structure,variation(7.)*.93,variation(14.)*1.32)
    structure += .11*variation(4.)+.16*variation(14.)
    dx = (np.roll(structure,1,axis=1)-np.roll(structure,-1,axis=1))*.5
    dy = (np.roll(structure,-1,axis=0)-np.roll(structure,1,axis=0))*.5
    normal = unit(np.stack((dx*2.24,dy*2.24,np.ones(x.shape)),axis=2))
    tile = np.stack((.5+.5*normal[:,:,0],.5+.5*normal[:,:,1],
                     np.clip(.53+sebum+.12*structure,.015,.998)),axis=2)
    Image.fromarray(np.uint8(np.rint(255*tile))).save(ART/'road-skin-detail.webp',quality=96,method=6)


if __name__=='__main__':
    weave()
