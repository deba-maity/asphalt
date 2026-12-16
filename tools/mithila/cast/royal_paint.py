"""Register Sita's brows, bindi and throat directly in the moving facial atlas."""
from surface import *
from prince_paint import sample
from scipy.interpolate import PchipInterpolator
import eyes


def render(size=1280):
    src=Source(ART/'sita-portrait.glb')
    g=Surface.read(src,next(parts(src))[1])
    base=g.uv[g.tri,0].min(1)>=0.
    a,b=eyes.groups(g.p,g.tri[base])
    at=Atlas(g,size,base&~(a|b)[g.tri].any(1))
    x,y,z=at.p.T*1000.
    uv=at.interpolate(g.uv)*1024.
    X,Y=uv.T
    U=abs(X-512.)
    u=abs(x)
    def band(k,a,b,c,d):
        return smooth(k,a,b)*(1.-smooth(k,c,d))
    def spot(a,b,w,h,p=2):
        return np.exp(-abs((u-a)/w)**p-abs((y-b)/h)**p)
    source=Image.open(ACTORS/'sita-face.webp').convert('RGB')
    field=np.asarray(source.resize((size,size),Image.Resampling.LANCZOS),float)
    img=np.asarray(source,float)
    skin=field[at.used].copy()
    # Fit the turn of the brow to the bone rather than the UV seam on
    # the outer edge of the socket. Preserve each side's original hairs.
    t=[12,16,24,32,39,44,48,51]
    arc=PchipInterpolator(t,[97.4,98.92,100.9,101.72,101.5,100.36,98.4,96.2])
    brow=arc(u.clip(12.,51.))+.43*np.sin(.108*x+1.67)
    source_x=np.interp(u,t,[20.,29.,47.,73.,92.,108.,123.,138.])
    source_y=np.interp(source_x,[20,28,37,50,61,76,90,100,112,120,128,138],
                                [260.,256.,252.,249.,246.,244.5,242.98,243.5,245.,249.5,254.,260.])
    d=y-brow
    sx=512.+np.sign(x)*source_x-.5
    sy=source_y-.5-d*(2.13+.28*smooth(u,39.,51.))
    ink=sample(img,sx,sy.clip(230.,265.))
    strength=smooth(198.-ink[:,0],16.,140.)*band(u,10.,14.,46.,51.)*(1.-smooth(abs(d),3.2,5.4))
    # Use the strip above the original arch for the quiet transition into
    # the forehead. Preserve the creases directly above the moving lid.
    base=sample(img,X-.5,(224.8+.41*(Y-242.)+.34*np.sin(.193*x)).clip(219.,233.))
    warm=smooth(101.-y,-.5,8.8)
    base-=warm[:,None]*[22.,18.,13.]
    mask=band(U,15.,22.,132.,145.)*band(Y,231.,237.,260.,267.)
    mask*=smooth(z,61.,76.)
    skin=mix(skin,base,mask*.979)
    dark=ink*[.88,.95,1.04]
    skin=mix(skin,dark,strength*.971)
    # Keep the kohl on the mobile lash margin. Lifting the painted
    # corner of the upper lid exposes the flesh of the lid in a blink.
    upper=np.interp(u,[17.,21.,26.,31.,35.,40.,42.,45.],[80.9,84.6,86.72,86.87,86.2,84.,83.,84.])
    kohl=band(u,16.,20.,41.,46.)*smooth(z,78.,87.)
    lid=band(y-upper,.09,.98,4.7,6.5)*kohl
    lid*=1.-smooth(skin[:,0],51.,154.)
    lifted=[145.,84.,57.]+(skin-[84.,42.,30.])*.25
    skin=mix(skin,lifted,lid*.867)
    # Gentle warm bounce from the garments over the lower cheek, mouth
    # colour follows the original lip line through all nine speeches.
    face=smooth(z,58.,81.)*(1.-smooth(u,55.,65.))
    skin+=np.outer(spot(43.,59.,21.,14.)*face,[3.1,-2.4,-.8])
    lip=spot(0.,27.,21.4,8.4,4.)*smooth(z,91.,100.)
    lip*=smooth(skin[:,0]-skin[:,1],60.,87.)
    skin+=np.outer(lip,[5.3,-3.2,-.9])
    # One hand-applied kumkuma mark with a very thin ochre edge.
    radius=np.hypot(x,y-103.07)+.048*np.sin(2.21*x-.88*y)
    pigment=[130.,12.,8.]+(np.sin(y*2.1+.226*x)+.78*np.cos(x*2.95))[:,None]*[7.,2.,2.]
    ring=mix(pigment,[230.,152.,61.],smooth(radius,1.96,2.28))
    skin=mix(skin,ring,(1.-smooth(radius,2.18,2.52))*smooth(z,90.,100.))
    # Carry the measured colour of the stitched body edge through the cut
    # with a gradual falloff below the jaw angle. Preserve nape hair.
    throat=(1.-smooth(y,-22.,-5.5))*smooth(skin[:,0],105.,147.)
    skin=mix(skin,[165.,105.,69.]+(skin-[183.,121.,81.])*.14,throat)
    result=field.copy()
    result[at.used]=skin
    img=Image.fromarray(np.uint8(result.clip(0.,255.)+.5))
    img.save(ART/'sita-pigment.webp',quality=98,method=6)
    print('registered',size,len(skin),'pigment samples')


if __name__=='__main__':render()
