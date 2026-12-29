"""Two-handed equipment for Lanka. Keep the wrist neutral as the weapon turns."""
from math import cos, sin, pi
import numpy as np
from action import L_GRIP, R_GRIP, euler, mul, inverse, rotate, norm


def handle(m,g,radius,hide,old,gold,light,large=False):
    # A vertical bar behind the dome. Each iron standoff terminates in a
    # rosette on the inside of the shield, clear of the thumb and heel.
    m.shield_offset = np.array([.072,-.0427,-.0051] if large else [.068,-.038,-.005])
    m.shield_radius = .0187 if large else .0176
    core = .0182 if large else .017
    g.wire(hide,[[0,-.076,0],[0,.076,0]],core,22)
    g.wire(old,[[core*cos(u),-.066+.132*u/(18*pi),core*sin(u)]
                for u in np.linspace(0.,18*pi,211)],.001,6)
    for d in (-1.,1.):
        y = d*.094
        z = radius*(.46-.41*(y/radius)**2)
        g.wire(old,[[0,.067*d,0],[0,.081*d,0],[0,.091*d,.012],
                    [0,y,.028],[0,y,z]],.015,14)
        for v in (.061,.068,.076):
            g.wire(gold,[[0,d*v,0],[0,d*(v+.003),0]],.0196,16)
        # Keep the convex fixing below the lining even at its outer edge.
        if large:
            g.oval(old,[0,y,z-.021],[.028,.022,.009],20,10)
        else:
            g.oval(old,[0,y,z-.006],[.036,.033,.018],20,10)
        for a in np.arange(8)*pi/4:
            if large:g.oval(light,[.021*cos(a),y+.015*sin(a),z-.027],.0037,8,6)
            else:g.oval(light,[.024*cos(a),y+.023*sin(a),z-.02],.0037,8,6)
    node = m.node('Shield handle',None,m.attach('hand_l'),
                  translation=m.shield_offset.tolist(),rotation=inverse(L_GRIP).tolist(),
                  extras={'reviewProp':True})
    g.finish(node,'Round shield')


def fit(m):
    m.sword = True
    m.fist = 1.
    m.shaft_offset = np.array([-.072,-.041,-.005])
    m.knuckle_fit = {'r':(-.003,-.003,-.0028),'l':(-.0026,-.0023,-.0032)}
    m.thumb_fit = {'r':[(.018,.039,-.042),(.035,.022,-.026),(.031,.001,.003)]}
    m.handle_radius = .0181


def present(rig,side,at,turn,pole,twist=.88):
    # Turn the gripping hand around the haft without tipping the shaft.
    # Its cross-section is circular, so this also works on long spears.
    sign = 1. if side=='l' else -1.
    offset = rig.M.shield_offset if side=='l' else rig.M.shaft_offset
    base = L_GRIP if side=='l' else R_GRIP
    axis = rotate(turn,[0.,1.,0.])
    yaw = 0.
    for i in range(4):
        pose = mul(turn,euler(0.,yaw,0.))
        q = mul(pose,base)
        rig.arm(side,at-rotate(q,offset),pole)
        if i==3:
            break
        forearm = rig.global_pose('hand_'+side)[0]-rig.global_pose('lowerarm_'+side)[0]
        forward = norm(rotate(q,[sign,0.,0.]))
        direction = norm(forearm-axis*np.dot(axis,forearm))
        angle = np.arctan2(np.dot(np.cross(forward,direction),axis),np.dot(forward,direction))
        yaw += np.degrees(angle)*twist
    rig.orient('hand_'+side,mul(q,rig.rest['hand_'+side][1]))


def guard(rig,name,u,s):
    if name=='GroveGuard':
        aim = euler(1.1+1.5*s,-15.,-2.4+4.65*u)
        foot = np.array([-.351,.078+.0197,.326])
        present(rig,'r',foot+rotate(aim,[0.,1.135,0.]),aim,[-.464,1.092,.038])
        from grove import reach
        reach(rig,'l',[.253+.031*u,1.012+.014*u,.084+.037*u],[.387,1.092,-.124],
              -48.,-55.+11.*u,68.,.54,[19.,32.+5.*u,19.],3.85,
              [(34,-26,41),(55,-42,39),(79,-52,23)])
    else:
        present(rig,'r',np.array([-.341-.028*s,1.11+.107*u,.372+.072*u]),
                euler(26.-12.*u,-21.,31.-13.*u),[-.49,1.041,.056],.68)
        present(rig,'l',np.array([.343+.048*s,1.156+.136*u,.353+.071*u]),
                euler(9.-8.*u,28.-11.*u,-12.+6.*s),[.521,1.098,.018],.54)
