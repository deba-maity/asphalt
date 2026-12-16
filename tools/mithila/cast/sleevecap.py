"""Cut fitted sleeves from the armhole to the raised cuff.

The fitting reference is the mean upper-arm rotation relative to spine_03
in the court, procession and handoff. The cooked character uses ordinary
four-influence skinning in every renderer.
"""
from hip_silk import *
from scipy.ndimage import gaussian_filter1d

FRAMES={
    -1:[[[.045635,-.998845,.015068,1.267659],[.71564,.043212,.697131,1.596508],
          [-.696977,-.021031,.716785,-.149671]],
         [[.718191,-.687233,.109143,.982955],[.612954,.699051,.36826,.619812],
          [-.329377,-.197581,.923294,.19795]]],
     1:[[[.220888,.974983,-.024833,-1.275481],[-.957831,.221659,.182831,1.39261],
         [.183762,-.0166,.982831,.003528]],
        [[.758993,.644913,-.089533,-.931016],[-.633305,.763166,.128462,.529974],
         [.151175,-.0408,.987665,.046537]]]}


def clip(base,side,edge=.1431):
    from dresswork import selected
    f,tri=base
    p=f['POSITION']
    x,y,z=p.T
    value=np.where(y>1.302,side*x-edge,-1.)
    inside=value<=0.
    active=inside[tri].sum(1)
    border=[]
    points=[]
    cuts={}
    faces=[]
    def split(a,b):
        if a>b:a,b=b,a
        if (a,b) not in cuts:
            assert min(y[a],y[b])>1.302
            k=len(p)+len(points)
            cuts[a,b]=k
            points.append((a,b,float(-value[a]/(value[b]-value[a]))))
        return cuts[a,b]
    for t in tri[(active>0)&(active<3)]:
        poly=[]
        for a,b in zip(t,np.roll(t,-1)):
            if inside[a]:poly.append(a)
            if inside[a]!=inside[b]:poly.append(split(a,b))
        faces.extend([[poly[0],poly[j],poly[j+1]] for j in range(1,len(poly)-1)])
        border.append([k for k in poly if k>=len(p)])
    a,b,r=map(np.array,zip(*points))
    out={}
    for key,v in f.items():
        end=mix(v[a],v[b],r)
        if key=='JOINTS_0':end=v[a]
        if key=='NORMAL':end=unit(end)
        out[key]=np.vstack((v,end))
    # Place the armhole on the fourth spine link. Ease the chest weights
    # toward that support over the final three centimetres.
    q=out['POSITION']
    reach=smooth(q[:,0]*side,edge-.034,edge-.0001)*smooth(q[:,1],1.324,1.392)
    w=dense(out['JOINTS_0'],out['WEIGHTS_0'])
    w*=1.-reach[:,None]
    w[:,4]+=reach
    out['JOINTS_0'],out['WEIGHTS_0']=channels(w)
    edges=np.array(border)
    ring=out['POSITION'][len(p):]
    pts,ix=np.unique(ring.round(6),axis=0,return_inverse=True)
    # The bridal blouse has two armhole UV cuts offset by 0.01 mm.
    for i,j in cKDTree(pts).query_pairs(.000025):
        ix[ix==j]=i
    pts,ix=np.unique(pts[ix],axis=0,return_inverse=True)
    connection=[[] for i in pts]
    for a,b in ix[edges-len(p)]:
        if a!=b:
            connection[a].append(b)
            connection[b].append(a)
    if not all(len(c)==2 for c in connection):
        raise ValueError([(i,pts[i].tolist(),c) for i,c in enumerate(connection) if len(c)!=2])
    run=[0]
    while True:
        next_id=next((a for a in connection[run[-1]] if a not in run),None)
        if next_id is None:break
        run.append(next_id)
    assert len(run)==len(pts)
    torso=np.vstack([tri[active==3],np.array(faces)])
    return selected(out,torso,np.ones(len(torso),bool)),pts[run]


