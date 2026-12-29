"""Measure the two hand contacts against the opposing sides of a parcel."""
import numpy as np


class Parcel:
    """Rasterise each side from just below the parcel, towards the palm."""
    def __init__(self,m,key):
        mesh = next(item for item in m.j['meshes'] if item['name']==key)
        pieces = []
        for pr in mesh['primitives']:
            name = m.j['materials'][pr['material']]['name']
            # Include the rolled hems, end caps and bag stitches. Exclude
            # the loose ends of the brocade draped over the front.
            v = m.arr(pr['attributes']['POSITION'])*1000.
            f = m.arr(pr['indices']).reshape(-1,3)
            if key!='Bundle':
                if name=='Dyed thread 3':
                    f = f[(f<(47+2*7)*36).all(axis=1)]
                elif name in ('Bell metal','Raw cord'):
                    wires = 4*2*(2 if name=='Bell metal' else 1)
                    f = f[(f<wires*56*6).all(axis=1)]
            pieces.append(v[f])
        tri = np.concatenate(pieces)
        self.fields = {}
        for side,d in [('r',-1.),('l',1.)]:
            facing = np.array([.748*d,-.657,.097])
            facing /= np.linalg.norm(facing)
            up = np.array([.657*d,.748,0.])
            up /= np.linalg.norm(up)
            across = np.cross(up,facing)
            basis = np.stack([up,across,facing],axis=1)
            self.fields[side] = (basis,self.height(tri@basis))

    @staticmethod
    def height(tri):
        height = np.full((481,481),-500.)
        p = tri[tri[:,:,2].max(1)>10.]
        # Barycentric depth over each projected triangle. Batch by
        # bounding box area to keep the corner caps inexpensive.
        lo = np.ceil(p[:,:,:2].min(1)).astype(int).clip(-240,240)
        hi = np.floor(p[:,:,:2].max(1)).astype(int).clip(-240,240)
        span = hi-lo+1
        count = span[:,0]*span[:,1]
        for level in np.unique(np.ceil(np.log2(count.clip(1))).astype(int)):
            use = (count>2.**(level-1)) & (count<=2**level)
            if not np.any(use):
                continue
            rows = np.flatnonzero(use)
            idx = np.arange(2**level)[None,:]
            a,b,c = p[rows].transpose(1,0,2)
            du,dv = b-a,c-a
            x = lo[rows,0,None]+idx%span[rows,0,None]
            y = lo[rows,1,None]+idx//span[rows,0,None]
            u,v = x-a[:,0,None],y-a[:,1,None]
            den = (du[:,0]*dv[:,1]-du[:,1]*dv[:,0])[:,None]
            with np.errstate(invalid='ignore',divide='ignore'):
                j = (u*dv[:,1,None]-v*dv[:,0,None])/den
                k = (v*du[:,0,None]-u*du[:,1,None])/den
                z = a[:,2,None]+j*du[:,2,None]+k*dv[:,2,None]
            ok = (j>=-1.e-5)&(k>=-1.e-5)&(j+k<=1.00001)&(idx<count[rows,None])
            np.maximum.at(height,(240+x[ok],240+y[ok]),z[ok])
        return height

    def clearance(self,side,q):
        basis,field = self.fields[side]
        x,y,z = (q@basis).T
        i,j = np.floor(x).astype(int),np.floor(y).astype(int)
        u,v = x-i,y-j
        i,j = 240+i.clip(-240,239),240+j.clip(-240,239)
        h0 = (1.-v)*field[i,j]+v*field[i,j+1]
        h1 = (1.-v)*field[i+1,j]+v*field[i+1,j+1]
        return z-(1.-u)*h0-u*h1
