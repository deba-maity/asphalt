"""Branchlets, flowers and meadow plants for the two playable chapters.

Model everything in 3D. A close view in the game mixes these ray-traced
sprays with real branches, leaf planes, draped racemes and loose petals.
Local Y points toward the tip of an upright shoot. X spans the leaf blade.
"""
import math
from math import sin, cos, pi, tau
from pathlib import Path
import sys
import random
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'cast'))
from surface import unit

def v(x=0.,y=0.,z=0.):
    return np.array([x,y,z],float)

X,Y,Z=v(1),v(y=1),v(z=1)

def frame(axis,normal=Z):
    y=unit(axis)
    x=np.cross(y,normal)
    if x@x<1.e-5:
        x=np.cross(y,Y)
    x=unit(x)
    return x,y,np.cross(x,y)

def hue(key):
    return np.array(list(bytes.fromhex(key)),float)/255.

def spiral(phi):
    return np.array([cos(phi),0.,sin(phi)])

WILD=['547c35','739038','a1ad48','4f8c47','80a447','4a7a36','738c2f']
BARK=hue('75522b')
GOLD=hue('f9b434')
FOREST=['478039','507939','78913c','597931','879f45','599247']
FRESH=['afc852','caae42','8fb242','75a043','608742']
WINE=['a54b32','ca7333','bc6528','ce8c3b','924d29']

