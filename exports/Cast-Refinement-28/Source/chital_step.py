"""Ground the original deer clips in bind space with the replacement legs."""
import numpy as np
from action import euler
from chital_skin import step
from clipcheck import table


def time_range(m,clip,count):
    end=max(float(m.arr(a['input']).max()) for a in clip['samplers'])
    return np.linspace(0.,end,count)


def record(m,clip,node,key,times,values):
    if isinstance(node,str):
        node=m.nameid(node)
    sampler=dict(input=m.put(times),output=m.put(values),interpolation='LINEAR')
    for c in clip['channels']:
        if c['target']==dict(node=node,path=key):
            clip['samplers'][c['sampler']]=sampler
            return
    clip['channels'].append(dict(target=dict(node=node,path=key),sampler=len(clip['samplers'])))
    clip['samplers'].append(sampler)


def samples(m,clip,t):
    original=m.j['animations']
    try:
        m.j['animations']=[clip]
        return table(m,t)
    finally:
        m.j['animations']=original


def segments(m,which):
    for pr in m.j['meshes'][0]['primitives']:
        label=m.j['materials'][pr['material']]['name']
        if label not in which:
            continue
        attr=pr['attributes']
        yield label,tuple(m.arr(attr[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))


def sole(m,poses):
    for _,(v,j,w) in segments(m,['Split deer hoof']):
        index=int(j[0,0])
        p=poses[:,index,1,:]
        yield index,np.min(p[:,:3]@v.T,axis=1)+p[:,3]


def extent(m,poses,stride=1):
    low=np.full(len(poses),np.inf)
    for label,(v,j,w) in segments(m,['Split deer hoof','Chital | leg','Chital | coat']):
        sl=slice(None,None,stride if label!='Split deer hoof' else 1)
        p=np.column_stack([v[sl],np.ones(len(v[sl]))])
        j,w=j[sl],w[sl]
        y=np.zeros((len(poses),len(p)))
        for b in np.unique(j):
            value=np.sum(np.where(j==b,w,0.),axis=1)
            select=np.flatnonzero(value>0.)
            y[:,select]+=np.einsum('ni,pi->np',poses[:,b,1,:],p[select])*value[select]
        low=np.minimum(low,y.min(1))
    return low


def lower(m,clip):
    # Instead of dropping the hips below the supporting legs, bring the
    # wrists under the breast and rotate the shins back to the hocks.
    t=time_range(m,clip,97)
    u=t/t[-1]
    bend=step(u,.049,.864)
    turn=step(u,.42,.987)
    reach=step(u,.0,.47)
    def key(name,x,y=0.,z=0.):
        record(m,clip,name,'rotation',t,[euler(*a) for a in zip(*np.broadcast_arrays(x,y,z))])
    key('Spine',-.27*bend,-6.*turn,-1.25*turn)
    key('Withers',4.*bend)
    key('Neck',5.+19.*reach+17.*turn,-13.*turn)
    key('Poll',3.+12.*reach-4.*turn,-23.*turn,-4.*turn)
    for suffix,d in [('L',1.),('R',-1.)]:
        f='Fore'+suffix
        h='Hind'+suffix
        lead=step(u,.049+d*.006,.863+d*.005)
        tucked=step(u,.051,.85)
        key(f+'0',-36.*lead-3*d*turn,0.,7.*lead*d)
        key(f+'1',145.*lead+3*d*turn,5.*lead*d)
        key(f+'2',-49.*tucked)
        key(f+'3',-35.*tucked)
        rear=bend**(2.84-1.388*bend)
        key(h+'0',-10.*rear-d*turn,0.,13.*rear*d)
        key(h+'1',44.*rear+d*turn,0.,-6.*rear*d)
        key(h+'2',-106.*rear,0.,-7.*rear*d)
        key(h+'3',40.*rear)
        key(h+'4',15.*rear)
    node=m.j['nodes'][m.nameid('Spine')]
    shift=np.tile(np.asarray(node['translation']),(len(t),1))
    shift[:,2]-=.047*bend
    record(m,clip,'Spine','translation',t,shift)
    low=extent(m,samples(m,clip,t),3)
    shift[:,1]-=low
    record(m,clip,'Spine','translation',t,shift)
    poses=samples(m,clip,t)
    for j,clearance in sole(m,poses):
        # Lower the wrists through the transfer of support, in local space.
        # Retain a little air beneath the toes while the wrists take weight.
        name=m.j['nodes'][m.j['skins'][0]['joints'][j]]['name']
        root=m.nameid(name[:-1]+'0')
        parent=1 if name.startswith('Fore') else 0
        drop=np.clip(clearance-.004*turn,.0,.036)
        origin=m.j['nodes'][root]['translation']
        record(m,clip,root,'translation',t,origin-drop[:,None]*poses[:,parent,1,:3])
    below=extent(m,samples(m,clip,t),2)
    shift[:,1]-=below
    record(m,clip,'Spine','translation',t,shift)


def bound(m,clip):
    # During recovery the old upper leg turned past the horizontal.
    # Limit the lift of the stifle. Carry the rest of the rotation in
    # the shin and cannon so each foot retains its orientation.
    tracks={m.j['nodes'][c['target']['node']]['name']:clip['samplers'][c['sampler']]
            for c in clip['channels'] if c['target']['path']=='rotation'}
    for side in ('HindR','HindL'):
        q=m.arr(tracks[side+'0']['output'])
        lift=np.maximum(.0,-.38-2.*np.arctan2(q[:,0],q[:,3]))*.821
        for i,f in enumerate((1.,-.8,-.2)):
            k=tracks[side+str(i)]
            v=m.arr(k['output'])
            assert np.max(abs(v[:,1:3]))<.00001
            a=np.arctan2(v[:,0],v[:,3])+.5*f*lift
            v[:,0]=np.sin(a)
            v[:,3]=np.cos(a)
            k['output']=m.put(v)
    # The lead forefoot missed the ground through the entire recovery.
    # Let the body descend earlier after the apex. Both forefeet support
    # the landing in succession, before the hind pair pushes off.
    c=next(c for c in clip['channels'] if c['target']==dict(node=m.nameid('Spine'),path='translation'))
    sampler=clip['samplers'][c['sampler']]
    ts=m.arr(sampler['input']).ravel()
    pos=m.arr(sampler['output'])
    u=ts/ts[-1]
    pos[:,1]-=.067*step(u,.683,.817)*step(u,.938,.838)
    sampler['output']=m.put(pos)


def settle(m):
    nodes=m.j['nodes']
    rig=m.j['skins'][0]['joints']
    parent={j:i for i,n in enumerate(nodes) for j in n.get('children',[])}
    for clip in m.j['animations']:
        if clip['name']=='Bound_loop':
            bound(m,clip)
        if clip['name']=='Fold':
            lower(m,clip)
            continue
        t=time_range(m,clip,193 if clip['name']=='Bound_loop' else 129)
        times=[m.arr(s['input']).ravel() for s in clip['samplers']]
        t=np.unique(np.concatenate([t]+times).astype('f4')).astype(float)
        poses=samples(m,clip,t)
        for j,low in sole(m,poses):
            # Small up/down shifts of the limb roots only during support.
            # Preserve all hoof rotations and free flight above the threshold.
            delta=-low*step(low,.037,.007)
            end=nodes[rig[j]]['name']
            root=m.nameid(end[:-1]+'0')
            par=rig.index(parent[root])
            shift=np.array(nodes[root]['translation'])+delta[:,None]*poses[:,par,1,:3]
            record(m,clip,root,'translation',t,shift)


def gaze(m,frame,key):
    from equine_eye import eyes
    from atelier import norm
    bind=m.arr(m.j['skins'][0]['inverseBindMatrices'])
    parent=m.node('Orbital sockets',None,m.nameid('Poll'),translation=bind[3,12:15].tolist())
    size=.594 if key=='Fawn' else .536
    def align(d):
        corner=frame([[d*.089,1.542,.636]])[0]
        side=norm(np.array([.532*d,-.012,-.847]))
        out=norm(np.array([.847*d,.176,.532]))
        up=norm(d*np.cross(side,out))
        if up[1]<0:up=-up
        return corner,side*size,up*(size*1.382),out*size
    def blink(model,node):
        timing={'Fawn':(1.327,2.937),'Doe':(1.139,3.272),'Stag':(1.587,3.33),'Maricha':(1.304,2.64)}
        for clip in model.j['animations']:
            end=time_range(model,clip,2)[1]
            beats={'Watch_loop':timing[key],'BrowseAndListen':(.866,3.716,5.138),'Fold':(.317,)}
            if clip['name'] not in beats:
                continue
            t=[0.]
            v=[0.]
            for start in beats[clip['name']]:
                t.extend(start+np.array([-.106,-.064,-.015,.0,.029,.081,.154,.221]))
                v.extend([.0,.313,.919,1.,.908,.412,.079,.0])
            if clip['name']=='Fold':
                t.extend([.682,.772,.869])
                v.extend([.0,.611,.977])
            record(model,clip,node,'weights',t+[end],v+[v[-1]])
    eyes(m,parent,'Bronze' if key=='Maricha' else 'Royal',socket=align,scale=size,
         label='Chital eyes',animation=blink)


def verify(path,count=311):
    from atelier import Model
    m=Model(path)
    assert len(m.j['animations'])==8
    for a in m.j['animations']:
        name=a['name']
        times=time_range(m,a,count)
        pose=samples(m,a,times)
        foot=np.column_stack([h for j,h in sole(m,pose)])
        assert foot.shape==(count,4) and np.isfinite(foot).all()
        if name.endswith('_loop'):
            assert np.allclose(pose[0],pose[-1],atol=.00001),name
            assert foot.min(0).max()<.001,name
        if name!='Bound_loop':
            assert foot.min(1).max()<.001,name
        else:
            assert foot.min(1).max()>.06,name
        depth=foot.min() if name!='Fold' else extent(m,pose).min()
        print(path.stem,name,'depth mm',round(depth*1000,3))
        assert depth>-.0006,name


if __name__=='__main__':
    from pathlib import Path
    for key in ('Doe','Stag','Fawn','Maricha'):
        verify(Path(__file__).resolve().parents[1]/'Models'/(key+'.glb'))
