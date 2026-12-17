"""Measure the quiver against the moving shoulder and cross-body wrap."""
from study import (ART, WORK, Source, np, unit, dot, body_name, smooth)
from scan import Motion, Skinned
from surface import Tracer
from drape_scan import connected
from argparse import ArgumentParser
from pathlib import Path
from scipy.spatial.transform import Rotation


def bag_points(bag):
    g = bag.mesh
    joint = bag.names.index('TravelQuiver')
    mat = bag.joints[np.arange(len(g.p)),bag.weights.argmax(1)]
    body = mat == joint
    tri = g.tri[body[g.tri].all(1)]
    # Test the side of the leather case facing the body, including
    # the empty regions between the long edges along the shaft.
    sheet = g.p[tri].astype(float)
    knots = g.uv[tri,1]
    a,b,c = sheet.transpose(1,0,2)
    samples = np.linspace(.0,1.,15)
    weights = np.array([(u,v,1.-u-v) for u in samples for v in samples if u+v<=1.])
    pts = np.einsum('nk,tkj->tnj',weights,sheet).reshape(-1,3)
    t = np.einsum('nk,tk->tn',weights,knots).ravel()
    keep = (pts[:,2]>-.173)&(t>.013)&(t<.95)
    return pts[keep],t[keep]


def orient(angle, offset_mm):
    pivot = np.array([-.096,1.39,-.175])
    rotation = Rotation.from_rotvec(np.deg2rad(angle)*unit(np.array([-.825,-.565,.0]))).as_matrix()
    shift = pivot-rotation@pivot + [0.,0.,.001*offset_mm]
    return rotation,shift


def inspect(src,motion,label,stride,angle=0.,offset_mm=0.):
    bag = Skinned(src,'Leather')
    pts,level = bag_points(bag)
    rotation,shift = orient(angle,offset_mm)
    pts = pts@rotation.T+shift
    shells = []
    for material in ['Skin','RoadIndigo','RoadJourneyBrocade']:
        item = Skinned(src,material)
        g = item.mesh
        x,y,z = g.p[g.tri].mean(1).T
        keep = (abs(x)<.246)&(y>.921)&(z<.046)
        ids, t = np.unique(g.tri[keep],return_inverse=True)
        shells.append((item,ids,t.reshape(-1,3)))
    seq = np.flatnonzero(motion.areas=='road')[::stride]
    cases = motion.matrices(seq,['TravelQuiver'])[:,0]
    cuts = np.array([.0,.1,.22,.34,.46,.58,.7,.82,.91,.95])
    groups = [np.flatnonzero((level>=a)&(level<b)) for a,b in zip(cuts,cuts[1:])]
    results = np.full((len(seq),len(groups)),np.nan)
    for start in range(0,len(seq),32):
        batch = seq[start:start+32]
        geo = np.concatenate([item.pose(motion,batch,ids,False)[:,tri] for item,ids,tri in shells],1)
        for n,tri in enumerate(geo):
            index = start+n
            m = cases[index]
            forward = unit(m[:,2])
            surface = pts@m[:,:3].T + m[:,3]
            direction = np.broadcast_to(forward,surface.shape)
            depth = Tracer(tri).first(surface-.153*forward,direction,.342)
            valid = depth<.341
            for k,ids in enumerate(groups):
                active = ids[valid[ids]]
                if len(active):
                    results[index,k] = (depth[active].min()-.153)*1000.
    np.savez(WORK/(label+'-bag.npz'),seq=seq,mm=results,cuts=cuts)
    print(label,len(seq),'poses. Rows from base to rim, columns min, p05, median, max in mm')
    print(np.nanpercentile(results,[0,5,50,100],axis=0).T.round(1))
    for col in (0,4,7):
        if np.isfinite(results[:,col]).any():
            k = seq[np.nanargmin(results[:,col])]
            print('nearest',col,motion.samples[k][:4])


if __name__ == '__main__':
    parser=ArgumentParser()
    parser.add_argument('role')
    parser.add_argument('label')
    parser.add_argument('--source',type=Path)
    parser.add_argument('--stride',type=int,default=13)
    parser.add_argument('--angle',type=float,default=0.)
    parser.add_argument('--offset',type=float,default=0.)
    args=parser.parse_args()
    inspect(Source(args.source or ART/body_name(args.role)),Motion('fig-'+args.role),args.label,args.stride,args.angle,args.offset)
