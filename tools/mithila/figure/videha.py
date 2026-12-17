"""Fit Sita's Chapter I portrait, silk and temple ornaments as a single set.

Run with the same Python environment as figure.py. Then run bake.ps1 -Roles sita.
The reference GLBs are read from Git so each sculpt starts at the same rest pose.
"""
import subprocess
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from study import ART, WORK, ROOT, PIVOT, Source, Surface, warp, smooth, np
from study import copy_scene, parts, reader, save, shape_quality, unit
from portrait import expression_delta
from vaidehi import contour, Silhouette, temples, pendants, hinges, swept_hair, fine_hair, pleats, palm, sleeve_border, clasp, shoulder_edge, waist_fold

REFERENCE='454444d997db69265b4003cec346e978dbeb9278'
BASE=WORK/'videha18'
BASE.mkdir(exist_ok=True,parents=True)


def source(file):
    path=BASE/file
    if not path.exists():
        key=REFERENCE+':'+(ART/file).relative_to(ROOT).as_posix()
        path.write_bytes(subprocess.check_output(['git','show',key],cwd=ROOT,
                         creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0)))
    return Source(path)


def crown(p):
    # Shared with the earlobes, hair, ornaments and veil. Meet the
    # existing neck at its 23 original positions, even when speaking.
    x,y,z=p.T
    full=smooth(y,-18.,24.)
    low=smooth(z,51.,82.)*smooth(y,-19.,1.)
    f=np.maximum(full,low)
    return p+np.stack((.107*x,.111*y+2.,.074*z-1.),axis=1)*f[:,None]


def head_fit(p):
    return swept_hair(temples(crown(p)))


def likeness(p):
    x,y,z=p.T
    u=abs(x)
    front=smooth(z,36.,80.)
    def arc(a,b,rx,ry):
        return np.exp(-((u-a)/rx)**2-((y-b)/ry)**2)
    # Ease the hollow below the eye into the cheek. Round the transition
    # at the jaw, soften the alar crease and bring the chin below the lips.
    jaw=arc(45.,22.,24.,23.)*smooth(z,8.,50.)
    chin=arc(8.,5.,26.,12.)*front
    cheek=arc(39.,61.,25.,16.)*front
    under=arc(27.,71.,20.,9.)*front
    lip=arc(12.,26.,22.,11.)*front
    nose=arc(9.,50.,12.,16.)*smooth(z,93.,111.)
    dx=np.tanh(x/7.)*(-4.15*jaw-.14*cheek-.94*nose-.67*lip)
    dy=1.08*jaw-2.36*chin+1.0*nose+.79*lip
    dz=-1.33*jaw+1.73*chin-.07*cheek+1.08*under+.65*lip-1.17*nose
    # Transform the lash, eyelid and cornea together. The outer corners
    # turn up slightly, the brow lifts on its outer third.
    eyes=arc(28.,83.,26.,11.)*smooth(z,48.,74.)
    dx+=np.tanh(x/9.)*(u-28.)*.109*eyes
    dy+=((u-28.)*.093+(y-83.)*.109)*eyes
    dz+=1.15*eyes
    dy+=1.18*arc(37.,102.,17.,9.)*front
    safe=smooth(y,-18.,-2.)*(1.-smooth(y,108.,120.))*(1.-smooth(u,51.,66.))
    delta=np.stack((dx,dy,dz),axis=1)*safe[:,None]
    # Keep the alar fold, oral lining and inner canthus locally rigid.
    for centre,radius in [([14.,53.,100.],[6.,7.,9.]),([9.,18.,94.],[8.,7.,7.]),
                          ([44.,83.,91.],[5.,4.,6.])]:
        r=np.linalg.norm((np.stack((u,y,z),axis=1)-centre)/radius,axis=1)
        rigid=1.-smooth(r,.66,1.86)
        goal=np.array([-.78,1.03,-.83]) if centre[1]==53. else (
             np.array([-.48,.06,.59]) if centre[1]==18. else np.array([1.32,1.28,.81]))
        want=np.broadcast_to(goal,p.shape).copy()
        want[:,0]*=np.tanh(x/3.8)
        if centre[1]==53.:want[:,2]+=(z-100.)*.041
        delta+=(want-delta)*rigid[:,None]
    return crown(p)+delta


