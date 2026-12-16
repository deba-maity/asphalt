"""Groom facial and scalp hair directly on the posed character's own skin.
One strip per curl or tapered wisp. Centres follow the scanned hairline.
"""
from surface import *
from scipy.interpolate import CubicSpline
from scipy.ndimage import map_coordinates
from portrait import expression_delta
from argparse import ArgumentParser
from math import pi,tau
import struct

class Groom:
    def __init__(self,role,seed=224):
        self.rng=np.random.default_rng(seed)
        self.role=role
        src=Source(ART/(role+'-portrait.glb'))
        pr=next(parts(src))[1]
        g=Surface.read(src,pr)
        at=Atlas(g,768,np.all(g.uv[g.tri,0]>=0,axis=1))
        self.pos=at.raster(at.p,padding=44)
        self.norm=at.raster(at.n,padding=44)
        # Ten sampled facial landmarks control the chin, cheeks, lip,
        # paired brows and the two ends of the moustache.
        anchors=np.array([[.5,.152],[.5,.472],[.405,.431],[.595,.431],
                          [.479,.382],[.521,.382],[.419,.239],[.581,.239],
                          [.453,.408],[.547,.408]])
        dist=np.linalg.norm(g.uv[None]-anchors[:,None],axis=-1)
        width=np.array([.017,.02,.021,.021,.010,.010,.016,.016,.011,.011])
        w=np.exp(-.5*(dist/width[:,None])**2)
        w=w/w.sum(1,keepdims=True)
        w[0]=0.
        self.anchors=np.stack([w@expression_delta(src,tar['POSITION']) for tar in pr['targets']])
        self.chunks=[]
        self.ids=[]
        self.count=0

    def sample(self,u,v):
        uv=np.stack(np.broadcast_arrays(v,u),0)*self.pos.shape[0]-.5
        def read(f):
            return np.stack([map_coordinates(f[:,:,k],uv,order=1,mode='nearest') for k in range(3)],-1)
        return read(self.pos)*1000.,unit(read(self.norm))

    def lock(self,path,direction,radius,level=.5,light=.8,driver=0.,swing=.0,slim=3,depth=.47,tint=.0,variation=.04):
        # All distances in millimetres. Tangents follow the flow of the strand.
        r=self.rng
        k=len(path)
        t=np.linspace(0.,1.,k)
        flow=unit(np.gradient(path,axis=0))
        width=unit(np.cross(flow,direction))
        out=unit(np.cross(width,flow))
        across=np.linspace(-1.,1.,slim)
        q=np.broadcast_to(across,(k,slim))
        normal=unit(out[:,None]+width[:,None]*(1.9*depth*q[:,:,None]))
        axis=np.broadcast_to(flow[:,None],normal.shape)
        arc=width[:,None]*q[:,:,None]+depth*(1.-q*q)[:,:,None]*out[:,None]
        pos=path[:,None]+arc*np.broadcast_to(radius,(k,))[:,None,None]
        length=np.linalg.norm(np.diff(path,axis=0),axis=1).sum()
        def value(v):
            return np.broadcast_to(np.broadcast_to(v,(k,))[:,None],(k,slim))[:,:,None]
        # Sample a different part of the same microscopic fibre map per lock.
        u=r.random()+q*np.mean(radius)*.0046
        v=r.random()+t*length*.00133
        melanin=value(level)+r.normal(0.,variation,size=(1,slim,1))
        blob=np.concatenate((pos*.001,normal,axis,value(1.),u[:,:,None],value(v),
                             value(driver),value(swing),melanin,value(light),value(t),value(tint)),axis=2)
        blob[:,:,14:]=np.clip(blob[:,:,14:],0.,1.)
        self.chunks.append(blob.reshape(-1,18))
        grid=self.count+np.arange(k*slim).reshape(k,slim)
        a=grid[:-1,:-1].ravel()
        self.ids.append(np.stack((a,a+1,a+slim, a+1,a+slim+1,a+slim),1).ravel())
        self.count+=k*slim

    def export(self,label):
        x=np.vstack(self.chunks).astype('<f4')
        indices=np.concatenate(self.ids).astype('<i4')
        assert np.isfinite(x).all() and len(x)>indices.max() and len(x)<150000
        print(self.role,len(x),'vertices',len(indices)//3,'faces',len(self.chunks),'locks')
        with open(CACHE/(label+'-'+self.role+'-groom.bin'),'wb') as f:
            f.write(struct.pack('<II',len(x),len(indices)))
            for arr in (x[:,:3],x[:,3:6],x[:,6:10],x[:,10:12],x[:,12:14],x[:,14:],indices,self.anchors.astype('<f4')):
                f.write(np.ascontiguousarray(arr).tobytes())

    def beard(self,length=44.,width=1.,silver=.633):
        r=self.rng
        # These three nested layers have independent curves. A loose,
        # irregular outer line catches the light above the deep lining.
        for layer,num,half in [(0,45,6.2),(1,67,2.79),(2,115,1.04),(3,205,.268)]:
            for a in (np.arange(num)+r.uniform(.02,.98,num))/num*2.-1.:
                k=[13,15,12,11][layer]
                t=np.linspace(0.,1.,k)
                side,u=np.sign(a),abs(a)
                origin=[.474,.459,.442,.438][layer]-[.032,.052,.058,.073][layer]*smooth(u,.24,.88)
                origin+=r.normal(.003,.0126 if layer>1 else .006)
                if u<.29:origin=max(origin,.447)
                if u>.58 and layer==3 and r.random()<.59:origin-=r.uniform(.012,.051)
                root,n=self.sample(.5+.172*a*(1.-.046*t),origin+t*.03)
                anchor=root[0]
                depth=[-11.,-4.7,-.82,1.1][layer]
                front=113.-64.*u**1.73+depth+r.normal(.0,3.62)
                fall=length*(1.-u**2.36)+9.*u
                fall*=r.uniform(.78,1.17)
                fall+=(4.61*np.sin(16.*a)-5.1*np.cos(6.4*a))
                tail=np.array([29.*a*width+r.normal(0.,1.8),-17.-fall,front])
                tail[2]-=r.uniform(2.,10.)
                path=mix(anchor,tail,t)
                axis=np.array([a*.965,-.05,1.-.66*u])
                axis=axis/np.linalg.norm(axis)
                path+=np.sin(t*3.14159)[:,None]*(axis[None]*[6.39,9.18,11.26,11.58][layer])
                path[:,0]+=np.sin(t*2.98)*a*2.94
                # A soft S around the jaw followed by a wave in the
                # unsupported part. Nearby hairs share the same main curl.
                base=1.21*np.cos(10.*a)+a*4.
                delta=r.uniform(.03,1.41)
                theta=t*(7.31+np.sin(a*4.)*1.49)+base+delta
                path[:,0]+=(np.sin(theta)*3.32+np.sin(2.31*theta+delta)*.596)*t**.641
                path[:,2]+=np.cos(theta)*1.67*t**.796
                path[:,0]-=np.sign(a)*t**3.1*r.uniform(.1,4.3)
                path[:,2]+=smooth(t,.57,1.)*u*4.
                path-=n[0]*np.exp(-t*16.)[:,None]*1.07
                normal=unit(np.broadcast_to(axis,path.shape)+.24*n)
                radius=half*np.interp(t,[0.,.12,.39,.66,.87,1.],[.063,.64,1.,.79,.32,.0089])
                level=silver-[.183,.038,-.031,-.076][layer]+r.normal(.0,.148)
                level+=.071*np.sin(a*18.)-.031*np.cos(a*6.31)
                ao=.77+.207*smooth(t,.0,.40)-.081*smooth(t,.6,1.)
                ao*=([.674,.93,.981,1.03][layer])
                driver=(2 if side<.0 else 3)+.925*smooth(t,.0,.82)*(1.-u)
                if u<.244:driver=t*.0+1.
                self.lock(path,normal,radius,level,ao,driver,(t**1.83)*(1.-u*.44)*length/65.,
                          [4,3,2,2][layer],[.48,.52,.47,.25][layer],tint=.0)

    def whiskers(self,silver=.629,scale=1.):
        r=self.rng
        for side in [-1,1]:
            for layer,num in [(0,19),(1,28),(2,20)]:
                for a in (np.arange(num)+r.random(num))/num:
                    k=9 if layer==0 else 7
                    t=np.linspace(0.,1.,k)
                    u0=.002+.036*a
                    v0=.373+.012*a-.003*np.sin(a*np.pi)+r.normal(0.,.0025)
                    u1=.010+.052*a+.005*np.sin(np.pi*a)+r.normal(.0,.0034)
                    v1=.397+.04*smooth(a,.32,.97)+r.normal(.0,.0033)
                    u=.5+side*(u0+(u1-u0)*t**1.39)
                    v=v0+(v1-v0)*t
                    path,n=self.sample(u,v)
                    phase=r.uniform(.0,tau)
                    heft=.7+r.uniform(.83,2.54)
                    shift=heft*np.sin(t*2.4)+.51*np.sin(t*6.+phase)
                    path+=n*(shift-smooth(t,.73,1.)*.21)[:,None]*scale
                    path[0]-=n[0]*1.3
                    path[:,0]+=t**2*side*(.97+2.1*a)
                    path[:,1]+=(.949+1.26*a)*np.sin(t*4.84)*t
                    radius=[1.16,.59,.185][layer]*np.interp(t,[0.,.13,.67,1.],[.23,1.,.74,.067])
                    driver=(4 if side<0 else 5) if a<.61 else (8 if side<0 else 9)
                    self.lock(path,n,radius,silver+r.normal(-.02,.114),.82+.15*smooth(t,.0,.693),
                              driver=driver,slim=3 if layer<2 else 2,depth=.59)
            for idx in range(34):
                t=np.linspace(0.,1.,6)
                a=r.uniform(.0,1.)
                u=.5+side*(.019+.091*a+t*.015)
                v=.248-.016*np.sin(a*2.98)+r.normal(.0,.004)-.008*t+.008*a*t*t
                path,n=self.sample(u,v)
                path+=n*(1.6*np.sin(t*np.pi)+.64*t)[:,None]
                path[0]-=n[0]*.79
                self.lock(path,n,r.uniform(.08,.21)*(1.-t**2.84),silver+r.normal(-.157,.136),
                          .74+.12*t,driver=6 if side<0 else 7,slim=2,depth=.47)

    def silver_wave(self,silver=.41):
        # Tapered sideburns and fine return curves. The original scalp remains
        # visible between the locks and provides the colour of the very roots.
        r=self.rng
        for side in [-1,1]:
            for layer,count in [(0,19),(1,29),(2,56)]:
                for j in range(count):
                    a=r.uniform(.0,1.)
                    k=12 if layer==0 else 9
                    t=np.linspace(0.,1.,k)
                    root=.265+.161*a
                    h=.248-.155*a+r.normal(.0,.0092)
                    end_u=.128+.138*a+r.normal(.0,.019)
                    u=root+(end_u-root)*(.59*t+.41*t*t)
                    v=h+(.067-h)*t+.024*np.sin(1.87*np.pi*t)
                    v+=.0054*np.sin(r.random()*tau+t*14.)*np.sin(t*np.pi)
                    path,n=self.sample(.5+side*(.5-u),v)
                    if np.max(np.linalg.norm(np.diff(path,axis=0),axis=1))>42.:continue
                    lift=r.uniform(.24,1.69)+layer*.53
                    path+=n*(lift*np.sin(np.pi*t)**.632)[:,None]
                    path[0]-=n[0]
                    path[-1]-=n[-1]
                    radius=[.53,.293,.128][layer]*np.interp(t,[0.,.29,.73,1.],[.047,1.,.87,.036])
                    self.lock(path,n,radius,silver+r.normal(.0,.138),.67+.239*np.sin(np.pi*t),
                              slim=3 if layer==0 else 2,depth=.26,tint=.8)
            for j in range(19):
                a=r.uniform(.0,1.)
                t=np.linspace(0.,1.,7)
                path,n=self.sample(.5+side*(.211-.011*a-.006*t),.269+.073*t+.025*a)
                path+=n*(.12+1.74*np.sin(np.pi*t))[:,None]
                self.lock(path,n,r.uniform(.079,.227)*(1.-t**1.84),silver+r.normal(.097,.16),.86,
                          slim=2,depth=.36,tint=.38)


    def close_trim(self,silver=.473,coarse=.84):
        # The king wears a short, trimmed jawline. Keep a clear strip of
        # skin under the lip. Only shorter pale hairs cross onto his cheeks.
        r=self.rng
        for side in [-1.,1.]:
            for layer,count in [(0,24),(1,140),(2,305)]:
                for u in r.uniform(.0,.214,count):
                    t=np.linspace(.0,1.,7 if layer<2 else 5)
                    # Density follows the painted stubble. Include the small
                    # central patch immediately below the lower lip.
                    edge=.463-.149*smooth(u,.057,.217)
                    if u<.014:edge=.434
                    if u<.067 and u>.016:edge=.464
                    end=.527-.022*smooth(u,.014,.21)
                    v0=r.uniform(edge,min(end-.008,edge+.093))
                    distance=r.uniform(.007,.022)*(1.07 if layer==0 else 1.)
                    if v0>.503:distance*=.52
                    v=v0+t*distance
                    u1=u+t*(r.uniform(-.004,.004)-.013*smooth(u,.116,.212))
                    path,n=self.sample(.5+side*u1,v)
                    if np.linalg.norm(path[-1]-path[0])>22.:continue
                    delay=r.uniform(.0,tau)
                    thick=r.uniform(.87,1.72)*[1.24,1.16,.89][layer]
                    thick*=.67+.55*smooth(v0,.37,.47)
                    shift=(np.sin(t*2.57)*thick+t*.57)*coarse
                    path+=n*shift[:,None]
                    path[0]-=n[0]*.81
                    path[:,0]+=.386*np.sin(t*5.6+delay)*t
                    path[:,1]-=t*t*r.uniform(.39,2.61)*coarse
                    if u>.112:path[:,0]-=side*t*t*.86
                    radius=[.486,.235,.106][layer]*np.interp(t,[0.,.19,.63,1.],[.09,1.,.64,.04])
                    tone=silver+r.normal([-.085,.034,.132][layer],.112)-.053*smooth(u,.12,.2)
                    tone=np.clip(tone-.043*(1.-smooth(v0,.34,.49)),.013 if silver<.2 else .384,.956)
                    driver=(2 if side<0 else 3)+.84*(1.-smooth(u,.066,.174))
                    if u<.051:driver=1.
                    self.lock(path,n,radius*coarse,tone,.701+.23*t,driver=driver,
                              swing=.043*t*t,slim=3 if layer==0 else 2,depth=.39)

    def swept_back(self,silver=.32,length=1.):
        # Low waves under the back of the diadem. Break their outline
        # where the temple meets the sideburn and behind the ears.
        r=self.rng
        for side in [-1.,1.]:
            for layer,count in [(0,14),(1,29),(2,53)]:
                for h in r.uniform(.0,1.,count):
                    t=np.linspace(.0,1.,13 if layer<2 else 8)
                    start=.083+.12*h
                    u=.5+side*(.274+.188*h+.042*t+.029*np.sin(t*4.4))
                    v=start+t*(.365+.082*h-start)+.012*np.sin(6.51*t)
                    path,n=self.sample(u,v)
                    if np.max(np.linalg.norm(np.diff(path,axis=0),axis=1))>31.:continue
                    phase=r.uniform(.0,tau)
                    fullness=1.61*np.sin(t*2.92)+1.2*t+.575*np.sin(12.*t+phase)*t
                    fullness*=r.uniform(.7,1.56)
                    path+=n*fullness[:,None]
                    path[0]-=n[0]*1.6
                    path[:,0]+=side*2.6*np.sin(8.3*t+phase)*t
                    path[:,1]-=length*r.uniform(8.,18.)*t**3
                    path[:,2]-=3.19*np.sin(t*3.11)*t-2.1*t*t
                    radius=[2.95,.87,.21][layer]*np.interp(t,[.0,.18,.52,.84,1.],[.09,.92,1.,.51,.056])
                    self.lock(path,n,radius,silver+r.normal(.0,.125)+.04*layer,.73+.13*t,
                              swing=t**3*.21,slim=3 if layer<2 else 2,depth=.48,tint=.67)

    def white_beard(self):
        # Dasharatha's beard is full at the angle of his jaw and trimmed
        # round under the chin. Broad curls hold the silhouette. Fine silver
        # hairs follow the curve of a lifted cheek when he smiles.
        r=self.rng
        for side in (-1.,1.):
            for layer,count in [(0,33),(1,57),(2,113),(3,173)]:
                for a in (np.arange(count)+r.random(count))/count:
                    t=np.linspace(.0,1.,[11,11,9,8][layer])
                    lo=.445-.09*smooth(a,.181,.809)
                    if a<.097:lo=.428
                    if a>.795:lo-=.07*smooth(a,.795,.998)
                    lo+=r.normal(.0,.006)
                    root=lo+r.random()*[.047,.042,.062,.094][layer]
                    root=min(.488,root)
                    end=.496+r.uniform(-.011,.011)-.024*smooth(a,.51,1.)
                    u=.5+side*(.215*a-.028*a*t+.002*np.sin(np.pi*t)*a+.016*np.sin(t*pi*.5)*np.sin(a*pi))
                    v=root+(end-root)*t
                    if layer>1 and r.random()>.68:v=root+(end-root)*t*.55
                    path,n=self.sample(u,v)
                    if np.max(np.linalg.norm(np.diff(path,axis=0),axis=1))>29.:continue
                    axis=unit(np.array([side*.953*a,-.23,1.-.719*a]))
                    wave=r.uniform(.0,1.62)+7.64*a
                    ruffle=.92*np.sin(wave+2.*pi*t)+.43*np.cos(4.*pi*t+wave)
                    ruffle*=t**.61
                    fullness=[4.9,6.4,7.2,7.8][layer]*r.uniform(.71,1.081)
                    swell=fullness*np.sin(2.37*t)**.83
                    path+=axis*(swell+ruffle)[:,None]
                    path[:,0]+=side*(1.98*np.sin(wave+7.61*t)*t**.82-4.23*a*t**1.87)
                    path[:,2]+=np.sin(8.61*t+wave)*t*1.73
                    path[:,1]-=(6.21+r.uniform(.72,5.43)-4.24*a+2.*np.sin(wave))*t**1.48
                    path[:,2]-=13.*smooth(a,.59,1.)*(1.-t)*r.uniform(.41,1.23)
                    path[0]-=n[0]*1.18
                    driver=(2 if side<0 else 3)+(.25+.73*t)*(.91-.72*a)
                    if a<.221:driver=t*.0+1.
                    width=[5.28,2.68,.792,.208][layer]*np.interp(t,[.0,.19,.47,.82,1.],[.067,.90,1.,.67,.027])
                    tone=r.normal([.571,.668,.722,.759][layer],.086)+.054*np.cos(a*8.4)
                    ao=.706+.193*np.sin(2.32*t)+.023*layer
                    normal=unit(.38*n+.91*axis)
                    self.lock(path,normal,width,np.clip(tone,.28,.93),ao,driver,t*t*.16,
                              slim=3 if layer<2 else 2,depth=.43)

    def temples(self):
        r=self.rng
        for side in (-1.,1.):
            for i in range(77):
                t=np.linspace(.0,1.,9)
                a=(i+r.random())/77.
                u=.5+side*(.178+.033*a+.076*t)
                v=.235+.085*a-.037*t-.017*np.sin(5.43*t)
                path,n=self.sample(u,v)
                path+=n*(.86+1.3*np.sin(t*np.pi))[:,None]
                path[[0,-1]]-=n[[0,-1]]*1.43
                width=r.uniform(.11,.56)*np.sin(t*3.14)**.62
                self.lock(path,n,width,r.normal(.58+.193*a,.116),.89,slim=2,depth=.56)

    def topknot(self,rear=False):
        # Several coiled rope-like locks turn around the tilted axis of the bun.
        # Tuck both ends under the overlying return rather than capping the tips.
        r=self.rng
        centre=np.array([-.91,207.49,-31.])
        axis=unit(np.array([.072,.922,-.392]))
        if rear:
            centre=np.array([1.6,186.4,-55.2])
            axis=unit(np.array([-.041,.771,-.636]))
        right=unit(np.cross(axis,[0.,.0,1.]))
        front=unit(np.cross(right,axis))
        for layer,count in [(0,26),(1,59),(2,84),(3,104)]:
            for j in range(count):
                a=2.*pi*(j+r.uniform(-.219,.219))/count
                t=np.linspace(.0,1.,[23,18,15,13][layer])
                phase=r.random()*tau
                theta=phase+t*r.uniform(4.91,7.73)
                spiral=a+t*2.31
                if layer==0:spiral=a+.61*np.sin(theta)+.246*np.cos(theta*2.)
                major=28.1+2.1*np.sin(theta*2.0+1.1)+1.43*np.sin(3.*spiral)
                minor=18.32+layer*1.76+1.52*np.sin(theta*4.+phase)
                x=major+minor*np.cos(spiral)
                y=(28.+layer*.91)*np.sin(spiral)+4.46*np.sin(theta+1.07)
                y+=1.57*np.cos(theta*2.+.43)+.74*np.sin(4.*theta+phase)
                h=smooth(t,.0,.16)*(1.-smooth(t,.83,1.))
                x-=7.62*(1.-h)*np.cos(spiral)
                y-=9.4*(1.-h)*np.sin(spiral)
                radial=right*np.cos(theta[:,None])+front*np.sin(theta[:,None])
                path=centre+radial*x[:,None]+axis*y[:,None]
                n=unit(radial*np.cos(spiral)[:,None]+axis*(np.sin(spiral)*.732)[:,None])
                width=[6.68,2.69,1.12,.291][layer]
                level=.377+.054*np.sin(a)+r.normal(.0,.04 if layer==0 else .073)+.034*layer
                if rear:level=.229+.032*layer+r.normal(.0,.061)
                light=(.616+.27*h)*(.681+.27*smooth(x,14.,44.))
                light*=.81+.21*smooth(y,-27.,-6.)
                self.lock(path,n,width*(.067+.935*h),level,light,slim=[4,3,2,2][layer],
                          depth=[.43,.54,.41,.29][layer],tint=.87)
        # The hair is wrapped back under the knot. A narrow cord carries
        # the turns around its base and gives a visible contact edge.
        for j in range(6):
            t=np.linspace(.0,1.,39)
            angle=2.*pi*t+pi*.13*j
            radial=right*np.cos(angle[:,None])+front*np.sin(angle[:,None])
            radius=37.+1.56*np.sin(angle*2.+1.72)+r.normal(.0,.45)
            path=centre+radial*radius[:,None]+axis*(-22.+1.02*j+1.16*np.sin(angle*2.+.594))[:,None]
            self.lock(path,radial,1.,.161+.034*j,.791,slim=4,depth=.67,tint=.4)


    def underjaw(self,silver=.42):
        # The short hair beneath the chin closes the profile. Allow the
        # lower edge to diverge from the longer, more mobile front wave.
        r=self.rng
        for layer in (0,1,2):
            amount=[62,77,65][layer]
            for a in np.linspace(-1.,1.,amount)+r.normal(0.,.003,amount):
                u=abs(a)
                k=9
                t=np.linspace(0.,1.,k)
                start=.496-.046*u*u-.022*layer+r.normal(0.,.007)
                p,n=self.sample(.5+.177*a-t*.016*a,start+.06*t)
                z=75.+8.4*layer-40.*u**1.7+r.normal(0.,2.1)
                y=-52.+31.*u**2.65-5.3*layer+r.normal(0,2.4)
                tail=np.array([a*(26.+3.4*layer),y,z])
                path=mix(p[0],tail,t)
                crest=(2.36+2.5*layer)*np.sin(t*np.pi)
                path[:,0]+=crest*a+1.7*np.sin(t*5.61+13.*a)*t
                path[:,2]+=crest*.476+1.4*np.sin(t*5.78+2.55*a)*t
                path[0]-=n[0]*1.81
                normal=unit(mix(n,unit(np.array([1.36*a,-.194,.43])),smooth(t,.0,.69)))
                width=[4.62,3.14,.71][layer]*np.interp(t,[.0,.197,.628,.83,1.],[.37,.99,1.,.56,.031])
                hue=silver-.064+.095*layer+r.normal(.0,.084)
                driver=1. if u<.36 else (2 if a<0. else 3)+.88*smooth(t,.0,.95)*(1.-u)
                self.lock(path,normal,width,hue,.69+.18*t,driver=driver,
                          swing=t**1.79*(.33+.16*layer),slim=3 if layer==0 else 2,depth=.39)

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('role')
    args=cli.parse_args()
    groom=Groom(args.role)
    if args.role=='vishvamitra':
        groom.beard()
        groom.whiskers()
        groom.silver_wave()
        groom.topknot()
        groom.underjaw()
    elif args.role=='janaka':
        groom.close_trim(.57,.76)
        groom.whiskers(.493,.91)
        groom.silver_wave(.427)
        groom.swept_back(.418,.58)
    elif args.role=='ketu':
        from drummer import waves
        groom.close_trim(.032,1.02)
        groom.whiskers(.042,.727)
        groom.silver_wave(.046)
        waves(groom)
    elif args.role=='dasharatha':
        groom.white_beard()
        groom.whiskers(.693,1.02)
        groom.silver_wave(.271)
        groom.swept_back(.249,.63)
        groom.temples()
        groom.topknot(True)
    else:raise KeyError(args.role)
    groom.export(args.label)
