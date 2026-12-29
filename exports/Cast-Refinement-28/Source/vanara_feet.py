"""Foot pressure from the settled pose, and nail beds for all ten toes."""
import numpy as np

from atelier import norm
from deformation import pose
from pavana import ease
from vayu import bell, smooth


def settle(M,body,ground=False):
    a = body['attributes']
    p,j,w,n = [M.arr(a[key]) for key in ('POSITION','JOINTS_0','WEIGHTS_0','NORMAL')]
    f = M.arr(body['indices']).reshape(-1,3)
    labels = [M.j['nodes'][k]['name'] for k in M.j['skins'][0]['joints']]
    for side,d in (('l',1.),('r',-1.)):
        foot = (p[:,0]*d>.07)&(p[:,1]<.204)
        keep = [labels.index(name+'_'+side) for name in ('foot','ball','calf')]
        w[foot] *= np.isin(j[foot],keep)
        w[foot] /= w[foot].sum(1,keepdims=True)
        if ground:
            # The shin was pulling on the instep of the outward turned
            # foot. Keep the heel roll, easing the calf out toward the toes.
            ids = np.flatnonzero(foot&(j==keep[0]).any(1))
            fade = ease(p[ids,1],.164,.089)*ease(p[ids,2],.0,.05)
            transfer = (j[ids]==keep[2])*w[ids]*fade[:,None]
            w[ids] -= transfer
            w[ids] += (j[ids]==keep[0])*transfer.sum(1)[:,None]
    M.set(a['WEIGHTS_0'],w)

    # Fit the rounded heel and outer arch with the actual stance and ankle roll.
    mask = ease(p[:,1],.188,.093)
    from vanara_surface import soften
    index,sample,weld = soften(p,f,mask,.57,8)
    q = p[sample].copy()
    x,y,z = q.T.copy()*1.e3
    outside = ease(abs(x),159.,221.)
    upper = ease(y,31.,61.)*ease(y,126.,91.)
    # A short taper down to the toes. Outer digits stop progressively sooner.
    ridge = z-161.+21.*ease(abs(x),187.,237.)
    q[:,1] -= .0128*upper*bell(ridge,29.)
    q[:,1] += .0023*ease(y,16.,31.)*bell(ridge-34.,8.)
    q[:,1] += .0047*ease(abs(x),216.,232.)*ease(y,31.,42.)*bell(z-153.,11.)
    # The outside edge bears weight between heel and toes.
    q[:,1] -= .0082*ease(y,88.,29.)*outside*bell(z-14.,42.)

    if ground:
        forefoot(q)
        ankle(q)
    # The studio moves the root down 78 mm before applying character scale.
    T = pose(M,.0)
    B = (T[j[sample]]*w[sample,:,None,None]).sum(1)
    up = B[:,1,:3]
    height = (q*up).sum(1)+B[:,1,3]-.078
    load = .0025+.004*ease(z,82.,141.)*ease(abs(x),158.,216.)
    if ground:
        # Carry the weight through a heel pad and the metatarsal heads.
        # Preserve the arch and spare the lifted tips of the smaller toes.
        heel = ease(z,-19.,-68.)
        toe = ease(z,11.,69.)*ease(z,205.,184.)
        load += .0031*heel+toe*(.0023+.0011*ease(x,.0,-93.))
        load += .0043*ease(z,94.,154.)*ease(y,34.,24.)
        load += .0041*ease(z,97.,147.)*ease(abs(x),196.,216.)*ease(y,40.,29.)
        load += .0016*ease(z,117.,144.)*ease(abs(x),219.,230.)*ease(y,38.,29.)
        load += .0036*heel*ease(y,111.,74.)
        lateral = ease(abs(x),168.,213.)*ease(y,92.,62.)*bell(z-2.,45.)
        load += (.0118-.0052*ease(x,.0,-115.))*lateral
    pressed = height-load
    floor = (-.00006 if ground else -.00039)+.5*(pressed+np.hypot(pressed,.0016))
    q += (floor-height)[:,None]*ease(height,.034,.016)[:,None]*norm(up)
    if ground:
        # Let the medial arch yield to the load without driving the outer
        # border into the floor. The inner midfoot still clears the marble.
        support = bell(z-13.,48.)*ease(abs(x),218.,165.)
        settle_arch = .323*floor*ease(floor,.082,.038)*support
        q -= settle_arch[:,None]*norm(up)
        floor -= settle_arch
        # Broad pads and a gentle turn down at each distal joint. Sculpt in
        # the standing frame since the turned foot bears more outer weight.
        tips = np.interp(abs(x),[129.,151.,178.,198.,216.,233.,248.],
                         [196.,200.,199.,189.,173.,156.,151.])
        end = z-tips
        outer = ease(abs(x),179.,213.)
        pressure = .00136*ease(x,.0,-108.)
        pad = (.0022+pressure+.00104*outer)*ease(floor,.001,.013)
        pad *= ease(end,-58.,-29.)*ease(end,3.,-14.)*ease(floor,.049,.032)
        turn = (.0011+.00215*outer)*ease(end,-12.,-.3)*ease(floor,.0,.007)
        pad += .00181*ease(abs(x),219.,231.)*ease(end,-21.,-6.)*ease(floor,.003,.01)
        floor += pad-turn
        q += (pad-turn)[:,None]*norm(up)
    p[index] = q[weld.ravel()]
    if ground:
        patina(M,body,index,sample,weld,q,floor)
    fresh = smooth(p,f,n)
    n[index] = norm(n[index]+mask[index,None]*(fresh[index]-n[index]))
    M.set(a['POSITION'],p)
    M.set(a['NORMAL'],n)


