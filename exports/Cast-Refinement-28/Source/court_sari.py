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


def court_cut(m,reach=False):
    """Shape the silk and arm together, up to the bound edge of the sleeve."""
    from Principals.karatala import forearm, bodice, underfold
    from Principals.proportions import sculpt, chest_and_elbow
    pieces = m.j['meshes'][0]['primitives']
    for i in (0,1,3,4):
        sculpt(m,pieces[i],forearm)
    for layer in pieces[:5]:
        sculpt(m,layer,lambda p:.54*bodice(p,True)+.61*underfold(p))

    def volume(p):
        x,y,z = p.T
        u = abs(x)
        under = ramp(u,.098,.156)*(1.-ramp(u,.179,.272))*ramp(y,1.364,1.418)
        drop = under*(1.-ramp(y,1.419,1.492))*(1.-ramp(abs(z),.055,.111))
        cap = ramp(u,.111,.168)*(1.-ramp(u,.246,.357))*ramp(y,1.36,1.415)*(1.-ramp(y,1.521,1.565))
        rise = np.exp(-((u-.177)/.057)**2)*ramp(y,1.451,1.499)*(1.-ramp(y,1.521,1.565))
        return np.stack([.004*np.sign(x)*rise,(y-1.46)*cap*.121-.014*drop+.006*rise,
                         (z+.013)*cap*.122-.002*drop],axis=1)

    def smooth(p):
        x,y,z = p.T
        u = abs(x)
        edge = ramp(u,.091,.127)*ramp(y,1.382,1.431)*(1.-ramp(u,.226,.306))
        face = (1.-ramp(u,.117,.17))*ramp(z,.061,.097)*ramp(y,1.33,1.39)*(1.-ramp(y,1.424,1.467))
        return np.maximum(.59*edge,.91*face)

    def facing(p):
        x,y,z = p.T
        u = abs(x)
        front = ramp(z,.043,.098)*ramp(y,1.246,1.341)*(1.-ramp(y,1.432,1.486))
        curve = .132-2.58*(y-1.379)**2-4.48*(u-.071)**2
        front *= ramp(u,.022,.061)*(1.-ramp(u,.119,.153))
        return np.stack([0*x,-.010*front,.68*(curve-z)*front],axis=1)

    for layer in pieces[1:4]:
        sculpt(m,layer,volume)
    chest_and_elbow(m,pieces[1],surface=smooth)
    sculpt(m,pieces[1],facing)
    for pr in pieces[:2]:
        sleeve_turn(m,pr,reach)


