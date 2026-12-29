"""Fit a waist ornament to the outside of overlapping skirt and sash panels."""
import numpy as np


def sections(m,pr,ys,angles,center):
    p = m.arr(pr['attributes']['POSITION'])
    tri = m.arr(pr['indices']).reshape(-1,3)
    y = p[:,1]
    bottom,top = y[tri].min(1),y[tri].max(1)
    dx,dz = np.sin(angles)[:,None],np.cos(angles)[:,None]
    radius = []
    for v in ys:
        f = tri[(bottom<=v)&(top>v)]
        a,b = np.stack([f,np.roll(f,-1,1)]).reshape(2,-1)
        k = (y[a]>v)!=(y[b]>v)
        a,b = a[k],b[k]
        t = (v-y[a])/(y[b]-y[a])
        chords = (p[a]+t[:,None]*(p[b]-p[a]))[:,[0,2]]-center
        first,last = chords.reshape(-1,2,2).transpose(1,0,2)
        seg = last-first
        den = dx*seg[:,1]-dz*seg[:,0]
        with np.errstate(divide='ignore',invalid='ignore'):
            r = (first[:,0]*seg[:,1]-first[:,1]*seg[:,0])/den
            u = (first[:,0]*dz-first[:,1]*dx)/den
        radius.append(np.where((u>=-1.e-6)&(u<1.000001)&(r<.26),r,0.).max(1,initial=0.))
    return np.array(radius)


def fit(m):
    body = m.j['meshes'][0]['primitives']
    belt = [pr for pr in body if pr.get('extras',{}).get('garment')=='Girdle and fall']
    if not belt:
        return
    center = np.array([.0,.008])
    heights = np.linspace(.738,1.101,51)
    count = 128
    angles = np.arange(count)*2.*np.pi/count
    cloth = np.maximum.reduce([sections(m,body[i],heights,angles,center) for i in (1,2)])
    # Cover the highest pleat within a panel of the strap.
    crest = np.maximum.reduce([np.roll(cloth,k,axis=1) for k in (-1,0,1)])
    # Keep sufficient room over the pleats. The rows of jewels, backing and
    # hanging strands all follow the same profile rather than flattening.
    for _ in range(5):
        smoothed = .5*cloth+.25*(np.roll(cloth,1,axis=1)+np.roll(cloth,-1,axis=1))
        cloth = np.maximum(smoothed,cloth-.0005)
    cloth = np.maximum(cloth,np.roll(cloth,-1,axis=0)-.007)
    # Use the centre of the woven band to measure each angular correction.
    # The dangles can then follow the skirt as it widens below the band.
    core = next((pr for pr in belt if m.j['materials'][pr['material']]['name']
                 in ('Wrist hide','Fold border','Forge | strap')),None)
    if core is None:
        return
    points = m.arr(core['attributes']['POSITION'])
    # On a plain sash the two knotted cords share this material. They
    # follow the band but must not be included in the fitted grid.
    samples = points[:96*15].reshape(15,96,3)
    mid = samples[7]
    phase = np.arctan2(mid[:,0],mid[:,2]-center[1])
    radius = np.hypot(mid[:,0],mid[:,2]-center[1])-.004
    y0 = np.interp(angles,phase,mid[:,1],period=2.*np.pi)
    r0 = np.interp(angles,phase,radius,period=2.*np.pi)
    slope = np.interp(angles,phase,
                     (np.hypot(samples[2,:,0],samples[2,:,2]-center[1])-
                      np.hypot(samples[-3,:,0],samples[-3,:,2]-center[1]))/
                     (samples[-3,:,1]-samples[2,:,1]),period=2.*np.pi)
    reference = r0[None,:]+slope[None,:]*(y0[None,:]-heights[:,None])
    distance = np.clip(reference-cloth-.0051,-.006,.046)
    for _ in range(4):
        distance = (.5*distance+.25*np.roll(distance,-1,1)+.25*np.roll(distance,1,1))
        distance[1:-1] = .5*distance[1:-1]+.25*(distance[:-2]+distance[2:])
    # The hanging knots leave the stiff part of the sash and run along
    # the pleats. Position the centre of the cord with enough room for
    # the small end beads. Preserve the original cross section.
    plain = m.j['materials'][core['material']]['name']=='Fold border'
    if plain:
        drape = cloth.copy()
        for _ in range(4):
            drape = .5*drape+.25*(np.roll(drape,1,axis=1)+np.roll(drape,-1,axis=1))
        drape = np.maximum(drape,cloth-.0018)
        drop = np.clip((y0[None,:]-heights[:,None]-.043)/.058,0.,1.)
        distance = (1.-drop)*distance+drop*(r0[None,:]+.011-drape-.013)
        distance = np.minimum(distance,reference-crest-.005)
    for pr in belt:
        a = pr['attributes']
        p = m.arr(a['POSITION'])
        theta = np.arctan2(p[:,0],p[:,2]-center[1])
        j = theta*count/(2.*np.pi)
        i = np.interp(p[:,1],heights,np.arange(len(heights)))
        row = np.minimum(i.astype(int),len(heights)-2)
        col = np.floor(j).astype(int)
        u,v = i-row,j-col
        def sample(k):
            return (1.-v)*distance[k,col%count]+v*distance[k,(col+1)%count]
        pull = (1.-u)*sample(row)+u*sample(row+1)
        p[:,0] -= pull*np.sin(theta)
        p[:,2] -= pull*np.cos(theta)
        m.set(a['POSITION'],p)
        # The band used to follow the second spine link even on the back
        # of the skirt. Match the skirt's lower joint pair at the waist.
        j,w = (m.arr(a[k]) for k in ('JOINTS_0','WEIGHTS_0'))
        joints = m.j['skins'][0]['joints']
        j[:,0] = joints.index(m.nameid('pelvis'))
        j[:,1] = joints.index(m.nameid('spine_01'))
        w[:,1] = np.interp(p[:,1],[.865,.975,1.045,1.09],[.0,.04,.259,.422])
        w[:,0] = 1.-w[:,1]
        w[:,2:] = 0.
        m.set(a['JOINTS_0'],j)
        m.set(a['WEIGHTS_0'],w)