def plates(sign):
    """Axes, width and visible extent of each plate on the instep side."""
    for x,z,half,length in ((152.,188.2,10.8,14.7),(178.,189.,7.1,10.8),
                            (198.,180.,6.6,9.4),(216.,164.2,5.8,8.1),(232.,149.,4.5,6.9)):
        root = np.array([x*sign,44.,z-.5*length])*.001
        yield root,half*.001,length*.001


def anklet(M,body,side,count=4,top=-.313,step=.013):
    """Trace the tapered ankle in the posed calf frame, below the dhoti."""
    from deformation import skin
    bone = 'calf_'+side
    sk = M.j['skins'][0]
    root = sk['joints'].index(M.nameid(bone))
    bind = M.arr(sk['inverseBindMatrices']).reshape(-1,4,4)[root].T
    origin = np.linalg.inv(bind)[:3,3]
    p = skin(M,body,pose(M,.0,bone))-origin
    f = M.arr(body['indices']).reshape(-1,3)
    # In a turned stance the opposite ankle can overlap this one in X.
    # Select only the required leg in the untouched bind coordinates.
    bind_x = M.arr(body['attributes']['POSITION'])[:,0]
    own_leg = bind_x>.0 if side=='l' else bind_x<.0
    region = own_leg&(abs(p[:,0])<.12)&(p[:,1]<-.264)
    tri = f[region[f].all(1)]
    left,right = np.stack([tri,np.roll(tri,1,axis=1)]).reshape(2,-1)
    angles = np.linspace(.0,2.*np.pi,64,endpoint=False)
    ux,uz = np.sin(angles)[:,None],np.cos(angles)[:,None]
    layers = []
    for row in range(count):
        y = top-step*row
        crossing = (p[left,1]>=y)!=(p[right,1]>=y)
        a,b = p[left[crossing]],p[right[crossing]]
        t = (y-a[:,1])/(b[:,1]-a[:,1])
        pts = a+(b-a)*t[:,None]
        centre = (pts.min(0)+pts.max(0))*.5
        u,v = (pts-centre).reshape(-1,2,3).transpose(1,0,2)
        dx,_,dz = (v-u).T
        det = ux*dz-uz*dx
        with np.errstate(divide='ignore',invalid='ignore'):
            distance = (u[:,0]*dz-u[:,2]*dx)/det
            along = (uz*u[:,0]-ux*u[:,2])/det
        r = np.max(np.where((along>=-1.e-5)&(along<=1.00001),distance,.0),axis=1)
        if not (.023<r.min() and r.max()<.093):
            raise ValueError('Missing ankle section',side,row)
        for _ in range(5):
            r = .5*r+.25*(np.roll(r,-1)+np.roll(r,1))
        layers.append((centre,r+.0023))

    def offset(row,angle):
        centre,section = layers[row]
        radius = np.interp(angle,angles,section,period=2.*np.pi)
        return centre+radius*np.array([np.sin(angle),.0,np.cos(angle)])
    return offset


