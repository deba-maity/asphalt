"""A fitted angavastra, royal collars and shoulder plates for the vanara court."""
from math import cos, pi, sin

import numpy as np
from vayu import Metalwork, fit, norm, tint
from vesture import skin
from pavana import ease


# The cloth coordinate descends from the top of the back to its waistband.
# A half cylinder joins the two planar portions without a seam at the shoulder.
ARC = .125
TOP = 1.437
BACK = pi*ARC


def point(x, row, distance):
    angle = np.clip(row/ARC,0.,pi)
    height = TOP+np.minimum(0.,row)+np.minimum(0.,BACK-row)
    return np.stack([x,height+distance*np.sin(angle),distance*np.cos(angle)],-1)


def smooth(values, count=6):
    values = values.copy()
    for _ in range(count):
        values[1:-1] = .5*values[1:-1]+.25*(values[2:]+values[:-2])
        if values.ndim>1 and values.shape[1]>1:
            values[:,1:-1] = .5*values[:,1:-1]+.25*(values[:,2:]+values[:,:-2])
    return values


def binder(coords,influence):
    # Collapse coincident UV seams into a single set of skin weights. The
    # jewellery follows the same cloth stations when the shoulder turns.
    coords = coords.reshape(-1,3)
    influence = influence.reshape(len(coords),-1)
    n = np.sum(coords*coords,axis=1)
    def assign(q,bones):
        choices,values = [],[]
        for chunk in np.array_split(q,max(1,len(q)//384)):
            dist = n-2.*(chunk@coords.T)
            station = np.argpartition(dist,7,axis=1)[:,:8]
            distances = np.take_along_axis(dist,station,axis=1)
            weights = np.exp(-(distances-distances.min(axis=1,keepdims=True))/.00012)
            total = np.einsum('ijk,ij->ik',influence[station],weights)
            order = np.argsort(-total,axis=1)[:,:4].astype('<u2')
            values.append(np.take_along_axis(total,order,axis=1))
            choices.append(order)
        weight = np.vstack(values)
        weight /= np.maximum(weight.sum(axis=1,keepdims=True),1.e-8)
        return np.vstack(choices),weight
    return assign


class Torso:
    def __init__(self,M,layers=1):
        self.M = M
        # Tara's sari can cross a collar. Fit over the outermost layer.
        attrs = [pr['attributes'] for pr in M.j['meshes'][0]['primitives'][:layers]]
        def data(key):
            return np.vstack([M.arr(a[key]) for a in attrs])
        p = data('POSITION')
        region = (np.abs(p[:,0])<.378)&(p[:,1]>1.)&(p[:,1]<1.62)
        x,y,z = p[region].T
        radial = np.hypot(z,np.maximum(0.,y-TOP))
        row = ARC*np.arctan2(np.maximum(0.,y-TOP),z)
        row += np.sign(z)*np.minimum(0.,y-TOP)
        self.x,self.row,self.depth = x,row,radial
        self.j,self.w = [data(k)[region] for k in ('JOINTS_0','WEIGHTS_0')]
        self.grid = {}
        for i,cell in enumerate(np.floor(np.column_stack((x,row))/.025).astype(int)):
            self.grid.setdefault(tuple(cell),[]).append(i)
        self.cells = {k:np.asarray(v) for k,v in self.grid.items()}

    def sample(self,x,row):
        size = len(self.M.j['skins'][0]['joints'])
        influence = np.zeros((x.size,size))
        depth = np.empty(x.size)
        for k,(a,b) in enumerate(zip(x.ravel(),row.ravel())):
            i,j = np.floor(np.array([a,b])/.025).astype(int)
            verts = np.concatenate([self.cells[g,h] for g in range(i-1,i+2)
                for h in range(j-1,j+2) if (g,h) in self.cells])
            d2 = (self.x[verts]-a)**2+(self.row[verts]-b)**2
            # Fit a smooth envelope over creases. Weight transfer comes from
            # nearby surface vertices in the same direction around the clavicle.
            q = self.depth[verts]
            depth[k] = np.max(q-d2/.023)
            w = np.exp(-(d2-d2.min())/.000111)
            w /= w.sum()
            np.add.at(influence[k],self.j[verts],self.w[verts]*w[:,None])
        return depth.reshape(x.shape),influence.reshape((*x.shape,size))


def sash(torso,name,colour,gem,side=None):
    M = torso.M
    gold,sun,old,_,_,pearl = M.metal[:6]
    silk = M.material('Folded silk',tint(colour),.017,.623,fit/'silk-star.webp')
    if side is None:
        side = 1. if name=='Sugriva' else -1.
    row,h = np.meshgrid(np.linspace(-.408,BACK+.408,181),np.linspace(-1.,1.,23),indexing='ij')
    v = np.minimum(row,BACK-row)
    # A broad return under the belt, narrower near the neck. The oblique
    # ribs line up front and back where the cloth doubles over the shoulder.
    width = .054-.009*ease(v,-.11,.182)
    x = side*(-.084+.242*ease(v,-.49,.122)+h*width)
    x += side*.009*np.sin(6.1*row)*ease(v,-.18,.188)
    depth,w = torso.sample(x,row)
    widthwise = np.sin(2.78*pi*h+5.4*row)+.41*np.cos(5.27*pi*h-6.32*row)
    rise = .0059+.0039*widthwise
    belt = ease(v,-.407,-.343)
    radial = np.maximum(smooth(depth,12),smooth(depth,4)-.002)+.004+rise*belt
    radial += (.006-.007*np.abs(h))*(1.-belt)
    p = point(x,row,radial)
    bias = norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))*side
    fabric = np.concatenate([p,(p-.004*bias)[:,::-1]],axis=1)
    g = Metalwork(M)
    g.grid(silk,fabric,np.concatenate([bias,-bias[:,::-1]],axis=1))
    for i in (0,2,20,22):
        g.wire(sun if i in (0,22) else gold,p[:,i],.00292 if i in (0,22) else .00162,8)
    for i in (1,21):
        for j in range(1,len(row)-1,2):
            g.oval(old if j%3 else sun,p[j,i]+.0022*bias[j,i],.00213,7,4)
    for j in range(12,len(row)-8,6):
        pos = p[j,11]+.0025*bias[j,11]
        g.oval(gold,pos,.0069,10,6)
        g.oval(gem,pos+.0051*bias[j,11],.00457,10,6)
        for col in (8,14):
            g.oval(sun,p[j,col]+.0018*bias[j,col],.0022,7,4)
    start = len(M.j['meshes'][0]['primitives'])
    skin(M,g,'Angavastra',binder(p[::2,::3],smooth(w,8)[::2,::3]))
    # Keep the woven border down the outer edge of the silk.
    uv = np.stack(((row+.408)*4.3,h*.25+.46),-1)
    prim = M.j['meshes'][0]['primitives'][start]
    assert prim['material']==silk
    prim['attributes']['TEXCOORD_0'] = M.put(np.concatenate([uv,uv[:,::-1]],1).reshape(-1,2))
    return x,row,radial


