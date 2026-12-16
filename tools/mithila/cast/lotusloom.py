"""Lotus and river vine borders for the two Mithila costumes."""
from loom import Loom,cv2,tau,np


def lotus(l,x,y,r,d=1.):
    def at(a,b):return (x+a*r,y+b*d*r)
    l.petal(at(.0,.09),at(.0,1.),r*.152,.0,255)
    for sign in [-1.,1.]:
        l.petal(at(.051*sign,.06),at(.492*sign,.86),r*.126,-sign*r*.057,241)
        l.petal(at(.12*sign,.058),at(.87*sign,.47),r*.108,-sign*r*.058,241)
        l.petal(at(.01*sign,.0),at(.96*sign,.042),r*.084,-sign*r*.049,232,False)
        l.dot(at(.475*sign,.335),r*.057,143)
        l.dot(at(.73*sign,.821),r*.053,251)
        l.line([at(.69*sign,.251),at(.982*sign,.29),at(.997*sign,.413)],1.31,215)
    l.dot(at(.0,-.064),r*.117)
    l.dot(at(.0,-.064),r*.054,31)


def sari():
    l=Loom(1536,1280)
    def bar(y,w=2.,v=255):
        l.line([(0,y),(l.x,y)],w,v)
    for h,b in [(11,7.),(17,1.),(31,3.),(38,1.),(101,1.),(107,3.),(114,1.2),(758,2.),(765,3.),(803,4.),(814,6.)]:
        bar(h,b)
    l.cords(24,16)
    l.cords(126,24)
    l.steps(137,13,32,1)
    for x in range(-96,l.x+97,96):
        lotus(l,x,46,46.)
        l.blossom(x+48,80,13.4,7)
        l.blossom(x,94,3.,5)
        l.curve(x-9,98,44,-6.,4.2)
        l.curve(x+7,91,42,-6.,4.,-1)
        l.blossom(x,784,16.5,8)
        l.curve(x+14,782,70,9.,7.)
    for j,y in enumerate(np.arange(203,754,74)):
        for x in np.arange(-64,l.x+128,128)+64*(j%2):
            # Scatter small florets between the larger alternating buti.
            if j%3==0:lotus(l,x,y-8.,17.)
            else:l.blossom(x,y,11.9,7,.41*j)
            for a in [-1.,1.]:
                l.dot((x+a*24.,y),1.49,141)
            l.dot((x+64,y),1.7,211)
            l.ring((x+64,y),3.5,.87,155)
    for y,d in [(845.,1.),(1270.,-1.)]:
        for a,w in [(1,9),(11,3.6),(18,2.1),(72,2.3),(80,5),(101,2.7)]:
            bar(y+a*d,w)
        for x in range(-48,l.x+49,48):
            # The shoulder warp is twice as dense as the lower band.
            yc=y+45*d
            l.line([(x,y+19*d),(x+24,yc),(x,y+71*d),(x-24,yc)],1.81,218,True)
            l.petal((x,y+23*d),(x,y+68*d),5.74,.81)
            for sign in [-1.,1.]:
                l.petal((x,y+32*d),(x+15*sign,yc),3.86,sign*1.31,222,False)
                l.petal((x,y+60*d),(x+15*sign,yc),3.86,-sign*1.31,222,False)
            l.dot((x+24,y+31*d),3.9)
            l.dot((x+24,y+59*d),3.9)
        l.cords(y+91*d,16)
        l.steps(y+106*d,21.,32,d)
    for x in range(-128,l.x+129,128):
        l.blossom(x,1057,33.5,8,.311)
        for a in [-1.,1.]:
            l.petal((x+a*34,1057),(x+a*54,1011),6.12,-5.5*a,168)
            l.petal((x+a*34,1057),(x+a*54,1103),6.12,5.5*a,168)
            l.dot([x+a*27,1057],3.)
        l.line([(x+50,1057),(x+64,1038),(x+78,1057),(x+64,1076)],2.,229,True)
        l.dot((x+64,1057),4.)
    l.finish('sari',[176.,31.,34.],[239.,181.,85.],116,'sita','sita')


def choli():
    l=Loom(512,512)
    for j,y in enumerate(range(-64,577,64)):
        for x in range(-64,577,64):
            s=x+32*(j%2)
            l.blossom(s,y,9.52,6,offset=.04*j)
            for sign in [-1,1]:
                l.petal((s+sign*6,y+10),(s+sign*10,y+22),2.1,1.51*sign,139,False)
                l.dot([s+sign*22,y-8.],1.87,149)
                l.dot([s+sign*16,y+15.],1.18,122)
    l.page=np.uint8(l.page.astype(float)*.713)
    l.finish('choli',[117.,21.,37.],[216.,138.,75.],638,'sita','sita')


if __name__=='__main__':
    cv2.setNumThreads(1)
    sari()
    choli()
