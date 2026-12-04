"""Bake colourfast handloom motifs into the chapter costumes. The game samples one map per fabric."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from compile_performance_assets import ROOT, Source, Builder

ACTORS=ROOT/"ramayana/actors"
# Ground dye, lighter warp, supplementary pattern thread, surface finish.
LOOM={
    "brocade":((21,60,101),(62,125,166),(204,163,78),"vine"),
    "ochre-weave":((195,101,28),(248,171,67),(244,199,106),"plain"),
    "forest-uttariya":((53,84,61),(102,139,94),(196,163,85),"leaf"),
    "regent-cotton":((15,86,91),(47,153,146),(223,180,94),"vine"),
    "sari-cotton":((141,39,47),(217,81,71),(239,180,102),"leaf"),
    "vermilion-silk":((165,30,46),(238,76,65),(255,204,100),"lotus"),
    "ivory-silk":((207,183,132),(251,235,188),(197,145,64),"lotus"),
    "queen-silk":((85,41,93),(171,82,153),(239,189,108),"vine"),
    "court-indigo":((35,61,117),(84,126,180),(228,178,86),"lotus"),
    "ascetic-cotton":((158,83,37),(222,147,70),(237,182,105),"plain"),
    "woven-selvage":((137,78,49),(210,138,64),(248,205,125),"border"),
}
CAST=["rama","rama-court","rama-wedding","sita","sita-wedding","lakshmana","bharata","kaikeyi","dasharatha","vishvamitra"]

def thread_pattern(style,size):
    canvas=Image.new("L",(size,size))
    draw=ImageDraw.Draw(canvas)
    cell=size//4
    def stroke(cx,cy,pts,weight,bright):
        draw.line([(round(cx+x*cell),round(cy+y*cell)) for x,y in pts],fill=bright,width=max(1,round(weight*cell)),joint="curve")
    for j in range(-1,6):
        for i in range(-1,6):
            x=(i+.25+.5*(j%2))*cell
            y=(j+.36)*cell
            if style in ("lotus","vine","leaf"):
                if style=="lotus":
                    for bias in (-1.,1.):
                        stroke(x,y,[(0,.10),(bias*.115,.060),(bias*.145,-.018),(bias*.135,-.050),(bias*.059,-.025),(0,.10)],.011,210)
                    stroke(x,y,[(0,.072),(-.046,-.014),(-.029,-.078),(0,-.14),(.036,-.07),(.046,-.01),(0,.072)],.011,235)
                    stroke(x,y,[(-.102,.102),(0,.136),(.102,.102)],.016,200)
                else:
                    stroke(x,y,[(-.105,.087),(-.04,.035),(.035,-.024),(.098,-.105)],.012,205)
                    stroke(x,y,[(-.083,.064),(-.076,-.02),(-.030,-.08),(.098,-.105),(.061,-.015),(.007,.041),(-.083,.064)],.014,207)
                    if style=="vine": stroke(x,y,[(.00,.0),(.075,.03),(.114,.102),(.032,.065),(.0,0)],.012,193)
            elif style=="border":
                stroke(x,y,[(-.5,0.),(-.25,-.19),(0.,0.),(.25,.19),(.5,0.)],.06,238)
                stroke(x,y,[(-.5,.18),(-.25,-.01),(0.,.18),(.25,.37),(.5,.18)],.029,190)
    return np.asarray(canvas.filter(ImageFilter.GaussianBlur(.38)),np.float32)/255.

def weave(name,recipe):
    dark,light,thread,style=recipe
    dim=640
    y,x=np.mgrid[:dim,:dim]
    u,v=x/dim,y/dim
    tau=2*np.pi
    original=Image.open(ACTORS/(name+".webp")).convert("L").resize((dim,dim),Image.Resampling.LANCZOS)
    dye=np.asarray(original,np.float32)
    variation=(dye-np.median(dye))/max(15,np.percentile(dye,88)-np.percentile(dye,12))
    yarn=np.sin(tau*(u*122+.12*np.sin(tau*v*21)))*.035+np.cos(tau*(v*98+.1*np.sin(tau*u*17)))*.035
    silk=style in ("lotus","vine","border")
    value=np.clip(.47+.15*np.clip(variation,-1.8,1.8)+yarn+(.055 if silk else .023)*np.sin(tau*(4*u+v)),.09,.91)
    rgb=np.asarray(dark)+(np.asarray(light)-dark)*value[:,:,None]
    mask=thread_pattern(style,dim)*(.74+.24*np.sin(tau*x*87/dim)**2)
    if style=="border": mask=np.maximum(mask,(np.cos(tau*(v*4+.36))>.975)*.78)
    rgb=rgb*(1-mask[:,:,None])+np.asarray(thread)*mask[:,:,None]
    Image.fromarray(np.uint8(np.clip(rgb,0,255))).save(ACTORS/("chapter-"+name+".webp"),quality=91,method=5)

def dress(id):
    file=ACTORS/(id+".glb")
    source=Source(file)
    b=Builder()
    b.doc=source.doc
    b.binary=bytearray(source.buffers[0])
    for im in b.doc["images"]:
        original=Path(im.get("uri","")).stem.removeprefix("chapter-")
        if original in LOOM: im["uri"]="chapter-"+original+".webp"
    b.doc["asset"].setdefault("extras",{})["chapterLoom"]=1
    b.write(file)

if __name__=="__main__":
    for name,recipe in LOOM.items(): weave(name,recipe)
    for id in (sys.argv[1:] or CAST): dress(id)