def necklet(torso,name,gem,silk,outer):
    M = torso.M
    gold,sun,old,_,_,pearl = M.metal[:6]
    g = Metalwork(M)
    span = .106 if outer else .092
    rise = .098 if outer else .044
    # An unbroken loop from sternum to shoulder, round the back and back
    # over the other shoulder. The stone lies just above the crossing.
    theta = np.linspace(-pi/2,pi/2,53)
    u = np.linspace(.061,BACK,49)[1:-1]
    x = np.r_[span*np.sin(theta), span+.007*np.sin(u/ARC), -span*np.sin(theta), -span-.007*np.sin(u/ARC)]
    row = np.r_[.061-(.061+rise)*np.cos(theta)**.842,u,
                BACK+.042*np.cos(theta),BACK+.061-u]
    depth,w = torso.sample(x,row)
    sx,sr,sd = [q.ravel() for q in silk]
    for i,(xx,rr) in enumerate(zip(x,row)):
        d = (sx-xx)**2+(sr-rr)**2
        depth[i] = max(depth[i],np.max(sd+.0041-d/.042))
    y = np.maximum(smooth(depth,10),smooth(depth,4)-.002)
    p = point(x,row,y+.009)
    for _ in range(4):
        p = .5*p+.25*(np.roll(p,1,axis=0)+np.roll(p,-1,axis=0))
    g.wire(gold,np.r_[p,p[:1]],.00246,7)
    # Keep equal bead spacing around the turn of the shoulder.
    lengths = np.r_[0.,np.cumsum(np.linalg.norm(np.diff(np.r_[p,p[:1]],axis=0),axis=1))]
    count = round(lengths[-1]/(.0148 if outer else .0117))
    steps = np.arange(count)*lengths[-1]/count
    path = np.stack([np.interp(steps,lengths,np.r_[c,c[:1]]) for c in p.T],1)
    for j,c in enumerate(path):
        g.oval(gem if j%4==0 else pearl if outer else gold,c,.0065 if outer else .00535,11,7)
        g.oval(sun,c*.5+path[j-1]*.5,.00279,8,4)
    if outer:
        centre = p[26]+[0.,-.014,.008]
        g.oval(old,centre,[.024,.031,.008],24,11)
        for j in range(14):
            t = j*pi/7
            bead = centre+[.021*sin(t),.027*cos(t),.004]
            g.oval(sun,bead,.0057,9,6)
            g.oval(pearl,bead+[0.,0.,.004],.00274,8,5)
        g.oval(gem,centre+[0.,0.,.008],[.0143,.02,.009],16,11)
        g.oval(gold,centre+[0.,-.035,.004],.0054)
        g.oval(pearl,centre+[0.,-.043,.005],.0059)
    skin(M,g,'Palace collar',binder(p,smooth(w[:,None,:],5)[:,0]))


