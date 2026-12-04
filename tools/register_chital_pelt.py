"""Register the stag's rigged ears, muzzle, throat and cheek to its original coat portrait."""
import numpy as np
from PIL import Image
from compile_performance_assets import ROOT

def colour_map(parts):
    folder=ROOT/"ramayana/actors"
    art=Image.open(ROOT/"source_assets/ramayana/chital-profile.webp").convert("RGB")
    art.resize((1152,768),Image.Resampling.LANCZOS).save(folder/"chital-portrait.webp",quality=94,method=6)
    # All landmarks below are in the same 840 by 560 reference coordinate frame.
    sections=np.array([[.495,.52,.566,.617,.635,.667,.730,.790,.819,.839],[356,367,410,478,502,553,638,697,721,737],
        [1.510,1.522,1.531,1.523,1.515,1.498,1.469,1.443,1.442,1.447],
        [.045,.083,.091,.089,.084,.075,.059,.043,.031,.013],[.052,.09,.108,.105,.100,.084,.065,.044,.030,.015],
        [172,166,151,163,175,211,262,299,319,328],[258,261,262,258,257,280,317,339,345,346],
        [356,370,386,392,393,395,392,385,372,360]])
    for key in ("Face","Tearline","Eyes","Nose","EarInner"):
        source=parts[key];points=np.asarray(source["v"]);uv=[]
        for x,y,z in points:
            if key=="EarInner":
                reach=np.clip((abs(x)-.085)/.204,0.,1.)
                cx=343.-19.*reach;cy=204.-118.*reach
                # Cross-ear relief and the fine hair of its inner leaf.
                px=cx+np.clip((z-(.562-.054*reach))/.036,-1.,1.)*(23.*np.sin(np.pi*reach)+4.)
                py=cy+np.clip((1.55+.110*reach-y)/.043,-1.,1.)*(17.*np.sin(np.pi*reach)+2.)
            else:
                px,mid,above,below,top,center,bottom=[np.interp(z,sections[0],a) for a in sections[1:]]
                h=np.clip((y-mid)/(above if y>mid else below),-.96,.96)
                py=center+(top-center)*h if h>=0 else center+(bottom-center)*(-h)
                if key=="Tearline":py-=6.3
                if key=="Nose":
                    px=710.+np.clip((z-.789)/.047,0,1.)*28.
                    py=348.-np.clip((y-1.447)/.027,-1.,1.)*15.5
            uv.append([px/840.,py/560.])
        source["uv"]=uv
