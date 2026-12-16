"""Cut gathered folds into the silk, retaining the original leg and hip weights."""
from hip_silk import *
from scipy.sparse import csr_matrix


def refine(points,faces,index=0):
    # Mark individual edges. Neighbours sharing a split get the same
    # midpoint, including narrow triangles at the top of the belt.
    p=points[:,:3]
    e=np.stack((faces,np.roll(faces,-1,axis=1)),axis=2).reshape(-1,2)
    pairs,rev=np.unique(np.sort(e,axis=1),axis=0,return_inverse=True)
    a,b=pairs.T
    d=np.linalg.norm(p[a]-p[b],axis=1)
    centre=(p[a]+p[b])*.5
    x,y,z=centre.T
    gate=smooth(y,.39,.463)*(1.-smooth(y,.74,.917))
    gate*=.51+.49*smooth(z,-.142,.052)
    tolerance=.052-(.037+.0021*index)*gate
    test=d>tolerance
    ids=np.cumsum(test)-1+len(p)
    mids=np.where(test[rev],ids[rev],-1).reshape(-1,3)
    add=(points[a[test]]+points[b[test]])*.5
    degree=(mids>=0).sum(1)
    triangles=[faces[degree==0]]
    for k in [1,2,3]:
        if not np.any(degree==k):continue
        active=degree==k
        m=mids[active]
        take=faces[active]
        offset=np.argmin(m,axis=1)+1 if k==2 else np.argmax(m,axis=1)
        order=(np.arange(3)[None]+offset[:,None])%3
        i,j,h=np.take_along_axis(take,order,axis=1).T
        a,b,c=np.take_along_axis(m,order,axis=1).T
        if k==1:
            groups=[(i,a,h),(a,j,h)]
        elif k==2:
            groups=[(i,a,h),(a,b,h),(a,j,b)]
        else:
            groups=[(i,a,c),(a,j,b),(c,b,h),(a,b,c)]
        for t in groups:triangles.append(np.stack(t,axis=1))
    return np.vstack([points,add]),np.vstack(triangles)


def shape(pos,uv,main):
    x,y,z=pos.T
    scale=smooth(y,.388,.48)*(1.-smooth(y,.766,.924))
    centre=np.interp(y,[.34,.51,.68,.81,.92,1.],[.175,.163,.144,.116,.098,.083])
    u=abs(x)-centre
    depth=z+.01+.031*(1.-smooth(y,.45,.765))
    radius=np.hypot(u,depth)
    radial=unit(np.stack((np.sign(x)*u,np.zeros_like(x),depth),axis=1))
    # A pleat running from the inner side of the knee turns under itself
    # on the outside. Its droop becomes more pronounced above the calf.
    a=np.arctan2(u,depth)
    inward=.52-.5*np.sin(a)
    crest=.495*np.sin(a)+.193*np.cos(2.*a-.37)+.023*np.sin(3.*a-.17)
    height=.041+.096*smooth(y,.39,.882)
    sag=height*crest
    skew=(1.-smooth(y,.63,.916))*.016*np.sin(a+.3)
    phase=y+sag+skew+.004*np.sin(y*17.+np.cos(a*3.))
    phase+=.0018*np.cos(5.*a+np.sin(19.*y))+.002*narrow(u,.045)
    # At the back join the front and back curves across the angular seam.
    wave=TAU*(phase*13.57+.113*np.sin(phase*15.)+.046*np.sin(24.*y-1.48*np.cos(a)))
    amplitude=.0069+.0037*inward
    bunch=(.96*np.sin(wave)-.189*np.cos(wave*2.+.04)+.143*np.sin(wave*2.))
    gather=amplitude*bunch
    strength=scale*smooth(radius,.032,.121)*(.72+.28*smooth(z,-.124,.048))
    q=pos.copy()
    # Ease in under the green overskirt. All of the visible upper
    # edges of the cream cloth sit inside the belt and side panel.
    hidden=smooth(y,.762,.91)*smooth(x,.0,.065)*main
    support=1.-smooth(y,.959,.995)
    tuck=.0205*hidden*support
    close=smooth(abs(x),.054,.139)*main
    q[:,0]-=.0255*scale*close*np.sign(x)*smooth(u,.002,.128)
    q[:,0]-=.008*hidden
    # Pull the original vertical fluting into the diagonal folds. The
    # curve is continuous at the collapsed ring at the top of the thigh.
    axis=np.interp(y,[.34,.40,.54,.711,.782,.96],[.081,.085,.113,.132,.128,.094])
    radius2=np.interp(y,[.34,.40,.54,.71,.84,.96],[.086,.094,.131,.141,.132,.114])
    ideal=np.stack([np.sign(x)*(centre+axis*np.sin(a)),y,-.01-.031*(1.-smooth(y,.45,.765))+radius2*np.cos(a)],axis=1)
    blend=smooth(y,.383,.5)*(1.-smooth(y,.681,.799))*main
    q=mix(q,ideal,.69*blend)
    delta=strength*(gather-.0014)*(.46+.54*smooth(y,.44,.641))
    q+=radial*((delta-tuck)*main)[:,None]
    q[:,1]+=.0027*strength*main*np.cos(wave)
    # The thumb-width border tips up at the inner calf, so it returns
    # under the last fold instead of cutting straight across both legs.
    finish=(1.-smooth(y,.416,.535))*main
    q[:,1]+=finish*(-.018+.043*inward-.017*smooth(u,-.015,.108)-.026*(x>.0)*smooth(u,-.1,.084))
    q[:,0]-=finish*main*np.sign(x)*u*.109
    front=1.-main
    curve=(y+.044*np.sin(19.1*x+.57)+.031*np.cos(y*8.+x*13.5)+.042*np.sin(8.*x+.45))
    q[:,2]+=front*(.008-.003*smooth(y,.5,.64)+.004*np.sin(89.*curve+.21))*smooth(z,.06,.12)
    q[:,2]-=.021*main*smooth(-x,.0,.11)*smooth(z,.0,.09)*smooth(y,.492,.602)*(1.-smooth(y,.747,.863))
    return q


