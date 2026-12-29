"""Ravana's torso and leg sections with armour fitted around them."""
import numpy as np
from proportions import Figure, sculpt, displacement, ramp, rebind_arms


FRAME = Figure(.026,.003,.022,.121,.057,.092,-.028)


def figure(p):
    x,y,z = p.T
    # Thicken the thigh and lateral calf about the leg axes. Preserve the
    # inseam, the foot at the ground and the opening where the boot begins.
    d = np.sign(x)
    line = np.interp(y,[.14,.565,.995],[.183,.173,.145])
    bulk = ramp(y,.116,.314)*(1.-ramp(y,.777,1.0))
    outer = ramp(abs(x),.032,.154)
    calf = np.exp(-((y-.389)/.153)**2)
    rise = np.exp(-((y-.73)/.143)**2)
    v = bulk*(.103+.101*calf+.133*rise)
    support = .6+.4*outer
    dx = (x-d*line*support)*v*ramp(abs(x),.0,.059)
    dz = (z+.024)*v*(.7+.3*outer)
    return displacement(p,FRAME)+np.stack([dx,0.*x,dz],axis=1)


def dress(m):
    for pr in m.j['meshes'][0]['primitives']:
        sculpt(m,pr,figure)
        if m.j['materials'][pr['material']]['name']=='RoadSaffron':
            from inseam import leg_weights
            leg_weights(m,pr)
            def hem(p):
                x,y,z = p.T
                lower = (1.-ramp(y,.324,.528))*ramp(abs(x),.029,.082)
                dx = .026*np.sign(x)*lower+(.082*lower)*(x-np.sign(x)*.155)
                return np.stack([dx,0.*x,-.016*lower],axis=1)
            sculpt(m,pr,hem)
    rebind_arms(m,FRAME)
    m.sword = True
    m.handle_radius = .01489
    m.shaft_offset = np.array([-.0756,-.0407,-.0057])
    m.knuckle_fit = {'r':(-.0021,-.0022,-.0025)}


def panels(m):
    # Remove the contact cast by the old upper-arm threads and put the
    # shadow under the overlapping steel, the cuff and the wrist cable.
    a = m.j['meshes'][0]['primitives'][0]['attributes']
    chart = m.arr(a['TEXCOORD_1'])
    x,y,z = m.arr(a['POSITION']).T
    span = abs(x)
    blend = ramp(span,.219,.279)*(1.-ramp(span,.669,.686))*ramp(y,1.302,1.339)
    shadow = .963-.376*(1.-ramp(span,.273,.416))
    shadow -= .381*ramp(span,.509,.566)
    shadow -= .164*np.exp(-((span-.483)/.035)**2)*ramp(z,-.015,.037)
    valid = blend>0.
    chart[valid] = np.column_stack([shadow[valid],-blend[valid]])
    m.set(a['TEXCOORD_1'],chart)
    for node in m.j['nodes']:
        name = node.get('name','')
        if name.startswith('Black steel and sun gold'):
            # Keep the inner leading edge over the torso and bring the
            # outside of the plates in gradually towards the upper arm.
            def field(p):
                x,y,z = p.T
                offset = ramp(abs(x),.141,.424)
                return np.stack([-.046*np.sign(x)*offset,.005*offset,-.002*offset],axis=1)
            for pr in m.j['meshes'][node['mesh']]['primitives']:
                sculpt(m,pr,field)
        elif name.startswith('Kirti '):
            node['translation'][0] *= .923
            node['translation'][2] += .005
            node['scale'] = [.848]*3
        elif name.startswith('Gilt leather '):
            node['scale'] = [1.084,1.,1.016]
        elif name=='Girdle':
            node['scale'] = [1.019,1.,.949]
            node['translation'] = [0.,0.,.021]
        elif name=='Royal chains':
            node['scale'] = [.964,1.,1.027]


def drape(m,label,anchor,lower,start,end):
    """Let hair settle on the cape, and the cape on the moving back."""
    from atelier import add
    sk = m.j['skins'][0]
    a,b = (sk['joints'].index(m.nameid(k)) for k in (anchor,lower))
    origin = np.linalg.inv(m.arr(sk['inverseBindMatrices'])[a].reshape(4,4).T)[:3,3]
    node = m.j['nodes'][m.nameid(label)]
    node['skin'] = 0
    for pr in m.j['meshes'][node['mesh']]['primitives']:
        attrs = pr['attributes']
        points = m.arr(attrs['POSITION'])
        w = ramp(-points[:,1],start,end)
        m.set(attrs['POSITION'],points+origin)
        bones = np.tile(np.array([a,b,0,0],dtype='<u2'),(len(w),1))
        attrs['JOINTS_0'] = add(m.j['accessors'],dict(
            bufferView=m.block(bones.tobytes()),componentType=5123,
            count=len(points),type='VEC4'))
        attrs['WEIGHTS_0'] = m.put(np.column_stack([1.-w,w,np.zeros((len(w),2))]))


def hinges(m,times):
    from action import euler,rotate,ease
    # Attach the mobile plate at the inner clasp. Independent left and
    # right hinges keep the two lion faces fixed over the breastplate.
    for s in (1,-1):
        key = m.nameid('Black steel and sun gold '+str(s))
        origin = np.array([s*.151,.114,.062])
        turns,shifts = [],[]
        for t in times:
            reach = ease((t-2.21)/1.35)*ease((6.35-t)/1.57)
            turn = ease((t-4.88)/1.69)*ease((9.45-t)/1.13)
            raise_arm = reach if s>0 else .76*turn
            q = euler(-9.4*raise_arm,-s*6.7*raise_arm,s*(1.6+4.2*raise_arm))
            turns.append(q)
            shifts.append(origin-rotate(q,origin))
        for name,values in (('translation',shifts),('rotation',turns)):
            m.j['nodes'][key][name] = values[0].tolist()
            m.track(key,name,times,np.array(values))
