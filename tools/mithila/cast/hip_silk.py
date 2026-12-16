"""The younger prince's shoulder tie, folded overskirt and side panel.

The loom uses the same woven red silk for the shoulder and the tie. The
olive apron is indicated by a second UV band. Bake it on the same draw
surface and borrow the underlying weights where the two fabrics touch.
"""
from surface import *
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
from argparse import ArgumentParser

TAU=np.pi*2.


def grid(n,m):
    a,b=np.meshgrid(np.linspace(0.,1.,n),np.linspace(0.,1.,m),indexing='ij')
    return a,b


def dense(joints,weights):
    a=np.zeros((len(weights),max(94,int(np.max(joints))+1)))
    rows=np.arange(len(weights))
    for j in range(4):
        a[rows,joints[:,j]]+=weights[:,j]
    return a


def channels(weights):
    order=np.argsort(weights,axis=1)[:,-1:-5:-1]
    w=np.take_along_axis(weights,order,axis=1)
    order[w<=1.e-8]=0
    return order,w/np.maximum(.00001,w.sum(1,keepdims=True))


def panel(position,uv,weights,outside):
    p=position
    k=np.arange(np.prod(p.shape[:2])).reshape(p.shape[:2])
    a,b,c,d=[x.ravel() for x in (k[:-1,:-1],k[1:,:-1],k[1:,1:],k[:-1,1:])]
    tri=np.column_stack((a,b,c,c,d,a)).reshape(-1,3)
    pos=p.reshape(-1,3)
    rise,fall=np.gradient(p,axis=(0,1))
    n=unit(np.cross(rise,fall)).reshape(-1,3)
    if np.median(dot(n,outside.reshape(-1,3)))<0.:
        tri=tri[:,::-1]
        n=-n
    j,w=channels(weights.reshape(len(n),-1))
    light=(.82+.12*n[:,1])
    fields=dict(POSITION=pos,NORMAL=n,TEXCOORD_0=uv.reshape(-1,2),JOINTS_0=j,WEIGHTS_0=w,
                COLOR_0=np.column_stack((light,light,light,np.ones_like(light))))
    return fields,tri


def source_layer(source,label):
    pr=dict(parts(source))[label]
    return {k:source.array(a) for k,a in pr['attributes'].items()},Surface.read(source,pr)


def pattern(p,uv):
    return np.stack([p,uv],axis=-1)


def apron(source):
    # Follow the visible face of the pleats on the left thigh. The broad,
    # shallow diagonal descends from the belt clasp then gathers up again.
    fields,g=source_layer(source,'RoadSaffron')
    weights=dense(fields['JOINTS_0'],fields['WEIGHTS_0'])
    chosen=(np.arange(len(g.p))<1292)&(g.p[:,0]>-.036)
    faces=g.tri[chosen[g.tri].all(1)]
    trace=Tracer(g.p[faces])
    s,t=grid(69,25)
    theta=-.644+3.98*s-.048*np.sin(t*TAU)
    peak=np.clip(np.sin(np.pi*s),0.,1.)**.845
    hem=.975-.251*peak-.015*np.sin(TAU*s*.94)
    hem-=.025*np.exp(-((s-.302)/.184)**2)
    y=(1.-t)*hem+t*(.976-.015*s)+.008*t*np.sin(5.6*s)
    r=np.stack((np.sin(theta),s*.0,np.cos(theta)),axis=2)
    centre=np.stack((.097+.204*(.902-y),y,-.009+.011*(1.-t)),axis=2)
    mapped=centre.copy()
    mapped[:,:,1]=np.minimum(y,.932-.039*s)
    dist=trace.first((mapped+.281*r).reshape(-1,3),-r.reshape(-1,3),.35)
    radius=.281-dist.reshape(s.shape)
    bad=(radius<.046)|(radius>.212)
    if bad.any():
        radius=radius[tuple(distance_transform_edt(bad,return_distances=False,return_indices=True))]
    soft=gaussian_filter(radius,(1.55,.71))
    root=smooth(y,.89,.98)
    depth=soft+.58*np.maximum(0.,radius-soft)
    ribs=.0059*np.cos((4.22*t+.15*np.sin(s*7.6)+.06*s)*TAU)
    ribs+=.00322*np.sin(TAU*(9.45*t+.14*np.sin(7.*s)))
    lift=.0103+.006*peak+ribs*smooth(peak,.0,.38)*(1.-.76*root)
    lift+=.0025*np.exp(-((t-.146)/.031)**2)
    # The top is tucked under the waistband. Place the visible piping
    # below the tuck and bring the diagonal near the clasp forward.
    depth+=lift-root*(.013+.0045*np.sin(s*2.76))
    depth-=smooth(t,.890,.999)*(.004+.017*smooth(s,.217,.442))
    depth+=.014*np.exp(-((s-.069)/.074)**2)*smooth(t,.0,.15)
    depth-=.004*smooth(s,.225,.42)*smooth(t,.15,.49)
    depth+=.0022*smooth(t,.22,.42)*(1.-smooth(t,.58,.79))
    p=centre+depth[:,:,None]*r
    d,ids=cKDTree(g.p[chosen]).query(mapped+radius[:,:,None]*r,k=12)
    coeff=np.exp(-np.minimum(50.,d**2/.00036))
    coeff/=np.maximum(coeff.sum(2,keepdims=True),1e-12)
    w=np.einsum('ijk,ijkl->ijl',coeff,weights[chosen][ids])
    # Pin the gathered fold to the belt over its last few centimetres.
    bind=np.zeros(w.shape[-1]);bind[1]=.81;bind[2]=.19
    w=mix(w,bind,root*.951)
    return panel(p,pattern(1.59*s-.054*t,.013+.91*t-2.),w,r)


