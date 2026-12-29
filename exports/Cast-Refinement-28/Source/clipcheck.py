"""Parallel samples of one exported skin for the cast inspection scripts.

Use node indices throughout. A thumb and a prop on the other hand can
legitimately share a display name. As in deformation.pose, measure in
the unscaled rig frame and apply the outer scale to ground distances.
"""
import numpy as np
from atelier import norm


def table(model, times, *, world_space=False, targets=None):
    """Pass world_space for all scene nodes with root transforms and scale."""
    nodes = model.j['nodes']
    clip = model.j['animations'][0]
    frames = len(times)
    parent = {k:i for i,node in enumerate(nodes) for k in node.get('children',())}
    order = []

    def add(i):
        if i in order:
            return
        if i in parent:
            add(parent[i])
        order.append(i)

    roots = range(len(nodes)) if world_space else model.j['skins'][0]['joints']
    for i in roots if targets is None else targets:
        add(i)
    channels = {}
    for ch in clip['channels']:
        i = ch['target']['node']
        key = ch['target']['path']
        if key not in ('rotation','translation','scale') or i not in order:
            continue
        src = clip['samplers'][ch['sampler']]
        if src.get('interpolation','LINEAR')!='LINEAR':
            raise ValueError('The studio check expects linear key tracks')
        keys = model.arr(src['input']).reshape(-1).astype(float)
        data = model.arr(src['output']).astype(float)
        if len(keys)==1:
            channels[i,key] = data
            continue
        j = np.searchsorted(keys,times).clip(1,len(keys)-1)
        f = ((times-keys[j-1])/(keys[j]-keys[j-1])).clip(0.,1.)[:,None]
        a,b = data[j-1],data[j]
        if key=='rotation':
            b[(a*b).sum(1)<0.] *= -1.
            channels[i,key] = norm(a*(1.-f)+b*f)
        else:
            channels[i,key] = a*(1.-f)+b*f
    world = {}
    for i in order:
        node = nodes[i]
        if 'matrix' in node:
            # Static glTF attachments store their local transform column first.
            local = np.asarray(node['matrix'],dtype=float).reshape(4,4).T
            world[i] = world[parent[i]]@local if i in parent else np.broadcast_to(local,(frames,4,4))
            continue
        q = channels.get((i,'rotation'),np.array(node.get('rotation',[0.,0.,0.,1.])))
        v = channels.get((i,'translation'),node.get('translation',[0.,0.,0.]))
        x,y,z,w = np.broadcast_to(q,(frames,4)).T
        local = np.zeros((frames,4,4))
        local[:,0,:3] = np.column_stack([1-2*(y*y+z*z),2*(x*y-w*z),2*(x*z+w*y)])
        local[:,1,:3] = np.column_stack([2*(x*y+w*z),1-2*(x*x+z*z),2*(y*z-w*x)])
        local[:,2,:3] = np.column_stack([2*(x*z-w*y),2*(y*z+w*x),1-2*(x*x+y*y)])
        local[:,:3,3] = v
        if world_space and ('scale' in node or (i,'scale') in channels):
            local[:,:3,:3] *= np.broadcast_to(channels.get((i,'scale'),node.get('scale')),(frames,3))[:,None,:]
        local[:,3,3] = 1.
        world[i] = world[parent[i]]@local if i in parent else local
    if world_space:
        return world
    skin = model.j['skins'][0]
    inv = model.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    return (np.stack([world[i] for i in skin['joints']],1)@inv)[:,:,:3]


def sandals(b):
    """Get sole vertices in the foot fitting, ignoring greaves and straps."""
    m = b.model
    nodes = m.j['nodes']
    pads = {}
    for side in 'rl':
        foot = 'foot_'+side
        parent = nodes[m.nameid(foot)]
        for i in parent.get('children',()):
            if nodes[i]['name']!=foot+'Fitting':
                continue
            for j in nodes[i].get('children',()):
                if nodes[j]['name']!='Bound sandals':
                    continue
                pr = m.j['meshes'][nodes[j]['mesh']]['primitives'][0]
                pts = m.arr(pr['attributes']['POSITION'])
                pads[foot] = (pts[pts[:,2]<.05],pts[pts[:,2]>.174])
    return pads
