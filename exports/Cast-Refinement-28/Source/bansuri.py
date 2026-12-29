"""Malini's bansuri. Author both hands in the frame of the blowing hole."""
import numpy as np
from action import euler, mul, rotate, inverse, norm, ease, blend
from atelier import Metalwork, tint
from math import pi, sin, cos

RADIUS = .0126
PLACES = {'r':.149, 'l':.293}
PITCH = np.array([-.022,0.,.023,.045])


def breath(t):
    return ease((t-.83)/1.19)*ease((4.27-t)/.93)


def setting(side):
    """Signed distances are measured along the pipe, up and towards the audience."""
    d = 1 if side=='l' else -1
    roll = 14. if d>0 else -6.
    palm = mul(euler(14.,0.,roll),mul(euler(0.,-90.,0.),euler(0.,0.,90.*d)))
    center = np.array([PLACES[side],.0002,-.0456] if d>0 else [PLACES[side],-.005,.051])
    wrist = center-rotate(palm,[d*.08445,-.00525,.00525])
    return wrist,palm


def curved(rig,side,digit,end,before,pole):
    """Place the middle hinge outside the reed, respecting the lengths at rest."""
    keys = [digit+'_0'+str(k)+('_leaf' if k==4 else '')+'_'+side for k in range(1,5)]
    for k in keys[:3]:
        rig.rot[k] = rig.orig[k]
    root = rig.global_pose(keys[0])[0]
    a,b,c = (np.linalg.norm(rig.lengths[k]) for k in keys[1:])
    dip = end+c*norm(before-end)
    delta = dip-root
    unit = norm(delta)
    u = np.clip(np.linalg.norm(delta),abs(a-b)+1.e-5,a+b-.0001)
    off = pole-unit*(unit@pole)
    length = (a*a-b*b+u*u)/(2.*u)
    pip = root+length*unit+np.sqrt(max(0.,a*a-length**2))*norm(off)
    for k,goal in enumerate([pip,dip,end]):
        rig.align(keys[k],keys[k+1],goal)


def hand(rig,side,p,q,t):
    d = 1. if side=='l' else -1.
    wrist,palm = setting(side)
    def at(v):
        return p+rotate(q,v)
    x = PLACES[side]
    goal = at(wrist)
    direction = rotate(mul(q,palm),[d,0.,0.])
    rig.arm(side,goal,goal-.26*direction+[d*(.079 if d>0 else .149),-.057,-.029])
    rig.orient('hand_'+side,mul(mul(q,palm),rig.rest['hand_'+side][1]))
    for i,key in enumerate(['index','middle','ring','pinky']):
        phase = .42*(1.+d)+i*1.89
        lift = (.002+.007*sin(t*5.9+phase)**2)*breath(t) if i==2 or (side=='l' and i==1) else 0.
        if i==3:
            lift = .005
        pad = [.00749,.00582,.00618,.0066] if d>0 else [.00753,.00585,.00636,.0076]
        center = np.array([x+PITCH[i],RADIUS+pad[i]+lift,.0])
        tip = center+[.0,-.001,.007*d]
        near = center+[.0,.004,-d*.012]
        curved(rig,side,key,at(tip),at(near),rotate(q,[0.,.79,-d*.48]))
    if d>0:
        thumb = np.array([x-.010,-RADIUS+.0012,.0])
        curved(rig,side,'thumb',at(thumb),at(thumb+[-.012,-.017,-.003]),rotate(q,[-1.,-.12,.08*d]))
    else:
        for i,point in enumerate([[.111,-.037,.015],[.102,-.02225,-.0062],[.1145,-.0067,-.0198]]):
            start = f'thumb_0{i+1}_r'
            end = f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_r'
            rig.rot[start] = rig.orig[start]
            rig.align(start,end,at(point))


def carry(rig,r,key,frame,t):
    u = breath(t)
    a = t*pi/2.6
    head = euler(7.+2.4*sin(a)-4.*u,5.-25.*u+2.7*sin(a),1.4+2.*cos(a)-3.*u)
    rig.orient('Head',mul(head,rig.rest['Head'][1]))
    lip = rig.global_pose('Head')[0]+rotate(head,[.0,.024,.1206])
    low = np.array([-.148,1.446+.014*cos(a),.209+.009*sin(a)])
    p = (1.-u)*low+u*lip
    p[2] += .025*4.*u*(1.-u)
    q = blend(euler(0.,-9.,-2.),mul(head,euler(0.,-4.,-8.)),u)
    for side in 'rl':
        hand(rig,side,p,q,t)


