"""Pleated cotton laid around the head, with a bound selvedge and a tuck at the ear."""
import numpy as np
from math import sin, cos, pi
from action import tint,norm
from couture import open_sheet
from armour import arc
from jewels import colours,signet


def hem(g,centre,band,k,mat,shade,gold,thread,formal):
    # The bottom of a strip overlaps the one beneath it. Let the folds
    # tighten above the brow, loosen on the sides and close at the crown.
    t=np.linspace(-pi,pi,117,endpoint=False)
    points=np.stack([centre(a) for a in t])
    outward=np.column_stack((np.sin(t),np.zeros_like(t),np.cos(t)))
    half=.0084 if band else .0121
    shift=.0012*np.sin(7.*t+.76*k)+.0005*np.cos(11.*t+.2*k)
    radius=.0066 if band else .0111
    if k>6:
        # Close the overhang on the upper edge of the turban.
        outward=norm(outward+[0.,(k-6)*.27,.0])
    def ridge(v):
        pleat=.00067*np.sin(16.*t+v*1.7+.61*k)*sin(pi*v)
        height=half*(v-.13)+.00063*np.sin(t*4.+v+.47*k)
        edge=.00115*cos(5.71*v)-.0036*v*v-.0049*max(.0,abs(v)-.86)*9.
        offset=radius+edge+shift+pleat
        return points+height[:,None]*[0.,1.,0.]+outward*offset[:,None]
    p=np.stack([ridge(v)for v in np.linspace(-1.,1.,14)])
    g.grid(shade if k%4==0 else mat,p,norm(np.cross(np.roll(p,-1,axis=1)-p,np.gradient(p,axis=0))))
    if k in (0,2,6):
        for v in ((-.43,-.18) if formal else (-.41,)):
            stripe=ridge(v)+outward*.00041
            g.wire(gold if formal else thread,np.vstack([stripe,stripe[0]]),.00089 if v<-.3 else .00061,7)
    if k in (1,4) and formal:
        path=ridge(.12)
        for j in range(0,len(t),2):
            p=path[j]+outward[j]*.00078
            g.oval(gold,p,[.00094,.0017,.00094],7,5)


def clasp(m,g,r):
    name=r['name']
    mats=colours(m,r['gem'],r['sash'])
    copper,gold,light,stone,_,_=mats
    if name=='Guha':
        # Two white plumes of different lengths, mounted at his right
        # temple. The quills taper independently from their vanes.
        ivory=m.material('Twill | white feather',tint('efe5bd'),.06,.531)
        dove=m.material('Twill | dusk feather',tint('70948b'),.05,.67)
        for j in (0,1):
            def feather(u,v):
                un=sin(pi*u)**.64
                wave=sin(93.*u+j)*.00047+sin(134.*u)*.00031
                blade=(.011+.003*j)*un*v+wave*v*v
                return np.array([-.085-u*(.072-.018*j)-blade+.006*sin(4.2*u),
                    .131+u*(.061+.044*j)-blade*.84,
                    .069-.087*u+.007*j-.0047*abs(v)*un+.013*cos(u*3.51)])
            u=np.linspace(.0,1.,74)
            open_sheet(g,ivory if j else dove,[[feather(t,v)for v in (-1.,-.46,.0,.54,1.)] for t in u])
            g.wire(light,[feather(t,0.)for t in u],.001*(1.-u)+.00013,6)
            for t in np.linspace(.14,.881,34):
                for sign in (-1.,1.):
                    g.wire(ivory,[feather(t+.048*v,v*sign)+[.0,.0,.0002]
                        for v in (.0,.36,.77,.971)],[.00043,.00037,.00022,.00012],4)
        signet(g,mats,[-.086,.142,.069],.018,7)
    if name=='Sumantra':
        # A small engraved wheel on one side of the wrap.
        centre=np.array([-.075,.161,.0995])
        for radius in (.023,.018):
            g.wire(gold,[centre+radius*np.array([.93*cos(t),sin(t),.395*cos(t)])for t in np.linspace(0.,2*pi,41)],.0015)
        for t in np.arange(10)*pi/5:
            spoke=np.array([.93*cos(t),sin(t),.395*cos(t)])
            g.wire(copper,[centre+v*spoke for v in (.004,.023)],.00163)
            g.oval(light,centre+.023*spoke,.0021,8,5)
        g.oval(gold,centre,.009,13,9)
        g.oval(stone,centre+[0.,.0,.006],.006,13,9)
        for j in (-1.,0.,1.):
            p=centre+[.009*j,-.021,.004*j]
            tip=p+[.0,-.021+.008*abs(j),.0]
            g.wire(gold,[p,tip],.0011,7)
            g.oval(light,tip,[.003,.005,.003])


def curls(c,r):
    """Separate tapered curls crossing the hairline at uneven heights."""
    rng=c.seed
    waves=r['name']=='Boatman'
    long=r['name']=='Ketu'
    for layer in [0,1]:
        for j in range(-10,11):
            u=j/10.
            strength=.874+.155*sin(7.31*j)
            x=71.*u+2.3*cos(j)
            height=173.-38.*u*u-4*layer
            end=139.-22.*u*u+4.9*sin(3.85*j)+rng.uniform(-6.,6.)
            if long:end-=11.*sin(pi*u)**2
            z=97.-48.*u*u+2.*layer
            flip=-1 if waves else 1 if long else (-1 if x>12. else 1)
            swing=flip*(5.4+5.*layer+2.34*cos(j))
            if waves:
                path=[[x-swing,186.-32.*u*u,z-32],[x-swing,height+12.,z-12],
                      [x,height,z-2.],[x+swing,height-12,z+2],
                      [x+swing*.57,end+7,z+2.3],[x-4,end,z-5]]
            else:
                path=[[x-2*swing,height+14,z-38.],[x-1.61*swing,height+9,z-8.],
                      [x-swing,height+1.,z+1.],[x+.46*swing,height-8.,z+5.],
                      [x+.74*swing,end+6,z+2.],[x,end,z-2.3],[x-.62*swing,end+3,z-4.]]
            width=np.array([4.,8.,9.,6.4,3.4,.17])*strength*(1. if not layer else .596)
            c.lock(path,width,3,28,(j+layer)%2+1)
            if layer:
                for k in range(3):
                    tip=np.asarray(path)+np.array([rng.uniform(-3.,3.),rng.uniform(-4.,4.),3.+k])
                    c.lock(tip,width*.14,1,24,1+k%2,6)


def fan(g,s,head,edge,thread):
    def fold(x,u):
        theta=.102+1.391*x
        length=.043+.041*u-.008*x+.0018*cos(x*39.)*u
        z=-.024+.006*u+.0072*sin(12.*pi*x)*u
        return [s*(.075+length*.728*cos(theta)),.192+length*sin(theta),z]
    steps=np.linspace(0.,1.,91)
    open_sheet(g,head,[[fold(x,t) for x in steps]for t in np.linspace(.0,1.,11)])
    for h in (.924,.981):g.wire(thread,[fold(x,h)for x in steps],.00079)
    for i in range(6):
        g.wire(edge,[fold((i+.75)/6.,t)for t in np.linspace(.0,1.,12)],.00107)
    arc(g,edge,[[s*.08,.13,-.02],[s*.092,.167,-.015],[s*.101,.209,-.02]],
        [.015,.013,.019],10,19)