def sleeve(points,side,first):
    x,y,z=points.T
    phi=np.unwrap(np.arctan2((y-1.462)/.050,(z-.004)/.068))
    if phi[-1]<phi[0]:return sleeve(points[::-1],side,first)
    idx=phi.argmin()
    p=np.roll(points,-idx,axis=0)
    p=np.vstack((p,p[0]))
    s=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    s=s/s[-1]
    # Longitudes are spaced by length along the cut. Match their phase
    # to the armpit and let them relax to a circle at the finished cuff.
    phi=np.unwrap(np.arctan2((p[:,1]-1.462)/.050,(p[:,2]-.004)/.068))
    phi=s*TAU+np.mean(phi-s*TAU)
    t,_=grid(20,len(s))
    c=np.cos(phi)+0.*t
    u=np.sin(phi)+0.*t
    # Upper cap, outside of the upper arm, then inside the metal edge.
    cap=np.stack([side*(.189+.042*u),1.462+.072*u-.011*c,.003+.067*c],axis=-1)
    cap[...,1]+=.004*u**2
    w=.0043*np.sin(18.3*t+1.96*c+.4*u)+.0029*np.sin(35.1*t-2.94*c)
    w*=smooth(t,.31,.62)*(1.-smooth(t,.72,.951))*(1.+.84*u)*.337
    rad=.046*(1.-smooth(t,.82,.995))+.0418*smooth(t,.82,.995)+w
    axis=np.stack([0.*u,u,c],axis=-1)
    last=np.stack([side*(.348-.002*c),1.443+rad*u,-.014+rad*c],axis=-1)
    before=np.stack([side*(.241-.017*u),1.443+.061*u,-.014+.062*c],axis=-1)
    arm,bend=np.array(FRAMES[side])
    def move(m,x):return x@m[:,:3].T+m[:,3]
    def bez(a,b,c,d):
        q=t[...,None]
        inv=1.-q
        return inv**3*a+3.*inv**2*q*b+3.*inv*q*q*c+q**3*d
    end=move(arm,last)
    near=move(arm,before)
    inner=(.5-.5*u)**1.54
    start=.65*p+.35*end
    start[...,0]+=side*.003
    finish=.35*p+.65*end
    finish[...,0]-=side*.004
    target=bez(p,mix(cap,start,inner),mix(near,finish,inner),end)
    pulse=np.sin(t*np.pi)**2
    target[...,0]+=side*(.005+.004*u)*pulse
    target[...,2]+=.009*c*pulse
    target+=((axis*w[...,None])@arm[:,:3].T)*(.84*pulse)[...,None]
    # Separate the translation of the cuff from the twist of the arm.
    # All positions are stored in the fitted reference, and both helpers
    # have identity local rest in the skin's upper-chest frame.
    advance=t*(.84+.16*t)
    turn=advance*(.18+.82*t)
    weights=np.zeros((*t.shape,first+2))
    weights[...,4]=1.-advance
    weights[...,first]=advance-turn
    weights[...,first+1]=turn
    uv=pattern(.78*s+0.*t,-2.915+.513*t)
    # Calculate normals in the dressed reference pose and rotate them
    # into bind space for storage with the unposed positions.
    centre=target[:,:-1].mean(1,keepdims=True)
    fields,tri=panel(target,uv,weights,target-centre)
    n=fields['NORMAL'].reshape(*t.shape,3)
    n[:,0]=n[:,-1]=unit(n[:,0]+n[:,-1])
    aim=mix(axis@arm[:,:3].T,np.stack([side*(1.-t),.42*u,c],axis=-1),.69*(1.-t)**2)
    n=unit(n+.61*unit(aim))
    fields['NORMAL']=n.reshape(-1,3)
    return fields,tri


def fitted(base,first):
    from dresswork import join
    body,right=clip(base,-1)
    body,left=clip(body,1)
    f,tri=join(body,sleeve(right,-1,first),sleeve(left,1,first+2))
    # Give the split armhole vertices a shared surface direction. This
    # keeps the response continuous on both sides of the texture seam.
    p=f['POSITION']
    _,idx,weld=np.unique(p.round(5),axis=0,return_index=True,return_inverse=True)
    ring=np.isclose(abs(p[:,0]),.1431,atol=.000006)&(p[:,1]>1.39)
    f['NORMAL'][ring]=f['NORMAL'][idx[weld[ring]]]
    return f,tri


def grain(layer):
    f,tri=layer
    x,y,z=f['POSITION'].T
    uv=f['TEXCOORD_0']
    # The longitudes relax to a regular repeat under the arms. Preserve
    # the sleeve panel on its own chart, including the sewn armhole loop.
    torso=np.arange(len(x))<np.flatnonzero(np.isclose(abs(x),.1431,atol=1.e-7)&
            np.isclose(uv[:,1],-2.915,atol=1.e-6))[0]
    centre=np.interp(y,[.97,1.07,1.15,1.23,1.38,1.44,1.52],[-.01,.018,.052,.057,.045,.024,.0])
    ratio=np.interp(y,[.97,1.16,1.31,1.47],[.84,.596,.641,.69])
    phi=np.arctan2(x*ratio,z-centre)
    v=(y-1.145)*2.635+.047*np.sin(phi*2.-.22)+.026*np.cos(phi*3.)
    uv[torso]=np.stack((phi/np.pi,v),axis=1)[torso]
    cuts=torso[tri].all(1)&(np.ptp(uv[tri,0],axis=1)>1.)
    lo=cuts[:,None]&(uv[tri,0]<0.)
    copies,mapping=np.unique(tri[lo],return_inverse=True)
    tri=tri.copy()
    tri[lo]=len(x)+mapping
    fields={k:np.vstack((v,v[copies])) for k,v in f.items()}
    fields['TEXCOORD_0'][len(x):,0]+=2.
    return fields,tri


def supports(src,b):
    skin=b.doc['skins'][0]
    joints=skin['joints']
    nodes=b.doc['nodes']
    spine=next(i for i,j in enumerate(joints) if nodes[j]['name']=='spine_03')
    from surface import reader
    bind=reader(b).array(skin['inverseBindMatrices']).reshape(-1,16)
    frames=list(bind)
    for label in ['Right','Left']:
        for mode in ['Travel','Roll']:
            nodes[joints[spine]]['children'].append(len(nodes))
            joints.append(len(nodes))
            nodes.append(dict(name='Cuff'+label+mode,matrix=np.eye(4).ravel().tolist()))
            frames.append(bind[spine])
    skin['inverseBindMatrices']=b.array(np.array(frames),'MAT4')
