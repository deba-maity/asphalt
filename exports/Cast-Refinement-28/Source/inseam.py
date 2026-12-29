"""Keep each half of the silk wrap with its own leg during a wide stance."""
import numpy as np


def panels(tri,count):
    # UV seams make the silk wrap three discrete pieces. Using bind-space
    # X would assign the innermost folds to the opposite leg at the crossing.
    edges = tri[:,[0,1,1,2]].reshape(-1,2)
    links = np.arange(count)
    while True:
        i,j = links[edges].T
        if np.all(i==j):
            break
        np.minimum.at(links,np.maximum(i,j),np.minimum(i,j))
        links = links[links]
    return links


def blend(values):
    t = values.clip(0.,1.)
    return t*t*(3.-2.*t)


def trousers(m):
    return sum(leg_weights(m,part) for part in m.j['meshes'][0]['primitives'])


def leg_weights(m,part):
    if m.j['materials'][part['material']]['name']!='RoadSaffron':
        return 0
    skin = m.j['skins'][0]['joints']
    names = [m.j['nodes'][j].get('name') for j in skin]
    groups = {}
    for c in 'lr':
        groups[c] = [names.index(k+'_'+c) for k in ('thigh','calf','foot')]
    a = part['attributes']
    p,j,w,uv = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0','TEXCOORD_0'))
    tri = m.arr(part['indices']).reshape(-1,3)
    ids = panels(tri,len(p))
    keys,size = np.unique(ids,return_counts=True)
    altered = 0
    for key in keys[size>128]:
        piece = np.flatnonzero(ids==key)
        if np.ptp(uv[piece,0])<.956 or p[piece,1].min()>.48:
            continue
        sign = np.sign(np.mean(p[piece,0]))
        if abs(np.mean(p[piece,0]))<.061:
            continue
        good,bad = (groups[k] for k in ('lr' if sign>0 else 'rl'))
        opp = np.isin(j[piece],bad) & (w[piece]>.0)
        # The folds meet again just below the sash. Avoid a step between
        # the two thighs there by returning to their original hip weights.
        lower = blend((.970-p[piece,1])/.167)
        move = (lower>0.) & ((p[piece,1]<.785)|opp.any(1)|(abs(p[piece,0])<.086))
        if not move.any():
            continue
        use = piece[move]
        active = np.unique(np.r_[j[use].ravel(),good])
        vals = np.zeros((len(use),len(names)))
        np.add.at(vals,(np.arange(len(use))[:,None],j[use]),w[use])
        delta = vals[:,bad]*lower[move,None]
        vals[:,good] += delta
        vals[:,bad] -= delta
        # Attach the upper part of the inside seam to the hips.
        x,y = p[use,:2].T
        pelvis = names.index('pelvis')
        high = blend((y-.673)/.202)*blend((.086-abs(x))/.057)
        for one in (good[0],bad[0]):
            add = high*vals[:,one]
            vals[:,one] -= add
            vals[:,pelvis] += add
        active = np.unique(np.r_[active,pelvis])

        # Change leverage gradually through the bend in the knee.
        origin = m.arr(m.j['skins'][0]['inverseBindMatrices'])
        height = np.linalg.inv(origin[good[1]].reshape(4,4).T)[1,3]
        hinge = 1.-blend((y-height+.168)/.281)
        soft = blend((.203-abs(y-height))/.075)
        pull = (vals[:,good[1]]+vals[:,good[0]])*hinge-vals[:,good[1]]
        vals[:,good[0]] -= soft*pull
        vals[:,good[1]] += soft*pull
        sel = active[np.argsort(-vals[:,active],axis=1,kind='stable')[:,:4]]
        updated = np.take_along_axis(vals,sel,axis=1)
        j[use] = sel
        w[use] = updated/updated.sum(1,keepdims=True)
        altered += len(use)
    if altered:
        m.set(a['JOINTS_0'],j)
        m.set(a['WEIGHTS_0'],w)
    return altered


def greaves(m,name):
    if name in ('HermitageShield','HermitageLancer','SpearGuard'):
        # Gather the hem under the split rim of the shorter greaves.
        from Principals.proportions import sculpt,ramp
        def tuck(p):
            x,y,z=p.T
            ease=1.-ramp(y,.428,.545)
            dx=x-np.sign(x)*(.153+.071*(.463-y))
            dz=z+.025+.102*(.46-y)
            size=np.hypot(dx,dz*.86)
            scale=.46+.1*np.tanh((size-.087)/.04)
            return np.column_stack([-dx*ease*scale,.017*ease,-dz*ease*scale])
        for piece in m.j['meshes'][0]['primitives']:
            if m.j['materials'][piece['material']]['name']=='RoadSaffron':
                sculpt(m,piece,tuck)
    if name in ('Footman02','BannerBearer','Prithugriva','Parusha','Hemamali','Indrajit'):
        # The gathered silk on the younger men extends further down the
        # calves. Ease its hem under the inside lip of the greave.
        from Principals.proportions import sculpt,ramp
        def gather(p):
            x,y,z=p.T
            ease=1.-ramp(y,.419,.581)
            centre=np.sign(x)*(.154+.046*(.462-y))
            dz=z+.024+.226*(.473-y)
            dx=x-centre
            size=np.hypot(dx,dz*.877)
            scale=.427+.088*np.tanh((size-.084)/.043)
            return np.column_stack([-.95*dx*ease*scale,.036*ease,-dz*ease*scale])
        for piece in m.j['meshes'][0]['primitives']:
            if m.j['materials'][piece['material']]['name']=='RoadSaffron':
                sculpt(m,piece,gather)
