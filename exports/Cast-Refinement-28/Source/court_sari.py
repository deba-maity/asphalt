"""Court tailoring and gestures for the lower-cut, silk-sleeved Videha body."""
import numpy as np
from math import sin, cos, pi

from action import euler, mul, rotate, grip, norm
from offering import BEARERS
from Principals.karatala import hands, bangles
from Principals.neckline import close_darts, neckline, sleeves
from Principals.proportions import ramp
from Principals.radius import setup

QUEENS = {'Sumitra','Kaikeyi','Kausalya','Mandodari'}
FLOWERS = {'Guest07','Mourner','GarlandMaker'}
WEAVERS = {'Dyer','Anasuya','IslandDyer','Refugee','LankaMother'}
GROVE = {'TrijataLanka','Tataka','GroveGuard','Lankini'}
FIT = QUEENS | BEARERS | FLOWERS | WEAVERS | GROVE | {'Shurpanakha','Manthara','Malini'}


def sew(m):
    pr = m.j['meshes'][0]['primitives'][1]
    a = pr['attributes']
    p = m.arr(a['POSITION'])
    # Both sleeve heads are separate texture charts. Match the corresponding
    # panel points while preserving the short ease darts on the inner arm.
    v = m.arr(a['TEXCOORD_0'])[:,1]
    u = abs(p[:,0])
    shoulder = (u>.125)&(u<.15)&(p[:,1]>1.39)
    edge = np.flatnonzero(shoulder&(abs(v+2.915)<.01))
    panel = np.flatnonzero(shoulder&(v>=0.))
    dist = np.linalg.norm(p[edge,None]-p[panel],axis=2)
    nearest = dist.argmin(1)
    pair = (dist.min(1)<.00055)&(dist.argmin(0)[nearest]==np.arange(len(edge)))
    p[edge[pair]] = p[panel[nearest[pair]]]
    m.set(a['POSITION'],p)
    close_darts(m,pr)


def ease_cap(m):
    """Share rotation across the seam so the point of the sleeve rolls in."""
    pr = m.j['meshes'][0]['primitives'][1]
    a = pr['attributes']
    p, j, w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    x,y,z = p.T
    u = abs(x)
    # The small gusset between the neck trim and sleeve had two vertices
    # substantially below the rest of the cloth. Shape the fall from the
    # binding to the deltoid without moving the gold binding itself.
    panel = ramp(u,.085,.092)*(1.-ramp(u,.122,.147))
    panel *= ramp(y,1.484,1.512)*(1.-ramp(abs(z+.003),.014,.035))
    plane = 1.548-.542*(u-.083)-.533*z
    p[:,1] += panel*(plane-y)
    m.set(a['POSITION'],p)
    for side,d in [('l',1.),('r',-1.)]:
        ids = np.where((d*x>.088)&(d*x<.265)&(y>1.348))[0]
        v,h,depth = u[ids],y[ids],z[ids]
        influence = ramp(v,.088,.125)*(1.-ramp(v,.215,.265))*ramp(h,1.35,1.427)
        outside = ramp(v,.12,.231)
        across = 1.-ramp(abs(depth+.01),.056,.114)
        clavicle = (.31+.65*ramp(h,1.423,1.519))*(1.-outside)*across
        arm = outside*outside
        turn = .37*ramp(v,.138,.19)*(1.-arm)
        weights = np.column_stack([(1.-clavicle)*(1.-arm-turn),clavicle*(1.-arm-turn),turn,arm])
        keys = [names.index(k) for k in ('spine_03','clavicle_'+side,'Bend_upperarm_'+side,'upperarm_'+side)]
        mix = np.zeros((len(ids),len(names)))
        np.add.at(mix,(np.arange(len(ids))[:,None],j[ids]),w[ids]*(1.-influence[:,None]))
        mix[:,keys] += influence[:,None]*weights
        keep = np.argsort(-mix,axis=1)[:,:4]
        val = np.take_along_axis(mix,keep,axis=1)
        j[ids],w[ids] = keep,val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)
    # The torso and both sleeves have different UVs along this seam.
    # Rebuild the shared lighting normals after easing the dart and
    # distribute the turn across the neighbouring two rows.
    f = m.arr(pr['indices']).reshape(-1,3)
    row,group = np.unique(np.rint(p*1.e5),axis=0,return_inverse=True)
    group = group.ravel()
    normals = np.zeros_like(row)
    u,v,z = p[f].transpose(1,0,2)
    area = np.cross(v-u,z-u)
    for col in f.T:
        np.add.at(normals,group[col],area)
    normals = norm(normals)
    start = group[f].ravel()
    end = group[np.roll(f,1,axis=1)].ravel()
    for _ in range(2):
        avg = np.zeros_like(row)
        np.add.at(avg,start,normals[end])
        np.add.at(avg,end,normals[start])
        normals = norm(.58*normals+.42*norm(avg))
    blend = (ramp(abs(x),.081,.106)*(1.-ramp(abs(x),.235,.301))*ramp(y,1.337,1.404))[:,None]
    old = m.arr(a['NORMAL'])
    m.set(a['NORMAL'],norm((1.-blend)*old+blend*normals[group]))


