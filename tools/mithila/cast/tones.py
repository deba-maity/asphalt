"""Redress the brothers' bare shoulder planes in the existing UV layouts.

Smooth the projection remnants in model space with a distance weighted
filter. Keep the fine skin relief separate from the colour transfer.
"""
from surface import *
from scipy.ndimage import map_coordinates
import argparse,shutil


def physical(points,values,radius):
    x,y=points.T
    resolution=.00084
    coords=np.column_stack([x,y])/resolution
    coords-=coords.min(0)
    where=np.rint(coords).astype(int)
    size=where.max(0)+1
    field=np.zeros((*size,4))
    np.add.at(field,tuple(where.T),np.column_stack((values,np.ones(len(y)))))
    field=gaussian_filter(field,(radius/resolution,radius/resolution,0.))
    out=field[:,:,:3]/np.maximum(.0001,field[:,:,3:])
    return np.column_stack([map_coordinates(a,coords.T,order=1,mode='nearest') for a in out.transpose(2,0,1)])


def colour(at,dye,younger):
    x,y,z=at.p.T
    take=(abs(x)<.236)&(1.095<y)&(y<1.57)&(z>.023)
    point=at.p[take].astype(float)
    x,y,z=point.T
    u=abs(x)
    value=dye[at.used][take].astype(float)
    weights=smooth(z,.039,.110)*(1.-smooth(u,.119,.183))
    weights*=smooth(y,1.197,1.294)*(1.-smooth(y,1.406,1.516))
    base=physical(point[:,:2],value,.0086)
    coarse=physical(point[:,:2],value,.0213)
    fine=physical(point[:,:2],value,.0024)
    def plane(cx,cy,rx,ry,k=2):
        return np.exp(-abs((u-cx)/rx)**k-abs((y-cy)/ry)**k)
    stain=plane(.075,1.333-.003*younger,.057,.020,4)
    preserve=plane(.103-.003*younger,1.334-.003*younger,.013,.0085,4)
    # Re-establish the anatomical contour on each side of the sternum
    # without projecting the marks that ran through the old jewellery.
    open_area=plane(.075,1.386,.070,.087)
    corrected=mix(base,coarse,.29+.43*stain)
    detail=(value-fine).clip(-3.3,3.3)
    noise=np.sin(x*334.+y*161.+z*402.)+.61*np.sin(y*584.-x*737.+z*93.)
    hue=1.93*np.sin(81.*x+45.*y)+1.24*np.cos(117.*y-76.*z)+.74*noise
    corrected+=(hue*.74)[:,None]*[1.,.81,.72]
    corrected+=detail*(.762-.51*stain[:,None])
    corrected+=open_area[:,None]*[-1.76,-2.23,-.21]
    corrected+=plane(.083,1.31+.22*(u-.079),.055,.0048)[:,None]*[-5.,-3.,-1.98]
    corrected=mix(corrected,value,.829*preserve)
    result=mix(value,corrected,weights*(.474+.522*stain))
    output=np.asarray(dye[at.used],float).copy()
    output[take]=result
    return output


def bake(role,name):
    prefix='road-rama' if role=='rama' else role
    src=Source(ART/('promise-'+role+'.glb'))
    body=Surface.read(src,dict(parts(src))['Skin'])
    path=ART/(prefix+'-complexion.webp')
    before=CACHE/('wheat-a-'+prefix+'-complexion.webp')
    if not before.exists():shutil.copy(path,before)
    pixels=np.asarray(Image.open(before).convert('RGB'),float)
    at=Atlas(body,len(pixels))
    corrected=colour(at,pixels,role=='lakshmana')
    affected=np.max(abs(corrected-pixels[at.used]),axis=1)>.02
    raster=at.raster(corrected,padding=11)
    keep=at.raster(affected.astype('f'),padding=11)>.5
    out=pixels.copy()
    out[keep]=raster[keep]
    output=CACHE/(name+'-'+prefix+'-complexion.webp')
    Image.fromarray(np.uint8(np.clip(np.rint(out),0.,255.))).save(output,quality=98,method=6)
    print(role,keep.sum(),'pixels in chest plane',flush=True)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('name')
    args=cli.parse_args()
    for role in ['lakshmana','rama']:bake(role,args.name)
