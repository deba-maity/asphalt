"""Separate the actors' painted silhouettes at real occlusions and bake their animation charts."""
import json
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

from bake_motion import ART,HERE,STEP,encode,correspondence,displacement,controls,remap

LAYERS=("leg-f","leg-n","arm-f","body","arm-n")
LOWER=("hip","knee","ankle","toe","heel")
UPPER=("shoulder","elbow","wrist","palm")

def smooth(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3.-2.*t)

def tapered_distance(grid,a,b,r0,r1):
    ray=b-a
    t=np.clip(np.sum((grid-a)*ray,axis=2)/max(np.dot(ray,ray),.01),0.,1.)
    projected=a+t[:,:,None]*ray
    return np.linalg.norm(grid-projected,axis=2)/(r0+(r1-r0)*t)

def arm_distance(grid,p,side):
    sh,el,wr,hand=[p[n+"_"+side] for n in UPPER]
    tip=hand+(hand-wr)*.63
    return np.minimum.reduce([tapered_distance(grid,sh,el,13.5,7.2),
                              tapered_distance(grid,el,wr,9.2,5.2),
                              tapered_distance(grid,wr,hand,6.5,8.5),
                              tapered_distance(grid,hand,tip,8.2,4.1)])

def leg_distance(grid,p,side):
    hip,knee,ankle,toe,heel=[p[n+"_"+side] for n in LOWER]
    return np.minimum.reduce([tapered_distance(grid,hip,knee,18.,11.),
                              tapered_distance(grid,knee,ankle,12.,7.),
                              tapered_distance(grid,ankle,toe,8.,4.),
                              tapered_distance(grid,ankle,heel,8.,5.)])

def arm_mask(rgb,alpha,distance):
    # Confident foreground strokes follow the original wrist/bicep. The narrow outer
    # search band lets the mask land on the actual painted edge and jewelry.
    marks=np.zeros(alpha.shape,dtype=np.uint8)
    marks[(distance<1.63)&(alpha>16)]=cv2.GC_PR_BGD
    marks[(distance<1.12)&(alpha>32)]=cv2.GC_PR_FGD
    marks[(distance<.48)&(alpha>170)]=cv2.GC_FGD
    yy,xx=np.where(marks>0)
    if not len(yy):return np.zeros_like(distance)
    l=max(0,xx.min()-4);r=min(alpha.shape[1],xx.max()+5)
    t=max(0,yy.min()-4);b=min(alpha.shape[0],yy.max()+5)
    mask=np.ascontiguousarray(marks[t:b,l:r])
    base=np.zeros((1,65),np.float64);fg=np.zeros((1,65),np.float64)
    cv2.grabCut(np.ascontiguousarray(rgb[t:b,l:r]),mask,None,base,fg,3,cv2.GC_INIT_WITH_MASK)
    result=np.zeros(alpha.shape,np.float32)
    result[t:b,l:r]=((mask==cv2.GC_FGD)|(mask==cv2.GC_PR_FGD)).astype("float32")
    return cv2.GaussianBlur(result,(5,5),.85)

def landmarks(p,layer):
    if layer=="body":
        names=("crown","eye","nose","chin","ear","nape","neck","waist_n","waist_f","hip_n","hip_f","tail","quiver")
        marks={n:p[n].copy() for n in names}
        marks["hem_left"],marks["hem_right"]=sorted([p["hem_n"],p["hem_f"]],key=lambda v:v[0])
        for side,sign in (("n",-1),("f",1)):
            marks["chest_"+side]=p["neck"]*.66+p["waist_"+side]*.34+np.array([sign*13.,6.])
        return marks
    group,side=layer.split("-")
    names=UPPER if group=="arm" else LOWER
    return {n:p[n+"_"+side] for n in names}

def bones_for(layer):
    if layer=="body":
        return [("ear","crown",1.),("ear","chin",1.),("neck","eye",1.),
                ("chest_n","waist_n",1.),("chest_f","waist_f",1.),("hip_n","hem_left",1.),("hip_f","hem_right",1.)]
    if layer.startswith("leg"):
        return [("hip","knee",1.),("knee","ankle",1.),("ankle","toe",1.),("heel","toe",1.)]
    return [("shoulder","elbow",1.),("elbow","wrist",1.),("wrist","palm",1.)]