class Model:
    def __init__(self,tile):
        self.tile=tile
        self.rng=random.Random(8461+tile*939)
        self.u=self.rng.uniform
        self.p=[]
        self.c=[]
        self.tri=[]
        self.index=0

    def grid(self,p,c,closed=False):
        h,w=p.shape[:2]
        i=np.arange(h*w).reshape(h,w)+self.index
        if closed:i=np.column_stack([i,i[:,0]])
        self.index+=h*w
        a,b,d,e=(k.ravel() for k in [i[:-1,:-1],i[:-1,1:],i[1:,:-1],i[1:,1:]])
        self.tri.extend([np.column_stack([a,b,d]),np.column_stack([b,e,d])])
        self.p.append(p.reshape(-1,3))
        self.c.append(np.broadcast_to(c,p.shape).reshape(-1,3))

    def rod(self,a,b,r,tint=BARK,scale=.57,sides=5):
        x,y,z=frame(b-a)
        phi=np.arange(sides)*tau/sides
        rim=r*(x*np.cos(phi[:,None])+z*np.sin(phi[:,None]))
        self.grid(np.stack((a+rim,b+rim*scale)),tint,True)

    def bud(self,mid,r,tint,axis=Y,sides=7):
        x,y,z=frame(axis)
        phi=np.arange(sides)[:,None]*tau/sides
        rim=r*(x*np.cos(phi)+z*np.sin(phi))
        p=np.array([mid+rim*d+r*t*axis for d,t in ((.01,-1.),(.87,-.52),(1.,0.),(.79,.63),(.02,1.))])
        self.grid(p,tint*np.array([.76,.92,1.,1.1,1.12])[:,None,None],True)

    def leaf(self,a,axis,w,tint,normal=Z,sag=.18,shape=0):
        # Shallow V along the midrib. Vary twist, rolled tips, the curved
        # leading edge, smaller vein pairs and the colour of sunlit edges.
        l=np.linalg.norm(axis)
        x,y,z=frame(axis,normal)
        t=np.array([0.,.067,.169,.27,.379,.493,.619,.728,.822,.914,.971,1.])[:,None]
        s=np.array([-1.,-.87,-.5,-.075,0,.075,.5,.87,1.])[None,:]
        q=abs(s)
        phi=self.u(0.,tau)
        twist=self.u(-.56,.56)
        if shape==1: # fig
            r=(.014+np.sin(t*pi)**.56)*(1.38-.93*t)*(1.-.63*t**8)
        elif shape==2: # long grass
            r=(.011+(1.-t)**.57)*(.66+.46*np.sin(t*pi))
        elif shape==3: # paired lobes
            r=.009+np.sin(t*pi)**.59*(.62+.85*t)
        else:r=(.012+np.sin(t*pi)**.84)*(1.24-.52*t)
        edge=(1.+.034*np.sin(t*22.+phi)*s)
        side=s*r*w*edge
        length=t*l+(.063*w*q if shape!=3 else .263*w*(q-.29)*t**4)
        lift=side*(twist*t+.09*np.sin(13.*t+phi))
        lift+=r*w*(.147*q-.054*s*s-.042*(q<.01)+.02*np.sin(38.*t-3.*q))
        length+=.03*w*np.sin(12.*t+phi)*q
        spine=-Y*(sag*l*t**2)[:,:,None]+z*(self.u(-.083,.138)*np.sin(t*pi)*l)[:,:,None]
        p=a+side[:,:,None]*x+length[:,:,None]*y+lift[:,:,None]*z+spine
        val=.81+.243*t+.104*q+.18*(q<.01)+.054*np.cos(34*t-q*4.3)
        self.grid(p,val[:,:,None]*tint)

    def corolla(self,base,normal,r,palette,form=0):
        # Five asymmetric orchid petals, a scalloped standard with a
        # contrasting lip, or six longer petals on a meadow lily.
        x,y,z=frame(normal,Y)
        start=self.u(0.,tau)
        count=[5,5,6,5,8][form]
        tone,eye,pollen=[hue(c) for c in palette]
        tint=tone*self.u(.88,1.084)
        for j in range(count):
            phi=tau*j/count+start+self.u(-.071,.071)
            out=x*cos(phi)+z*sin(phi)
            side=z*cos(phi)-x*sin(phi)
            twist=self.u(-.27,.28)
            span=self.u(.89,1.082)
            width=[.593,.52,.27,.43,.223][form]
            t=np.linspace(0.,1.,10)[:,None]
            s=np.linspace(-1.,1.,7)[None,:]
            reach=t*(1.-.13*s*s*t**3+.022*np.sin(8.7*s+phi)*t**7)
            broad=(.032+np.sin(t*pi*.774)**.79)*(.29+.95*t)
            if form in (2,4):broad=.023+np.sin(t*pi)**.63
            w=s*broad*width
            cup=self.u(.25,.52)
            h=cup*np.sin(t*2.31)+.109*s*s*t+twist*w+.034*(np.cos(9.4*s+.3*t)-.38)*t**1.6
            h+=.022*np.cos(phi)+.075*(j%2)*t
            if form==1:h+=.34*t
            p=base+r*(out*reach[:,:,None]*span+side*w[:,:,None]+y*h[:,:,None])
            vein=np.maximum(.0,np.cos(13.6*s+2.3*t+phi))**9*.181
            mix=(1.-t)**2.1+.495*vein*(1.-t)**.66
            if j==0 and form==0:mix=mix**.46
            c=tint+(eye-tint)*np.minimum(1.,mix[:,:,None])
            c*=.91+.134*t[:,:,None]+.061*np.abs(s)[:,:,None]
            self.grid(p,c)
        self.bud(base+y*.169*r,.16*r,pollen,y)
        for i in range(5 if form==0 else 3):
            phi=tau*.382*i+start
            tip=base+r*(y*self.u(.36,.65)+.187*(x*sin(phi)+z*cos(phi)))
            self.rod(base,tip,.0091*r,tone)
            self.bud(tip,.041*r,pollen)

    def torch(self,a,b,r):
        # A spray of curved, keel-shaped flowers on bare wood.
        self.rod(a,b,.11*r,hue('542b25'),.47)
        x,y,z=frame(b-a)
        for j in range(16):
            t=(j+.5)/16.
            phi=2.39996*j
            radial=x*cos(phi)+z*sin(phi)
            foot=a*(1.-t)+t*b
            neck=foot+.227*r*radial
            self.rod(foot,neck,.061*r,BARK)
            self.bud(neck,.139*r,hue('541619'))
            for k in range(3):
                n=unit(radial+y*(.45+.52*t+k*.327))
                side=unit(np.cross(n,y))
                f=np.linspace(.0,1.,8)[:,None]
                s=np.linspace(-1.,1.,6)[None,:]
                spread=.16*(.082+np.sin(f*pi)**.67)
                curve=f*f*(.15+.105*k)-s*s*.077*f
                p=neck+r*(n*f[:,:,None]+side*(s*spread+f*(k-1)*.192)[:,:,None]+y*curve[:,:,None])
                c=hue(self.rng.choice(['fa4719','ec5113','ff822a','e4360d','ff6419']))
                self.grid(p,c*(.711+.419*f[:,:,None]))

    def crown(self):
        # A terminal fork, plus smaller radiating twigs. Orientation and
        # leaf size change along each twig, following the light.
        tile=self.tile
        fig=tile==1
        kachnar=tile==3
        a=v(.0,-.58,0.)
        mid=v(self.u(-.075,.075),-.113,.07)
        self.rod(a,mid,.017)
        for j in range(14):
            side=1. if j%2 else -1.
            t=(j//2)/7.
            root=a+(mid-a)*(.14+t*.86)
            tip=v(side*(.389-.23*t**3)*self.u(.52,1.11),-.326+.791*t,self.u(-.265,.245))
            if j>11:tip[0]*=.416
            normal=unit(v(self.u(-.59,.59),self.u(-.35,.45),1.))
            elbow=root*.54+tip*.46+v(self.u(-.031,.031),.04,self.u(-.022,.022))
            self.rod(root,elbow,.009)
            self.rod(elbow,tip,.006)
            for i in range(15 if not fig else 12):
                q=(i+.5)/15.
                base=(1.-q*2.)*root+q*2.*elbow if q<.5 else 2.*(1.-q)*elbow+(2.*q-1.)*tip
                pole=unit(tip-root)
                phi=2.4*i+self.u(-.52,.52)
                axis=unit(pole*self.u(.21,.93)+spiral(phi)+Y*self.u(-.31,.86))
                tint=self.rng.choice(WILD if not fig else FOREST)
                if tile==2 and q>.34 and j>4:tint=self.rng.choice(WINE if j%3 else FRESH)
                length=self.u(.118,.246)*(.72 if fig or kachnar else 1.)
                w=length*(.385 if fig else .41 if kachnar else .138)
                self.leaf(base,axis*length,w,hue(tint)*(.77+.29*q),normal+v(self.u(-.6,.6),self.u(-.48,.62),0),
                          self.u(.072,.38),1 if fig else 3 if kachnar else 0)

    def bouquet(self):
        k=self.tile
        forest=k==7
        root=v(0,-.5)
        stem=v(-.025,.05,.0)
        self.rod(root,stem,.019)
        for i in range(8 if forest else 10):
            frac=i/10.
            start=root+(stem-root)*(.11+.87*frac)
            sign=-1 if i%2 else 1
            tip=v(self.u(.19,.373)*sign*(1.-.75*frac**2),-.274+.647*frac,self.u(-.18,.15))
            self.rod(start,tip,.008)
            for j in range(6 if forest else 10):
                t=self.u(.05,1.)
                foot=start*(1.-t)+tip*t
                axis=unit(spiral(j*2.4)+Y*self.u(-.5,1.))
                self.leaf(foot,axis*self.u(.117,.234),self.u(.028,.068),hue(self.rng.choice(FOREST)),unit(v(self.u(-.9,.9),.17,1.)),.27,0 if forest else 3)
            if forest:
                self.torch(tip,tip+v(self.u(-.096,.096),.176,self.u(-.083,.128)),.119*self.u(.72,1.14))
                continue
            palette=['ffb9cc','b01754','ffd55f'] if k==4 else ['fff6df','eb9c49','fa8626']
            for j in range(6):
                rise=spiral(tau*j*.382)*self.u(.052,.132)+Y*self.u(.016,.136)
                base=tip+rise
                self.rod(tip,base,.0031,hue('64723a'))
                if j<2:
                    self.bud(base,self.u(.016,.033),hue(palette[0]),unit(rise)*1.49)
                else:
                    n=unit(rise+v(0,self.u(-.124,.038),.119))
                    self.corolla(base,n,self.u(.054,.112),palette,0 if k==4 else 3)

    def laburnum(self):
        # Pendulous sprays. Upper buds are open, the lowest stay in bud.
        for i in range(5):
            a=v((i-2)*.17,.565,self.u(-.085,.133))
            length=self.u(.51,.92)
            if i==2:length=1.
            freq=self.u(2.2,5.3)
            def stem(t):
                return a+v(.038*sin(freq*t+i),-t*length,.032*cos(i+t*5.))
            for j in range(10):
                self.rod(stem(j*.1),stem(j*.1+.1),.005,hue('aca33b'),.94)
            for j in range(30):
                t=self.u(.053,.98)
                r=(1.-.68*t)*self.u(.052,.084)
                base=stem(t)
                tip=base+r*(spiral(2.4*j)*1.65-Y*self.u(.58,1.38))
                self.rod(base,tip,.0021,hue('a39531'))
                if t>.72:
                    self.bud(tip,r*.66,hue('f6c831'),unit(tip-base)*1.12)
                else:self.corolla(tip,unit(tip-base+v(0.,.05,.091)),r,['ffda37','d76b12','ff9713'],1)

    def meadow(self):
        k=self.tile
        for i in range(9 if k<12 else 16):
            root=v(self.u(-.376,.376),-.5,self.u(-.20,.17))
            axis=v(root[0]*.31+self.u(-.113,.113),self.u(.37,.83),self.u(-.12,.17))
            if k in (12,13):
                for j in range(13):
                    d=axis*self.u(.41,1.14)+spiral(2.4*j)*self.u(.06,.38)
                    norm=v(self.u(-.88,.88),self.u(-.24,.24),1.)
                    self.leaf(root,d,self.u(.007,.022),hue(self.rng.choice(WILD if k==13 else FRESH))*self.u(.72,1.1),norm,self.u(.24,.68),2)
                if k==12:continue
                e=axis*1.25
                self.rod(root,root+e,.0037,hue('aba450'))
                for m in range(32):
                    phi=m*2.4
                    tip=root+e*(.733+.267*m/32.)
                    d=.043*spiral(phi)+.103*unit(axis)
                    self.leaf(tip,d,.011,hue(self.rng.choice(['d7bf6c','ece2ae','f4d89d','c19149'])),Z,.011)
            elif k==14:
                extent=self.u(.73,1.32)
                angle=2.399*i
                def curve(t):
                    return root+extent*(spiral(angle)*(.533*t)+(.77*t-.567*t*t)*Y)
                for j in range(18):
                    a=curve(j/18.)
                    b=curve((j+1)/18.)
                    self.rod(a,b,.004,hue('678941'),.95)
                    for d in (-1.,1.):
                        n=unit(b-a)
                        side=unit(np.cross(spiral(angle),Y))*d
                        span=(.065+.147*sin(pi*j/18.))*(1.-(j/18.)**3)
                        self.leaf(a,(side*.84+n*.693)*span,.108*span,hue(self.rng.choice(FOREST)),Y+.45*Z,.27)
            elif k==15:
                for j in range(12):
                    d=.441*spiral(j*2.4+i)+Y*self.u(.33,.762)
                    d*=self.u(.582,1.15)
                    self.leaf(root,d,self.u(.035,.067),hue(self.rng.choice(FOREST)),unit(v(self.u(-1.,1.),.49,.65)),self.u(.21,.52))
            else:
                tip=root+axis
                self.rod(root,tip,.008,hue('608239'))
                for j in range(20):
                    q=(j+.33)/21.
                    base=root+axis*q
                    d=unit(spiral(2.4*j)+v(0,self.u(.18,.93),0))
                    tint=hue(self.rng.choice(WILD))*(.74+.2*q)
                    self.leaf(base,d*self.u(.143,.263),self.u(.039,.061),tint,Y*.63+Z,.24)
                palette=[['f48eac','c2264a','efac46'],['fff6de','ffca54','ec952d'],
                         ['a693ee','5a3787','f4bb5c'],['ffbc32','cb4209','e96e17']][k-8]
                for j in range(8):
                    d=spiral(2.4*j)*self.u(.059,.175)+Y*self.u(.015,.174)
                    p=tip+d
                    self.rod(tip,p,.003,hue('618137'))
                    if j>5:
                        self.bud(p,.027,hue(palette[0]),unit(d)*1.44)
                    else:
                        self.corolla(p,unit(d+Z*.164),self.u(.046,.095),palette,[3,0,2,4][k-8])

    def build(self):
        if self.tile<4:self.crown()
        elif self.tile==6:self.laburnum()
        elif self.tile<8:self.bouquet()
        else:self.meadow()
        p=np.concatenate(self.p)
        # The pivot is at the base. Transparent padding protects the
        # two outer mip levels from samples in a neighbouring shoot.
        lo,hi=p.min(0),p.max(0)
        shift=(lo+hi)*.5
        scale=.937/(hi-lo)
        scale[2]=min(scale[:2])
        return (p-shift)*scale,np.concatenate(self.tri),np.concatenate(self.c)


if __name__=='__main__':
    for i in range(16):
        p,t,c=Model(i).build()
        print(i,len(p),len(t),round(float(np.mean(c)),3))