def join_throat(m,r):
    """Join the two 44-point boundaries in bind space, including UV duplicates."""
    skin = m.j['meshes'][0]['primitives'][0]
    node = m.j['nodes'][m.nameid(r['name']+' expression mesh')]
    face = m.j['meshes'][node['mesh']]['primitives'][0]
    def boundary(pr,y,above):
        a = pr['attributes']
        p = m.arr(a['POSITION'])
        zone = (p[:,1]>y) if above else (p[:,1]<y)
        tri = m.arr(pr['indices']).reshape(-1,3)
        tri = tri[zone[tri].any(axis=1)]
        # A rim may straddle two texture islands. Count geometric edges.
        v,ref = np.unique(tri,return_inverse=True)
        _,group = np.unique(np.rint(p[v]*1.e5),axis=0,return_inverse=True)
        g = group.ravel()[ref.reshape(-1,3)]
        edge = np.stack([g,np.roll(g,1,axis=1)],axis=2).reshape(-1,2)
        pair,counts = np.unique(np.sort(edge,axis=1),axis=0,return_counts=True)
        out = v[np.isin(group.ravel(),pair[counts==1])]
        out = out[zone[out]]
        if len(np.unique(np.rint(p[out]*1.e5),axis=0))!=44:
            raise ValueError('Unexpected throat boundary for '+r['name'])
        return p,out
    p,i = boundary(skin,1.58,True)
    q,j = boundary(face,0.,False)
    rig = m.j['skins'][0]
    head = rig['joints'].index(m.nameid('Head'))
    at = np.linalg.inv(m.arr(rig['inverseBindMatrices'])[head].reshape(4,4).T)[:3,3]
    d = np.linalg.norm(p[i,None]-at-q[j],axis=2)
    if d.min(axis=0).max()>.00032 or d.min(axis=1).max()>.00032:
        raise ValueError('Mismatched jaw attachment for '+r['name'])
    match = i[d.argmin(axis=0)]
    q[j] = p[match]-at
    m.set(face['attributes']['POSITION'],q)
    n = m.arr(face['attributes']['NORMAL'])
    n[j] = m.arr(skin['attributes']['NORMAL'])[match]
    m.set(face['attributes']['NORMAL'],n)