def separate(im,rect,p,return_repair=False):
    h,w=im.shape[:2]
    yy,xx=np.indices((h,w),dtype=np.float32)
    grid=(np.dstack((xx,yy))+.5)/[w,h]*rect[2:]+rect[:2]
    alpha=im[:,:,3]
    arms=[arm_mask(im[:,:,:3],alpha,arm_distance(grid,p,s)) for s in ("n","f")]
    # The upper edge of a shoulder belongs to both paintings. A small overlap
    # preserves a continuous collarbone when the forearm changes direction.
    near_arm,far_arm=arms
    rgb=im[:,:,:3].astype(np.float32)
    # The sash and travelling quiver lie in front of the rear shoulder.
    teal=(rgb[:,:,1]>rgb[:,:,0]*.90)&(rgb[:,:,2]>rgb[:,:,0]*.63)
    red=(rgb[:,:,0]>rgb[:,:,1]*2.25)&(rgb[:,:,2]<rgb[:,:,0]*.64)
    near_torso=(grid[:,:,1]<p["waist_f"][1]+4.)
    fabric=(teal|red)&near_torso
    quiver_end=p["waist_n"]+[-5.,-22.]
    quiver=tapered_distance(grid,p["quiver"],quiver_end,5.,11.)<1.03
    far_arm[fabric|quiver]=0.
    far_arm*=1.-near_arm
    legs=[leg_distance(grid,p,s) for s in ("n","f")]
    near_leg=(legs[0]<=legs[1]).astype(np.float32)
    leg_cut=smooth(-145.,-121.,grid[:,:,1])
    # The shared silk at the top of the legs covers the seam throughout a stride.
    body_bottom=1.-smooth(-135.,-115.,grid[:,:,1])
    torso=im.copy()
    missing=np.maximum(near_arm,far_arm)
    body=(1.-missing)*body_bottom
    # Skin hidden by a hand across the chest needs its own underpainting. Restrict
    # this to the inner torso, leaving the exterior contour transparent.
    body_points=landmarks(p,"body")
    n=p["neck"]; wn=p["waist_n"];wf=p["waist_f"]
    poly=np.array([n+[-5,-3],body_points["chest_f"]+[1,-3],wf+[3,-2],p["hip_f"]+[3,15],
                   p["hip_n"]+[-4,15],wn+[-2,0],body_points["chest_n"]+[-3,0]])
    polygon=np.zeros((h,w),np.uint8)
    cv2.fillPoly(polygon,[np.rint((poly-rect[:2])/rect[2:]*[w,h]).astype("int32")],255,lineType=cv2.LINE_AA)
    repair=(missing>.12)&(polygon>170)&(alpha>140)
    if repair.any():
        replacement=cv2.inpaint(np.ascontiguousarray(im[:,:,:3]),repair.astype("uint8")*255,6.,cv2.INPAINT_TELEA)
        torso[:,:,:3][repair]=replacement[repair]
        body[repair]=np.maximum(body[repair],body_bottom[repair])
    masks={"arm-n":near_arm,"arm-f":far_arm,"leg-n":leg_cut*near_leg,"leg-f":leg_cut*(1.-near_leg),"body":body}
    out={}
    for name,mask in masks.items():
        piece=(torso if name=="body" else im).copy()
        piece[:,:,3]=np.rint(alpha*mask).astype("uint8")
        labels_count,labels,stats,_=cv2.connectedComponentsWithStats((piece[:,:,3]>18).astype(np.uint8),8)
        if labels_count>1:
            threshold=max(65.,stats[1:,4].max()*.002)
            keep=np.flatnonzero(stats[:,4]>=threshold)
            keep=keep[keep!=0]
            mask=cv2.dilate(np.isin(labels,keep).astype("uint8"),np.ones((5,5),np.uint8))
            piece[:,:,3]*=mask
        ys,xs=np.where(piece[:,:,3]>12)
        lo=np.maximum([xs.min()-6,ys.min()-6],0);hi=np.minimum([xs.max()+7,ys.max()+7],[w,h])
        local=np.r_[rect[:2]+lo/[w,h]*rect[2:],(hi-lo)/[w,h]*rect[2:]]
        out[name]=(piece[lo[1]:hi[1],lo[0]:hi[0]],local,landmarks(p,name))
        if name=="body": repair_crop=repair[lo[1]:hi[1],lo[0]:hi[0]].copy()
    return (out,repair_crop) if return_repair else out

