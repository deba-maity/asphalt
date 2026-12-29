"""Clearance of opposing dental arches over the three studio performances.

A conservative estimate from the nineteen perimeter samples of every tooth
ring. Check the mesh, including the two rows nearest the hinge. A positive
gap measures the space between the sampled rings. It is not a test of
gum coverage or an exact continuous triangle intersection test.
"""
import numpy as np
from atelier import Model, models
from clipcheck import table
from mount_check import surface


def crowns(m,name):
    parts=m.j['meshes'][m.j['nodes'][m.nameid(name)]['mesh']]['primitives']
    pr,=[t for t in parts if m.j['materials'][t['material']]['name']=='Terror | 4']
    v=m.arr(pr['attributes']['POSITION']).reshape(-1,21,19,3)
    centers=v.mean(2)
    radius=np.linalg.norm(v-centers[:,:,None],axis=-1).max(2)
    return centers,radius


def interval(x,y):
    return y.min((0,1))-x.max(0)


def inspect(key,count=209):
    m=Model(models/(key+'.glb'))
    w=table(m,np.linspace(0.,5.2,count),world_space=True)
    floor=np.inf
    for j,node in enumerate(m.j['nodes']):
        if not np.allclose(w[j][0],w[j][-1],atol=.00001):
            raise ValueError((key,node['name'],'loop'))
        if key!='Kabandha' or 'mesh' not in node:continue
        p,_=surface(m,j)
        if node['name']=='Bent knees and feet':
            v=p@w[j][0,:3].T
            pad=p[v[:,1]<.0001]
            drift=(w[j][:,:3]-w[j][0,:3])@pad.T
            if not len(pad) or np.abs(drift).max()>.00001 or not (pad[:,0].min()<0<pad[:,0].max()):
                raise ValueError('Feet move')
        else:
            floor=min(floor,(w[j][:,1]@p.T).min())
    if key=='Kabandha':
        print('Foot vertices',len(pad),'floor mm',round(1000.*v[:,1].min(),4),
              'other meshes mm',round(1000.*floor,2))
        if floor<0 or abs(v[:,1].min())>.0001:raise ValueError('Floor')
    a,b=('The hollow','Underbite') if key=='Kabandha' else ('Frown','Throat')
    upper,ra=crowns(m,a)
    lower,rb=crowns(m,b)
    transform=np.linalg.inv(w[m.nameid(a)])@w[m.nameid(b)]
    low=lower.reshape(-1,3)@transform[:,:3,:3].transpose(0,2,1)+transform[:,None,:3,3]
    low=low.reshape(count,len(lower),21,3)
    smallest=np.inf
    for i,x in enumerate(upper):
        for j,y in enumerate(low.transpose(1,0,2,3)):
            # Skip only pairs whose bounding boxes are already farther apart.
            reach=max(ra[i])+max(rb[j])+smallest
            if np.any(interval(x,y)>reach) or np.any(x.min(0)-y.max((0,1))>reach):continue
            pt=y[:,:,None,:]-x
            dd=np.sqrt(np.einsum('ijkl,ijkl->ijk',pt,pt))-ra[i]-rb[j,:,None]
            if smallest>dd.min():
                smallest=dd.min()
                hit=i,j,np.unravel_index(dd.argmin(),dd.shape)
    print(key,count,len(upper),len(lower),'gap mm',round(1000.*smallest,2))
    if smallest<0:raise ValueError((key,'crowns',hit))


if __name__=='__main__':
    import sys
    for name in sys.argv[1:] or ('Kabandha','Surasa','Simhika'):
        inspect(name)