def prepare(m,r):
    from kanchi import fit
    from palm_rest import Resting
    join_throat(m,r)
    hands(m)
    neckline(m,court=True)
    sleeves(m,court=True)
    ease_cap(m)
    fit(m)
    setup(m,praying=r['name']=='Sumitra',soften_web=True)
    if r['name'] in ('Lankini','GroveGuard'):
        from haft import fit
        fit(m)
    if r['name'] in FIT-{'Manthara'}:
        # The original three circular loops cut through the arm on a turn.
        for pr in m.j['meshes'][0]['primitives']:
            if m.j['materials'][pr['material']]['name']!='Jewellery':
                continue
            positions = m.arr(pr['attributes']['POSITION'])
            tri = m.arr(pr['indices']).reshape(-1,3)
            keep = (np.abs(positions[tri,0])<.51).all(1)
            pr['indices'] = m.put(tri[keep].ravel(),True)
        if r['name'] not in ('GroveGuard','Lankini'):
            bangles(m,r['gem'],r['skirt'])
    if r['name'] in ('Kaikeyi','Kausalya','Mandodari','Shurpanakha','TrijataLanka'):
        m.placement = Resting(m)


def gesture(rig,r,t):
    name = r['name']
    freq = t*pi/2.6
    u = .5-.5*cos(freq)
    drift = sin(freq)
    if name=='Sumitra':
        from Principals.anjali import palms
        for side,d in [('l',1),('r',-1)]:
            palms(rig,side,[0.,1.318+.057*u,.272-.005*u],
                  [d*.319,.97,.063],16.-7.*u,.0381,79.45)
        return

    def rest(side,point,roll,yaw,bend=-78.,curl=.089):
        d = 1. if side=='l' else -1.
        pos = np.asarray(point,float)
        pole = [d*.309,1.019,-.041]
        rig.arm(side,pos,pole)
        axis = mul(euler(-2.,yaw,roll),euler(bend,0.,180.))
        rig.orient('hand_'+side,mul(axis,rig.rest['hand_'+side][1]))
        grip(rig,side,curl)
        for i,key in enumerate(['index','middle','ring','pinky']):
            rig.turn(key+'_01_'+side,euler(-3.1+1.73*i,d*(1.65-i)*3.38,.0))
        for i,pt in enumerate([[.044,-.022,.039],[.069,-.025,.058],[.089,-.024,.075]]):
            thumb = f'thumb_0{i+1}_{side}'
            end = f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_'+side
            rig.rot[thumb] = rig.orig[thumb]
            rig.align(thumb,end,pos+rotate(axis,np.array(pt)*[d,1,1]))
        rig.M.placement.place(rig,side,pos,axis,pole)

    if name=='TrijataLanka':
        # Reach down towards someone seated, then pause with the hand open.
        from grove import offer
        rest('l',[.101-.016*u,1.261+.057*u,.224],-29.-14.*u,13.,-74.,.073)
        offer(rig,u,drift)
    elif name=='Kausalya':
        rest('r',[-.094+.024*u,1.292+.042*u,.205+.014*u],37.+7.*u,-13.-6.*u)
        rest('l',[.066+.006*drift,1.116+.019*u,.166],-6.-4.*u,6.)
    elif name=='Mandodari':
        rest('r',[-.047,1.132+.023*u,.164],7.+4.*u,-6.)
        rest('l',[.097+.006*drift,1.28+.046*u,.217],-28.-9.*u,11.+4.*u,-75.)
    elif name in ('Kaikeyi','Shurpanakha'):
        invite = name=='Shurpanakha'
        rest('l',[.079+.012*drift,1.133+.014*drift,.17],-7.,9.)
        # The queen holds the floor with an open, angled hand. The visitor
        # instead tips the palm up, drawing the fingertips towards herself.
        point = [-.19-.089*u,1.197+(.161 if invite else .112)*u,.292+.098*u]
        rig.arm('r',point,[-.393,1.074,.018])
        up = -19.-8.*u if invite else -9.-19.*u
        turn = 186.-32.*u if invite else 144.-19.*u
        axis = mul(euler(0.,90.+(18. if invite else -13.)*u,up),euler(turn,0.,0.))
        rig.orient('hand_r',mul(axis,rig.rest['hand_r'][1]))
        grip(rig,'r',.197+(.102 if invite else -.084)*u)
        for i,key in enumerate(['index','middle','ring','pinky']):
            rig.turn(key+'_01_r',euler(2.58*i-4.27,(i-1.5)*4.1,.0))
