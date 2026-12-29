"""Clavicle weights across the fan of the pectoralis and forward deltoid."""
import numpy as np

from pavana import ease


def plane(p):
    """Broaden the pectoral insertion and roll the biceps into the upper arm."""
    x,y,z = p.T.copy()
    u = abs(x)
    def mound(a,b,h,w):
        return np.exp(-((u-a)/h)**2-((y-b)/w)**2)
    front = ease(z,.037,.108)
    outer = mound(.186,1.396,.082,.086)
    upper = mound(.277,1.447,.059,.117)
    p[:,0] += .0173*np.sign(x)*outer*ease(u,.09,.172)*(.56+.44*front)
    p[:,2] += (.0118*outer+.017*upper)*front
    p[:,1] += .0056*upper*ease(y,1.434,1.52)
    flex = mound(.381,1.446,.073,.137)
    p[:,1] -= .096*(y-1.444)*flex
    p[:,2] -= .069*(z+.008)*flex


def roll(rig,side,angle):
    """Turn the upper arm around its own axis without moving the wrist."""
    from action import norm,quat
    upper = 'upperarm_'+side
    elbow = 'lowerarm_'+side
    mid,rot = rig.global_pose(elbow)
    axis = norm(mid-rig.global_pose(upper)[0])
    rig.worldturn(upper,quat(axis,np.deg2rad(angle)))
    rig.orient(elbow,rot)


def fan(M,body,travel=False):
    """Avoid pinching the axilla as the arm rises and turns inward."""
    attrs = body['attributes']
    p,j,w = [M.arr(attrs[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    faces = M.arr(body['indices']).reshape(-1,3)
    joints = M.j['skins'][0]['joints']
    x,y,z = p.T
    for side,d in (('l',1.),('r',-1.)):
        region = (y>(1.113 if travel else 1.201))&(x*d>.057)&(x*d<.378)
        sub = faces[region[faces].all(1)]
        ids,rev = np.unique(sub,return_inverse=True)
        _,first,weld = np.unique(np.rint(p[ids]*1.e5),axis=0,return_index=True,return_inverse=True)
        sample = ids[first]
        tri = weld.ravel()[rev.reshape(-1,3)]
        edges = np.vstack((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
        target,source = np.unique(np.r_[edges,edges[:,::-1]],axis=0).T
        count = np.maximum(1.,np.bincount(target,minlength=len(sample)))
        used,col = np.unique(j[sample],return_inverse=True)
        weights = np.zeros((len(sample),len(used)))
        np.add.at(weights,(np.arange(len(sample))[:,None],col.reshape(-1,4)),w[sample])
        names = [M.j['nodes'][joints[i]]['name'] for i in used]
        u,v,q = x[sample]*d,y[sample],z[sample]
        mask = ease(u,.062,.111)*ease(u,.364,.303)*ease(v,1.216,1.299)*ease(v,1.55,1.504)

        def diffuse(steps):
            for _ in range(steps):
                adj = np.stack([np.bincount(target,weights=c[source],minlength=len(sample))
                                for c in weights.T],1)
                weights[:] += .61*mask[:,None]*(adj/count[:,None]-weights)

        # The four strongest joints at the armpit can leave out the clavicle
        # when the pelvis and three spine links all have non-zero weights.
        # Hand the upper ribcage to the thoracic joint before interpolation.
        chest = names.index('spine_03')
        thorax = mask
        if travel:
            # Spread a deep torso twist over the lower ribs as well.
            thorax = ease(u,.062,.111)*ease(u,.364,.303)*ease(v,1.129,1.316)*ease(v,1.55,1.504)
        for label in ('pelvis','spine_01','spine_02'):
            if label in names:
                slot = names.index(label)
                transfer = weights[:,slot]*thorax
                weights[:,slot] -= transfer
                weights[:,chest] += transfer
        diffuse(36)
        # The fibres angle down from the clavicle into the moving arm.
        # Keep the resulting crease soft as the elbow crosses the chest.
        collar = names.index('clavicle_'+side)
        arm = names.index('Mantle_upperarm_'+side)
        join = ease(u,.092,.194)*ease(u,.33,.26)*ease(q,-.022,.076)
        join *= ease(v,1.362,1.438)*ease(v,1.528,1.489)
        transfer = weights[:,chest]*.87*join
        weights[:,chest] -= transfer
        weights[:,collar] += transfer
        swing = ease(u-.29*(v-1.445),.125,.354)
        total = weights[:,collar]+weights[:,arm]
        transfer = .96*join*(swing*total-weights[:,arm])
        weights[:,arm] += transfer
        weights[:,collar] -= transfer
        diffuse(6)
        top = np.argsort(-weights,axis=1)[:,:4]
        values = np.take_along_axis(weights,top,axis=1)
        values /= values.sum(1,keepdims=True)
        j[ids] = used[top][weld.ravel()]
        w[ids] = values[weld.ravel()]
    M.set(attrs['JOINTS_0'],j)
    M.set(attrs['WEIGHTS_0'],w)
