"""The court and wedding wardrobes. Work in rest millimetres except for
the sleeve cap, which is manufactured in the supported reference pose."""
from study import np, unit, mix, smooth, gauss, ellipse
from planes import throat


def arms(p):
    x,y,z=p.T
    u=abs(x)
    upper=gauss((u-409.)/78.)
    flex=gauss((u-429.)/61.)
    point=gauss((u-504.)/42.)
    extensor=gauss((u-565.)/66.)
    wrist=gauss((u-700.)/61.)
    h=y-1444.+5.8*gauss((u-499.)/63.)-.96*gauss((u-674.)/58.)
    d=z+15.6-6.7*gauss((u-494.)/38.)+2.*extensor-5.2*wrist
    front=smooth(d,-21.,24.)
    outer=smooth(h,-18.,22.)
    # Keep a rounded cap behind the cuff and a gentle hollow inside
    # the elbow. Slightly offset the bellies on the two sides of the arm.
    dy=h*(.271+.074*upper+.018*extensor+.108*wrist)
    dy+=2.72*upper+1.82*extensor
    dy+=2.23*gauss((u-355.+.37*d)/65.)*outer
    dy+=1.89*gauss((u-556.-.31*d)/53.)*outer
    dy-=.91*gauss((u-482.+.24*d)/29.)*outer
    dz=d*(.225+.057*upper+.061*extensor+.087*wrist)
    dz+=3.63*front*flex-2.16*(1.-front)*upper
    dz+=1.61*front*extensor-1.8*point*(1.-front)
    dz+=1.07*front*gauss((u-637.+.54*h)/73.)*gauss((h+4.)/21.)
    gate=smooth(u,253.,329.)*(1.-smooth(u,696.,770.))*smooth(y,1266.,1370.)
    return np.stack([np.zeros_like(x),dy,dz],1)*gate[:,None]


def dress(p,role):
    x,y,z=p.T
    u=abs(x)
    local=p-[0.,1640.,-10.]
    neck=throat(local,role)
    # Increase support around the ribs and the back. The waist belt and
    # the pinned end of the sari share these contours over the blouse.
    side=np.tanh(x/19.)
    waist=gauss((y-1245.)/134.)
    ribs=gauss((y-1374.)/110.)
    pelvis=gauss((y-1027.)/121.)
    shoulders=gauss((y-1478.)/76.)
    front=smooth(z,24.,101.)
    back=1.-smooth(z,-51.,12.)
    trunk=(1.-smooth(u,136.,235.))*(1.-smooth(y,1502.,1582.))
    dx= (.088*waist+.113*ribs+.024*pelvis+.038*shoulders)*x
    dz= front*(3.84*waist+6.53*ribs+1.98*shoulders)
    dz-=back*(9.16*waist+13.65*ribs+4.62*shoulders)
    dy=-2.6*shoulders*smooth(u,85.,176.)
    dz-=1.18*gauss(x/16.)*front*shoulders
    dq=np.stack([dx,dy,dz],1)*trunk[:,None]
    # Keep room around bent knees and preserve the height of the sole.
    # Only the ankle and foot are exposed below the long pleated skirt.
    lower=smooth(y,78.,164.)*(1.-smooth(y,214.,305.))*smooth(u,105.,149.)*(1.-smooth(u,208.,245.))
    ankle=np.stack([.16*side*(u-186.),np.zeros_like(x),.095*(z+53.)],1)
    ankle*=((1.-smooth(np.abs(z+53.),31.,69.))*lower)[:,None]
    strength=.92 if role=='malini' else 1.
    return p+neck+strength*(arms(p)+dq+ankle)


def sleeves(g,rest,normal,role):
    from sleevecap import FRAMES
    # The gold trim is in arm bind space. For the last few rings transfer
    # the same transformation through each shoulder's fitted rotation.
    scale=.92 if role=='malini' else 1.
    p=g.p*1000.
    v=g.uv[:,1]
    from drape_scan import connected
    panels=connected(g)
    for side in (-1,1):
        k=np.argmax(np.bincount(panels[(p[:,0]*side>111.)&(v<-2.11)]))
        use=panels==k
        q=p[use]
        n=g.n[use]
        t=np.repeat(np.linspace(0.,1.,20),use.sum()//20)
        mat=np.array(FRAMES[side][0])
        r=mat[:,:3]
        arm=(q-mat[:,3]*1.e3)@r
        d=arms(arm)*scale
        at_cuff=q+d@r.T
        # Blend at the seam at the shoulder. Let the puff turn around
        # the arm in a soft curve before gathering into the larger band.
        x,y,z=q.T
        outer=smooth(side*x,147.,224.)
        high=smooth(y,1444.,1526.)
        low=1.-smooth(y,1367.,1443.)
        flare=gauss((t-.614)/.244)
        panel=np.stack([side*(9.18*outer*flare-3.85*high*outer),
                        -7.84*high*outer+3.07*low*flare,
                        .097*(z-7.)*flare],1)
        panel*=smooth(t,.0,.336)[:,None]
        upper=rest[use]*1000.+scale*panel
        out=mix(upper,at_cuff,smooth(t,.46,.945))
        rest[use]=.001*out
        # Only introduce normals reconstructed from the same dressed
        # surface. Average the duplicate meridian at the seam.
        rings=out.reshape(20,-1,3)
        tang=np.roll(rings[:,:-1],-1,1)-np.roll(rings[:,:-1],1,1)
        across=np.concatenate([tang,tang[:,:1]],1)
        along=np.gradient(rings,axis=0)
        bent=unit(np.cross(across,along)).reshape(-1,3)
        bent*=np.where((bent*n).sum(1)<0.,-1.,1.)[:,None]
        normal[use]=unit(mix(normal[use],bent,.61*smooth(t,.052,.273)))
    return rest,normal
