"""Contour feathers that follow the breastbone and fall over the thighs."""
from math import pi, sin, cos
import numpy as np
from atelier import tint, norm, Metalwork
from quills import Quills


def breast(m, r):
    name = r['name']
    dark = name == 'Sampati'
    sun = name == 'Garuda'
    rng = np.random.default_rng(1051 if dark else 149 if sun else 632)
    # Different neck and belly colours. The warm throat of the guardian
    # graduates into umber, while his brother wears a slate bib.
    top, chest, lower, edge = map(tint, (
        ['867169','514141','322b30','a28371'] if dark else
        ['ec9d32','b54217','7b1a14','ffa332'] if sun else
        ['cfbb9f','8e5130','49322b','c98953']))
    # Keep the tail and saddle. Tuck the previous undercoat below the
    # contour layer and tint it to match the feather roots.
    body = m.j['meshes'][m.j['nodes'][m.nameid('Mantle')]['mesh']]['primitives'][0]
    attr = body['attributes']
    pts, rgb = (m.arr(attr[k]) for k in ('POSITION','COLOR_0'))
    x,y,z = pts.T.copy()
    cover = np.clip((z+.23)/.197,0.,1.) * np.clip((y+.53)/.241,0.,1.)
    pts[:,0] *= 1.-.129*cover
    pts[:,2] -= .081*cover
    tone = lower+(top-lower)*np.clip((y+.14)*3.8,0.,1.)[:,None]
    rgb[:,:3] += cover[:,None]*(tone*.66-rgb[:,:3])
    m.set(attr['POSITION'],pts)
    m.set(attr['COLOR_0'],rgb)
    # The old rectrices lay in one plane, disappearing at low camera
    # angles. Replace that fan with overlapping shafts and coverts.
    idx = np.arange(len(pts))
    drop = (idx>=2160)&(idx<2766)&((idx-2160)%48<30)
    faces = m.arr(body['indices']).reshape(-1,3)
    assert np.array_equal(drop[faces].any(1),drop[faces].all(1))
    remap = (~drop).cumsum()-1
    body['indices'] = m.put(remap[faces[~drop[faces].any(1)]].flatten(),True)
    for k,i in attr.items():
        attr[k] = m.put(m.arr(i)[~drop])
    tail = Quills(m,seed=922)
    for row in range(3):
        for j in range(-7,8):
            a = j/7.
            length = 1.338-.253*row-.227*a*a
            if dark:
                length -= .172*(a+.97)+.071*sin(j*19.3)
            x = a*(.408 if sun else .329)
            y = -.779+.142*row+.164*abs(a)+.039*sin(j*8.7)
            start = [a*.156,-.193+.046*row,-.296]
            tail.vane(start,[x,y,-length],[x*.22,.066,-.033],.076,
                      [a*.34,1.,-.16],lower,chest if dark or j%3 else edge,
                      shape=(19,9),tatters=.39 if dark else .11)
    tail.finish(m.nameid('Mantle'),'Tail fan')
    plume = Quills(m)
    u,t = np.meshgrid(np.linspace(-1.,1.,9), np.linspace(0.,1.,14))
    grid = np.arange(u.size).reshape(u.shape)[:-1,:-1].ravel()
    f = np.column_stack((grid,grid+9,grid+1,grid+1,grid+9,grid+10)).reshape(-1,3)
    uv = np.stack([.5+.49*u, t],2).reshape(-1,2)
    # A rounded end curves back at the outer edges. Keeping y monotonic
    # prevents the folded tips that appear as black diamonds in side light.
    profile = .021+np.sin(t**1.32*pi).clip(0.,1.)**.49
    section = [-.58,-.53,-.43,-.31,-.22,-.12,-.03,.06,.16,.265]
    for row in range(12):
        count = 30 if row<7 else 25 if row<10 else 20
        for j in range(count):
            angle = ((j+.48*(row%2)+rng.uniform(-.17,.17))/(count-1)-.5)*3.85
            start = .228-row*.054-.09*(1.-cos(angle))+.015*sin(angle*6.+.4*row)
            start += rng.uniform(-.014,.014)
            width = (1.28 if sun else 1.19)*rng.uniform(.89,1.19)*3.85/count
            h = rng.uniform(.154,.213)*(.955 if sun else 1.)*(.83 if row>8 else 1.)
            y = start-h*t
            b = angle+u*width*profile+t*(.043*sin(angle*2)+rng.uniform(-.047,.052))
            dx = np.interp(y,section,[.129,.185,.248,.301,.335,.364,.377,.386,.379,.344])
            dz = np.interp(y,section,[.154,.219,.329,.401,.457,.488,.519,.54,.541,.486])
            fall = -.043+.063*t+.014*np.sin(pi*t)+rng.uniform(-.005,.005)
            fall += .004*np.cos(u*pi)-.018*profile*u*u
            v = np.stack([(dx+fall)*np.sin(b),y,(dz+fall+.066)*np.cos(b)-.066],2)
            n = norm(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
            border = -.042-.076*cos(angle)**4 if dark else .068+.11*abs(sin(angle))
            fade = np.clip((start-border+.21)*2.8,0.,1.)
            base = lower+(chest-lower)*np.clip((start+.42)*2.43,0.,1.)
            tone = fade*top+(1.-fade)*base
            spot = np.exp(-((t-.793)/.192)**2-(u/.38)**2)
            colour = tone*(.56+.51*t+.17*spot)[...,None]*rng.uniform(.82,1.16)
            if rng.random() < (.62 if sun else .29):
                colour += (.238*spot+.117*np.clip(t-.84,0.,.12)*6.)[...,None]*edge
            plume.parts.append((v.reshape(-1,3),n.reshape(-1,3),f,uv,colour.reshape(-1,3)))
    plume.finish(m.nameid('Mantle'),'Scapular coverts')


class Ledge:
    """Upper surface of the actual basalt triangles under the talons."""
    def __init__(self,m):
        node = m.j['nodes'][m.nameid('Weathered basalt')]
        part = m.j['meshes'][node['mesh']]['primitives'][0]
        tri = m.arr(part['indices']).reshape(-1,3)
        v = m.arr(part['attributes']['POSITION'])[tri].astype(float)
        v = v[v[:,:,1].max(1)>-.99]
        a = v[:,0]
        ab,ac = v[:,1]-a,v[:,2]-a
        det = ab[:,0]*ac[:,2]-ac[:,0]*ab[:,2]
        ok = abs(det)>1e-11
        self.a,self.ab,self.ac,self.det = (q[ok] for q in (a,ab,ac,det))

    def top(self,x,z):
        a,ab,ac = self.a,self.ab,self.ac
        u = ((x-a[:,0])*ac[:,2]-(z-a[:,2])*ac[:,0])/self.det
        v = ((z-a[:,2])*ab[:,0]-(x-a[:,0])*ab[:,2])/self.det
        hit = (u>=-1.e-7)&(v>=-1.e-7)&(u+v<=1.0000001)
        return (a[:,1]+u*ab[:,1]+v*ac[:,1])[hit].max(initial=-1.20)

    def seat(self,v,faces):
        for i in np.flatnonzero(v[:,1]<-.753):
            x,y,z = v[i]
            gap = y-self.top(x,z)
            if gap < .008:
                v[i,1] += .00035+.008*max(0.,gap/.008)**1.42-gap
        # Several wide facets straddle a ridge. Check their edges too.
        region = faces[v[faces,1].min(1)<-.775]
        edges = np.unique(np.sort(region[:,[[0,1],[1,2],[2,0]]].reshape(-1,2),axis=1),axis=0)
        raise_by = np.zeros(len(v))
        for i,j in edges:
            for f in (.25,.5,.75):
                x,y,z = v[i]+f*(v[j]-v[i])
                delta = self.top(x,z)+.00043-y
                if delta>0:
                    raise_by[[i,j]] = np.maximum(delta,raise_by[[i,j]])
        v[:,1] += raise_by


def perch(m,r):
    """Three front toes, reversed hallux and hooked horn over the ledge."""
    stone = Ledge(m)
    parent = m.nameid('Talons')
    part = m.j['meshes'][m.j['nodes'][parent]['mesh']]['primitives'][0]
    # Keep the feathered legs above the hock, replacing the old flat toes.
    faces = m.arr(part['indices']).reshape(-1,3)
    shifts = np.array([0,2716])
    valid = ((faces[:,:,None]-shifts)%5432<480).any(2).all(1)
    ids,ix = np.unique(faces[valid],return_inverse=True)
    assert len(ids)==960
    part['indices'] = m.put(ix.flatten(),True)
    for key,source in part['attributes'].items():
        part['attributes'][key] = m.put(m.arr(source)[ids])
    g = Metalwork(m)
    ash = r['name']=='Sampati'
    sun = r['name']=='Garuda'
    scale = m.material('Amber scutes',tint('835129' if ash else 'c27b23' if sun else 'a76524'),.04,.657)
    pad = m.material('Digital pads',tint('70412c' if ash else 'a86026'),.0,.712)
    horn = m.material('Hook of horn',tint('23191b'),.031,.376)
    tip = m.material('Talon ridge',tint('6c5447'),.049,.343)
    ankle = Quills(m,seed=895)
    for d in (-1,1):
        x = d*(.171 if sun else .153 if ash else .155)
        z = (.106 if ash else .124 if sun else .14) + d*(.049 if ash else .026)
        base = np.array([d*.159,-.424,-.035])
        foot = np.array([x,stone.top(x,z)+.047,z])
        bend = np.array([x,-.589,-.052 if ash else -.022])
        def leg(t):
            return (1-t)**2*base+2*t*(1-t)*bend+t*t*foot
        many = np.linspace(0.,1.,28)
        g.wire(pad,[leg(t) for t in many],np.interp(many,[0.,.4,.77,1.],[.055,.041,.039,.049]),16)
        for t in np.linspace(.326,.961,12):
            p = leg(t)
            along = norm(leg(t+.02)-leg(t-.02))
            front = np.array([.0,along[2],-along[1]])
            g.wire(scale,[p+.044*front*cos(a)+np.array([.044*sin(a),.0,.0])
                          for a in np.linspace(-1.378,1.378,13)],.0119,9)
        for row in range(2):
            for j in range(21):
                phi = (j+.46*row)*2*pi/21
                up = np.array([sin(phi),0.,cos(phi)])
                root = leg(.045+row*.13)+up*(.131-.027*row)
                end = leg(.486+.085*row+.048*sin(phi*5.+.75*row))+up*(.079-.019*row)
                ankle.vane(root,end,up*.026,.038,up,'642d19' if sun else '493531',
                            'dc691f' if sun else '736263' if ash else '966139',shape=(11,7))
        g.oval(pad,foot,[.074,.048,.066],16,12)
        for k,angle in enumerate([-.383,.152,.792,2.863]):
            angle += (.098 if d==1 else -.011) if ash else .028
            axis = np.array([d*sin(angle),0.,cos(angle)])
            across = np.array([axis[2],0.,-axis[0]])
            span = np.arange(.08,.381,.003)
            heights = np.array([stone.top(x+t*axis[0],z+t*axis[2]) for t in span])
            reach = span[np.argmax(heights<-.831)] if min(heights)<-.831 else .312
            # The outer digits approach the rim sooner. Place the last
            # pad on solid rock and curl the nail over the first drop.
            length = .142 if k==3 else np.clip(reach-.061,.089,.227)
            def toe(t):
                x0,_,z0 = foot+axis*(.016+length*t)
                return np.array([x0,stone.top(x0,z0)+.029+.009*cos(t*pi*2)**2+.007*(1.-t),z0])
            many = np.linspace(0.,1.,19)
            g.wire(pad,[toe(t) for t in many],.029+.006*np.cos(2*pi*many)**2,13)
            for t in np.linspace(.12,.962,max(6,round(length/.019))):
                centre = toe(t)+[.0,.005,.0]
                g.wire(scale,[centre+.026*across*sin(a)+np.array([0.,.028*cos(a),0.])
                              for a in np.linspace(-1.53,1.53,13)],.0101,8)
            anchor = toe(1.)
            g.oval(pad,anchor,[.036,.036,.036],24,16)
            g.wire(scale,[anchor+.029*across*sin(a)+np.array([0.,.032*cos(a),0.])
                          for a in np.linspace(-1.54,1.54,18)],.0081,9)
            p = anchor+axis*(.095 if k==3 else min(.112,reach-length+.049))
            # The tip touches rock on the rear digit. On the front it can
            # continue below the brow of the ledge.
            if k!=3:
                p += axis*.009
            p[1] = max(anchor[1]-.14,stone.top(p[0],p[2])+.002)
            mid = anchor+axis*(.137 if k!=3 else .11)+[.0,.068,.0]
            t = np.linspace(0.,1.,22)[:,None]
            curve = anchor*(1.-t)**2+2.*mid*t*(1.-t)+p*t*t
            width = .030*(1.-t**1.37)+.0006
            g.wire(horn,curve,width,15)
            g.wire(tip,curve[:12]+.926*width[:12]*[.0,1.,.0],np.linspace(.003,.0004,12))
    # Yield the underside of each pad to the stone, without moving the
    # upper scales. Keep a rounded shoulder around the compressed patch.
    for vertices,_,faces in g.geometry[pad]:
        stone.seat(vertices,faces)
    ankle.finish(parent,'Feathered hocks')
    g.finish(parent,'Grasp of stone')


def lids(m, r):
    """Domed lids with a rolling blink. Close outside the corneal highlight."""
    name = r['name']
    ash = name=='Sampati'
    sun = name=='Garuda'
    frame = m.nameid('Gaze')
    p = m.j['meshes'][m.j['nodes'][frame]['mesh']]['primitives'][0]
    col = m.arr(p['attributes']['COLOR_0'])
    white = m.material('Orbital skin', tint('694331' if ash else '924623' if sun else '71402b'),.0,.71)
    ink = m.material('Lid margin', tint('210f18'),.0,.55)
    parts = []
    for d in (-1,1):
        origin = np.array([.159*d,.084,.121])
        along = np.array([.594*d,0.,-.804])
        out = np.array([.804*d,0.,.594])
        iris = 2997 if d<0 else 4857
        col[iris:iris+180,:3] = tint('c4771f' if sun else '9c6328' if not ash else 'a5945e' if d>0 else '92745f')
        if ash and d==1:
            col[iris+180:iris+360,:3] = tint('303643')
        narrow = .0031 if sun else .005 if ash else .0
        slope = .008 if sun else .003 if ash else .006
        for upper in (True, False):
            sign = 1. if upper else -1.
            def position(close,u,t):
                span = np.sqrt(np.maximum(.0001,1.-u*u))
                inner = (.029-narrow if upper else .026-.4*narrow)
                # Keep the inner curved rim outside the visible cornea
                # throughout closure, including the small offset catchlight.
                end = -.003+sign*(-.0008)
                curve = (1.-close)*(inner*sign)+close*end
                x = (.042+.012*t)*u
                y = (.001+slope*u)+span*(curve+(.047*sign-curve)*t)
                centre = (x/.054)**2+(y/.044)**2
                h = (.0221+.0023*close)*np.sqrt((1.05-centre).clip(.0,1.))
                h -= .009*t**1.5
                return origin+x[...,None]*along+y[...,None]*[0.,1.,0.]+h[...,None]*out
            for mat,edge in [(white,False),(ink,True)]:
                u,t = np.meshgrid(np.sin(np.linspace(-pi*.494,pi*.494,43)),
                                  np.linspace(0.,.087,4) if edge else np.linspace(.0,1.,10))
                samples = []
                for closed in (0.,1.):
                    q = position(closed,u,t)
                    if edge:
                        q += out*.00069
                    normal = norm(np.cross(np.gradient(q,axis=0),np.gradient(q,axis=1)))
                    if np.mean(normal@out)<0:normal *= -1
                    samples.append((q.reshape(-1,3),normal.reshape(-1,3)))
                (v,n),(v1,n1) = samples
                a = np.arange(u.size).reshape(t.shape)[:-1,:-1].flatten()
                b = a+u.shape[1]
                tri = np.column_stack((a,b,a+1,a+1,b,b+1)).reshape(-1,3)
                if np.cross(v[tri[:,1]]-v[tri[:,0]],v[tri[:,2]]-v[tri[:,0]]).mean(0)@out<0:
                    tri = tri[:,::-1]
                pr = m.primitive(v,n,tri,mat)
                pr['targets'] = [dict(POSITION=m.put(v1-v),NORMAL=m.put(n1-n))]
                parts.append(pr)
    m.set(p['attributes']['COLOR_0'],col)
    node = m.node('Nictation',parts,frame)
    mesh = m.j['meshes'][m.j['nodes'][node]['mesh']]
    mesh.update(weights=[.0],extras={'targetNames':['Blink']})
    times,closure = [0.],[0.]
    for when,duration in ([(.84,.13),(3.64,.087),(3.93,.111)] if ash else
                          [(2.04,.087),(4.48,.079)] if sun else [(1.03,.115),(3.61,.106)]):
        times.extend(when+duration*np.array([-.92,-.57,-.13,.17,.57,1.03,1.55]))
        closure.extend([.0,.24,.97,1.,.67,.21,.0])
    m.track(node,'weights',times+[5.2],closure+[0.])


def bill(m,r):
    """One continuous keratin surface from the cere to the returning hook."""
    node = m.nameid('Gaze')
    head = m.j['meshes'][m.j['nodes'][node]['mesh']]['primitives'][0]
    a = head['attributes']
    keep = np.ones(len(m.arr(a['POSITION'])),dtype=bool)
    # These original volumes are separate closed parts. Keep the dark
    # cutting line at the gape, which runs clear to the outer corner.
    for start,end in ((1887,2457),(3597,3741),(5457,5601)):
        keep[start:end] = False
    v = m.arr(a['POSITION'])[1887:2337].reshape(-1,18,3).copy()
    tri = m.arr(head['indices']).reshape(-1,3)
    if np.any(keep[tri].any(1)!=keep[tri].all(1)):
        raise ValueError('Cere must be a separate volume')
    remap = keep.cumsum()-1
    head['indices'] = m.put(remap[tri[keep[tri].all(1)]].ravel(),True)
    for k,idx in a.items():
        a[k] = m.put(m.arr(idx)[keep])
    ash = r['name']=='Sampati'
    sun = r['name']=='Garuda'
    # Broaden the root in the transverse plane. Preserve the mandible's
    # clearance underneath the upper bill even when the hinge is closed.
    heights = np.arange(len(v))[:,None]
    v[:,:,0] *= np.interp(heights,[0,4,7,9,11,14,18,23],[1.52,1.56,1.43,1.30,1.17,1.05,1.,1.])
    floor = np.interp(heights,[0,3,5,7,11,16,24],[-.08,-.022,-.016,-.009,-.009,-.026,-.13])
    v[:,:,1] = np.maximum(v[:,:,1],floor)
    def refine(q,closed=False):
        c = np.roll(q,-1,0)
        b = q
        a = np.roll(b,1,0)
        d = np.roll(c,-1,0)
        if not closed:
            a[0] = 2*b[0]-c[0]
            d[-2] = 2*c[-2]-b[-2]
        pair = np.stack([b,(9.*(b+c)-a-d)/16.],1)
        out = pair.reshape(-1,*q.shape[1:])
        return out if closed else out[:-1]
    for _ in range(2):
        v = refine(refine(v).transpose(1,0,2),True).transpose(1,0,2)
    # Recompute tangents after bending so both sides share the same light.
    n = norm(np.cross(np.roll(v,-1,axis=1)-np.roll(v,1,axis=1),np.gradient(v,axis=0)))
    if (v[:,:,0]*n[:,:,0]).sum()<0:
        n *= -1.
    y,z = v[:,:,1:3].transpose(2,0,1)
    u = np.clip((z-.239)/(.18 if ash else .156),0.,1.)**1.31
    base = tint('b87a42' if ash else 'ffba27' if sun else 'eba333')
    dark = tint('422223' if ash else '592823')
    shade = .64+.347*np.clip((y+.021)/.097,0.,1.)
    c = ((1.-u[...,None])*base+u[...,None]*dark)*shade[...,None]
    grid = np.arange(y.size).reshape(y.shape)[:-1]
    left = grid.ravel()
    right = np.roll(grid,-1,axis=1).ravel()
    w = y.shape[1]
    f = np.column_stack([left,right,left+w,right,right+w,left+w]).reshape(-1,3)
    p = v.reshape(-1,3)
    normal = n.reshape(-1,3)
    if (np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])*normal[f[:,0]]).sum()<0:
        f = f[:,::-1]
    pr = m.primitive(p,normal,f,0,c.reshape(-1,3))
    pr['attributes']['TEXCOORD_0'] = m.put(np.tile([2.,.0],(len(p),1)))
    m.node('Hooked bill',[pr],node)
    g = Metalwork(m)
    border = m.material('Raised cere',tint('995923' if ash else 'bc6c28'),.01,.58)
    recess = m.material('Naris',tint('271212'),.0,.79)
    for d in (1,-1):
        # Lay the rim directly in the chart of the hooked bill.
        def point(a,b,depth):
            row = 33.7+4.12*a
            col = d*(20.42+1.43*b+.187*a)
            i,j = int(row),int(np.floor(col))%w
            def at(H):
                b1,b2 = row-i,col-np.floor(col)
                return ((1-b1)*((1-b2)*H[i,j]+b2*H[i,(j+1)%w])+
                        b1*((1-b2)*H[i+1,j]+b2*H[i+1,(j+1)%w]))
            return at(v)+depth*at(n)
        ring = np.linspace(.0,2.*pi,36,endpoint=False)
        g.wire(border,[point(cos(t),sin(t),.00148) for t in np.r_[ring,2.*pi]],.00182,9)
        pts = np.array([[point(rad*cos(t),rad*sin(t),.00086) for t in ring]
                        for rad in np.linspace(.002,.99,6)])
        normals = norm(np.cross(np.gradient(pts,axis=0),np.gradient(pts,axis=1)))
        g.grid(recess,pts,normals*np.sign(normals[:,:,0].mean()*d))
    g.finish(node,'Nostril cups')