def equipment(m,r,key):
    wrist,palm = setting('r')
    rot = inverse(palm)
    frame = m.node('Bansuri',None,m.attach('hand_r'),rotation=rot.tolist(),
                   translation=rotate(rot,-wrist).tolist(),extras={'reviewProp':True})
    g = Metalwork(m)
    cane = m.material('Honey cane',tint('964923'),.034,.51)
    ochre = m.material('Fired edge',tint('6c3719'),.08,.44)
    black = m.material('Bore',tint('2d170e'),0.,.86)
    red = m.material('Wound silk',tint('a20e31'),.06,.59)
    gold = m.material('Chased ferrule',tint('efb344'),.68,.26)
    shell = m.material('Seed bead',tint('ffe8c4'),.15,.27)
    dark = m.material('Peacock silk',tint('006464'),.08,.56)
    a,b = -.061,.422
    holes = [0.]+[x+d for x in PLACES.values() for d in PITCH[:3]]
    # Patches on the unrolled surface. Every drilled hole has a bevel, wall
    # and open bore. Preserve the exact circle of the outer and inner shell.
    u = np.arange(10)/10.
    def course(x,v,rad):
        return np.stack([x,rad*np.cos(v),rad*np.sin(v)],-1)
    def tube(mat,x1,x2,rad,r2=None,inside=False):
        v = np.arange(40)*pi/20.
        p = np.array([course(np.full(40,x),v,h) for x,h in [(x1,rad),(x2,r2 if r2 is not None else rad)]])
        g.grid(mat,p,norm(p*[0.,1.,1.])*(-1. if inside else 1.))
    last = a
    for c in holes:
        half = .0098
        tube(cane,last,c-half,RADIUS)
        tube(black,last,c-half,.0092,inside=True)
        last = c+half
        # Trace the same rectangular boundary on both faces of the wall.
        side = np.zeros(40)+1.
        x = np.r_[side,1.-2.*u,-side,2.*u-1.]
        v = np.arange(40)/20.-1.
        z = np.r_[v,np.ones(10),-v,-np.ones(10)]
        rad = .00504 if c==0 else .00438
        radx = rad*(1.19 if c==0 else 1.)
        uz = z/np.hypot(x,z)
        ux = x/np.hypot(x,z)
        def loop(d,h):
            return course(c+ux*(radx+d),uz*(rad+d)/RADIUS,h)
        for h,mat,sig in [(RADIUS,cane,1.),(.0092,black,-1.)]:
            p = [loop(.0006,h)]
            for t in [.15,.32,.5,.7,.86,1.]:
                p.append(course(c+ux*(radx+.0006)*(1.-t)+half*x*t,
                                uz*(rad+.0006)/RADIUS*(1.-t)+z*pi*t,h))
            v = np.array(p)
            g.grid(mat,v,sig*norm(v*[0.,1.,1.]))
        p = np.array([loop(.0006,RADIUS),loop(0.,.0121),loop(0.,.0097),loop(.0006,.0092)])
        g.grid(ochre,p,norm(np.cross(np.gradient(p,axis=0),np.roll(p,-1,1)-np.roll(p,1,1))))
    tube(cane,last,b,RADIUS)
    tube(black,last,b,.0092,inside=True)
    for j,at in enumerate([a,b]):
        v = np.arange(40)*pi/20.
        p = np.stack([course(np.full(40,at),v,d) for d in [.0092,RADIUS]])
        g.grid(ochre,p,np.tile([2*j-1.,0.,0.],(2,40,1)))
    g.oval(ochre,[a+.006,0.,0.],[.002,.0094,.0094],28,10)
    for c in [a+.016,.057,.228,b-.023]:
        tube(ochre,c-.011,c+.011,.01283)
        for j in range(-8,9):
            x0 = c+.0012*j
            mat = gold if abs(j) in (3,7,8) else dark if abs(j)<3 else red
            g.wire(mat,[[x0,.01294*cos(t),.01294*sin(t)] for t in np.linspace(0.,2*pi,37)],.00076,7)
        for j in range(12):
            t = j*pi/6.
            g.oval(shell if j%3==0 else gold,[c,.0136*cos(t),.0136*sin(t)],.00161,8,5)
    reed = g.finish(frame,'Malini carved reed')
    # Warm cane fibres run lengthwise. Add soft occlusion only beneath wraps
    # and contacts common to the whole fingering, leaving the open holes lit.
    for part in m.j['meshes'][m.j['nodes'][reed]['mesh']]['primitives']:
        if part['material']!=cane:
            continue
        attr = part['attributes']
        x,y,z = m.arr(attr['POSITION']).T
        t = np.arctan2(z,y)
        grain = .66+.059*np.sin(19.*t+x*4.)+.031*np.sin(9.*t-x*11.)+.064*np.cos(71.*t+x*3.)
        for pos in holes:
            if pos in (0.,holes[1],holes[2],holes[4]):
                grain *= 1.-.53*np.exp(-((x-pos)/.013)**2-((y-RADIUS)/.016)**2)
        attr['COLOR_0'] = m.put(np.column_stack([grain,grain*.91,grain*.86]))
    # Only a narrow thread swings from the far ferrule.
    pivot = m.node('Silk cord',None,frame,translation=[b-.023,-.0136,0.])
    g = Metalwork(m)
    g.wire(red,[[0.,0.,0.],[0.,-.048,.0]],.0012,8)
    for j,mat in enumerate([gold,shell,dark,gold]):
        g.oval(mat,[0.,-.020-.0064*j,.0],.0046 if mat==dark else .00338,12,8)
    for j in range(19):
        t = j*2.399
        g.wire(dark if j%3 else red,[[h*.008*cos(t),-.042-.044*h,.007*h*sin(t)] for h in np.linspace(0.,1.,5)],
               [.0015,.00151,.0017,.0015,.00103],6)
    g.finish(pivot,'Silk at the foot')
    times = np.linspace(0.,5.2,53)
    keys = np.array([euler(6.*sin(3.*t*pi/2.6),0.,2.+11.*breath(t)+5.1*sin(2.*pi*t/2.6)) for t in times])
    m.j['nodes'][pivot]['rotation'] = keys[0].tolist()
    m.track(pivot,'rotation',times,keys)
    return frame