def costume(p):
    x,y,z=p.T
    u=abs(x)
    # In the bind pose the arms are horizontal. Ease the padded shoulder
    # and sleeve towards the elbow without changing wrist or palm contact.
    side=np.tanh(x/40.)
    upper=smooth(y,1230.,1380.)*(1.-smooth(y,1500.,1592.))
    sleeve=smooth(u,109.,193.)*(1.-smooth(u,337.,545.))*upper
    cap=smooth(u,103.,194.)*(1.-smooth(u,232.,305.))*upper
    pinch=smooth(u,89.,148.)*(1.-smooth(u,208.,316.))*upper
    # Follow the rib cage into the waistband. Keep the long skirt full.
    waist=smooth(y,962.,1135.)*(1.-smooth(y,1198.,1420.))*(1.-smooth(u,165.,278.))
    upper_arm=smooth(u,316.,380.)*(1.-smooth(u,500.,662.))*upper
    # Give the inner sleeve enough ease when it folds between the rib
    # cage and arm. The outer shoulder still slopes towards the upper arm.
    ease=(1.-smooth(u,196.,285.))*(1.-.53*smooth(y,1471.,1535.))
    dx=-side*(5.*pinch+1.5*cap)*(1.-.42*ease)-.026*x*waist
    dy=-((y-1447.)*(.072*sleeve+.039*cap+.038*upper_arm)+4.2*cap)*(1.-.735*ease)
    dz=-(z+9.)*(.076*sleeve+.050*cap+.036*upper_arm)*(1.-.74*ease)-.019*z*waist
    return p+np.stack((dx,dy,dz),axis=1)


def soften(g):
    # Smooth the lit silhouette on either side of the mouth, preserving
    # the moving eyelid, nostril, vermilion and ear margins. Use the same
    # weights on every phoneme to keep the transition continuous.
    x,y,z=(g.p*1000.).T
    weight=smooth(abs(x),26.,39.)*(1.-smooth(abs(x),52.,69.))
    weight*=smooth(y,3.,21.)*(1.-smooth(y,60.,78.))*smooth(z,10.,50.)
    weight*=smooth(g.uv[:,0],.10,.18)
    i,j=g.tri[:,[0,1,2,1,2,0]].reshape(-1),g.tri[:,[1,2,0,0,1,2]].reshape(-1)
    values=1./np.maximum(.0003,np.linalg.norm(g.p[i]-g.p[j],axis=1))
    matrix=coo_matrix((values,(i,j)),shape=(len(x),len(x))).tocsr()
    total=np.maximum(1e-8,np.array(matrix.sum(1)))
    def deform(p,n):
        p,n=warp(likeness,p,n)
        for _ in range(2):
            p+=.58*weight[:,None]*(matrix@p/total-p)
            n=unit(n+.34*weight[:,None]*(matrix@n/total-n))
        return warp(contour, p, n)
    return deform


def portrait():
    name='sita-portrait.glb'
    src=source(name)
    b=copy_scene(src)
    pr=dict(parts(reader(b)))['Portrait']
    g=Surface.read(src,pr)
    sew=source('promise-videha.glb')
    skin=Surface.read(sew,dict(parts(sew))['Skin'])
    d,_=cKDTree(skin.p).query(g.p+PIVOT)
    seam=d<1.e-5
    fit=soften(g)
    p,n=fit(g.p,g.n)
    assert seam.sum()==23 and np.max(abs(p[seam]-g.p[seam]))<1e-7
    shell=Silhouette(g,p,n,seam)
    shell.bake(b,src,pr,g,fit,expression_delta)
    save(b,ART/name)