def cover(torso,side,gem,silk):
    """Riveted lamellae following the cap instead of rigid spine sockets."""
    M = torso.M
    gold,sun,old,_,_,pearl = M.metal[:6]
    plate = M.material('Burnished bronze',tint('67301d'),.627,.392)
    row,h = np.meshgrid(np.linspace(-.047,BACK+.039,79),np.linspace(0.,1.,31),indexing='ij')
    s = (row+.047)/(BACK+.086)
    x = side*(.151+.163*h-.018*np.cos(2.*pi*s)*h+.0045*np.sin(s*17.*pi)*h**4)
    depth,w = torso.sample(x,row)
    sx,sr,sd = [q.ravel() for q in silk]
    for i,j in zip(*np.nonzero(np.abs(x)<.204)):
        d = (sx-x[i,j])**2+(sr-row[i,j])**2
        depth[i,j] = max(depth[i,j],np.max(sd+.002-d/.048))
    radius = smooth(depth,14)+.012+.0028*np.cos(8.*pi*h)
    if getattr(M,'royal_name','')=='Vali':
        radius += .0021-.0034*ease(h,.56,.987)*ease(s,.3,.067)
        radius += .0032*ease(s,.206,.0)*np.exp(-((h-.368)/.247)**2)
    p = point(x,row,radius)
    normal = norm(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))*side
    shell = np.concatenate([p,(p-normal*.01)[:,::-1]],1)
    g = Metalwork(M)
    g.grid(plate,shell,np.concatenate([normal,-normal[:,::-1]],1))
    for i in (0,2,8,15,22,28,30):
        g.wire(gold if i in (0,30) else old,p[:,i]+.002*normal[:,i],.0042 if i in (0,30) else .00234)
    for i in range(0,len(row),6):
        g.wire(gold if i in (0,78) else old,p[i]+.0017*normal[i],.00321)
        for j in [4,25]:
            g.oval(sun,p[i,j]+.004*normal[i,j],.0048,9,6)
    skin(M,g,'Sun plate',binder(p[::2,::2],smooth(w,12)[::2,::2]))
    if getattr(M,'royal_name','')=='Vali':
        from kirita import badge
        badge(M,gem,side,p,w)
        return
    # The bronze medallion is hammered to the tangent of the front plate.
    # Keep all rivets on the same rigid patch while its lamellae articulate.
    g = Metalwork(M)
    centre = p[6,10]+[0.,0.,.011]
    g.oval(old,[0.,0.,0.],[.058,.056,.02],28,14)
    for i in range(16):
        a = i*pi/8
        tip = np.array([.047*cos(a),.045*sin(a),.012])
        g.oval(gold,tip,[.012,.012,.009],12,7)
        g.oval(sun,tip+[0.,0.,.008],.006,9,6)
    g.oval(gold,[0.,0.,.016],[.043,.042,.013],28,13)
    for i in range(14):
        a = i*pi/7
        g.oval(pearl,[.033*cos(a),.031*sin(a),.026],.0045,10,7)
    g.oval(gem,[0.,0.,.027],[.022,.024,.011],21,10)
    axis = norm(np.array([side*.31,.025,1.]))
    horizontal = norm(np.cross(np.array([0.,1.,0.]),axis))
    frame = np.stack((horizontal,np.cross(axis,horizontal),axis))
    for parts in g.geometry.values():
        for q,n,_ in parts:
            q[:] = q@frame+centre
            n[:] = n@frame
    skin(M,g,'Sun disk',binder(p[4:10,8:13],np.broadcast_to(w[6,10],(6,5,w.shape[-1]))))


