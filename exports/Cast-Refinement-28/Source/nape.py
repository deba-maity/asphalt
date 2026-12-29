"""Gather Kumbhakarna's hair behind the ears, then fan it across the back plate."""
import numpy as np
from coif import Curl
from atelier import add
from Principals.proportions import ramp

FIT=np.array([.879,1.117,1.033])


def nape(m,r):
    c=Curl(m,r)
    rng=c.seed
    # Four receding rows, from the ridge behind the ear to the centre.
    # Place the ends on the armour in bind space. A slight wave runs
    # diagonally across adjacent strands so there is no centre parting.
    for i in range(-16,17):
        a=i/16.
        k=abs(a)
        ripple=8.*np.sin(i*.71)
        root=69.*a
        x=101.*a
        end=-286.+89.*k**2+rng.uniform(-42.,24.)
        q=np.array([
            [root*.86,172.-38.*k,-72.+54.*k*k],
            [root*1.19,148.-27.*k,-114.+61.*k*k],
            [85.*a,81.,-141.+96.*k*k],
            [87.*a,19.,-139.+87.*k*k],
            [103.*a+ripple,-41.,-151.+73.*k*k],
            [1.23*x+ripple,-91.,-183.+63.*k*k],
            [1.39*x-.8*ripple,-131.,-206.+49.*k*k],
            [1.29*x-ripple,-167.,-197.+38.*k*k],
            [1.35*x-8.+ripple,end*.86,-191.+36.*k*k],
            [1.53*x+10.+ripple,end,-188.+27.*k*k]])
        q[:,2]-=rng.uniform(-4.,1.7)
        w=rng.uniform(.9,1.17)*np.array([3.,14.,18.,15.,14.,12.,12.,10.,6.,.12])
        c.lock(q,w,3,51,i%3,10)
        q[:,2]-=w*.62
        q[4:,0]+=np.sin(np.arange(6)+4.*a)*7.
        q[6:,1]-=rng.uniform(2.,17.)
        c.lock(q,w*.58,2,43,(i+1)%3,8)
    c.g.finish(None,'Locks over the cuirass')
    bind(m,'Locks over the cuirass')


def bind(m,label):
    # Frame coordinates follow the enlarged head up to the nape. At the
    # bottom of the neck, the ends move with the spine instead of sweeping
    # through the metal as he looks down and turns his head.
    sk=m.j['skins'][0]
    a,b=(sk['joints'].index(m.nameid(k)) for k in ('Head','spine_03'))
    origin=np.linalg.inv(m.arr(sk['inverseBindMatrices'])[a].reshape(4,4).T)[:3,3]
    node=m.j['nodes'][m.nameid(label)]
    node['skin']=0
    for pr in m.j['meshes'][node['mesh']]['primitives']:
        at=pr['attributes']
        p=m.arr(at['POSITION'])
        w=ramp(-p[:,1],-.052,.127)
        m.set(at['POSITION'],origin+p*FIT)
        v=m.arr(at['NORMAL'])/FIT
        m.set(at['NORMAL'],v/np.maximum(1.e-8,np.linalg.norm(v,axis=1))[:,None])
        joints=np.tile(np.array([a,b,0,0],dtype='<u2'),(len(w),1))
        at['JOINTS_0']=add(m.j['accessors'],dict(
            bufferView=m.block(joints.tobytes()),componentType=5123,count=len(w),type='VEC4'))
        at['WEIGHTS_0']=m.put(np.column_stack([1.-w,w,np.zeros((len(w),2))]))
