"""Bake relief, recessed shadows and pigment for Mithila's carved stone screens.

The carved panels are small in the game. A single mipmapped panel retains the
flower centres and turned bevels without long runs of tiny triangles.
"""
from pathlib import Path
from PIL import Image
import numpy as np
import cv2


def panel(target):
    high,wide=1536,1024
    yy,xx=np.mgrid[:high,:wide].astype(np.float32)/wide
    xx-=.5
    yy=1.5-yy
    rand=np.random.default_rng(79812)
    def texture(n):
        grain=rand.standard_normal((int(n*1.5),n),dtype=np.float32)
        return cv2.resize(grain,(wide,high),interpolation=cv2.INTER_CUBIC)
    grain=texture(wide)*.5+texture(237)*.37+texture(68)*.31
    cloud=texture(13)*.42+texture(4)*.64
    def soft(d):
        p=np.clip(d,0.,1.)
        return p*p*(3.-2.*p)
    def rim(d,at,r):
        return np.maximum(0.,1.-np.square((d-at)/r))**.5
    def star(x,y,points,outer,inner):
        a=np.arctan2(y,x)
        r=np.hypot(x,y)
        return soft((inner+(outer-inner)*np.abs(np.cos(points*.5*a))**1.28-r)*210.)*np.maximum(.21,1.-.62*r/outer)
    def tone(rgb):return np.array(rgb,dtype=np.float32)
    # Three-dimensional grid of interlaced bands with rosettes at crossing points.
    unit=.176
    a=(xx+yy-.36)/unit
    b=(xx-yy+.36)/unit
    ha=(a-a.round())*unit*.707107
    hb=(b-b.round())*unit*.707107
    weave=np.maximum(.010-abs(ha),.010-abs(hb))
    pearl=np.hypot(ha,hb)
    scale=np.hypot(abs(ha)-.0622,abs(hb)-.0622)
    roundel=np.maximum(star(ha,hb,8,.041,.021),star(abs(ha)-.0622,abs(hb)-.0622,4,.067,.015)*.87)
    head=1.-soft(np.minimum(pearl,scale)/.010)
    # The cusp is measured from a half arch springing from the uprights.
    r=np.hypot(xx,np.maximum(yy-.925,0.))
    phi=np.arctan2(np.maximum(yy-.925,0.),abs(xx))
    curve=r-.335-.042*abs(np.sin(5.*phi))**.85
    inner=np.maximum(curve,.267-yy)
    frame=np.minimum(.498-abs(xx),np.minimum(1.498-yy,yy))
    depth=soft((inner+.003)*185.)
    aperture=soft(weave*145.)
    level=np.maximum(aperture*.030,.035*roundel)
    level+=.012*roundel+.009*head
    level=level*(1.-depth)+depth*(.053+.006*rim(inner,.025,.021)+.012*rim(inner,.068,.018))
    level+=.019*rim(frame,.030,.023)+.005*rim(frame,.077,.009)
    level+=.008*rim(inner,.095,.007)*soft((frame-.05)*100.)
    upper=star(abs(xx)-.341,yy-1.343,10,.064,.028)
    lower=star((xx+.060)%.120-.060,yy-.129,6,.033,.013)*soft((.402-abs(xx))*200)
    level+=.020*upper+.008*lower
    level+=.00035*grain+.0011*cloud
    def blend(base,coat,t):
        return base+(coat-base)*np.clip(t,0.,1.)[...,None]
    dark=tone((42,32,31))
    base=blend(dark,tone((202,131,69)),aperture)
    base=blend(base,tone((218,159,82)),roundel*2.)
    base=blend(base,tone((242,193,106)),head)
    stone=blend(tone((172,96,49)),tone((77,112,99)),soft((inner-.061)*154.))
    stone=blend(stone,tone((198,124,67)),soft((.081-frame)*160.))
    gold=np.maximum.reduce((rim(inner,.020,.011),rim(inner,.068,.016),rim(frame,.03,.015),upper*1.31,lower*1.56))
    stone=blend(stone,tone((241,185,102)),gold)
    base=blend(base,stone,depth)
    # Bake the sky occlusion and the upper-left key across the actual relief.
    visible=np.ones_like(level)
    for step,factor in [(8,16.),(19,6.),(33,4.)]:
        average=cv2.boxFilter(level,-1,(step,step))
        visible*=np.exp(-factor*np.maximum(0.,average-level))
    dy,dx=np.gradient(cv2.GaussianBlur(level,(0,0),1.24)*wide)
    light=(.86+.39*dx+.49*dy)/np.sqrt(1.+dx*dx+dy*dy)
    shade=np.clip(visible*(.672+.37*light)+.035*grain+.049*cloud,.26,1.22)
    img=base*shade[...,None]
    out=cv2.resize(img,(512,768),interpolation=cv2.INTER_AREA)
    if not np.isfinite(out).all():
        raise ValueError("non-finite masonry")
    Image.fromarray(np.uint8(np.clip(out,0,255))).save(target,quality=92,method=6)


if __name__=='__main__':
    import sys
    panel(Path(sys.argv[1]))