def narrow(x,sigma):return np.exp(-(x/sigma)**2)


def normal_field(p,faces,ref):
    i,j,k=faces.T
    direction=unit(np.cross(p[j]-p[i],p[k]-p[i]))
    agree=dot(direction,ref[i]+ref[j]+ref[k])
    direction[agree<0.]*=-1.
    _,weld=np.unique(np.round(p,6),axis=0,return_inverse=True)
    total=np.zeros((weld.max()+1,3))
    for a,b,c in [(i,j,k),(j,k,i),(k,i,j)]:
        u=unit(p[b]-p[a])
        v=unit(p[c]-p[a])
        angle=np.arccos(dot(u,v).clip(-1.,1.))
        np.add.at(total,weld[a],direction*angle[:,None])
    return unit(total[weld]+1.21*ref)


def lining(fields,triangles,source):
    # Turn under and close the opening. The new rim continues into the
    # existing calf between joint rows so the inside never reveals sky.
    pos=fields['POSITION']
    foot=fields['TEXCOORD_0'][:,1]<.0001
    selected=foot & (pos[:,1]<.467)
    ids=np.flatnonzero(selected)
    pairs=np.stack((triangles,np.roll(triangles,-1,axis=1)),axis=2).reshape(-1,2)
    pairs=pairs[selected[pairs].all(axis=1)]
    left=pos[ids,0]>.0
    nodes=source.doc['nodes']
    name=[nodes[i]['name'] for i in source.doc['skins'][0]['joints']]
    a,b=pos[ids],fields['NORMAL'][ids]
    b=b.copy()
    b[:,1]=np.minimum(b[:,1],.0)
    centre=np.c_[np.where(left,.181,-.181),np.minimum(.371,a[:,1]+.007),np.full(len(ids),-.053)]
    inward=centre-a
    pinned=np.zeros_like(fields['JOINTS_0'][ids])
    pinned[:,0]=np.where(left,name.index('calf_l'),name.index('calf_r'))
    prev=pairs
    solid=[triangles]
    for k,f in enumerate([.015,.054,.174,.55,.864]):
        q=a+inward*f
        q[:,1]-=[.002,.003,.003,.001,.0][k]
        n=unit(b*(1.-smooth(f,.0,.16))+np.array([.0,-1.,.0])*smooth(f,.0,.07))
        uv=fields['TEXCOORD_0'][ids].copy()
        uv[:,1]=[.003,.009,.016,.043,.061][k]
        next_ids=np.zeros(len(pos),int)
        next_ids[ids]=np.arange(len(ids))+len(fields['POSITION'])
        nxt=next_ids[pairs]
        i,j=prev.T
        m,h=nxt.T
        solid.append(np.stack((j,i,m,j,m,h),axis=1).reshape(-1,3))
        prev=nxt
        extra=dict(POSITION=q,NORMAL=n,TEXCOORD_0=uv)
        if k>=3:
            extra.update(JOINTS_0=pinned,WEIGHTS_0=np.tile([1.,.0,.0,.0],(len(ids),1)))
        for key in fields:
            fields[key]=np.vstack((fields[key],extra.get(key,fields[key][ids])))
    return np.vstack(solid)


def build(src,target):
    b=copy_scene(src)
    fields,g=source_layer(src,'RoadSaffron')
    main=np.arange(len(g.p))<1292
    points=np.column_stack([g.p,g.n,g.uv,main,fields['COLOR_0'],dense(fields['JOINTS_0'],fields['WEIGHTS_0'])])
    faces=g.tri
    for i in range(3):points,faces=refine(points,faces,i)
    p,n,uv,main,color,w=np.split(points,[3,6,8,9,13],axis=1)
    q=shape(p,uv,main[:,0])
    j,w=channels(w)
    # Smooth the high frequency changes of the base pleat over each ring.
    new=normal_field(q,faces,n)
    normal=unit(mix(n,new,smooth(q[:,1],.365,.411)*(1.-smooth(q[:,1],.865,.972))))
    updates=dict(POSITION=q,NORMAL=normal,TEXCOORD_0=uv,JOINTS_0=j,WEIGHTS_0=w,COLOR_0=color)
    faces=lining(updates,faces,src)
    pr=dict(parts(reader(b)))['RoadSaffron']
    for key,v in updates.items():pr['attributes'][key]=b.array(v,component=5123 if key=='JOINTS_0' else 5126)
    assert len(q)<65535 and faces.min()>=0
    pr['indices']=b.array(faces.ravel(),component=5123)
    print('silk folds',len(q),len(faces),'triangles')
    save(b,target)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('source')
    cli.add_argument('name')
    args=cli.parse_args()
    build(Source(CACHE/(args.source+'-promise-lakshmana.glb')),CACHE/(args.name+'-promise-lakshmana.glb'))