def cloth(source):
    fields,g=source_layer(source,'RoadIndigo')
    i=slice(2147,3137)
    p=g.p[i].reshape(45,22,3)
    w=dense(fields['JOINTS_0'][i],fields['WEIGHTS_0'][i]).reshape(45,22,-1)
    def sample(a,u,v):
        u=44.*np.clip(u,.0,1.)
        v=21.*np.clip(v,.0,1.)
        active=np.where(abs(a).sum(axis=(0,1))>0.)[0]
        out=np.zeros((*u.shape,a.shape[2]))
        for k in active:
            out[:,:,k]=map_coordinates(a[:,:,k],[u,v],order=1 if a is w else 3,mode='nearest')
        return out
    # The outer end fastens halfway up the opposite hip. A rolled edge
    # extends just past the pleats so the green band reads in silhouette.
    s,t=grid(53,29)
    along=s*(.811+.072*np.sin(t*3.42)+.023*t)
    across=t
    over=sample(p,along,across)
    weave=sample(w,along,across)
    outward=unit(np.stack((-np.sin(2.41*t+.26*s),s*.0,np.cos(2.41*t+.26*s)),axis=2))
    gain=smooth(s,.06,.51)
    over[:,:,0]+=.047*gain*(1.-smooth(t,.0,.392))
    over[:,:,2]+=.0107*gain*(1.-smooth(t,.02,.412))
    over+=outward*(.0018+.0042*np.sin(TAU*(t*5.07+.35*s))*gain)[:,:,None]
    over[:,:,0]+=.0048*s*s*np.cos(TAU*t*2.7)
    # Both the knot and the tie are carried by the same hip ring.
    # Preserve the first two gathers through the entire walking cycle.
    pin=np.zeros(weave.shape[-1])
    pin[[1,2,60,4]]=[.469,.354,.168,.009]
    lap=smooth(t,.222,.517)*(1.-smooth(t,.72,.92))*(1.-smooth(s,.072,.21))
    weave=mix(weave,pin,lap*.96)
    green=panel(over,pattern(1.4*s+.042*t,t-2.),weave,outward)
    # The outer red end gathers under a small pleated tie. Follow the
    # hanging cloth, with a second return layer rolled at its free end.
    def ribbon(flap):
        a,b=grid(62 if not flap else 46,26)
        spread=smooth(a,.0,.38)
        q=.141+a*(.836 if not flap else .602)
        v=.388+.04*a+(.25+.199*spread)*(b-.49)
        v+=.054*a*np.sin(6.8*a)-.071*a
        if flap:v-=.112*spread
        pos=sample(p,q,v)
        ww=sample(w,q,v)
        anchor=np.array([-.117,1.013,.137])
        f=smooth(a,.002,.235)
        zig=np.sin(TAU*(2.73*b+.09*np.sin(9.4*a)+.137*a))
        if flap:
            zig=.81*zig+.19*np.sin(TAU*(4.*b-.12*a))
        right=unit(np.stack((-np.sin(1.82*v+.45*q),a*.0,np.cos(1.82*v+.45*q)),axis=2))
        lift=.019+.0093*zig+.005*np.cos(6.1*TAU*b)+.007*a*a
        if flap:lift+=.024+.005*a
        pos+=right*lift[:,:,None]
        pos[:,:,1]-=a**5*(.038*np.cos(3.81*b+.52)+.018*zig)
        pos[:,:,0]-=.013*a*a*np.sin(7.7*a)
        tip=anchor+np.stack((-.035*(b-.5),-.48*a+.009*(b-.5),-.032*(b-.5)+.004*zig),axis=2)
        pos=mix(tip,pos,f)
        # Use a common panel parameter until the loose end clears the
        # layered waist. A tiny standoff carries the alternating pleats.
        row=(.046+a*(1.215 if not flap else 1.118)).clip(0.,.99)
        row+=.013*(b-.5)*smooth(a,.0,.174)
        across=(.619-.203*smooth(a,.0,.207))+(b-.5)*(.092+.22*smooth(a,.012,.224))
        if flap:across-=.047*smooth(a,.018,.203)
        def trace(source):
            y=row*52.
            x=across*28.
            j=np.clip(y.astype(int),0,51)
            i=np.clip(x.astype(int),0,27)
            return mix(mix(source[j,i],source[j,i+1],x-i),
                       mix(source[j+1,i],source[j+1,i+1],x-i),y-j)
        base=trace(over)
        dir_=unit(base-[.0,1.008,-.035])
        dir_[:,:,1]=0.
        dir_=unit(dir_)
        extra=.019+.0049*zig+.0017*np.sin(5.32*TAU*b)
        if flap:extra+=.0178+.0021*zig
        root=base+dir_*extra[:,:,None]
        root=mix(tip,root,smooth(a,.0,.038))
        amount=1.-smooth(a,.19,.44)
        pos=mix(pos,root,amount)
        ww=mix(ww,trace(weave),amount)
        ww=mix(ww,pin,1.-smooth(a,.0,.058))
        uv=pattern(a*(1.67 if not flap else 1.31),b)
        return panel(pos,uv,ww,right)
    return green,ribbon(False),ribbon(True)


