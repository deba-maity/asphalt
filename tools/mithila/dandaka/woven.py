"""Draw the motifs on Anasuya's cloth. No external art or typefaces."""
from math import cos, pi, sin, tau
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3] / "ramayana/mithila/space/dandaka"
W, H = 3072, 1536
CRIMSON, DEEP, PLUM = "#9e192f", "#63102d", "#371730"
GOLD, LIGHT, OCHRE = "#efac52", "#fff5ba", "#a7481e"
JADE, LEAF = "#19474a", "#53a683"
img = Image.new("RGB", (W,H), CRIMSON)
d = ImageDraw.Draw(img)


def circle(p, radius, fill=None, edge=None, width=1):
    x,y=p
    d.ellipse((x-radius,y-radius,x+radius,y+radius), fill, edge, width)


def petal(p, r, a, width, color, center=None):
    x,y=p
    def point(h, side):
        return x+r*h*cos(a)-side*width*sin(a), y+r*h*sin(a)+side*width*cos(a)
    steps=9
    path=[point(i/steps, sin(pi*i/steps)*s) for s in [-1,1] for i in (range(steps+1) if s==-1 else reversed(range(steps+1)))]
    d.polygon(path, color)
    if center:
        d.line([point(.05,0),point(.71,0)], center, max(2,int(width*.22)))


def jasmine(x,y,r):
    for i in range(8):
        petal((x,y),r, i*tau/8, r*.148, GOLD if i%2 else LIGHT, OCHRE)
    circle((x,y),r*.231,CRIMSON,LIGHT,2)
    circle((x,y),r*.09,LIGHT)


def diamond(x,y,r,fill=None,edge=GOLD,width=4):
    d.polygon([(x-r,y),(x,y-r),(x+r,y),(x,y+r)],fill,edge,width)


def border(h,sign):
    for offset, line, color in [(0,126,DEEP),(38,84,JADE),(36,6,GOLD),(115,8,GOLD),(24,8,LIGHT),(14,4,GOLD),(6,7,PLUM),(138,24,OCHRE),(132,6,LIGHT),(151,6,LIGHT),(164,5,GOLD)]:
        y=h+offset*sign
        d.line([(0,y),(W,y)],color,line)
    for j in range(-1,34):
        x,y=j*96,h+76*sign
        diamond(x,y,46,DEEP,LIGHT,4)
        jasmine(x,y,35)
        diamond(x+48,y,18,GOLD,LIGHT)
        circle((x+48,y),6,PLUM)
        for k in range(6):
            xx=x+k*16
            d.line([(xx,h+148*sign),(xx+8,h+133*sign)],GOLD,5)
    for j in range(-1,17):
        x,y=j*192,h+170*sign
        for side in [-1,1]:
            petal((x,y),97,(pi/2-side*.92)*sign,14,GOLD,LIGHT)
            petal((x,y),72,(pi/2-side*1.27)*sign,8,LEAF)
        petal((x,y),83,pi*.5*sign,17,LIGHT,OCHRE)
        diamond(x+96,y+28*sign,23,DEEP,GOLD,5)
        circle((x+96,y+28*sign),5,LIGHT)


def disc(x,y):
    p=x,y
    for r,fill in [(391,DEEP),(379,GOLD),(366,JADE),(315,GOLD),(308,DEEP),(302,LIGHT),(295,PLUM)]:
        circle(p,r,fill)
    for i in range(48):
        a=tau*(i+.5)/48
        def v(rad):
            return (x+cos(a)*rad,y+sin(a)*rad)
        circle(v(385),5,LIGHT)
        if i%2:
            petal(v(318),45,a,10,LIGHT,OCHRE)
            circle(v(417),7,LIGHT)
        else:
            circle(v(342),15,CRIMSON,GOLD,4)
            circle(v(342),6,LIGHT)
            petal(v(390),68,a,13,GOLD,LIGHT)
            petal(v(285),36,a+pi,7,GOLD)
    for angle in [pi/4,-pi/4,3*pi/4,-3*pi/4]:
        jasmine(x+213*cos(angle),y+213*sin(angle),26)


