"""Water sheets, spray and lotus clusters for the basins at Mithila.

All dimensions are in metres. Author the spill in flight time so the
sheet narrows and the streaks accelerate under gravity. The base of each
sheet and the splash rings share exactly the same radius.
"""
from botany import v, Y, pi, tau, sin, cos, spiral, np, random, unit

class Surface:
    def __init__(self):
        self.p=[]
        self.uv=[]
        self.dye=[]
        self.tri=[]

    def grid(self,width,height,fn):
        offset=len(self.p)
        for j in range(height+1):
            for i in range(width+1):
                p,uv,dye=fn(i/width,j/height)
                self.p.append(p)
                self.uv.append(uv)
                self.dye.append(dye)
                if i>0 and j>0:
                    k=offset+j*(width+1)+i
                    self.tri.extend([[k-width-2,k-width-1,k-1],[k-width-1,k,k-1]])

    def finish(self):
        pos=np.asarray(self.p)
        tri=np.asarray(self.tri,dtype='<i4')
        a,b,c=pos[tri].transpose(1,0,2)
        n=np.zeros_like(pos)
        for k in range(3):np.add.at(n,tri[:,k],np.cross(b-a,c-a))
        n=unit(n)
        vtx=np.column_stack((pos,n,self.uv,self.dye)).astype('<f4')
        assert np.isfinite(vtx).all()
        return vtx,tri

def cascades():
    water=Surface()
    rng=random.Random(621)
    for k in range(8):
        phi=(k+.5)*pi/4.
        axis=spiral(phi)
        side=spiral(phi+pi*.5)
        # At 1.28 metres/second each lip feeds a thin sheet out over the
        # pool. A second ribbon on the lower half catches specular light.
        def spill(u,t):
            length=.669*t
            radius=1.524+1.28*length
            y=2.356-4.905*length*length
            width=.352/(1.+t*.553)
            p=axis*radius+Y*y+side*((u-.5)*width)
            p-=axis*((u-.5)**2*.068)
            return p,(u,t),[k/8.,.0,.0,.0]
        water.grid(5,17,spill)
        def ripple(u,t):
            p=axis*2.38+spiral(u*tau)*(.028+t*.612)+Y*.166
            return p,(u,t),[k/8.,.0,.5,.0]
        water.grid(30,1,ripple)
        for j in range(28):
            seed=rng.random()
            spin=rng.random()
            size=rng.uniform(.381,.973)
            def droplet(u,t):
                p=axis*2.38+Y*.168+side*((u-.5)*.031)+Y*t*.043
                return p,(u,t),[seed,spin,1.,size]
            water.grid(1,1,droplet)
    def plate(u,t):
        return spiral(u*tau)*(.187+1.344*t)+Y*2.351,(u,t),[.0,.0,.734,.0]
    water.grid(48,1,plate)
    return water.finish()

