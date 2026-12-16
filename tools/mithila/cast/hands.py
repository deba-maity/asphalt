"""A matched pair of palm and knuckle maps in the rest pose of Chapter I.

The projection uses the same millimetre scale for both hands. Bone rotations
then carry creases, tendon highlights and nail beds through every gesture.
"""
from surface import *
from scipy.interpolate import CubicSpline
import cv2
import argparse

W,H=960,576
L,B=694.,-58.
SCALE=5.
# Cross sections measured on the articulated model, in millimetres.
FINGERS=[
    # Root, proximal, distal, nail centre, nail radii
    ((804.,14.3),(829.,13.9),(850.,13.35),(863.15,13.6),(5.15,5.52)),
    ((802.,-5.),(832.,-5.7),(854.,-6.15),(869.39,-5.89),(6.16,5.84)),
    ((798.,-25.4),(826.,-25.62),(847.,-25.8),(862.99,-25.93),(5.86,5.53)),
    ((791.,-41.5),(814.,-42.5),(835.,-43.85),(846.79,-44.45),(3.76,4.43)),
]


class Relief:
    def __init__(self,palm=False):
        self.palm=palm
        self.height=np.zeros((H,W),np.float32)
        self.shade=self.height.copy()
        self.nail=self.height.copy()
        self.x,self.z=np.meshgrid((.5+np.arange(W))/SCALE+L,(.5+np.arange(H))/SCALE+B)
        self.rng=np.random.default_rng(6944 if palm else 724)

    def draw(self,p,width,rise,tone,fade=.18):
        path=np.asarray(p)
        dist=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
        t=np.linspace(.0,dist[-1],int(np.ceil(dist[-1]*SCALE*1.43)))
        pixels=(CubicSpline(dist,path,axis=0)(t)-[L,B])*SCALE
        border=int(np.ceil(width*SCALE*4))+4
        i0,j0=np.maximum(np.floor(pixels.min(0)).astype(int)-border,0)
        i1,j1=np.minimum(np.ceil(pixels.max(0)).astype(int)+border,[W,H])
        if i1<=i0 or j1<=j0:return
        window=np.s_[j0:j1,i0:i1]
        mask=np.zeros((j1-j0,i1-i0),np.float32)
        x,y=np.floor(pixels-[i0,j0]).astype(int).T
        live=(x>=0)&(x<i1-i0)&(y>=0)&(y<j1-j0)
        k=smooth(t/dist[-1],0.,fade)*smooth(1.-t/dist[-1],0.,fade)
        np.maximum.at(mask,(y[live],x[live]),k[live].astype('f'))
        sigma=width*SCALE
        a=gaussian_filter(mask,sigma)*sigma*2.507
        self.height[window]+=a*rise
        self.shade[window]+=a*tone

    def arc(self,point,span,delta,level=1.):
        x,z=point
        for i in range(3):
            bias=i-1
            a=x+bias*1.03+self.rng.normal(0,.16)
            s=span*(1.-abs(bias)*.23)
            factor=level*(1. if i==1 else .48)
            p=[(a,z-s),(a+.28,z-s*.4),(a+delta,z+s*.05),(a+.22,z+s*.42),(a-.28,z+s)]
            self.draw(p,.186,-.055*factor,-.092*factor)
            self.draw(np.asarray(p)+[.49,.0],.29,.031*factor,.049*factor)

    def nails(self,x,z,w,d,angle=0.):
        # A small convex plate with a soft arc at the matrix and a slightly
        # uneven free edge. The half moon sits under the clear top layer.
        u=(self.x-x)*np.cos(angle)+(self.z-z)*np.sin(angle)
        v=(self.z-z)*np.cos(angle)-(self.x-x)*np.sin(angle)
        axis=(u+.26*(v/d)**2)/w
        dist=((np.abs(axis))**2.45+abs(v/d)**2.53)**(1./2.45)
        plate=1.-smooth(dist,.865,1.045)
        border=np.exp(-((dist-1.04)/.068)**2)
        tip=smooth(axis,.637,.80)
        moon=1.-smooth(((axis+1.23)/.62)**2+((v/d)/.74)**2,.76,1.14)
        self.height+=plate*(.142+.12*(1.-dist.clip(0.,1.))-.023*(v/d)**2)-.051*border
        self.shade+=plate*(.036+.21*tip+.071*moon+.013*np.sin(13.*v+.61*u))-.162*border
        self.nail=np.maximum(self.nail,plate)

    def knuckles(self):
        for k,(a,b,c,nail,size) in enumerate(FINGERS):
            x,z=a
            # Extension tendons fan out from the wrist to the individual knuckles.
            z0=z*.44-4.
            tendon=[(706.,z0),(744.,z0-2.),(777.,z*.78-3.),(x,z),(b[0],b[1])]
            self.draw(tendon,2.32,.485,.041,.25)
            self.draw(np.asarray(tendon)+[.0,2.73],1.42,-.142,-.028,.25)
            self.arc((x+.04,z),6.,.84,.39)
            self.arc((b[0]+.23,b[1]),6.7,.83,.74)
            self.arc((c[0]-.22,c[1]),5.5,.71,.63)
            self.nails(*nail,*size,angle=-.05)
            for pt in [a,b,c]:
                u,v=pt
                self.shade-=.027*np.exp(-((self.x-u)/3.43)**2-((self.z-v)/6.2)**2)
            for i in range(13):
                xx,zz=self.rng.uniform(759.,x),z+self.rng.uniform(-5.3,5.3)
                self.draw([(xx,zz),(xx+.89,zz+.353),(xx+1.66,zz+.3)],.11,.014,-.026)
        for course in [
            [(710.,-23.),(725.,-22.),(747.,-18.),(765.,-19.),(778.,-16.),(794.,-22.)],
            [(743.,-20.),(758.,-12.),(770.,.5),(786.,7.),(799.,14.)],
            [(721.,9.),(738.,13.),(753.,15.),(768.,2.),(777.,4.)],
            [(726.,-34.),(738.,-29.),(756.,-28.),(769.,-20.),(785.,-30.),(791.,-39.)]]:
            self.draw(course,1.36,.18,-.021,.26)
            self.draw(np.array(course)+[.0,1.66],1.,-.029,.015,.26)
        self.draw([(741.,18.),(755.,19.),(771.,24.),(781.,32.),(798.,43.)],1.56,.24,.043)
        self.arc((783.,33.8),5.1,.72,.64)

    def crease(self,course,strength=1.):
        self.draw(course,.51,-.106*strength,-.108*strength,.16)
        self.draw(np.array(course)+[-.60,.74],.59,.060*strength,.057*strength,.26)
        self.draw(course,.14,-.054*strength,-.092*strength,.08)

    def palm_lines(self):
        for a,b,c,nail,size in FINGERS:
            for i,pt in enumerate([a,b,c]):
                self.arc(pt,[6.4,7.8,6.5][i],-.65,.93)
            x,z=nail
            u=self.x-x+2.
            v=self.z-z
            waves=np.cos(12.97*np.sqrt((u*.78)**2+v**2+1.69)+.34*v)
            fade=np.exp(-(u/8.2)**2-(v/5.)**2)
            self.shade+=.017*waves*fade
            self.height+=.01*waves*fade
        for course in [
            [(730.,-10.),(743.,-8.),(757.,-4.),(769.,6.),(782.,20.),(787.,26.)],
            [(755.,-49.),(764.,-40.),(770.,-32.),(779.,-11.),(779.,8.),(784.,22.)],
            [(777.,-51.),(782.,-39.),(787.,-24.),(791.,-7.),(792.,4.)],
            [(739.,-44.),(753.,-34.),(763.,-19.),(773.,-13.),(796.,-11.)],
            [(723.,-28.),(724.,-15.),(726.,-2.),(724.,10.),(726.,18.)],
            [(717.,-29.),(718.,-17.),(720.,-4.),(720.,6.),(717.,16.)],
            [(762.,34.),(764.,28.),(769.,23.),(772.,19.)],
            [(779.,41.),(782.,35.),(786.,29.)]]:
            self.crease(course,.77)
            for j in range(3):
                k=self.rng.integers(0,len(course)-1)
                base=np.asarray(course[k])
                m=.18*self.rng.standard_normal()
                self.draw([base,base+[1.53,m+4.6],base+[3.45,m+10.72]],.16,-.036,-.052)
        for x,z,r in [(743.,12.,17.),(750.,-34.,21.),(785.,-20.,19.)]:
            self.shade+=.039*np.exp(-(((self.x-x)/r)**2+((self.z-z)/r)**2))
        for i in range(118):
            x,z=self.rng.uniform(724.,798.),self.rng.uniform(-48.,17.)
            self.draw([(x,z),(x+1.47,z+2.28),(x+2.88,z+4.83)],.146,-.032,-.028)

    def render(self):
        if self.palm:self.palm_lines()
        else:self.knuckles()
        gy,gx=np.gradient(self.height)
        fade=smooth(self.x,703.,718.)
        field=np.stack([np.clip(.5-gx*SCALE*1.064*fade,0.,1.),
                        np.clip(.5-gy*SCALE*1.064*fade,0.,1.),
                        .5+1.47*fade*self.shade,
                        .125+.875*self.nail],axis=-1)
        return np.uint8(np.clip(field*255.+.5,.0,255.))


def imprint(source,dest):
    b=copy_scene(source)
    part=dict(parts(reader(b)))['Skin']
    g=Surface.read(source,part)
    x,y,z=g.p.T
    u=(abs(x)*1000.-L)*SCALE/W
    v=(z*1000.-B)*SCALE/(H*2)
    mask=smooth(abs(x),.702,.716)*smooth(y,1.28,1.35)
    uv=np.column_stack((np.maximum(.0,u),np.clip(v,.003,.497)))
    uv[mask==0.]=0.
    # The back of the hand and palm meet on a feathered lateral boundary.
    face=g.n[:,1]
    wt=smooth(abs(face),.012,.48)*mask
    tint=np.column_stack([.5+.5*face,wt,mask,np.ones(len(uv))])
    part['attributes']['TEXCOORD_1']=b.array(uv)
    part['attributes']['COLOR_0']=b.array(tint)
    save(b,dest)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('input')
    cli.add_argument('output')
    args=cli.parse_args()
    data=np.vstack([Relief(False).render(),Relief(True).render()])
    image=Image.fromarray(data)
    image.save(ART/'road-hands.webp',lossless=True,method=6)
    imprint(Source(CACHE/args.input),CACHE/args.output)