def plough(x,y):
    for i in range(3):
        for side in [-1,1]:
            arc=[(x+side*(14+j*2),y+82+35*i+42*(j*.01)**2-8*sin(j*.04)) for j in range(86-i*11)]
            d.line(arc,GOLD,10)
    # Furrow and sprig at the foot of a wooden plough.
    d.polygon([(x-179,y-88),(x-150,y-104),(x-58,y+59),(x-92,y+61)],GOLD)
    d.polygon([(x-153,y+65),(x+13,y+65),(x-11,y+37),(x-88,y+27)],LIGHT)
    d.line([(x-195,y-104),(x-133,y-87)],LIGHT,20)
    d.line([(x-73,y+21),(x+149,y-154)],GOLD,24)
    d.line([(x+132,y-168),(x+169,y-135)],LIGHT,25)
    d.line([(x+75,y+60),(x+75,y-10)],LIGHT,8)
    for i in [-1,1]:
        petal((x+75,y+48),85,-pi/2+i*.99,16,LEAF,LIGHT)
    petal((x+75,y+2),53,-pi/2,11,GOLD,LIGHT)
    jasmine(x-23,y-112,58)


def bow(x,y):
    for side in [-1,1]:
        def p(h,v):return x+h*side,y+v
        curve=[p(j*1.89+24,-87+163*(j*.01)**2-17*sin(.152*j)) for j in range(104)]
        d.line(curve,GOLD,23,joint="curve")
        d.line(curve,LIGHT,5)
        d.line([curve[-1],p(65,121)],LIGHT,6)
        d.line([p(72,123),p(33,93)],LIGHT,6)
        d.polygon([p(i,k) for i,k in [(12,-118),(60,-102),(52,-67),(27,-56),(36,-94),(7,-82)]],LIGHT)
        for j in [35,42,49]:
            circle(curve[j],14,CRIMSON,LIGHT,4)
    for j in range(8):
        a=j*pi/4
        petal((x+13*cos(a),y-107+13*sin(a)),50,a,7,GOLD)
    jasmine(x,y+48,53)


def bells(x,y):
    d.line([(x-169,y-124),(x,y-199),(x+169,y-124)],GOLD,10)
    for side in [-1,1,0]:
        px,py=x+side*114,y+(27 if side==0 else -24)
        d.line([(px,y-194+50*abs(side)),(px,py-63)],LIGHT,6)
        circle((px,py-68),20,None,GOLD,9)
        d.ellipse((px-41,py-54,px+41,py+63),GOLD,LIGHT,5)
        d.polygon([(px-60,py+39),(px-40,py-6),(px+40,py-6),(px+60,py+39)],GOLD)
        d.line([(px-44,py+9),(px+44,py+9)],CRIMSON,10)
        d.ellipse((px-59,py+29,px+59,py+55),DEEP,LIGHT,6)
        circle((px,py+52),14,LIGHT)
        jasmine(px,py-26,18)
    for side in [-1,1]:
        for i in range(2):
            petal((x+side*68,y+92),61,pi/2+(i+.51)*side*.68,8,GOLD)
    jasmine(x,y+149,44)


for i in range(25):
    for j in range(13):
        x,y=i*128+(j%2)*64,j*125
        if i%3==0:jasmine(x,y,42)
        else:
            diamond(x,y,47,DEEP,OCHRE,6)
            jasmine(x,y,29)
border(0,1)
border(H,-1)
for n,pattern in enumerate([plough,bow,bells]):
    x,y=(n*2+1)*512,768
    disc(x,y)
    pattern(x,y)
for x in (0,W):
    d.line([(x,0),(x,H)],DEEP,92)
    d.line([(x,0),(x,H)],GOLD,62)
    d.line([(x,0),(x,H)],JADE,34)

# Alternate warm and cool picks, with a faint diagonal glint in the weft.
yy,xx=np.indices((H,W),dtype=np.int32)
v=.929+.032*np.sin(xx*1.3+yy*.31)+.031*np.cos(yy*1.25)+.05*np.sin((xx+yy)*.433)
rgb=np.asarray(img,dtype=np.float32)*v[:,:,None]
final=Image.fromarray(np.clip(rgb,0,255).astype(np.uint8)).resize((2048,1024),Image.Resampling.LANCZOS)
target=ROOT / "dandaka-thread.webp"
final.save(target,quality=88,method=6)
print(target.name,target.stat().st_size)