def cheeks(m,r):
    """Fine directional down on the lores, gape and underside of the jaw."""
    sun = r['name']=='Garuda'
    ash = r['name']=='Sampati'
    root = m.nameid('Gaze')
    jaw = m.nameid('Mandible')
    quill = Quills(m,seed=721)
    rng = np.random.default_rng(988)
    tan = 'e29022' if sun else '584447' if ash else 'a07a5d'
    cream = 'ffd171' if sun else 'ac9586' if ash else 'ebddbf'
    dark = '982d1d' if sun else '30212b' if ash else '573932'
    g = Metalwork(m)
    throat = m.material('Gape lining',tint('411921'),.0,.736)
    tongue = m.material('Lingual ridge',tint('813a36'),.0,.697)
    g.oval(throat,[.0,-.016,.225],[.078,.034,.096],27,14)
    g.oval(throat,[.0,-.026,.16],[.098,.028,.078],27,15)
    g.finish(root,'Inner palate')
    g = Metalwork(m)
    g.oval(throat,[.0,-.012,.104],[.073,.021,.111],23,10)
    g.oval(tongue,[.0,.0005,.133],[.043,.011,.069],21,10)
    g.finish(jaw,'Tongue')
    for d in (-1,1):
        for j in range(40):
            a = j/39
            start = np.array([d*(.088-.032*a*a),.024+.095*a,.202-.016*a])
            end = np.array([d*(.139-.048*a*a),.012+.104*a,.143+.04*a])
            jitter = rng.uniform(-.004,.004,3)
            quill.vane(start+jitter,end+jitter,[d*.008,.004,.008],.0078,
                       [d*.72,.056,.82],tan,cream if j%4 else tan,shape=(11,7))
        for j in range(35):
            u = j/34
            a = [d*(.04+.087*u),-.061,.122-.017*u]
            b = [d*(.028+.171*u),-.223+.089*u+rng.uniform(-.018,.013),.092-.145*u]
            quill.vane(a,b,[d*.022,.0,.034],.019,[d*.458,.0,1.],tan,cream,.77,(12,7))
        # Shorter overlapping cheek vanes and a few irregular tips break
        # up the edge of the longer feathers on the jaw.
        for j in range(42):
            u = j/41
            root_y = .008-.053*u
            a = [d*(.085+.032*u),root_y,.169-.038*u]
            b = [d*(.141+.033*u),root_y-.052+rng.uniform(-.006,.006),.126-.044*u]
            quill.vane(a,b,[d*.014,.004,.011],.011,[d*.55,.0,1.],dark if j<4 else tan,
                       cream if j%4 else tan,.792,(10,5))
        for j in range(24):
            t = j/23.
            a = [d*(.036+.099*t),.119+.029*t,.192-.042*t]
            b = [d*(.086+.11*t),.133+.013*t+rng.uniform(-.003,.006),.194-.121*t]
            quill.vane(a,b,[d*.009,.011,.016],.009,[d*.57,.24,.83],
                       tan,dark if ash else cream,.92,(12,5))
    for j in range(34):
        t = j/33.-.5
        a = [.089*t,-.059,.12]
        b = [.143*t,-.204+rng.uniform(-.017,.013),.125-.044*abs(t)]
        quill.vane(a,b,[t*.041,-.018,.035],.014,[t*.42,.06,.96],
                   tan,tan if j%4 else cream,.71,(13,7))
    quill.finish(root,'Facial down')


