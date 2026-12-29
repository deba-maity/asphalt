"""Check the finished Sita GLB across the complete offering loop."""
import argparse
import numpy as np
from deformation import models, norm
from posecheck import Body
from clipcheck import table


def sample(m,pr,ids,frames):
    a = pr['attributes']
    p,j,w = [m.arr(a[k])[ids] for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    T = (frames[:,j]*w[None,:,:,None,None]).sum(2)
    q = (T[:,:,:,:3]@p[None,:,:,None])[:,:,:,0]+T[:,:,:,3]
    return q,T[:,:,:,:3]


def cloth(m,pr,frames):
    """Test the sign of deformed area against the skinned rest normal."""
    v = m.arr(pr['attributes']['POSITION']).astype(float)
    f = m.arr(pr['indices']).reshape(-1,3)
    def cross(q):
        a,b,c = np.moveaxis(q[...,f,:],-2,0)
        return np.cross(b-a,c-a)
    initial = cross(v)
    mag = np.linalg.norm(initial,axis=1)
    valid = mag>1.e-10
    normal = norm(initial)
    minimum = float('inf')
    for i in range(0,len(frames),8):
        q,T = sample(m,pr,slice(None),frames[i:i+8])
        ref = norm((T[:,f].mean(2)@normal[:,:,None])[:,:,:,0])
        signed = np.sum(cross(q)*ref,axis=2)
        minimum = min(minimum,np.min(signed[:,valid]/mag[valid]))
    return int(valid.sum()),float(minimum)


def closed_sleeves(m,pr):
    """Only the neckline, waist and cuffs are allowed to be open."""
    a = pr['attributes']
    v = m.arr(a['POSITION'])
    t = m.arr(pr['indices']).reshape(-1,3)
    p,ids,inv = np.unique(v,axis=0,return_index=True,return_inverse=True)
    inv = inv.ravel()
    for key in ('JOINTS_0','WEIGHTS_0'):
        w = m.arr(a[key])
        if not np.array_equal(w,w[ids[inv]]):
            raise ValueError('Stitches have different joint influences')
    f = inv[t]
    edges = np.column_stack([f.ravel(),np.roll(f,1,axis=1).ravel()])
    edge,n = np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
    x,y,z = p[edge[n==1]].mean(1).T
    cuff = abs(x)>.346
    waist = y<1.09
    collar = (abs(x)<.096)&(y>1.50)
    if not (cuff|waist|collar).all() or (n>2).any():
        raise ValueError('Open or overlapping sleeve panel')
    print('Open edges at the neckline, waist and cuffs',collar.sum(),waist.sum(),cuff.sum())


def verify(count):
    m = Body(models/'Sita.glb').model
    parts = {m.j['materials'][p['material']]['name']:p for p in m.j['meshes'][0]['primitives']}
    frames = table(m,np.linspace(0.,9.6,count))
    gauze,train = parts['DawnVeil'],parts['Vermilion train']
    u,v = m.arr(gauze['attributes']['TEXCOORD_0']).T
    edge = np.flatnonzero(abs(u)==abs(u).max())
    key = np.sign(u[edge])*(1.-v[edge]/v.max())
    x,y = m.arr(train['attributes']['TEXCOORD_0']).T
    start = np.flatnonzero(y==0.)
    rows = np.argmin(abs(key[:,None]-(2.*x[start]-1.)),axis=1)
    if len(np.unique(rows))!=len(start):
        raise ValueError('Unpaired train stitches')
    a,_ = sample(m,gauze,edge,frames)
    b,_ = sample(m,train,start[rows],frames)
    gap = 1000*np.linalg.norm(a-b,axis=2).max()
    crown = np.flatnonzero(v==v.max())
    crown = crown[u[crown].argsort()]
    cap,_ = sample(m,gauze,crown,frames)
    back = 1000*np.linalg.norm(cap-cap[:,::-1],axis=2).max()
    print(count,'samples,',len(start),'stitches, maximum separation in mm',round(gap,5),round(back,5))
    if max(gap,back)>.02:
        raise ValueError('A veil seam has opened')
    closed_sleeves(m,parts['Choli'])
    for name in ('Choli','Vermilion train','DawnVeil'):
        faces,minimum = cloth(m,parts[name],frames)
        print(name,faces,'triangles, minimum signed area ratio',round(minimum,5))
        if minimum<=0.:
            raise ValueError('Reversed triangle in '+name)


if __name__=='__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--samples',type=int,default=193)
    args = cli.parse_args()
    if args.samples<2:
        cli.error('Please supply at least two samples')
    verify(args.samples)
