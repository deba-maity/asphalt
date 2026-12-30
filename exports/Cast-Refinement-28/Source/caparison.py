"""Two layered saddles fitted over the back, with cast bells below the border."""
from math import pi, sin, cos
import numpy as np
from atelier import Metalwork,tint
from couture import open_sheet


def saddlecloth(m,body,war,mats):
    old,gold,sun,_,hide,_=mats
    def colour(name,r,w,metal=.091,rough=.624):
        return m.material(name,tint(w if war else r),metal,rough)
    ground=colour('Silk ground','a71c25','192958')
    under=colour('Quilt edge','570f18','141630')
    accent=colour('Braid','0d5b54','751933',.227,.476)
    petal=colour('Dyed thread','e25527','3d5991',.231,.451)
    gem=colour('Girdle stones','009888','a82137',.328,.189)
    silk=colour('Floss','d1361a','1f3568')
    g=Metalwork(m)
    stop=1.811 if war else 1.783
    def cloth(t,z,r=.0):
        t,z,r=np.broadcast_arrays(t,z,r)
        # Parameterise the whole drape from one hem to the other. Pleats
        # deepen away from the back and break up the lower contour.
        b=(z+.247)*1.27
        a=t*(stop-.048*b*b+.033*np.cos(b*pi*3.)*t**6)
        fold=(.0034+.0087*t**6)*np.sin(27.*z+1.8*np.sin(t*8.))+.0046*np.sin(31*t+z*4.37)
        x=(.985-.089*b*b+r+fold)*np.sin(a)
        y=1.889+(1.097-.105*b*b+r+fold)*np.cos(a)
        return np.stack([x,y,z+.0093*np.cos(18.*t)*b],-1)

    def panel(mat,lo,hi,a,b,r,cols,rows):
        t,z=np.meshgrid(np.linspace(lo,hi,cols),np.linspace(a,b,rows))
        open_sheet(g,mat,cloth(t,z,r))
    # Outward normal from dt cross dz, wound from the right side of the blanket.
    panel(under,1.017,-1.017,-1.063,.563,-.016,133,62)
    panel(ground,1.,-1.,-1.043,.543,.0,131,62)
    edges=np.linspace(-1.,1.,121)
    for side in (-1,1):
        zref=-.25+side*.793
        for off,radius,mat in ((.0,.013,old),(.021,.006,sun),(.069,.012,gold),(.092,.0041,sun)):
            g.wire(mat,cloth(edges,zref-side*off,.006),radius,7)
        z=np.linspace(-1.044,.544,111)
        panel(accent,side*.973,side*.889,-1.021,.521,.0073,14,91)
        for u,rad,mat in [(1.,.012,old),(.988,.008,sun),(.965,.009,gold),(.897,.009,gold),(.88,.006,sun)]:
            g.wire(mat,cloth(side*u,z,.013),rad,7)
        for phase in (-1.,1.):
            g.wire(gold,cloth(side*(.932+.019*phase*np.sin(13*pi*(z+1.044)/1.588)),z,.016),.0056,6)
        for j in range(13):
            k=-.986+j*.1225
            g.oval(sun,cloth(side*.934,k,.024),.0117,8,5)
            end=cloth(side,k,-.002)
            # Each small bell has a flared lip and clapper. Keep the central
            # five bells a little longer than those near the corners.
            rise=.012+.036*cos((j-6)*pi/13)**2
            drop=end+[.016*side,-rise,.0]
            g.wire(old,[end,drop],.009,8)
            g.oval(gold,drop,[.018,.024,.018],12,7)
            g.wire(gold,[drop+[0.,y,0.] for y in (-.007,-.045,-.064)], [.013,.026,.036],15)
            g.oval(under,drop-[.0,.064,.0],[.035,.007,.035],12,7)
            g.oval(sun,drop-[.0,.068,.0],.017,9,6)
            if j!=12:
                tail=cloth(side,k+.06125,.0)
                g.wire(old,[tail,tail-[0.,.061,.0]],.0061,6)
                g.wire(silk,[tail-[0.,a,.0] for a in (.037,.051,.117,.13)],
                       [.007,.017,.031,.018],12)
                g.oval(gold,tail-[0.,.059,.0],[.019,.008,.019],9,5)
        # Medallion on the main field. The bronze rays on the blue mantle
        # repeat on the raised shoulder bands, the red one carries a lotus.
        a=np.linspace(0.,2.*pi,103)
        def at(y,zoff,height=.011):
            return cloth(side*(.658-y/1.804),-.25+zoff,height)
        for j in (-1,1):
            for k in (-1,1):
                # Corner leaves on the lower and upper panel.
                for w in (.0,.064):
                    y=j*(.276-w+.034*np.sin(2.*a)+.037*np.cos(a))
                    g.wire(gold,at(y,k*(.531+.105*np.cos(a)),.012),.0071,6)
        for radius,material,width in [(.372,old,.009),(.353,sun,.006),(.252,gold,.015),(.112,gold,.017),(.091,sun,.006)]:
            g.wire(material,at(radius*np.cos(a),radius*np.sin(a),.013),width,7)
        count=12 if war else 8
        for j in range(count):
            theta=j*pi*2./count
            u,v=np.cos(theta),np.sin(theta)
            g.oval(gem,at(.307*u,.307*v,.024),.023,11,7)
            g.oval(gold,at(.307*u,.307*v,.012),.031,11,7)
            line=np.linspace(0.,1.,15)
            w=(np.sin(pi*line)**.762 if not war else np.minimum(line,1.-line)*2)*(.041 if war else .051)
            r=.113+.143*line
            for d in (-1,1):
                g.wire(sun if d==1 else gold,at(r*u+d*v*w,r*v-d*u*w,.017),.0083,7)
            g.wire(petal,at(r*u,r*v,.011),.002+w*.863,9)
        g.oval(gold,at(.0,.0,.018),[.029,.083,.083],26,14)
        g.oval(gem,at(.0,.0,.039),[.036,.063,.063],26,14)
    g.finish(body,'Bells and sun rays' if war else 'Lotus and bell border')


