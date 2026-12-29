"""A braided support and temple flyaways for individual ascetic hairstyles."""
import numpy as np
from math import pi,sin,cos


def tie(c,ash,r,style,top,mid,back,reach,depth,seed,bronze):
    rnd=c.seed
    phase=r['var']*.37
    # Sweep a second, oblique series underneath the crown of the bun.
    # Each curl turns in behind the one above, around a common centre.
    n=16 if style=='coils' else 11
    for k in range(n):
        u=(k+.23)/n
        ang=phase+1.441*k
        y=(2.*u-1.)*.92
        radius=.93*np.sqrt(1.-y*y)
        pts=[]
        for v in np.linspace(0.,1.,19):
            a=ang+v*4.146
            d=reach*(radius-.12*cos(2*pi*v)+.025*sin(a*4+ang))
            pts.append([d*sin(a)+2.9*cos(phase),mid+depth*y+6.*sin(2.*a+phase)+6.*cos(a),
                        back+d*cos(a)+3.*sin(phase)])
        c.lock(pts,[3.,7.,8.,7.6,5.4,1.3],2,33,1+k%2,8)
    # A visible seed binding, going behind the coils as it rises.
    if style not in ('high','coils','mane'):return
    loops=2 if r['name'] in ('Vishvamitra','Valmiki') else 1
    for j in range(loops):
        radius=reach+6.+j*2.
        def at(t):
            return .001*np.array([(radius-.9)*sin(t),mid-.51*depth+j*10.8+
                      4.4*sin(t+.3*phase)+1.93*sin(2.*t),back+radius*cos(t)])
        ash.wire(bronze,[at(t)for t in np.linspace(0.,2.*pi,72)],.00235,7)
        for i in range(round(radius*.47)):
            angle=2*pi*i/round(radius*.47)+j*.11
            pos=at(angle)
            ash.oval(seed if i%6 else bronze,pos,[.0063,.0059,.00618],9,7)
            if not i%3:
                ash.oval(bronze,pos+.0054*np.array([sin(angle),.38,cos(angle)]),.00164,6,4)


def wisps(c,r,style,base):
    if style in ('bald','braid'):return
    # Break the straight transition between the heavy coils and the brow.
    rand=c.seed
    peak=149. if style in ('coils','high') else 143.
    for side in (-1,1):
        for j in range(89):
            u=rand.uniform(.08,1.)
            x=u*68.8
            line=peak-33.*u**2.36
            arc=(108. if base in ('ketu','vishvamitra') else 101.)-38.*u**2
            skew=rand.uniform(-3.,5.)+2.6*sin(u*6.28+side)
            y=line-3.1-3.4*sin(u*9.)+skew
            start=arc-2.4-rand.uniform(0.,3.7)
            root=[side*x,y,start]
            path=[root,[side*x,y+4.6,arc+1.1],[side*(x+skew),line+13.,arc+5.],
                  [side*(x+7.+skew),line+26.,arc+3.1],[side*(x+10.),line+40.,arc-7.8]]
            w=rand.uniform(.23,.69)
            c.lock(path,w*np.array([.08,.31,.82,1.,.07]),0,14,1+(j%3),5)
        for j in range(15):
            u=j/14.
            grow=side*(2.1*sin(j*1.26)+u*3.2)
            h=rand.uniform(-7.,6.)
            c.lock([[side*54,137.+h*.4,73.],[side*67,133.+h,65.],[side*74+grow,116.+h,51.],
                    [side*77+grow,103.+h,46.-13.*u],[side*71+grow,81.+h,43.-19.*u],
                    [side*68+grow,73.+h,47.-13.*u]],[.1,1.9,1.84,1.12,.07],1,20,1+j%3,6)