def sleeve_turn(m,pr,reach=False):
    # The old crest turned over during the bangle exchange, exposing the arm
    # beneath it. Let the top lead the underarm as the elbow comes forward.
    a = pr['attributes']
    p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
    names = [m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    x,y,z = p.T
    for side,d in [('l',1.),('r',-1.)]:
        ids = np.flatnonzero((d*x>.087)&(d*x<.308)&(y>1.319)&(y<1.56))
        v,h,b = d*x[ids],y[ids],z[ids]
        front,level = (b+.009)/.073,(h-1.462)/.066
        roll = ramp(v-.001*front+.017*level,.057,.293)
        upper = np.clip(.50+.51*level-.10*front,0.,1.)
        collar = .88*(.21+.79*upper)*ramp(v,.095,.178)
        arm = roll*(.01+.34*(2.*roll-1.)**2)
        weights = np.column_stack(((1.-collar)*(1.-roll),collar*(1.-roll),roll-arm,arm))
        keys = [names.index(k) for k in ('spine_03','clavicle_'+side,'Bend_upperarm_'+side,'upperarm_'+side)]
        mix = ramp(v,.087,.13)*(1.-ramp(v,.255,.308))*ramp(h,1.319,1.362)
        local = np.zeros((len(ids),len(names)))
        np.add.at(local,(np.arange(len(ids))[:,None],j[ids]),w[ids]*(1.-mix[:,None]))
        local[:,keys] += weights*mix[:,None]
        keep = np.argsort(-local,axis=1)[:,:4]
        val = np.take_along_axis(local,keep,axis=1)
        if reach:
            # In a full reach or a prayer the forearm turns inward.
            # Carry the outer sleeve with the humerus sooner.
            hinge = keep==keys[2]
            shaft = keep==keys[3]
            share = .16*np.exp(-((v-.267)/.047)**2)*ramp(h,1.359,1.42)
            share *= (val*hinge).sum(1)*shaft.any(1)
            val += (shaft.astype(float)-hinge)*share[:,None]
        j[ids],w[ids] = keep,val/val.sum(1,keepdims=True)
    m.set(a['JOINTS_0'],j)
    m.set(a['WEIGHTS_0'],w)


def crossed_sash(m):
    from Principals.proportions import sculpt
    def fall(p):
        x,y,z = p.T
        front = ramp(z,.037,.095)
        waist = ramp(y,1.04,1.149)*(1.-ramp(y,1.191,1.283))
        crossing = ramp(y,1.282,1.329)*(1.-ramp(y,1.420,1.474))
        return np.column_stack((x*0.,y*0.,front*(.009*crossing-.015*waist)))
    for pr in m.j['meshes'][0]['primitives']:
        if m.j['materials'][pr['material']]['name']=='Loom Sheath':
            sculpt(m,pr,fall)
    fit_crossing(m)


def fit_crossing(m):
    """Seat the visitor's two dark silk strips against the pleats and gold."""
    from kanchi import sections
    parts = m.j['meshes'][0]['primitives']
    by_name = {m.j['materials'][pr['material']]['name']:pr for pr in parts}
    center = .008
    backing = by_name['Wrist hide']['attributes']
    p = m.arr(backing['POSITION'])
    grid = p.reshape(-1,96,3)
    mid = grid[7]
    phase = np.arctan2(mid[:,0],mid[:,2]-center)
    dist = np.hypot(mid[:,0],mid[:,2]-center)

    def course(theta):
        return (np.interp(theta,phase,mid[:,1],period=2.*pi),
                np.interp(theta,phase,dist,period=2.*pi))

    def attach(a,p,low):
        # Follow the girdle's spine weights through the waist bend.
        m.set(a['POSITION'],p)
        j,w = (m.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0'))
        ids = m.j['skins'][0]['joints']
        j[low,0] = ids.index(m.nameid('pelvis'))
        j[low,1] = ids.index(m.nameid('spine_01'))
        w[low,1] = np.interp(p[low,1],[.865,.975,1.045,1.09],[0.,.04,.259,.422])
        w[low,0] = 1.-w[low,1]
        w[low,2:] = 0.
        m.set(a['JOINTS_0'],j)
        m.set(a['WEIGHTS_0'],w)

    # Keep the pleats from poking out between the cords at the back.
    theta = np.arctan2(grid[:,:,0],grid[:,:,2]-center)
    r = np.hypot(grid[:,:,0],grid[:,:,2]-center)
    floor = dist[None,:]-.001-.26*(grid[:,:,1]-mid[None,:,1])
    fill = np.maximum(floor-r,0.)*ramp(-np.cos(theta),.315,.653)
    grid[:,:,0] += fill*np.sin(theta)
    grid[:,:,2] += fill*np.cos(theta)
    m.set(backing['POSITION'],p)

    # Tuck both loose ends behind the band.
    a = by_name['Loom Sheath']['attributes']
    p = m.arr(a['POSITION'])
    theta = np.arctan2(p[:,0],p[:,2]-center)
    height,belt = course(theta)
    h = p[:,1]-height
    radius = np.hypot(p[:,0],p[:,2]-center)
    p[:,1] -= .041*(1.-ramp(h,.003,.112))
    radius += (belt-.031-radius)*(1.-ramp(h,.054,.109))
    p[:,0] = radius*np.sin(theta)
    p[:,2] = center+radius*np.cos(theta)
    attach(a,p,h<.102)

    # Wrap the striped silk around the new crossing. Sample the closed
    # edge once, then share both its position and normal across the join.
    a = by_name['Loom Twist']['attributes']
    p = m.arr(a['POSITION'])
    rows = len(p)//14
    angles = np.linspace(-pi,pi,rows)
    ys = np.linspace(.985,1.142,43)
    cloth = np.maximum.reduce([sections(m,by_name[n],ys,angles[:-1],np.array([0.,center]))
                               for n in ('Choli','Drape','Loom Sheath')])
    cloth = np.maximum.reduce([np.roll(cloth,k,1) for k in (-1,0,1)])
    cloth = np.column_stack((cloth,cloth[:,0]))
    theta = np.repeat(angles,14)
    v = np.tile(np.linspace(0.,1.,14),rows)
    height,belt = course(theta)
    h = .007+.065*v+.003*np.sin(theta)
    p[:,1] = height+h
    r = np.array([np.interp(y,ys,col) for y,col in zip(p[:,1].reshape(rows,-1),cloth.T)]).ravel()
    offset = .002*np.sin(v*4.*pi+theta*2.)
    hem = .004-.003*ramp(-np.cos(theta),.315,.653)
    radius = belt-.024+(r-belt+.030+offset)*ramp(h,.023,.039)-hem*ramp(v,.71,1.)
    p[:,0] = radius*np.sin(theta)
    p[:,2] = center+radius*np.cos(theta)
    grid = p.reshape(-1,14,3)
    along = np.gradient(grid,axis=0)
    along[0] = along[-1] = .5*(grid[1]-grid[-2])
    normals = np.cross(along,np.gradient(grid,axis=1)).reshape(-1,3)
    if (normals*m.arr(a['NORMAL'])).sum()<0:
        normals = -normals
    m.set(a['NORMAL'],normals/np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1.e-8))
    attach(a,p,slice(None))


def gestures(m):
    """Sample a folded thumb at rest and during the bangle exchange."""
    from Principals.fingers import grip_pose
    thumb = [(14,-17,-11),(0,8,-16),(0,4,-9)]
    return [grip_pose(m,thumb,curl) for curl in (
        [(15,0,0),(24,0,0),(15,0,0)],[(43,-2,-1),(54,-2,-1),(26,-1,0)])]


def prepare(m,r):
    from kanchi import fit
    from palm_rest import Resting
    join_throat(m,r)
    hands(m)
    speaking = r['name'] in ('Ahalya','TrijataLanka','Lankini')
    if speaking or r['name'] in QUEENS | {'Manthara','Shurpanakha','Tataka'}:
        m.grip_samples = ()
    neckline(m,court=True)
    sleeves(m,court=True)
    ease_cap(m)
    if hasattr(m,'grip_samples'):
        court_cut(m,r['name'] in ('Tataka','TrijataLanka','Kaikeyi','Sumitra'))
    fit(m)
    setup(m,praying=r['name']=='Sumitra',soften_web=True)
    if hasattr(m,'grip_samples'):
        # Include the extra forearm twist joints added by setup().
        m.grip_samples = gestures(m)
        if speaking:
            # Open the left palm while the right gestures beside the body.
            from Principals.fingers import grip_pose
            thumb = [(14,-17,-11),(0,8,-16),(0,4,-9)]
            m.grip_samples += [
                grip_pose(m,[(0,0,0)]*3,[(11,-1,-3),(18,0,0),(10,0,0)],'l'),
                grip_pose(m,thumb,[(26,-1,-3),(28,0,0),(17,0,0)],'r'),
                grip_pose(m,thumb,[(36,-2,-2),(35,-1,0),(20,0,0)],'r')
            ]
        if r['name']=='Tataka':
            from Principals.fingers import grip_pose
            m.grip_samples += [
                grip_pose(m,[(0.,0.,0.)]*3,[(13,0,3),(19,-1,0),(9,0,0)],'l'),
                grip_pose(m,[(14,-17,-11),(0,8,-16),(0,4,-9)],
                          [(47,-2,-1),(40,-1,0),(24,-1,0)],'r')
            ]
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
    if r['name']=='Shurpanakha':
        crossed_sash(m)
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
        rest('l',[.069+.006*drift,1.124+.019*u,.171],7.-3.*u,13.)
    elif name=='Mandodari':
        rest('r',[-.076,1.141+.023*u,.173],-8.+3.*u,-14.)
        rest('l',[.097+.006*drift,1.28+.046*u,.217],-28.-9.*u,11.+4.*u,-75.)
    elif name in ('Kaikeyi','Shurpanakha'):
        invite = name=='Shurpanakha'
        depth = .207 if invite else .174
        rest('l',[.078+.011*drift,1.139+.014*drift,depth],6.,14.)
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
