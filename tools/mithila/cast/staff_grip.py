"""Measure contact at the knotted grip after posing the sage."""
from surface import ACTORS
from scipy.optimize import minimize
from argparse import ArgumentParser
from scan import *
s=Source(ART/'promise-vishvamitra.glb')
body=Skinned(s,'Skin')
skin=s.doc['skins'][0]
names=[s.doc['nodes'][i]['name'] for i in skin['joints']]
bind=np.linalg.inv(s.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
handle=np.array([[-.8503,.5263,0],[0,0,1],[.5263,.8503,0]])
marker=np.array([.0455,.081,.001,1.])
t=Motion("sage-plant-2")
f=np.arange(0,len(t.samples),43)
p=t.matrices(f,['hand_l'])[:,0]@bind[names.index("hand_l")]
ids=np.flatnonzero(body.mesh.p[:,0]>.715)
tag=np.array(names)[body.joints[ids,body.weights[ids].argmax(1)]]
points=body.pose(t,f,ids,normal=False)
pos=(points-(p@marker)[:,None,:])@p[:,:,:3]@handle.T*.971

def verify(clearance,frame=0):
    off=np.array([clearance[0],.0,clearance[1]])/1.e3
    scale=np.array([clearance[2],1.,clearance[2]])
    coords=(pos[frame]-off)/scale+np.array([0.,1.155,.0])
    ray=coords-np.array([.0038,.0,-.004])
    ray[:,1]=.0
    ray=unit(ray)
    at=tracer.first(coords+ray*.06,-ray,.11)
    delta=(at-.06)*clearance[2]*1000
    return np.array([delta[ix].min() for ix in areas])

def objective(x):
    contact=verify(x)
    loss=np.array([.5,.86,1.,1.,1.,.77])*np.maximum(.0,contact-.4)**2
    return loss.sum()+14.*np.minimum(.0,contact+.69)@np.minimum(.0,contact+.69)

if __name__=='__main__':
    c=Source(ACTORS/'river-cane.glb')
    mesh=Surface.read(c,next(parts(c))[1])
    tracer=Tracer(mesh.cloud())
    parts_=['hand','thumb','index','middle','ring','pinky']
    areas=[np.char.startswith(tag,k) for k in parts_]
    print('gaps, in mm',parts_)
    print('original',verify([.0,.0,1.]).round(2))
    best=minimize(objective,[-5.,4.1,.843],method='Nelder-Mead',bounds=[(-8.,.0),(.0,8.),(.71,1.01)],
        options={'maxiter':113,'fatol':.003,'xatol':.001})
    print('adjustment',best.x.round(5))
    trial=np.array([verify(best.x,frame=i) for i in range(0,len(f),9)])
    print('new mm range',trial.min(0).round(3),trial.max(0).round(3))
