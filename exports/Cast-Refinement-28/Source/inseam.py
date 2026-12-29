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
        lower = np.clip((.868-p[piece,1])/.137,0.,1.)
        lower = lower**2*(3.-2.*lower)
        move = (lower>0.)&opp.any(1)
        if not move.any():
            continue
        use = piece[move]
        active = np.unique(np.r_[j[use].ravel(),good])
        vals = np.zeros((len(use),len(names)))
        np.add.at(vals,(np.arange(len(use))[:,None],j[use]),w[use])
        delta = vals[:,bad]*lower[move,None]
        vals[:,good] += delta
        vals[:,bad] -= delta
        sel = active[np.argsort(-vals[:,active],axis=1,kind='stable')[:,:4]]
        updated = np.take_along_axis(vals,sel,axis=1)
        j[use] = sel
        w[use] = updated/updated.sum(1,keepdims=True)
        altered += len(use)
    if altered:
        m.set(a['JOINTS_0'],j)
        m.set(a['WEIGHTS_0'],w)
    return altered
