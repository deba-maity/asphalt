"""Fit the spotted flank across the shoulder seam and down all four weight-bearing limbs."""
import numpy as np
from PIL import Image
from compile_performance_assets import ROOT

def flank(parts):
    art=Image.open(ROOT/"source_assets/ramayana/chital-summer.webp").convert("RGB")
    art.save(ROOT/"ramayana/actors/chital-summer.webp",quality=94,method=6)
    # Each section uses the dorsal edge, centre and pale underside of the same animal.
    sections=np.array([[-.585,-.555,-.47,-.34,-.19,-.045,.085,.19,.295],[164,175,204,251,309,373,432,480,516],
        [.914,.931,.932,.928,.925,.919,.921,.924,.935],[.036,.109,.164,.192,.175,.18,.185,.214,.212],
        [.055,.133,.174,.208,.17,.16,.211,.253,.256],[237,225,207,196,199,205,205,196,199],
        [255,258,258,251,252,261,262,258,254],[281,296,322,308,323,337,336,337,328]])
    for key in ["Coat","NeckFur","Limbs"]:
        surf=parts[key];v=np.asarray(surf["v"]);uv=np.asarray(surf["uv"]);out=[]
        for (x,y,z),(u,t) in zip(v,uv):
            if key=="Coat":
                px,mid,upper,lower,top,center,base=[np.interp(z,sections[0],a) for a in sections[1:]]
                h=np.clip((y-mid)/(upper if y>mid else lower),-.985,.985)
                py=center+(top-center)*h if h>=0 else center+(base-center)*(-h)
            elif key=="NeckFur":
                ring=np.array([[516,199,516,254,516,328],[531,204,535,254,546,317],[545,206,552,250,568,306],
                    [558,203,569,243,589,298],[576,196,586,232,609,286],[591,187,604,215,628,267],
                    [605,175,619,201,642,238],[615,160,633,181,660,205],[624,155,642,170,660,196]])[round(t*8)]
                c=np.cos(2*np.pi*u)
                px,py=ring[2:4]+(ring[:2]-ring[2:4])*c if c>=0 else ring[2:4]+(ring[4:]-ring[2:4])*(-c)
            else:
                if z>0:
                    levels=[.025,.142,.42,.618,.80,.947,1.03]
                    center=[.315,.269,.238,.202,.256,.295,.295]
                    radius=[.024,.020,.035,.042,.061,.09,.026]
                    photo_x=[488,475,478,481,486,513,513];photo_y=[523,494,411,344,293,254,236]
                    half=[7.,6.6,8.0,13.0,17.,27.,9.]
                else:
                    levels=[.024,.089,.25,.385,.626,.80,.949,1.03]
                    center=[-.325,-.37,-.408,-.459,-.21,-.30,-.382,-.382]
                    radius=[.024,.020,.022,.034,.062,.088,.114,.035]
                    photo_x=[158,150,157,171,240,227,232,232];photo_y=[524,498,435,389,325,289,253,231]
                    half=[7.,6.,6.0,9.,15.,23.,32.,10.]
                cz,r,px,py,width=[np.interp(y,levels,a) for a in (center,radius,photo_x,photo_y,half)]
                px+=np.clip((z-cz)/r,-1.,1.)*width*.86
            out.append([px/840.,py/560.])
        surf["uv"]=out