def anklets(M,count,gem):
    """Fit the wraps above the ankles, under the lower calf."""
    gold,sun,old,_,_,pearl = M.metal[:6]
    sk = M.j['skins'][0]
    bind = np.linalg.inv(M.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    p = M.arr(M.j['meshes'][0]['primitives'][0]['attributes']['POSITION'])
    a = np.linspace(0.,2.*pi,60,endpoint=False)
    radial = np.column_stack((np.sin(a),0.*a,np.cos(a)))
    for d,side in ((1.,'l'),(-1.,'r')):
        attachment = 'calf_'+side
        root = bind[sk['joints'].index(M.nameid(attachment)),:3,3]
        if hasattr(M,'royal_name'):
            from vanara_feet import anklet,hoop
            station = anklet(M,M.j['meshes'][0]['primitives'][0],side,count,-.296,.0102)
        else:
            group = p[(d*p[:,0]>.036)&(p[:,1]>.144)&(p[:,1]<.274)]
        g = Metalwork(M)
        for row in range(count):
            material = gold if row in (0,count-1) else old
            if hasattr(M,'royal_name'):
                points = np.stack([station(row,t) for t in a])
                hoop(g,material,points,.0057)
            else:
                y = .193+.0092*row
                centre = np.array([d*(.189-.001*row),y,-.062])
                relative = group-centre
                along = radial@relative.T
                d2 = np.sum(relative*relative,axis=1)-along**2
                radius = np.max(along-d2/.042,axis=1)
                for _ in range(5):
                    radius = .5*radius+.25*(np.roll(radius,1)+np.roll(radius,-1))
                points = centre-root+radial*(radius[:,None]+.0057)
                g.wire(material,np.r_[points,points[:1]],.0057,8)
            if row==count//2:
                for j in range(0,len(points),3):
                    g.oval(sun,points[j]+radial[j]*.004,.00673,10,7)
                    g.oval(gem if j%2 else pearl,points[j]+radial[j]*.009,.00395,9,5)
        g.finish(M.attach(attachment),'Wrapped anklet '+side)


def dress(M,name,colour,stone):
    torso = Torso(M)
    gem = M.material('Crest | stone',tint(stone),.141,.203)
    silk = sash(torso,name,colour,gem)
    if name=='Vali':
        for side in (-1.,1.):
            cover(torso,side,gem,silk)
    for outer in (False,True):
        necklet(torso,name,gem,silk,outer)
    return gem