def watch(m,r):
    """Jatayu searches, Sampati listens low, Garuda looks up before the lift."""
    from action import euler
    elder = r['name']=='Jatayu'
    ash = r['name']=='Sampati'
    times = np.linspace(0.,5.2,105)
    # time, neck angle, elevation, yaw, cant, jaw. Ease into the holds
    # and let the head turn lead its correction at the base of the neck.
    keys = np.array([
        [0,7,0,-12,.8,3], [.4,6,-3,-16,.5,2], [.86,8,2,-14,2,3],
        [1.13,10,-2,3,1,2], [1.54,9,-4,6,-1,1], [2.06,4,-9,10,-2,7],
        [2.31,3,-7,12,-2,11], [2.83,5,-3,7,-1,2],
        [3.44,7,1,8,.5,2], [3.77,9,-2,-17,4,1], [4.33,9,0,-18,2,3],
        [4.87,7,-1,-13,1,3], [5.2,7,0,-12,.8,3]
    ] if elder else [
        [0,14,-4,8,5,1],[.6,13,-2,6,3,2],[.94,17,0,-7,-2,2],
        [1.34,11,-7,-5,-6,3],[1.74,12,-8,-4,-5,3],[2.46,14,1,-11,-3,1],
        [2.881,15,-4,-14,-2,6],[3.11,14,-3,-11,-2,4],[3.48,13,-2,-9,1,1],
        [3.86,16,2,11,4,3],[4.34,16,1,13,7,2],[5.2,14,-4,8,5,1]
    ] if ash else [
        [0,7,1,-5,1,2],[.49,7,-4,-6,1,1],[.86,2,-9,-12,-2,5],
        [1.32,5,-3,1,-3,2],[1.94,9,3,5,1,2],[2.22,11,0,18,4,1],
        [2.57,6,1,17,4,3],[3.13,6,-3,12,1,1],[3.73,8,-1,13,0,1],
        [4.21,5,-2,11,-1,4],[4.62,4,-5,-8,2,2],[5.2,7,1,-5,1,2]
    ])
    index = np.clip(np.searchsorted(keys[:,0],times)-1,0,len(keys)-2)
    a,b = keys[index],keys[index+1]
    t = (times-a[:,0])/(b[:,0]-a[:,0])
    values = a+(b-a)*(t*t*(3.-2.*t))[:,None]
    for i,label in enumerate(('Ruff','Gaze','Mandible')):
        nd = m.nameid(label)
        angles = []
        for _,neck,pitch,yaw,roll,jaw in values:
            angles.append(euler(*[(neck,.127*yaw,.24*roll),(pitch,.873*yaw,roll),(jaw,0.,0.)][i]))
        angles[-1] = angles[0]
        m.j['nodes'][nd]['rotation'] = angles[0].tolist()
        m.track(nd,'rotation',times,angles)
