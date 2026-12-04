"""Four-hoof quarter turns with a planted world contact beneath each support leg."""
import numpy as np
from math import pi,sin,cos,sqrt

def smooth(a,b,t):
    x=np.clip((t-a)/(b-a),0.,1.);return x*x*(3-2*x)
def norm(v):return v/max(1e-9,np.linalg.norm(v))
def product(a,b):
    return np.r_[a[3]*b[:3]+b[3]*a[:3]+np.cross(a[:3],b[:3]),a[3]*b[3]-a[:3]@b[:3]]
def inverse(q):return q*[-1,-1,-1,1]
def align(a,b):
    a,b=norm(a),norm(b);q=np.r_[np.cross(a,b),1+np.clip(a@b,-1,1)]
    if np.linalg.norm(q)<1e-5:return np.r_[norm(np.cross(a,[0,0,1])),0.]
    return norm(q)
def yaw(v,a):return np.array([cos(a)*v[0]+sin(a)*v[2],v[1],-sin(a)*v[0]+cos(a)*v[2]])

def fit(stag,stem,points,names,tip,root_shift,paw_yaw,lift):
    rest=np.asarray(points);old=np.diff(rest,axis=0);a=rest[0]+root_shift
    direction=old[-1]
    foot_vector=yaw(direction,paw_yaw)
    joints=[None]*len(rest);joints[0]=a;joints[-1]=tip;joints[-2]=tip-foot_vector
    if stem.startswith("Hind"):
        bend=.32*lift;seg=old[-2]
        hock=np.array([seg[0],cos(bend)*seg[1]-sin(bend)*seg[2],sin(bend)*seg[1]+cos(bend)*seg[2]])
        joints[-3]=joints[-2]-hock
    end=joints[2];ray=end-a;distance=np.linalg.norm(ray);axis=norm(ray)
    upper=np.linalg.norm(old[0]);lower=np.linalg.norm(old[1]);distance=np.clip(distance,abs(upper-lower)+.0001,upper+lower-.0001)
    center=(upper**2+distance**2-lower**2)/(2*distance)
    pole=old[0]-axis*(axis@old[0]);fallback=np.array([0.,0.,1. if stem.startswith("Hind") else -1.])
    if np.linalg.norm(pole)<.0001:pole=fallback-axis*(axis@fallback)
    joints[1]=a+axis*center+norm(pole)*sqrt(max(0.,upper**2-center**2))
    last=np.array([0.,0.,0.,1.]);pose={}
    for i in range(len(rest)-1):
        rotation=align(old[i],np.asarray(joints[i+1])-joints[i])
        pose[(names[i],"rotation")]=product(inverse(last),rotation);last=rotation
    pose[(names[-1],"rotation")]=product(inverse(last),np.array([0.,sin(paw_yaw/2),0.,cos(paw_yaw/2)]))
    return pose

def frame(stag,p,sign):
    angle=sign*pi*.5*smooth(.04,.96,p)
    down=-.061*sin(pi*p)**2
    sideways=.031*sign*sin(2*pi*p)
    shift=np.array([sideways,down,.017*sin(pi*p)])
    pose={("Spine","translation"):stag.coords["Spine"]+shift}
    # The outer forefoot clears first, before the inner hind foot leaves its pin.
    slots={"ForeL":(.035,.38),"HindR":(.17,.51),"ForeR":(.40,.76),"HindL":(.60,.975)}
    for stem,(points,names) in stag.legs.items():
        label=stem if sign>0 else stem[:-1]+("R" if stem.endswith("L") else "L")
        start,end=slots[label];u=float(np.clip((p-start)/(end-start),0,1))
        travel=smooth(0,1,u);lift=sin(pi*u)**1.35
        world=yaw(np.asarray(points[-1]),sign*pi*.5*travel)
        world[1]+=(.128 if stem.startswith("Fore") else .103)*lift
        pose.update(fit(stag,stem,points,names,yaw(world,-angle),shift,sign*pi*.5*travel-angle,lift))
    pose[("Neck","rotation")]=np.array([0.,sin(sign*.14*sin(pi*p)),0.,cos(sign*.14*sin(pi*p))])
    return pose