def fill_torso(body,repair,donor):
    """Reveal the original cloth/skin from an unobscured drawing behind an arm."""
    image,rect,marks=body
    source,source_rect,source_marks=donor
    height,width=image.shape[:2]
    yy,xx=np.indices((max(8,round(height/8)),max(8,round(width/8))),dtype=np.float32)
    uv=np.dstack((xx/(xx.shape[1]-1),yy/(yy.shape[0]-1)))
    world=rect[:2]+uv*rect[2:]
    a,b,_,_=controls(marks,source_marks,bones_for("body"))
    mapped=displacement(world,a,b)
    source_uv=(mapped-source_rect[:2])/source_rect[2:]
    pixels=cv2.resize((source_uv*np.array(source.shape[1::-1])-.5).astype(np.float32),(width,height))
    paint=remap(source,pixels,cv2.BORDER_CONSTANT)
    inside=repair & (paint[:,:,3]>225)
    weight=cv2.GaussianBlur(inside.astype(np.float32),(5,5),.8)[:,:,None]
    image[:,:,:3]=np.rint(image[:,:,:3]*(1.-weight)+paint[:,:,:3]*weight).astype(np.uint8)

def sheet(prefix,layer,keys):
    pad=8
    positions={}
    x=y=row_height=0
    for name in sorted(keys,key=lambda n:-keys[n][0].shape[0]):
        h,w=keys[name][0].shape[:2]
        if x+w+2*pad>2048:
            y+=row_height;x=0;row_height=0
        positions[name]=(x+pad,y+pad,w,h)
        x+=w+2*pad;row_height=max(row_height,h+2*pad)
    W=max(v[0]+v[2]+pad for v in positions.values())
    H=max(v[1]+v[3]+pad for v in positions.values())
    atlas=Image.new("RGBA",(W,H))
    for name,(x,y,w,h) in positions.items():atlas.paste(Image.fromarray(keys[name][0]),(x,y))
    folder=ART/"travel";folder.mkdir(exist_ok=True)
    atlas.save(folder/(prefix+"-"+layer+".webp"),quality=96,method=6,exact=True)
    return {name:np.round(np.array(rect)/[W,H,W,H],8).tolist() for name,rect in positions.items()}

def bake(who):
    prefix="walk-"+who
    records=json.loads((HERE/(prefix+".json")).read_text())
    order=records["order"]; parts={}; repairs={}
    for key,row in records["drawings"].items():
        path=ART/(prefix+"-"+key+".webp")
        if not path.exists():path=HERE/"paint"/(prefix+"-"+key+".webp")
        im=np.array(Image.open(path).convert("RGBA"))
        p={k:np.array(v) for k,v in row["points"].items()}
        parts[key],repairs[key]=separate(im,np.array(row["rect"]),p,True)
    for key in parts:
        if key!="idle":fill_torso(parts[key]["body"],repairs[key],parts["idle"]["body"])
    result={}
    for layer in LAYERS:
        keys={name:data[layer] for name,data in parts.items()}
        cells=sheet(prefix,layer,keys)
        rects=np.array([v[1] for v in keys.values()])
        lo=np.floor((rects[:,:2].min(axis=0)-5.)/STEP)*STEP
        hi=(rects[:,:2]+rects[:,2:]).max(axis=0)+5.
        size=np.ceil((hi-lo)/STEP).astype(int)+1;domain=np.r_[lo,(size-1)*STEP]
        count=len(order)-1;columns=2
        atlas=np.zeros((int(np.ceil(count/columns))*size[1],2*columns*size[0],4),dtype=np.uint8)
        cached={}
        for i,(a,b) in enumerate(zip(order,order[1:])):
            if (b,a) in cached:
                pb,pa=cached[b,a]
            else:
                pa,pb,_=correspondence(keys[a],keys[b],domain,size,bones_for(layer))
                cached[a,b]=(pa,pb)
            strip=np.concatenate([encode(pa),encode(pb)],axis=1)
            x=i%columns*2*size[0];y=i//columns*size[1];atlas[y:y+size[1],x:x+2*size[0]]=strip
        Image.fromarray(atlas).save(ART/"travel"/(prefix+"-"+layer+"-maps.png"),optimize=True)
        result[layer]={"grid":size.tolist(),"domain":domain.tolist(),"columns":columns,
                       "rects":[np.round(keys[n][1],5).tolist() for n in order],
                       "tiles":[cells[n] for n in order]}
        print(who,layer,size.tolist(),flush=True)
    dest=ART.parent/("walk_"+who+"_layers.gd")
    dest.write_text("extends RefCounted\n\n# Generated by tools/mithila/bake_walk.py.\nconst LAYERS:="
                    +json.dumps(result,separators=(",",":"))+"\n",encoding="utf-8")

if __name__=="__main__":
    import sys
    cv2.setNumThreads(1)
    cv2.setRNGSeed(173891)
    bake(sys.argv[1])
