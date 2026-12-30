"""Set resting palms on the animated blouse and pallu before recording a pose."""
import numpy as np
from action import euler, mul, rotate, xyz


def envelope(p,faces):
    """Maximum Z on the triangles overlapping each (X,Y) sample."""
    low = faces[:,:,:2].min(1)
    high = faces[:,:,:2].max(1)
    use = ((low<=p[:,:2].max(0))&(high>=p[:,:2].min(0))).all(1)
    a,b,c = faces[use].transpose(1,0,2)
    lo,hi = low[use],high[use]
    row,col = np.where((p[:,None,0]>=lo[None,:,0])&(p[:,None,0]<=hi[None,:,0])&
                       (p[:,None,1]>=lo[None,:,1])&(p[:,None,1]<=hi[None,:,1]))
    ab,ac = b[col]-a[col],c[col]-a[col]
    ap = p[row]-a[col]
    def cross(v,w):
        return v[:,0]*w[:,1]-v[:,1]*w[:,0]
    det = cross(ab,ac)
    with np.errstate(divide='ignore',invalid='ignore'):
        u,v = cross(ap,ac)/det,cross(ab,ap)/det
    good = (u>=0.)&(v>=0.)&(u+v<=1.)
    z = np.full(len(p),-.2)
    height = a[col,2]+u*ab[:,2]+v*ac[:,2]
    np.maximum.at(z,row[good],height[good])
    return z


class Resting:
    def __init__(self,m):
        sk = m.j['skins'][0]
        self.names = [m.j['nodes'][k]['name'] for k in sk['joints']]
        self.inverse = m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        self.parts = []
        self.layered = False
        self.hands = {}
        for ix,pr in enumerate(m.j['meshes'][0]['primitives']):
            # The visitor's broad diagonal sash sits above both body layers.
            if ix>=3 and m.j['materials'][pr['material']]['name'] not in ('Loom Twist','Loom Sheath'):
                continue
            self.layered |= ix>=3
            a = pr['attributes']
            p,j,w = (m.arr(a[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0'))
            x,y,z = p.T
            if ix==0:
                for side,d in [('l',1.),('r',-1.)]:
                    ids = np.where((x*d>.675)&(y>1.34))[0]
                    # Keep the palm-side contact for each 3 mm tile, even
                    # on the denser hand. Keep nail vertices out of the fit.
                    ids = ids[np.argsort(y[ids])]
                    tiles = np.rint(p[ids][:,[0,2]]/.003).astype(int)
                    _,ind = np.unique(tiles,axis=0,return_index=True)
                    ids = ids[ind]
                    self.hands[side] = p[ids],j[ids],w[ids]
            else:
                f = m.arr(pr['indices']).reshape(-1,3)
                valid = (abs(x)<.149)&(y>1.007)&(y<1.51)&(z>.016)
                f = f[valid[f].any(1)]
                ids,idx = np.unique(f,return_inverse=True)
                self.parts.append(((p[ids],j[ids],w[ids]),idx.reshape(-1,3)))

    def place(self,rig,side,point,axis,pole):
        cache = {}
        def transform(data):
            p,j,w = data
            idx,order = np.unique(j,return_inverse=True)
            for i in idx:
                if i not in cache:
                    pos,rot = rig.global_pose(self.names[i])
                    frame = np.column_stack([*[rotate(rot,v) for v in xyz],pos])
                    cache[i] = frame@self.inverse[i]
            tr = np.stack([cache[i] for i in idx])
            mat = (w[:,:,None,None]*tr[order.reshape(j.shape)]).sum(1)
            return (mat[:,:,:3]@p[:,:,None])[:,:,0]+mat[:,:,3]
        fingers = self.hands[side]
        palm = transform(fingers)
        cover = np.vstack([transform(part)[tri] for part,tri in self.parts])
        # Bring the base and the fingers to the silk together. Keep a small
        # margin for compression of the weave between animation samples.
        gap = palm[:,2]-envelope(palm,cover)
        distal = abs(fingers[0][:,0])>.754
        shift = np.percentile(gap[distal],1.)-np.percentile(gap[~distal],1.)
        across = 1. if side=='r' else -1.
        pitch = np.clip(shift/.082,-.34,.34)*.83
        yaw = euler(0.,across*np.degrees(pitch),0.)
        basis = np.stack([rotate(yaw,v) for v in xyz])
        palm = (palm-point)@basis+point
        depth = palm[:,2]-envelope(palm,cover)
        goal = point.copy()
        # On a short clip the interpolated wrist can settle a millimetre
        # closer than the measured key pose. Allow for it over the silk.
        clearance = .00345 if hasattr(rig.M,'grip_samples') else .00225
        if self.layered:
            clearance += .0025
        goal[2] += np.clip(clearance-depth.min(),-.061,.017)
        axis = mul(yaw,axis)
        # Aim the elbow back along the metacarpals while leaving some
        # lateral space for the fabric and the shoulder above it.
        tangent = rotate(axis,[-across,0.,.045])
        elbow = goal-.223*tangent
        rig.arm(side,goal,.73*elbow+.27*np.asarray(pole))
        rig.orient('hand_'+side,mul(axis,rig.rest['hand_'+side][1]))