def flowers(far=False):
    garden=Surface()
    rng=random.Random(308)
    def stem(a,b,rad):
        def tube(u,t):
            return a+(b-a)*t+spiral(u*tau)*rad,(u,t),[.174,.376,.143,.0]
        garden.grid(5,1,tube)
    def pad(centre,r,phi):
        colour=np.array([.174,.37,.202])*rng.uniform(.923,1.16)
        def disc(u,t):
            theta=.114+u*(tau-.217)
            a=theta+phi
            axis=spiral(a)
            h=t*(.087+.182*t*t+.036*sin(11.*theta)+.086*sin(a*4.))+.07*cos(a)
            p=centre+axis*(r*(.045+t)*(.948+.037*cos(a*6.)))+Y*(r*h)
            dye=colour*(.53+.58*t)
            return p,(u,t),[*dye,.217]
        garden.grid(13 if far else 32,2 if far else 4,disc)

    def lotus(centre,scale,bud):
        # Outer petals roll away from the cup. Inner petals are shorter,
        # steeper and lighter in the folds, deep pink at the pointed tips.
        for layer,n in enumerate([9,8,7,5] if not bud else [5,4]):
            for i in range(n):
                theta=tau*i/n+layer*2.4+.07*sin(26.*i+layer)
                axis=spiral(theta)
                tangent=spiral(theta+pi*.5)
                length=scale*(1.06-.128*layer)*(.977+.057*cos(i*5.+layer))
                def petal(u,t):
                    cross=u*2.-1.
                    span=.391*(sin(pi*t)**.69+.043)*(1.-.16*layer)
                    rise=(.201+.207*layer)*t+.216*sin(t*2.36)+.082*cross*cross*sin(t*pi)
                    radial=.056+(.961-.136*layer)*t+.127*sin(pi*t)
                    if bud:
                        radial=.054+.274*sin(t*pi)
                        span*=.674
                        rise=.937*t
                    p=centre+length*(axis*radial+tangent*span*cross+Y*rise)
                    edge=abs(cross)**3
                    glow=.629+.388*t
                    blush=min(1.,.12+.776*t*t+.184*edge)
                    rgb=np.array([1.,.963-.614*blush,.82-.26*blush])*glow
                    return p,(u,t),[*rgb,.638]
                garden.grid(2 if far else 4,2 if far else 5,petal)
        if not bud:
            for i in range(16 if not far else 5):
                theta=i*2.4
                def pollen(u,t):
                    axis=spiral(theta)
                    side=spiral(theta+tau/4)
                    p=centre+scale*(axis*(.037+.072*t)+Y*(.161+.397*t)+side*(u-.5)*.057)
                    return p,(u,t),[.997,.698,.085,1.]
                garden.grid(1,1,pollen)
    for i in range(8):
        phi=i*2.4
        p=spiral(phi)*(.231+i*.127)+Y*(.174+.0021*i)
        radius=.272+.103*(1.+sin(1.872*i))*.5
        pad(p,radius,phi-.12)
        if i in [0,2,4,7]:
            q=p+Y*(.171+(i%3)*.071)+spiral(phi)*.115
            stem(p-Y*.018,q,.008)
            lotus(q,.268 if i!=4 else .195,i==4)
    return garden.finish()

def relief():
    copper=Surface()
    # A hollow ribbed sleeve and bands over the stone pedestal, with a
    # row of overlapping repoussé leaves under the upper lip.
    def ring(profile,flutes=0,depth=.0):
        def line(u,t):
            j=round(t*(len(profile)-1))
            y,r,lit=profile[j]
            a=tau*u
            corr=cos(a*flutes) if flutes else 0.
            p=spiral(a)*(r+depth*corr)+Y*y
            return p,(u,t),[lit,.79+.18*corr,.0,.0]
        copper.grid(64 if flutes else 40,len(profile)-1,line)
    ring([(.202,1.379,.4),(.233,1.436,.84),(.286,1.449,1.),(.307,1.418,.73),(.348,1.35,.32)])
    ring([(.413,1.324,.33),(.427,1.357,.88),(.462,1.361,.921),(.498,1.329,.823),(.516,1.259,.61)])
    ring([(.575,.784,.47),(.607,.848,.737),(.666,.835,.941),(.751,.759,.86),
          (.821,.712,.829),(1.39,.602,.64),(1.694,.536,.751),(1.733,.489,.441)],16,.029)
    ring([(.766,.763,.787),(.792,.799,.927),(.828,.798,.993),(.854,.739,.46)])
    ring([(1.585,.542,.796),(1.62,.626,.984),(1.679,.633,.814),(1.696,.559,.396)])
    ring([(2.18,1.446,.48),(2.21,1.589,.82),(2.244,1.599,1.),(2.268,1.545,.814)])
    ring([(2.297,1.537,.45),(2.311,1.587,.762),(2.339,1.579,.988),(2.344,1.48,.848)])
    for j in range(20):
        def petal(u,t):
            a=tau*(j+.5)/20.
            d=u*2.-1.
            h=sin(t*pi)**.719
            radius=.533+.995*t+.12*h*(1.-d*d)
            y=1.77+.432*t+.091*d*d*h-.063*h
            p=spiral(a+d*.157*h)*radius+Y*y
            return p,(u,t),[.89,.833,.84,.0]
        copper.grid(4,4,petal)
    return copper.finish()

def collection():
    return {'Relief':relief(),'Cascade':cascades(),'Nymphaea':flowers(),'NymphaeaFar':flowers(True)}