def platform(m,body,war,mats):
    """Slung treads sit just under the fitted leather soles in both poses."""
    from wares import box
    from locks import sample
    old,gold,sun,_,_,_=mats
    leather=m.material('Tread hide',tint('502318' if not war else '31202a'),.037,.557)
    rope=m.material('Suspension web',tint('a43824' if not war else '3a3549'),.107,.517)
    g=Metalwork(m)
    for d in (-1,1):
        c=np.array([.784*d,2.3055,.826])
        box(g,leather,c,[.193,.0356,.186],.009)
        # Match winding on the two flat fans to the outward-facing bevel.
        for j in (len(g.geometry[leather])-3,len(g.geometry[leather])-2):
            p,n,f=g.geometry[leather][j]
            g.geometry[leather][j]=p,n,f[:,::-1]
        for side in (-1,1):
            a=c+[.094*d,.0,side*.076]
            b=np.array([.881*d,2.396,.765+.045*side])
            g.wire(old,[a,b,[.878*d,2.418,.754]],.012,10)
            g.oval(gold,a,[.017,.014,.017],15,9)
        g.wire(gold,[c+[.096*d,0.,z] for z in (-.084,.084)],.0056,11)
        path=sample(np.array([[.88,2.413,.754],[.863,2.51,.653],[.781,2.618,.581],
                     [.646,2.695,.529],[.51,2.785,.491],[.348,2.828,.466],
                     [.213,2.819,.411]])*[d,1.,1.],np.linspace(0.,1.,39))
        g.wire(rope,path,.021,10)
        for side in (-1,1):
            g.wire(old,path+[.004*d,0.,side*.019],.004,7)
        for k in range(3,32,4):
            g.oval(gold,path[k]+[d*.013,.01,.009],.011,9,5)
        g.oval(gold,path[0],.027,15,9)
        g.oval(rope,path[0]+[d*.014,.0,.0],.02,13,8)
    g.finish(body,'Slung treads')


def anklets(m,feet,war,mats):
    """Low broad foot bands. An angled warp follows taper into the pastern."""
    old,gold,sun,_,_,_=mats
    enamel=m.material('Cuff lacquer',tint('78201b' if not war else '182335'),.24,.356)
    gems=m.material('Cuff pearls',tint('fcd796'),.377,.34)
    studs=m.material('Cuff stones',tint('006951' if not war else '81213f'),.268,.193)
    for d in (-1,1):
        for rear in (True,False):
            if not war and rear:continue
            g=Metalwork(m)
            def loc(a,t,distance=0.):
                a,t=np.broadcast_arrays(a,t)
                h=(.293 if rear else .315)+t*(.083 if war else .047)
                z=-.988 if rear else .847
                bend=.012*np.cos(a+.22*d)
                return np.stack([.437*d+(.211+distance)*np.sin(a),
                                 h+bend,
                                 z+(.229+distance)*np.cos(a)-.009*t],-1)
            phi=np.linspace(.0,2.*pi,73)
            a,t=np.meshgrid(phi,np.linspace(-1.,1.,8))
            g.grid(enamel,loc(a[:,:-1],t[:,:-1]),
                   np.stack([np.sin(a[:,:-1]),.0*t[:,:-1],np.cos(a[:,:-1])],axis=-1))
            for y in (-.944,.944):
                g.wire(old,loc(phi,y),.0116,8)
                g.wire(gold,loc(phi,.764*y,.003),.0063,7)
            for i in range(16):
                a=pi*i/8
                p=loc(a,.0,.009)
                g.oval(gold,p,.029 if war else .021,11,7)
                g.oval(studs if i%2==0 else gems,loc(a,.0,.027 if war else .021),.016 if war else .011,11,7)
                if war:
                    g.wire(sun,[loc(a-.165,.0,.008),loc(a,.637,.008),loc(a+.165,.0,.008),
                                loc(a,-.637,.008),loc(a-.165,.0,.008)],.0046,7)
            # Each anklet travels with the leg when the column moves.
            band=g.finish(feet[d,rear],'Studded ankle bands')
            m.j['nodes'][band]['translation']=[-.437*d,-.912,.86 if rear else -.782]