class Setting:
    """Small stone and gold forms in the same skinned material as the earrings."""
    def __init__(self):
        self.p=[]
        self.n=[]
        self.uv=[]
        self.tri=[]
        self.moving=[]
        self.flowers=[]

    def bead(self,centre,size,gem=0,angle=0.,sides=7,frame=None):
        offset=len(self.p)
        rot=frame if frame is not None else np.array([[np.cos(angle),-np.sin(angle),0],[np.sin(angle),np.cos(angle),0],[0,0,1]])
        def add(point):
            v=np.array(point)
            self.p.append(centre+rot@(size*v))
            self.n.append(rot@(v/size))
            self.uv.append([.43,-float(gem)])
        add((0.,0.,-1.))
        for k in (-.50,.50):
            for j in range(sides):
                a=j*2*np.pi/sides
                add((.866*np.cos(a),.866*np.sin(a),k))
        add((0.,0.,1.))
        for i in range(sides):
            a=offset+1+i
            b=offset+1+(i+1)%sides
            c,d=a+sides,b+sides
            self.tri.extend([(offset,b,a),(a,b,c),(c,b,d),(c,d,offset+2*sides+1)])

    def thread(self,path,radius=1.04,axis=(0.,0.,1.)):
        # Continuous gold wire between the sockets. A narrow, smooth
        # reflected line joins the pearls even at the smaller mip levels.
        sides=6
        for k,centre in enumerate(path):
            tangent=unit(path[min(k+1,len(path)-1)]-path[max(k-1,0)])
            up=unit(np.cross(tangent,axis))
            side=np.cross(up,tangent)
            start=len(self.p)
            for j in range(sides):
                a=j*2.*np.pi/sides
                direction=np.cos(a)*up+np.sin(a)*side
                self.p.append(centre+radius*direction)
                self.n.append(direction)
                self.uv.append([.5,.0])
                if k:
                    a=start+j
                    b=start+(j+1)%sides
                    self.tri.extend([(a-sides,a,b-sides),(b-sides,a,b)])

    def dress(self,bride):
        # Paired strands follow the forehead out to the temple. At the
        # wedding the original pendant descends from the central parting.
        for direction in (-1.,1.):
            wire=[]
            for i in range(25):
                x=3.2*i
                t=i/24.
                y=130.-10.*np.sin(t*np.pi)+3.*t*t
                # Rest the strand on the brow, then follow the two different
                # hairlines and bury the fastening inside the temple locks.
                temple=[85.3,81.4,72.4,61.9] if direction>0 else [81.,77.7,71.2,59.5]
                z=np.interp(i,[0,4,6,8,10,12,14,16,18,20,22,24],
                            [99.45,99.86,98.64,96.97,93.5,88.84,84.1,*temple,43.])
                x-=max(0.,i-22)*2.62
                wire.append(np.array([direction*x,y,z]))
                if i==0 and direction<0:continue
                self.bead([direction*x,y,z],[2.17,1.46,1.85])
                if i%2==1:
                    self.bead([direction*x,y-2.5,z+.18],[1.82,2.04,1.79],3)
                if bride:
                    self.bead([direction*x,y+4.1,z-.7],[2.04,2.14,1.82],3 if i%2 else 0)
                if i in (7,15):
                    self.bead([direction*x,y-.7,z+1.3],[3.85,4.94,1.7])
                    self.bead([direction*x,y-.7,z+2.45],[2.4,3.3,1.73],1 if bride else 2)
            self.thread(wire)
            if bride:
                self.thread([p+[0.,4.1,-.7] for p in wire],.88)
            # Small pearls around the lower bell of each jhumka.
            x0,z0=(77.6,34.5) if direction>0 else (-72.2,21.0)
            start=len(self.p)
            for j in range(8):
                a=np.pi*2*j/8
                self.bead([x0+6.2*np.sin(a),9.07,z0+6.2*np.cos(a)],[1.87,2.73,1.87],3)
            self.moving.append((start,len(self.p),'BellL' if direction>0 else 'BellR'))
        if not bride:
            for i in range(8):
                a=np.pi*i/4
                self.bead([7.*np.cos(a),125.+7.*np.sin(a),101.9],[3.3,2.15,2.2],0,a)
            self.bead([0.,125.,103.3],[5.96,6.32,2.9],0,0,12)
            self.bead([0.,125.,105.32],[4.32,4.91,2.64],2,0,12)
            self.bead([0.,113.95,105.11],[2.41,3.10,2.05],3)
            mid=[]
            for j in range(14):
                y=134.+j*4.1
                z=np.interp(y,[134,148,165,178,189],[98,93,90,85,74])
                mid.append(np.array([0.,y,z]))
                self.bead([0.,y,z],[1.83,2.87,1.86])
            self.thread(mid)
            self.jasmine()

    def jasmine(self):
        # Flower faces turn around the plait rather than all facing the
        # same camera. Derive the path from the first 40 mm of the braid.
        def anchor(theta):
            return np.array([8.6+30.*np.sin(theta), -4.1+7.*np.cos(theta),
                             -101.2+24.7*np.cos(theta)])
        def weight(c):
            return float(smooth(-c[1], -26., 34.))
        stems=[]
        for i in range(41):
            a=2.*np.pi*i/40.
            c=anchor(a)
            stems.append(c)
            # Fine leaves on each side of the cord fill the narrow spaces
            # where two open cups meet. Petals have their own matte finish.
            if i%2 or i==40:continue
            out=unit(np.array([np.sin(a),-.17,np.cos(a)]))
            tangent=unit(np.cross([0.,1.,0.],out))
            up=unit(np.cross(out,tangent))
            start=len(self.p)
            self.bead(c-2.21*out,[4.45,5.3,3.8],5,float(i),5)
            for k in range(6):
                b=2.*np.pi*k/6.+.34*i
                axis=tangent*np.cos(b)+up*np.sin(b)
                centre=c+axis*4.04+.92*out
                # Tilt the petal out from the point where it meets the calyx.
                long=unit(axis+.41*out)
                cross=unit(np.cross(out,axis))
                r=np.stack([long,cross,np.cross(long,cross)],1)
                self.bead(centre,[4.64,3.06,2.75],4,sides=5,frame=r)
            self.bead(c+out*2.66,[2.56,2.29,2.37],0,.0,5)
            self.flowers.append((start,len(self.p),weight(c)))
        # Surround the braid with a continuous thread.
        start=len(self.p)
        self.thread(stems,1.39,axis=[0.,1.,0.])
        for k,c in enumerate(stems):
            self.flowers.append((start+k*6,start+(k+1)*6,weight(c)))

    def append(self,b,src,pr,pos,norm):
        attrs=pr['attributes']
        count=len(self.p)
        # Let the existing spring joints drive the bells and jasmine so
        # they turn with the original meshes rather than the forehead.
        bones={src.doc['nodes'][j]['name']:i for i,j in enumerate(src.doc['skins'][0]['joints'])}
        joints=np.tile([bones['Head'],0,0,0],(count,1))
        for start,end,bone in self.moving:
            joints[start:end,0]=bones[bone]
        weights=np.tile([1.,0.,0.,0.],(count,1))
        for start,end,t in self.flowers:
            joints[start:end,1]=bones['BraidNape']
            weights[start:end,:2]=[1.-t,t]
        additions={'POSITION':pendants(np.array(self.p),head_fit)*.001+PIVOT,
                   'NORMAL':unit(np.array(self.n)),
                   'TEXCOORD_0':self.uv,
                   'COLOR_0':np.tile([1.,1.,1.,1.],(count,1)),
                   'JOINTS_0':joints,
                   'WEIGHTS_0':weights}
        for key in attrs:
            original=pos if key=='POSITION' else (norm if key=='NORMAL' else src.array(attrs[key]))
            attrs[key]=b.array(np.vstack([original,additions[key]]),component=5123 if key=='JOINTS_0' else 5126)
        assert len(pos)+count<65536
        idx=np.concatenate((src.array(pr['indices']).ravel(),np.array(self.tri).ravel()+len(pos)))
        pr['indices']=b.array(idx.reshape(-1,1),kind='SCALAR',component=5123)


