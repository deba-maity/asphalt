"""Measure authored GLB motion for Hanuman and the Kishkindha princes.

The studio camera normalizes height after loading each actor. Sole distances
here include the authored GLB root transform, before that camera adjustment.
"""

import argparse

import numpy as np

from deformation import models, pose
from posecheck import Body, angle


def studs(m, name):
    """Approximate the nearest lobe surface to the centre of each fixed stud."""
    head = next(g for g in m.j['meshes'] if g['name']==name+' expression mesh')
    part = head['primitives'][0]
    points = m.arr(part['attributes']['POSITION'])*1000.
    triangles = points[m.arr(part['indices']).reshape(-1,3)]
    for side,sign in (('l',1.),('r',-1.)):
        hook = m.j['nodes'][m.nameid('Kundala '+side)]
        post = np.array(hook['translation'])*1000.+[-2.*sign,5.9,-.8]
        near = (np.linalg.norm(triangles-post,axis=2)<21.).any(1)
        a,b,c = (triangles[near]-post).transpose(1,0,2)
        best = np.inf
        for i in range(41):
            v = np.arange(41-i)/40.
            q = a[:,None,:]+(i/40.)*(b-a)[:,None,:]+v[:,None]*(c-a)[:,None,:]
            best = min(best,np.linalg.norm(q,axis=2).min())
        yield best


def measure(name,samples):
    """Check arm orientation, heel and toe pressure, wrist angles and loop closure."""
    body = Body(models/(name+'.glb'))
    m = body.model
    p = body.points
    j,w,n = [m.arr(body.prim['attributes'][k]) for k in ('JOINTS_0','WEIGHTS_0','NORMAL')]
    root = m.j['nodes'][m.j['scenes'][0]['nodes'][0]]
    scale = np.array(root.get('scale',[1.,1.,1.]))
    origin = np.array(root.get('translation',[.0,.0,.0]))
    f = m.arr(body.prim['indices']).reshape(-1,3)
    centres = p[f].mean(1)
    arm = f[(centres[:,1]>1.206)&(abs(centres[:,0])>.094)]
    legs = f[centres[:,1]<.124]
    x,y,z = p.T
    pads = [(x*d>.05)&(y<.109)&zone for d in (1.,-1.)
            for zone in (z<-.039,(z>.048)&(z<.124),z>.124)]
    # Keep the five tips independent. A good big-toe contact can hide
    # four elevated toes on the other side of the same ball joint.
    ends = ((.131,.167,.181),(.167,.189,.18),(.189,.207,.172),
            (.207,.225,.154),(.225,.244,.142))
    toes = [(x*d>=lo)&(x*d<hi)&(y<.109)&(z>=start)
            for d in (1.,-1.) for lo,hi,start in ends]
    wrists = [[body.names.index(k+'_'+side) for k in ('lowerarm','hand','middle_01')]
              for side in ('l','r')]
    positions,contact,turns,reverse = [],[],[],[]
    tips = []
    for i,t in enumerate(np.linspace(.0,5.2,samples)):
        tr = pose(m,t)
        state = (tr@body.bind)[:,:3,3]
        turns.append([angle(state[b]-state[a],state[c]-state[b]) for a,b,c in wrists])
        skin = (tr[j]*w[:,:,None,None]).sum(1)
        q = (skin[:,:,:3]@p[:,:,None])[:,:,0]+skin[:,:,3]
        # Compare orientations in model space, before the nonuniform root scale.
        normals = (skin[:,:,:3]@n[:,:,None])[:,:,0]
        reverse.append([])
        for region in (arm,legs):
            a,b,c = q[region].transpose(1,0,2)
            facing = np.cross(b-a,c-a)
            direction = (facing*normals[region].mean(1)).sum(1)
            reverse[-1].append(np.count_nonzero(direction<-.01*np.linalg.norm(facing,axis=1)))
        world = ((q-origin)*scale+origin)*1000.
        contact.append([world[zone,1].min() for zone in pads])
        tips.append([world[tip,1].min() for tip in toes])
        if i in (0,samples-1):
            positions.append(world)
    loop = np.linalg.norm(positions[0]-positions[-1],axis=1).max()
    held = body.sample(2.517).measure()
    print(name, samples, 'samples, L then R')
    print('  span, waist (mm), ratio at 2.517 s',held['caps'],held['waist'],held['ratio'])
    print('  peak wrist angles (degrees)',np.max(turns,axis=0).round(2))
    print('  opposing triangles, arms and feet',np.max(reverse,axis=0),'loop distance (mm)',round(loop,5))
    print('  toe tip maximum gap (mm)',np.max(tips,axis=0).round(3))
    print('  heel, ball, toes min (mm)',np.min(contact,axis=0).round(3))
    print('  heel, ball, toes max (mm)',np.max(contact,axis=0).round(3))
    if any(nd.get('name')=='Kundala l' for nd in m.j['nodes']):
        print('  stud centre to ear (mm)',np.array(list(studs(m,name))).round(2))


if __name__=='__main__':
    roles = ('Hanuman','Vali','Sugriva','Angada')
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('names',nargs='*')
    parser.add_argument('--samples',type=int,default=81)
    args = parser.parse_args()
    if args.samples<2:
        parser.error('At least two samples are needed to check the loop.')
    for actor in args.names or roles:
        if actor not in roles:
            parser.error('Supported actors are '+', '.join(roles))
        measure(actor,args.samples)
