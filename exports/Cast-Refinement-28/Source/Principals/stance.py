"""Closed leg chains in the studio rig. Keep the soles still under a moving pelvis."""
import numpy as np
from action import ease, euler, mul, norm


def plant(rig, name, t):
    if name in ('Rama','RamaForest','LakshmanaForest'):
        prepare = ease((t-1.89)/1.61)*ease((6.44-t)/1.42)
        # Load the rear heel just before the arrow rises, then bring the
        # weight forward along the line of the shot.
        load = ease((t-.66)/.96)*ease((3.54-t)/1.1)
        pelvis = (9.*prepare-5.*load,-4.-2.*load,3.*prepare)
        # Ankle centres in rig mm. The knee bends towards the middle toes.
        targets = ((241.,151.74,90.,34.),(-229.,151.74,-121.,-9.))
        if name=='LakshmanaForest':
            pelvis = (5.*prepare,-14.-3.*prepare,2.+7.*prepare)
            targets = ((223.,151.74,98.,31.),(-211.,151.74,-95.,-2.))
    elif name=='Lakshmana':
        defend = ease((t-1.93)/1.58)*ease((6.39-t)/1.49)
        block = ease((t-5.06)/1.5)*ease((9.51-t)/1.23)
        pelvis = (-10.-8.*defend+7.*block,-17.-9.*defend-3.*block,2.+13.*defend-4.*block)
        targets = ((234.,151.74,-129.,31.),(-228.,151.74,86.,-19.))
    else:
        raise ValueError(name)

    rig.shift('pelvis',np.asarray(pelvis)*.001)
    for side,(x,y,z,yaw) in zip('lr',targets):
        top,knee,heel,toe = (part+'_'+side for part in ('thigh','calf','foot','ball'))
        hip = rig.global_pose(top)[0]
        goal = np.array([x,y,z])*.001
        femur,shin = [np.linalg.norm(rig.original_lengths[k]) for k in (knee,heel)]
        reach = np.linalg.norm(goal-hip)
        if reach>=femur+shin:
            raise ValueError(f'{name} cannot reach the {side} mark at {t:.3f}')
        axis = (goal-hip)/reach
        theta = np.deg2rad(yaw)
        pole = np.array([np.sin(theta),0.,np.cos(theta)])
        bend = norm(pole-axis*np.dot(pole,axis))
        along = (femur*femur-shin*shin+reach*reach)/(2.*reach)
        target = hip+axis*along+bend*np.sqrt(femur*femur-along*along)
        rig.align(top,knee,target)
        rig.align(knee,heel,goal)
        rig.orient(heel,mul(euler(-11.89,yaw,0.),rig.rest[heel][1]))
        rig.rot[toe] = rig.orig[toe]
