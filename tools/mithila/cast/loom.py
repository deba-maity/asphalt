"""Mithila woven silks, drawn at four samples per texel.

The gold yarn mask controls both the design and the grazing response in
WebGL. Red and blue-green versions share the same weave and raised seams.
"""
from surface import ART,CACHE,Image,np
from scipy.ndimage import gaussian_filter
from math import tau,cos,sin
import cv2
from pathlib import Path


class Loom:
    def __init__(self,w,h):
        self.x=w
        self.y=h
        self.page=np.zeros((h*2,w*2),np.uint8)

    def pt(self,a):
        return np.rint(np.asarray(a)*2.).astype(np.int32)

    def line(self,p,width,value=255,closed=False):
        cv2.polylines(self.page,[self.pt(p)],closed,value,max(1,round(2*width)),cv2.LINE_AA)

    def dot(self,c,r,v=255):
        cv2.circle(self.page,tuple(self.pt(c)),round(r*2),v,-1,cv2.LINE_AA)

    def ring(self,c,r,w,v=255):
        cv2.circle(self.page,tuple(self.pt(c)),round(r*2),v,max(1,round(w*2)),cv2.LINE_AA)

    def petal(self,root,end,breadth,shear=0.,v=255,openwork=True):
        a=np.asarray(root)
        b=np.asarray(end)
        tangent=b-a
        perpendicular=np.array([-tangent[1],tangent[0]])/max(.001,np.linalg.norm(tangent))
        t=np.linspace(0.,1.,22)
        pos=a+(b-a)*t[:,None]+np.sin(np.pi*t)[:,None]*shear*perpendicular
        reach=(np.sin(t*np.pi)**.72*(1.19-.52*t)*breadth)[:,None]*perpendicular
        cv2.fillPoly(self.page,[self.pt(np.vstack((pos-reach,(pos+reach)[::-1])))],v,cv2.LINE_AA)
        if openwork and breadth>1.9:
            self.line(pos[3:-5],max(.62,breadth*.42),0)
            self.line((pos[10],pos[14]+.89*reach[14]),max(.57,breadth*.19),90)

    def blossom(self,x,y,r,k=8,offset=.0):
        for a in np.linspace(.0,tau,k,endpoint=False)+offset:
            coset=np.array([cos(a),sin(a)])
            self.petal([x,y]+.14*r*coset,[x,y]+r*coset,.201*r,.089*r)
            self.dot([x,y]+.69*r*np.array([cos(a+np.pi/k),sin(a+np.pi/k)]),max(.83,.043*r),205)
        self.dot((x,y),r*.38,9)
        self.ring((x,y),r*.326,max(.8,.051*r))
        self.dot((x,y),r*.167,233)
        if r>14:self.dot((x-.015*r,y-.035*r),r*.067,49)

    def curve(self,x,y,span,h,radius,sign=1):
        # A tendril ending in a small inward spiral.
        t=np.linspace(.0,1.,86)
        arc=t*1.48*np.pi
        base=np.column_stack((x+sign*t*span,y+h*(np.sin(arc-.4)+.389)))
        self.line(base,2.0)
        end=base[-1]
        a=np.linspace(-1.7,5.3,80)
        q=(1.-(a-a[0])/(a[-1]-a[0])*.79)*radius
        curl=np.column_stack((q*np.cos(a)*sign,q*np.sin(a)))
        self.line(curl-curl[0]+end,1.83)
        self.dot(curl[-1]-curl[0]+end,1.99)
        for index,flip in [(12,1),(25,-1),(37,1),(49,-1),(59,1)]:
            root=base[index]
            tip=base[index+10]+np.array([sign*6.,flip*h*.92])
            self.petal(root,tip,4.1,flip*3.)

    def cords(self,y,pitch=16):
        self.line([(0,y-6),(self.x,y-6)],1.45)
        self.line([(0,y+6),(self.x,y+6)],1.45)
        for x in range(-pitch,self.x+pitch,pitch):
            self.line([(x,y),(x+pitch*.5,y-3.2),(x+pitch,y),(x+pitch*.5,y+3.2)],1.21,229,True)
            self.dot((x+pitch*.5,y),1.14,186)

    def steps(self,y,amp,step,side):
        for x in range(-step,self.x+step,step):
            points=[(x,y),(x+step*.5,y+side*amp),(x+step,y)]
            self.line(points,1.75,240)
            self.petal([x+step*.5,y+side*3],[x+step*.5,y+side*amp*.67],2.71,0.,224,False)
            self.dot((x+step*.5,y+side*(amp+4)),1.55)

    def wrap(self):
        for y,weight in [(6,4),(14,1),(37,3),(101,3),(107,1),(414,1),(421,3),(471,4),(503,4)]:
            self.line([(0,y),(self.x,y)],weight)
        self.cords(25)
        self.cords(488)
        for x in range(-96,self.x+97,96):
            self.blossom(x,69,25.8,8,.5)
            self.line([(x+22,69),(x+48,47),(x+74,69),(x+48,91)],2.,255,True)
            self.petal([x+48,86],[x+48,53],8.,-1.)
            self.petal([x+48,86],[x+29,68],4.,-4.)
            self.petal([x+48,86],[x+67,68],4.,4.)
            self.blossom(x+18,446,19.,6)
            self.curve(x+31,446,61,9.,6.)
        self.steps(115,18,32,1)
        self.steps(407,17,32,-1)
        for i,x in enumerate(range(-192,self.x+193,192)):
            cy=251+20*(-1)**i
            self.curve(x+28,cy,118,21.,13)
            self.curve(x-28,cy-8,100,-17.,11,-1)
            self.blossom(x,cy,42.,10,.23)
            for j in range(2):
                dx=x+96*j
                self.petal([dx+43,187],[dx+63,159],5.1,-4.)
                self.dot((dx+49,161),2.2)
                self.petal([dx+51,334],[dx+29,367],5.1,3.)
                self.dot((dx+44,361),2.15)

    def belt(self):
        for y,weight in [(4,3),(12,2),(40,4),(51,1),(135,1),(144,4),(177,2),(197,2),(233,1),(246,3)]:
            self.line([(0,y),(self.x,y)],weight)
        self.cords(26)
        self.cords(218)
        for x in range(-112,self.x+113,112):
            self.blossom(x,92,38.,9,.16)
            self.ring((x,92),41.,1.7,190)
            self.petal([x+56,126],[x+56,62],10.,6.)
            self.dot((x+56,56),2.5,242)
            self.dot((x+56,131),1.94,242)
            self.petal([x+22,188],[x+78,188],4.2,4.,188)
            self.dot((x+4,188),2.,201)
        self.steps(155,12,28,1)

    def lower(self):
        # Both leg panels carry a small raised line above the woven hem.
        for y,w in [(11,3),(21,2),(65,3),(72,1)]:
            self.line([(0,y),(self.x,y)],w)
        for x in range(0,self.x+1,32):
            self.blossom(x,43,14.,6,.28)
        for u in (.235,.755):
            x=int(self.x*u)
            for delta in (-16,-11,11,16):
                self.line([(x+delta,0),(x+delta,self.y)],2,224)
            for y in range(0,self.y+1,32):
                self.petal([x,y+11],[x,y-11],5.,2.)
                self.dot((x,y+16),2.)
        for y in range(130,self.y,97):
            for x in range((y//97%2)*64,self.x+1,128):
                if min(abs(x/self.x-u) for u in (.235,.755))>.034:
                    self.blossom(x,y,8.,6)

    def finish(self,label,colour,foil,seed,base_name='road-rama',thread_name='road'):
        w,h=self.x,self.y
        rng=np.random.default_rng(seed)
        y,x=np.mgrid[0:h,0:w].astype('f')
        u,v=x/w,y/h
        brocade=cv2.resize(self.page,(w,h),interpolation=cv2.INTER_AREA)/255.
        wave=np.sin(tau*(3.*u+1.27*v))
        # Bias and damask weave. The two thread directions trade highlights.
        weft=.5+.5*np.cos(tau*(x*.231+y*.089+.23*wave))
        warp=.5+.5*np.sin(tau*(y*.283-x*.035-.14*wave))
        detail=.5*np.sin(19.*tau*u)*np.sin(tau*v*11.)+.5*np.cos(tau*(27.*u-12.*v))
        low=gaussian_filter(rng.normal(size=(h,w)),(7.3,1.63),mode='wrap')
        low/=low.std()
        coarse=.39*np.sin(tau*(u*3.+np.sin(v*tau)*.76))+np.sin(v*tau*4.8+1.42*wave)
        dark=np.zeros_like(x)
        if label=='sari':
            band=np.minimum(abs(y-844.8),abs(y-1269.76))
            dark=np.where((y>=32)&(y<=106),1.,.0)
            dark=np.where((y>=763)&(y<=804),.83,dark)
            dark=np.where((band>=13)&(band<=76),1.,dark)
            dark=np.where((band>=83)&(band<=96),.56,dark)
        if label=='wrap':
            dark=((v>.076)&(v<.199))|((v>.82)&(v<.921))
            dark=dark.astype('f')
        if label=='girdle':
            dark=((v>.17)&(v<.536)).astype('f')
        if label=='dhoti':
            dark=((v>.01)&(v<.067)|(abs(u-.235)<.014)|(abs(u-.755)<.014)).astype('f')
        dye=.982+.056*coarse+.042*detail+.024*low
        if label=='dhoti':
            # The front spans most of a thigh. Long vertical undulations
            # read as pressed folds there, while the bias weave stays fine.
            t=u+.0036*np.cos(tau*(v*1.26+u*2.))+.0061*np.sin(tau*(v-.36)*1.74)
            valleys=(.5+.5*np.cos(17.*tau*t+np.sin(7.*tau*u)))**4
            crests=np.sin(21.*tau*t+.84*np.sin(v*tau))
            dye=.997-.053*valleys+.015*crests+.012*coarse+.008*detail+.009*low
        if label in ('sari','choli'):
            dye=.981+.029*coarse+.016*detail+.017*low
        body=np.asarray(colour)*dye[:,:,None]
        edge=np.asarray([117.,41.,25.]) if label=='dhoti' else np.asarray([66.,41.,32.])
        if label=='sari':edge=np.asarray([59.,9.,29.])
        body+=dark[:,:,None]*(edge-body)*(.76 if label=='dhoti' else .61)
        foot=np.maximum(.0,gaussian_filter(brocade,2.)-brocade)
        body*=1.-foot[:,:,None]*.53
        shade=.82+.114*warp+.18*weft+.037*detail+.034*low
        base=body+brocade[:,:,None]*(shade[:,:,None]*foil-body)
        base+=(2.3*(weft+warp-1.)+rng.normal(.0,1.11,(h,w)))[:,:,None]
        # Yarn height, border seams and unobtrusive compression ripples.
        surface=.61*gaussian_filter(brocade,.764)+.17*dark
        if label=='dhoti':
            surface+=.023*low+.041*(weft+warp)+.079*crests-1.07*valleys
        else:
            surface+=.47*np.sin(18.*tau*v+.91*wave)+.135*low+.091*(weft+warp)
            surface+=1.81*np.sin(v*tau*3.11+.21*wave)
        dy,dx=np.gradient(surface)
        relief=np.stack((.5-.53*dx,.5+.53*dy,brocade),axis=-1)
        for name,field,quality in [(base_name+'-'+label,base,94),(thread_name+'-'+label+'-weave',relief*255,96)]:
            path=ART/(name+'.webp')
            Image.fromarray(np.uint8(np.clip(field,0,255))).save(path,quality=quality,method=5)
            print(name,path.stat().st_size,flush=True)


def silk():
    cv2.setNumThreads(1)
    for label,dim,thread,foil,seed in [
            ('wrap',(1536,512),[18.,82.,78.],[220.,162.,76.],911),
            ('girdle',(1792,256),[21.,72.,69.],[227.,166.,76.],601),
            ('dhoti',(1024,1024),[219.,143.,46.],[246.,185.,88.],422)]:
        loom=Loom(*dim)
        getattr(loom,{'wrap':'wrap','girdle':'belt','dhoti':'lower'}[label])()
        loom.finish(label,thread,foil,seed)


if __name__=='__main__':
    silk()
