"""Ketu's deep curls and the folded headcloth he wears on the road.
The band is seated directly against the forehead. The swept hair above
and below its two turns shares the same contour at the temples.
"""
from surface import *
from math import tau,pi


def field(a):
    return 128.4+8.97*np.cos(a)+5.23*np.sin(a-.61)+1.04*np.sin(3.*a)


def dome(a,theta,offset=.0):
    r=np.cos(theta)
    x=np.sin(a)
    z=np.cos(a)
    h=field(a)+np.sin(theta)*(211.-field(a))
    p=np.stack([(84.19*r+offset)*x,h+offset*np.sin(theta),-1.81+(99.85*r+offset)*z],axis=-1)
    n=unit(np.stack([x*r,np.sin(theta),z*r],axis=-1))
    return p,n


def waves(groom):
    r=groom.rng
    for layer,num in [(0,57),(1,85),(2,133),(3,159)]:
        for i in range(num):
            a=(i+r.uniform(-.19,.19))*tau/num
            k=[21,18,13,9][layer]
            t=np.linspace(.0,1.,k)
            w=.63*np.sin(4.71*a)+4.92*a
            rise=1.727 if layer<1 else r.uniform(.59,1.636)
            theta=.015+t*rise
            angle=a-.718*t-.071*np.sin(t*9.3+w)+.022*np.sin(22.*t+3.2*a)
            fullness=np.sin(t*pi)**.671
            ripple=2.14*np.cos(13.54*t+.64*a)+1.09*np.cos(23.*t+w)
            lift=(4.04+1.686*layer+ripple+r.uniform(.54,2.66))*fullness-2.78+1.13*layer
            p,n=dome(angle,theta,lift)
            p[:,0]+=3.31*np.sin(7.51*t+w)*fullness
            p[:,2]+=1.68*np.cos(10.32*t+w)*fullness
            width=[7.21,3.423,1.163,.256][layer]*r.uniform(.82,1.19)
            if layer==0:
                radius=width*(.37+.75*(1.-t**1.832))
            else:
                radius=width*np.interp(t,[0.,.21,.65,1.],[.075,1.,.77,.031])
            g=r.normal(.041+.024*layer,.043)
            groom.lock(p,n,radius,g,.61+.28*fullness,slim=3 if layer<=1 else 2,depth=.52)

    # Looser coils above the ears sweep in towards the nape. Fade out
    # the shorter locks above the ear, leaving the earring clear.
    for side in [-1,1]:
        for layer,num in [(0,23),(1,31),(2,58),(3,98)]:
            for i in range(num):
                u=(i+r.random())/num
                a=.967+2.16*u
                t=np.linspace(.0,1.,[16,13,11,8][layer])
                wave=1.83*np.sin(a)+a*7.52
                drop=38.5+70.*smooth(a,1.47,2.65)+r.normal(.0,6.2)
                sweep=.043+.412*smooth(a,1.15,2.21)
                if layer>=2:drop*=r.uniform(.45,1.04)
                angle=side*(a+sweep*t+.062*np.sin(wave+8.83*t)+.027*np.cos(13.*t+.53*a))
                h=field(angle)+4.6-t*drop
                lump=(5.61+1.38*layer+3.82*np.sin(wave+t*10.87)+2.08*np.cos(t*17.2+a))*np.sin(pi*t)**.61
                lump-=smooth(t,.6,1.)*r.uniform(7.,16.)+1.97
                p=np.stack([(82.+lump)*np.sin(angle),h,(93.34+lump)*np.cos(angle)-1.21],axis=1)
                n=unit(np.stack([np.sin(angle),-.12-.18*t,np.cos(angle)],1))
                width=[6.73,3.61,1.37,.267][layer]*r.uniform(.83,1.22)
                radius=width*np.interp(t,[.0,.16,.54,.771,1.],[.24,1.,.914,.714,.024])
                groom.lock(p,n,radius,r.normal(.036+layer*.027,.051),.61+.24*np.sin(t*pi),
                           swing=.381*t**1.63,slim=3 if layer<2 else 2,depth=.63)


def wrap(add,pearl):
    # A narrow working band, twisted over his left temple and tied over
    # the ear. Join the scalp to an opaque underlayer below the loose curls.
    def grid(w,h):
        a,t=np.meshgrid(np.linspace(0.,tau,w),np.linspace(.0,1.,h),indexing='ij')
        k=np.arange(a.size).reshape(a.shape)[:-1,:-1].ravel()
        faces=np.vstack([np.stack((k,k+1,k+h),1),np.stack((k+h,k+1,k+h+1),1)])
        return a.ravel(),t.ravel(),faces

    a,t,faces=grid(79,20)
    p,n=dome(a,-.503+2.074*t,-.001-1.4*(1.-t))
    p[:,2]+=.3
    add(p*.001+PIVOT,n,faces,.857,uv=np.stack((a/tau,t),1))
    # Build the bottom and top edges into the cross section. The double
    # pleat occupies most of the depth, the hem is two separate passes.
    for turn in range(3):
        a,t,faces=grid(121,14)
        s=t*tau
        w=1.18*np.sin(2.*a)+.87*np.sin(4.*a-.43)
        seam=np.cos(a-.73)
        if turn==0:
            height=field(a)+15.36*np.sin(s)+1.36*w
            thickness=.33+5.61*np.cos(s)+.817*w
        else:
            sign=1 if turn==1 else -1
            height=field(a)+6.61*np.sin(s)+sign*(7.47*seam+1.46*w)
            thickness=3.54+4.48*np.cos(s)+.612*w+.93*sign*np.sin(a+.18)
        d=np.stack((np.sin(a),.0*a,np.cos(a)),1)
        n=d*np.cos(s[:,None])+np.sin(s[:,None])*[.0,1.,.0]
        p=d*(np.array([87.8,.0,101.92])+thickness[:,None])
        p[:,1]=height
        p[:,2]-=1.17
        add(p*.001+PIVOT,n,faces,1.,uv=np.stack((a/tau,t),1))

    for edge in (-1.,1.):
        a,t,faces=grid(135,7)
        s=t*tau
        w=1.18*np.sin(2.*a)+.87*np.sin(4.*a-.43)
        h=field(a)+edge*13.01+1.36*w
        d=np.stack([np.sin(a),.0*a,np.cos(a)],1)
        n=d*np.cos(s[:,None])+np.sin(s[:,None])*[.0,1.,.0]
        p=d*(np.array([90.9,.0,105.41])+.807*w[:,None])
        p[:,1]=h
        p[:,2]-=1.17
        add((p+1.23*n)*.001+PIVOT,n,faces,.0)

    for side in (-1.,1.):
        pt=np.array([side*.0798,1.689,.0051])
        pearl(pt,[.0048,.00563,.005],.0,True,9)
        pearl(pt+[side*.0031,.0,.0036],.00365,.64,True,8)
        pearl(pt+[.0,-.00651,.0],.00263,.0,True,7)
    # Sew three small pieces of hammered bronze on the binding.
    for i in [-1,0,1]:
        a=.69+.132*i
        n=np.array([np.sin(a),.0,np.cos(a)])
        origin=np.array([.0957*n[0],field(a)*.001,.1104*n[2]-.00117])+PIVOT
        pearl(origin,.00673 if i==0 else .0038,.0)
        if i==0:pearl(origin+n*.0047,.00489,.64)