def hoop(g,material,points,radius,sides=11):
    """Close the tube with a periodic tangent, including at the front join."""
    p = np.asarray(points)
    along = norm(np.roll(p,-1,axis=0)-np.roll(p,1,axis=0))
    radial = norm(np.cross(along,[0.,1.,0.]))
    across = np.cross(along,radial)
    a = np.linspace(.0,2.*np.pi,sides,endpoint=False)[None,:,None]
    ns = radial[:,None,:]*np.cos(a)+across[:,None,:]*np.sin(a)
    ring = p[:,None,:]+radius*ns
    g.grid(material,np.r_[ring,ring[:1]],np.r_[ns,ns[:1]])


def ankle(q):
    """Set the malleoli at different heights around a tapered Achilles."""
    x,y,z = (q*1000.).T.copy()
    lateral = abs(x)-189.
    # Work either side of the ankle bone. The outer process sits a little
    # lower and farther behind the instep. The tendon narrows above them.
    d = np.tanh(lateral/21.)
    outer = ease(lateral,4.,26.)*bell(z+72.,21.)*bell(y-131.,15.7)
    inner = ease(lateral,-4.,-27.)*bell(z+48.,19.)*bell(y-146.,14.1)
    heel = bell(z+85.,28.)*bell(y-90.,19.)
    waist = bell(y-161.,17.)*bell(z+71.,48.)
    hollow = bell(y-154.,27.)*bell(z+102.,19.)*ease(abs(lateral),8.,29.)
    taper = ease(y,187.,171.)*ease(y,52.,71.)
    q[:,0] += .001*np.sign(x)*taper*(5.9*outer-5.3*inner+
                   d*(4.2*heel-3.9*waist-3.2*hollow))
    q[:,2] += .001*taper*(4.37*hollow-1.9*heel-2.74*inner-
                          2.9*bell(y-158.,16.)*bell(z+3.,22.))


def forefoot(q):
    """Carry the instep into individual toe joints and broaden the weight pads.

    Interpolate across the toe wedges instead of moving a separate piece
    of skin for each one. The web between two digits stays continuous.
    """
    x,y,z = (q*1000.).T.copy()
    u = abs(x)
    # The five tips do not end in one straight line. Start fanning out
    # earlier at the fifth metatarsal and later above the big toe.
    line = np.interp(u,[133.,163.,188.,206.,224.,245.],
                       [132.,137.,136.,130.,114.,109.])
    t = ease(z-line,.0,35.)*ease(y,83.,57.)
    squeeze = np.interp(u,[125.,138.,151.,164.,172.,180.,186.,193.,199.,205.,
                           211.,216.,222.,229.,233.,239.,247.],
                          [.0,-1.7,.21,1.6,-3.45,-1.35,.33,-2.9,-.93,.82,
                           -2.7,-1.03,1.32,-2.37,-.72,1.46,.0])
    q[:,0] += .001*np.sign(x)*t*squeeze
    edge = ease(u,190.,232.)
    line = z+edge*29.
    # The load is on the metatarsal heads. Flatten the instep a little
    # and leave a slight rise over the proximal and distal knuckles.
    mask = ease(y,25.,48.)*ease(y,114.,79.)
    ridge = 6.7*bell(line-127.,36.)*mask
    ridge += 2.63*bell(line-159.,17.)*mask
    pad = t*(ease(y,18.,36.)*(.57+.46*edge)-.73*bell(line-182.,19.))
    q[:,1] += .001*(pad-ridge)
    q[:,2] += .001*t*ease(u,204.,234.)*(3.4-5.1*ease(u,225.,237.))


def patina(M,body,index,sample,weld,q,height):
    """Subtle pressure warmth at the pads and occlusion between toes."""
    x,y,z = (q*1000.).T
    u = abs(x)
    toes = ease(z,100.,161.)*ease(y,78.,51.)
    cleft = sum(bell(u-centre,3.07) for centre in (166.,189.,207.,224.))*toes
    pad = ease(height,.021,.0)
    heel = bell(z+76.,42.)*ease(height,.058,.014)
    warm = .27*pad+.11*heel+.103*toes
    shade = 1.-.261*pad-.176*cleft
    factor = shade[:,None]*(1.-warm[:,None]*np.array([.0,.332,.479]))
    at = body['attributes']['COLOR_0']
    rgb = M.arr(at)
    rgb[index,:3] = (rgb[sample,:3]*factor)[weld.ravel()]
    M.set(at,rgb)
    stage = body.get('extras',{}).get('stage',{})
    if 'COLOR_0' in stage:
        packed = M.arr(stage['COLOR_0'])
        packed[index,2:] = np.clip(rgb[index][:,[2,0]],.0,1.)
        M.set(stage['COLOR_0'],packed)