def knot():
    a,b=grid(37,21)
    theta=TAU*a
    phi=3.10*(b-.5)
    wave=np.cos(6.*theta+1.42*np.sin(phi))
    radius=(.032+.0063*wave)*np.cos(phi)*(1.-.163*np.exp(-((b-.5)/.169)**2))
    axis=np.array([.762,.169,.625])
    x=unit(np.cross([0.,1.,0.],axis))
    y=unit(np.cross(axis,x))
    out=x*np.sin(theta)[:,:,None]+y*np.cos(theta)[:,:,None]
    base=np.array([-.117,1.013,.137])
    p=base+axis*(.041*np.sin(phi))[:,:,None]+out*radius[:,:,None]
    w=np.zeros((*a.shape,94))
    w[:,:,[1,2,60,4]]=[.469,.354,.168,.009]
    return panel(p,pattern(a*.35+.226,.05+b*.69),w,out)


def tailor(source,out):
    b=copy_scene(source)
    p=dict(parts(reader(b)))['RoadIndigo']
    fields,g=source_layer(source,'RoadIndigo')
    keep=(np.arange(len(g.p))<2147)|(np.arange(len(g.p))>=3137)
    tri=(np.cumsum(keep)-1)[g.tri[keep[g.tri].all(1)]]
    fields={key:value[keep] for key,value in fields.items()}
    # Lift the red silk at its crossing with the diagonal strap.
    base=fields['POSITION']
    x,y,z=base.T
    dome=np.exp(-((x+.011)/.107)**4-((y-1.253)/.085)**4)*smooth(z,.081,.119)
    base[:,2]+=.0064*dome
    for new,faces in [apron(source),*cloth(source),knot()]:
        tri=np.vstack((tri,faces+len(fields['POSITION'])))
        for key in fields:
            fields[key]=np.vstack((fields[key],new[key]))
    for key,a in fields.items():
        assert np.isfinite(a).all(),key
        p['attributes'][key]=b.array(a,component=5123 if key=='JOINTS_0' else 5126)
    assert np.min(fields['WEIGHTS_0'].sum(1))>.999
    p['indices']=b.array(tri.flatten(),component=5123)
    print('Finished silk',len(fields['POSITION']),len(tri))
    save(b,out)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('--source',default='prince-c')
    cli.add_argument('--out',default='gather-a')
    args=cli.parse_args()
    tailor(Source(CACHE/(args.source+'-promise-lakshmana.glb')),CACHE/(args.out+'-promise-lakshmana.glb'))
