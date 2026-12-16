"""Retain each king's original diadem and piercing positions. Fit raised
granulation, a string of pearls and moving ear drops to the same head rig.
Units are metres throughout. The sleeve trim is deliberately excluded.
"""
from surface import *
from dresswork import join
from scipy.interpolate import CubicSpline
from math import tau

def fittings(b,role):
    from household import new_surface
    if role!='ketu':s=Source(CACHE/f'initial-promise-{role}.glb')
    names=[b.doc['nodes'][i]['name'] for i in b.doc['skins'][0]['joints']]
    layers=[]
    head=names.index('Head')
    seed=np.random.default_rng(356)
    def add(p,n,tri,tag,uv=None,ear=False):
        count=len(p)
        if uv is None:uv=np.zeros((count,2))
        tone=np.ones((count,4))
        tone[:,0]=tag
        tone[:,1]=.5
        tone[:,2]=smooth(p[:,1],1.758,1.816)
        joints=np.zeros((count,4),np.uint16)
        weights=np.zeros((count,4))
        joints[:,0]=head
        if ear:
            joints[:,1]=np.where(p[:,0]>.0,names.index('KundalaL'),names.index('KundalaR'))
            weights[:,1]=(1.-smooth(p[:,1],1.681,1.71))
        weights[:,0]=1.-weights[:,1]
        mesh={'POSITION':p,'NORMAL':unit(n),'JOINTS_0':joints,'WEIGHTS_0':weights,
              'COLOR_0':tone,'TEXCOORD_0':uv}
        layers.append((mesh,tri))
    def pearl(origin,size,tone=.42,ear=False,lod=7):
        # Polished, slightly flattened half-pearls sit in a chased bezel.
        h,w=5,lod
        theta=np.arange(w)*tau/w
        el=np.linspace(-np.pi*.5,np.pi*.5,h)
        a,u=np.meshgrid(theta,el)
        direction=np.stack([np.sin(a)*np.cos(u),np.sin(u),np.cos(a)*np.cos(u)],2).reshape(-1,3)
        p=direction*size+origin
        ids=np.arange(len(p)).reshape(h,w)
        left=ids[:-1].ravel()
        right=np.roll(ids[:-1],-1,axis=1).ravel()
        tri=np.vstack((np.stack([left[w:],right[w:],left[w:]+w],1),
                       np.stack([right[:-w],right[:-w]+w,left[:-w]+w],1)))
        add(p,direction/size,tri,tone,ear=ear)
    if role=='ketu':
        from drummer import wrap
        wrap(add,pearl)
        new_surface(b,'Diadem',join(*layers),both=True)
        return
    if role=='dasharatha':
        from solar import emblem
        emblem(s,add,pearl)
        new_surface(b,'Diadem',join(*layers),both=True)
        return
    classes={'ChasedGold':.0,'Goldwork':.22,'CarvedStone':.64,'CrownLining':.86,'Pearl':.42}
    for name,pr in parts(s):
        if name not in classes:continue
        a=pr['attributes']
        points=s.array(a['POSITION']).astype(float)
        n=s.array(a['NORMAL']).astype(float)
        uv=s.array(a['TEXCOORD_0']) if 'TEXCOORD_0' in a else None
        tri=s.array(pr['indices']).reshape(-1,3)
        add(points,n,tri,classes[name],uv=uv,ear=name in ('ChasedGold','Pearl'))
        if name=='Goldwork':
            ring=points.reshape(3,65,3)
            def contour(i):
                curve=ring[i].copy()
                curve[-1]=curve[0]
                return CubicSpline(np.linspace(.0,1.,65),curve,bc_type='periodic')
            upper,lower=contour(2),contour(1)
        elif name=='Pearl':
            for side in (-1.,1.):
                q=points[side*points[:,0]>.0]
                centre=q.mean(0)
                pearl(centre+[.0,-.006,.0],[.0034,.0024,.0034],.0,True)
                pearl(centre+[.0,-.011,.0],[.00394,.0057,.00394],.64,True,10)
                pearl(centre+[.0,-.0165,.0],[.00159,.00145,.00159],.0,True)
    for i in range(108):
        k=(i+.5)/108.
        center=lower(k)
        radial=unit(np.array([center[0],0.,center[2]]))
        radius=.00183+seed.normal(.0,.00012)
        pearl(center+radial*.00186+[.0,-.0043,.0],radius,.42 if i%3 else .0)
    for i in range(36):
        # Gem sites alternate with a small floret under each arc.
        t=(i+.5)/36.
        center=upper(t)
        radial=unit(np.array([center[0],0.,center[2]]))
        pearl(center+radial*.0019+[.0,.0067,.0],.00224,.0)
    # A folded silk lining sits inside the open arches. Ridges carry the
    # colour of the outer stole up to the lobes of the central jewel.
    rows,cols=15,129
    v,t=np.meshgrid(np.linspace(.0,.998,rows),np.linspace(.0,1.,cols),indexing='ij')
    edge=upper(t)
    angle=v*np.pi*.5
    crown=np.empty_like(edge)
    ridge=np.cos(16.*tau*t+2.148*v)+.31*np.cos(32.*tau*t+4.296*v)
    fluting=1.+.018*ridge*np.sin(np.pi*v)**.57
    crown[:,:,0]=edge[:,:,0]*.939*np.cos(angle)*fluting
    crown[:,:,2]=edge[:,:,2]*.945*np.cos(angle)*fluting-.014*v
    crown[:,:,1]=edge[:,:,1]+(.049-.0048*np.sin(2.*tau*t))*np.sin(angle)
    crown[:,:,1]+=.0028*ridge*np.sin(np.pi*v)
    crown[:,:,1]=crown[:,:,1]*(1.-v**4)+v**4*(1.849 if role=='janaka' else 1.854)
    n=unit(np.cross(np.gradient(crown,axis=1),np.gradient(crown,axis=0)))
    ids=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].ravel()
    tri=np.vstack((np.stack([ids,ids+1,ids+cols],1),np.stack([ids+1,ids+cols+1,ids+cols],1)))
    add(crown.reshape(-1,3),n.reshape(-1,3),tri,1.,uv=np.stack([t,v],2).reshape(-1,2))
    new_surface(b,'Diadem',join(*layers),both=True)