def wardrobe(bride):
    name='promise-bride.glb' if bride else 'promise-videha.glb'
    src=source(name)
    b=copy_scene(src)
    for label,pr in parts(reader(b)):
        g=Surface.read(src,pr)
        def combined(mm):
            base=costume(mm)
            if label=='Drape':return pleats(base)
            if label=='WovenBorder':return sleeve_border(base)
            if label in ('Hair','Jewellery','VeilGold','WeddingVeil'):
                local=mm-PIVOT*1000.
                top=pendants(local,head_fit) if label=='Jewellery' else head_fit(local)
                top+=PIVOT*1000.
                # Free the veil from the hair gradually below the ears.
                a=smooth(mm[:,1],1580.,1638.)*(1.-smooth(abs(mm[:,0]),101.,166.))
                return base+(top-base)*a[:,None]
            return base
        p,n=warp(combined,g.p,g.n)
        if label=='Skin':palm(b,src,pr)
        if label=='WovenBorder':clasp(g,p,n)
        if label=='Hair':
            fine_hair(b,src,pr,g,combined,p,n)
        if label=='Drape':
            # Keep the pleated pallu over the blouse as the shoulder turns.
            waist_fold(b,src,pr)
            shoulder_edge(g,p,n)
            left=smooth(p[:,0],.045,.099)
            over=smooth(p[:,1],1.362,1.483)
            p+=np.array([.0006,.0031,.0008])*(left*over)[:,None]
        old=shape_quality(g.p,g.n,g.tri)
        new=shape_quality(p,n,g.tri)
        folds=((old>1.e-5)&(new<0.)).sum()
        if folds:raise ValueError((label,folds,'changed triangle orientation'))
        if label=='Jewellery':
            hinges(b,src,head_fit)
            setting=Setting()
            setting.dress(bride)
            setting.append(b,src,pr,p,n)
            print(name,len(setting.tri),'added faces')
        else:
            pr['attributes']['POSITION']=b.array(p)
            pr['attributes']['NORMAL']=b.array(n)
    save(b,ART/name)


if __name__=='__main__':
    portrait()
    wardrobe(False)
    wardrobe(True)
