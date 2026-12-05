"""Bake Chapter I's walkable sets in metres. Uses Python and NumPy; runs outside the game."""
import json
import math
import random
import struct
from collections import defaultdict
from pathlib import Path

import numpy as np

from bake_ground_light import bake, vertex_light

ART = Path(__file__).resolve().parents[2] / "ramayana/mithila/space/art"
TAU = math.tau
rng = random.Random(4612)


def pigment(hex_value):
    return [((int(hex_value[i:i+2], 16) / 255 + .055) / 1.055) ** 2.4 for i in (0, 2, 4)] + [1.0]


# Surface descriptions are shared by the palace, pavilion and river road.
SURFACES = {
    "stone": ("sandstone.webp", "ffead3"), "carving": ("lotus-frieze.webp", "fff3d5"),
    "marble": ("paving.webp", "fff6dd"), "inlay": ("mandala.webp", "ffedd4"),
    "ivory": (None, "f3d9a7"), "vermilion": (None, "ba5841"), "gold": (None, "eab75d"),
    "darkgold": (None, "9e6432"), "teal": (None, "337c78"), "crimson": (None, "a13540"),
    "earth": ("earth.webp", "fff6dc"), "turf": ("earth.webp", "a9b981"),
    "bark": ("mango-bark.webp", "b9b5ac"), "leaves": ("mango.webp", "eef4c5"),
    "path": ("river-path.webp", "ebecd9"), "herbs": ("river-herbs.webp", "eceecb"),
    "relief": ("palace-relief.webp", "efddd0"), "mossrock": ("river-stone.webp", "e6e0cd"),
    "terracotta": (None,"a66547"), "banner": ("pomegranate.webp","fff0ce"), "paintedsilk": ("jade-brocade.webp","e5d7be"),
    "water": (None, "69a999"), "pooltile": (None, "3f918b"), "petal": (None, "f79b30"),
    "creamflower": (None, "ffe2a0"), "horizon": ("horizon.webp", "ffffff"),
}


class Set:
    def __init__(self):
        self.zones = defaultdict(lambda: defaultdict(lambda: [[], [], [], []]))
        self.zone = "Courtyard"
        self.at = np.zeros(3)
        self.angle = 0.
        self.blockers=[]

    def local(self, point):
        x,y,z = point
        c,s = math.cos(self.angle),math.sin(self.angle)
        return self.at + [c*x+s*z,y,-s*x+c*z]

    def place(self, at=(0,0,0), angle=0):
        self.at = np.array(at, dtype=float)
        self.angle = angle

    def face(self, mat, points, uv=None, shade=1., normals=None):
        pts=np.array([self.local(p) for p in points])
        cross=np.cross(pts[1]-pts[0],pts[2]-pts[0])
        norm=np.linalg.norm(cross)
        if norm<1e-7:return
        n=cross/norm
        if uv is None: uv=[(0,1),(1,1),(1,0),(0,0)][:len(pts)]
        pos,normal,tex,col=self.zones[self.zone][mat]
        for i in ([0,1,2,0,2,3] if len(pts)==4 else [0,1,2]):
            pos.append(pts[i])
            normal.append(n if normals is None else self.local(normals[i])-self.at)
            tex.append(uv[i]);col.append([shade,shade,shade,1])

    def box(self, mat, center, size, uv_scale=(1,1)):
        x,y,z=center;w,h,d=np.array(size)*.5
        p=[(x-w,y-h,z-d),(x+w,y-h,z-d),(x+w,y+h,z-d),(x-w,y+h,z-d),
           (x-w,y-h,z+d),(x+w,y-h,z+d),(x+w,y+h,z+d),(x-w,y+h,z+d)]
        uv=[(0,uv_scale[1]),uv_scale,(uv_scale[0],0),(0,0)]
        for ids in [(4,5,6,7),(1,0,3,2),(0,4,7,3),(5,1,2,6),(7,6,2,3),(0,1,5,4)]:
            points=np.asarray([p[k] for k in ids])
            cols=max(1,math.ceil(np.linalg.norm(points[1]-points[0])/1.1))
            rows=max(1,math.ceil(np.linalg.norm(points[3]-points[0])/1.1))
            if max(cols,rows)<3 or self.zone.endswith('-colonly'):
                self.face(mat,points,uv)
                continue
            # Widely spaced corners cannot carry the pattern of sunlight across a wall.
            for row in range(rows):
                for col in range(cols):
                    q=np.array([(col,row),(col+1,row),(col+1,row+1),(col,row+1)])/np.array([cols,rows])
                    tile=points[0]+q[:,0,None]*(points[1]-points[0])+q[:,1,None]*(points[3]-points[0])
                    self.face(mat,tile,np.column_stack((q[:,0]*uv_scale[0],(1.-q[:,1])*uv_scale[1])))

    def lathe(self, mat, x,z, rings, sides=16, lobes=0, shade=1.):
        def vertex(i,r,h):
            a=TAU*i/sides;rr=r*(1+.075*math.cos(lobes*a)) if lobes else r
            return (x+rr*math.sin(a),h,z+rr*math.cos(a))
        for j,((h,r),(hh,rr)) in enumerate(zip(rings,rings[1:])):
            for i in range(sides):
                if r<.0001 or rr<.0001:
                    pts=[vertex(i,r,h),vertex(i+1,r,h),vertex(i,rr,hh)] if r>.0001 else [vertex(i,r,h),vertex(i+1,rr,hh),vertex(i,rr,hh)]
                    self.face(mat,pts,shade=shade)
                else:
                    self.face(mat,[vertex(i,r,h),vertex(i+1,r,h),vertex(i+1,rr,hh),vertex(i,rr,hh)],
                              [(i/sides,h),( (i+1)/sides,h),((i+1)/sides,hh),(i/sides,hh)],shade)

    def ground(self,mat,x0,z0,x1,z1,y=0,repeat=(1,1),shade=1.):
        self.face(mat,[(x0,y,z1),(x1,y,z1),(x1,y,z0),(x0,y,z0)],[(0,repeat[1]),repeat,(repeat[0],0),(0,0)],shade)

    def limb(self,mat,a,b,ra,rb,sides=7):
        a,b=np.asarray(a),np.asarray(b);u=b-a;u/=np.linalg.norm(u)
        ref=np.array([0.,1.,0.]) if abs(u[1])<.92 else np.array([1.,0.,0.])
        e=np.cross(u,ref);e/=np.linalg.norm(e);f=np.cross(u,e)
        for i in range(sides):
            v=e*math.cos(TAU*i/sides)+f*math.sin(TAU*i/sides)
            w=e*math.cos(TAU*(i+1)/sides)+f*math.sin(TAU*(i+1)/sides)
            self.face(mat,[a+ra*v,a+ra*w,b+rb*w,b+rb*v])

    def bent_bough(self, stations, radii, sides):
        # Connected rings follow the changing tangent of a real limb; bark flows along its length.
        stations=np.asarray(stations,float)
        basis=np.array([1.,0.,0.])
        rings=[];normals=[];dist=[0.]
        for j,point in enumerate(stations):
            tangent=stations[min(j+1,len(stations)-1)]-stations[max(0,j-1)]
            tangent/=np.linalg.norm(tangent)
            basis-=np.dot(basis,tangent)*tangent
            if np.linalg.norm(basis)<.01: basis=np.cross(tangent,[0.,0.,1.])
            basis/=np.linalg.norm(basis)
            radial=np.cross(tangent,basis)
            axes=[basis*math.cos(TAU*i/sides)+radial*math.sin(TAU*i/sides) for i in range(sides)]
            normals.append(axes)
            rings.append([point+axis*radii[j]*(1+.065*math.sin(i*2.5+j*.23)) for i,axis in enumerate(axes)])
            if j: dist.append(dist[-1]+np.linalg.norm(point-stations[j-1]))
        for j in range(len(rings)-1):
            for i in range(sides):
                k=(i+1)%sides
                self.face('bark',[rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]],
                          [(i/sides,-dist[j]/1.3),((i+1)/sides,-dist[j]/1.3),((i+1)/sides,-dist[j+1]/1.3),(i/sides,-dist[j+1]/1.3)],
                          1.,[normals[j][i],normals[j][k],normals[j+1][k],normals[j+1][i]])

    def block(self,center,dimensions):
        self.blockers.append((self.local(center),self.angle,dimensions))

    def collision_shell(self):
        self.zone='CameraShell-colonly'
        for position,angle,dimensions in self.blockers:
            self.place(position,angle)
            self.box('ivory',(0.,0.,0.),dimensions)
        self.place()

    def save(self, name):
        self.collision_shell()
        vertex_light(self, ART)
        blob=bytearray();views=[];accessors=[];nodes=[];meshes=[];mats=[];images=[];textures=[]
        def attr(arr,typ,kind,dtype,target,normalized=False):
            ar=np.ascontiguousarray(arr,dtype=dtype);blob.extend(b'\0'*(-len(blob)%4));off=len(blob);blob.extend(ar.tobytes())
            views.append(dict(buffer=0,byteOffset=off,byteLength=ar.nbytes,target=target))
            ac=dict(bufferView=len(views)-1,componentType=typ,count=len(ar),type=kind)
            if normalized:ac["normalized"]=True
            if kind=="VEC3" and target==34962:ac.update(min=ar.min(0).tolist(),max=ar.max(0).tolist())
            accessors.append(ac);return len(accessors)-1
        used=sorted(set(k for group in self.zones.values() for k in group))
        for k in used:
            tex,color=SURFACES[k];pbr=dict(baseColorFactor=pigment(color),metallicFactor=.19 if k=="gold" else 0,roughnessFactor=.76)
            mat=dict(name=k,pbrMetallicRoughness=pbr,doubleSided=k in ("leaves","herbs","horizon","paintedsilk","banner"))
            if tex:
                if tex not in [i['uri'] for i in images]:
                    images.append(dict(uri=tex));textures.append(dict(source=len(images)-1))
                pbr["baseColorTexture"]=dict(index=[i['uri'] for i in images].index(tex))
            if k in ("leaves","herbs"):mat.update(alphaMode="MASK",alphaCutoff=.42)
            if k=="horizon":mat["extensions"]={"KHR_materials_unlit":{}}
            mats.append(mat)
        for zone,group in self.zones.items():
            primitives=[]
            for k,(pos,norm,uv,col) in group.items():
                if not pos:continue
                # Index repeated corners inside a surface; mobile vertex bandwidth matters.
                points=np.concatenate((pos,norm,uv,col),axis=1).round(5).astype('<f4')
                uni,indices=np.unique(points,axis=0,return_inverse=True)
                attrs={"POSITION":attr(uni[:,:3],5126,"VEC3","<f4",34962),
                       "NORMAL":attr(uni[:,3:6],5126,"VEC3","<f4",34962),
                       "TEXCOORD_0":attr(uni[:,6:8],5126,"VEC2","<f4",34962),
                       "COLOR_0":attr(np.clip(uni[:,8:]*255,0,255),5121,"VEC4","u1",34962,True)}
                idx=attr(indices.flatten(),5125 if len(uni)>65535 else 5123,"SCALAR","<u4" if len(uni)>65535 else "<u2",34963)
                primitives.append(dict(attributes=attrs,indices=idx,material=used.index(k)))
            nodes.append(dict(name=zone,mesh=len(meshes)));meshes.append(dict(name=zone,primitives=primitives))
        doc=dict(asset=dict(version="2.0",generator="Mithila set workshop"),scene=0,scenes=[dict(nodes=list(range(len(nodes))))],nodes=nodes,
                 meshes=meshes,materials=mats,images=images,textures=textures,accessors=accessors,bufferViews=views,buffers=[dict(byteLength=len(blob))],extensionsUsed=["KHR_materials_unlit"])
        raw=json.dumps(doc,separators=(',',':')).encode();raw+=b' '*(-len(raw)%4);blob+=b'\0'*(-len(blob)%4)
        dst=ART/(name+'.glb');dst.write_bytes(b'glTF'+struct.pack('<II',2,28+len(raw)+len(blob))+struct.pack('<I4s',len(raw),b'JSON')+raw+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
        print(name,len(blob),len(meshes),'geometry groups',flush=True)


def column(s,x,z,h=4.35):
    scale=h/4.35
    s.block((x,h*.5,z),(.52,h,.52))
    s.box("stone",(x,.115,z),(.86,.23,.86));s.box("carving",(x,.30,z),(.72,.14,.72))
    profile=[(.36,.39),(.42,.39),(.48,.31),(.55,.30),(.69,.34),(.79,.27),(.86,.235),(2.93,.193),(3.08,.239),(3.14,.27),(3.22,.22),(3.30,.245),(3.5,.39),(3.62,.41)]
    s.lathe("stone",x,z,[(y*scale,r) for y,r in profile],24,8)
    for y,r in [(.52,.322),(.83,.276),(2.98,.229),(3.16,.277),(3.52,.398)]:
        s.lathe("gold",x,z,[(y*scale,r),((y+.044)*scale,r)],24)
    s.box("carving",(x,3.69*scale,z),(.88,.17*scale,.88))
    s.box("stone",(x,3.83*scale,z),(1.01,.15*scale,1.01))


def gallery(s,center,angle,bays=4,span=3.5):
    s.place(center,angle);half=bays*span*.5
    for j in range(bays+1):column(s,-half+j*span,0)
    for j in range(bays):
        mid=-half+(j+.5)*span; width=span*.5
        def arch(t):
            sine=max(0.,math.sin(math.pi*t))
            return 3.23+1.10*sine**.64+.112*abs(math.sin(7*math.pi*t))*sine**.35
        for i in range(42):
            t=i/42;u=(i+1)/42;x=mid-width+span*t;xx=mid-width+span*u;y=arch(t);yy=arch(u)
            for z,front in [( .22,True),(-.22,False)]:
                p=[(x,y,z),(xx,yy,z),(xx,4.72,z),(x,4.72,z)];uv=[(t,1),(u,1),(u,0),(t,0)]
                s.face("stone",p if front else p[::-1],uv if front else uv[::-1])
                p=[(x,y,z*1.03),(xx,yy,z*1.03),(xx,yy+.064,z*1.03),(x,y+.064,z*1.03)]
                s.face("ivory",p if front else p[::-1])
            s.face("darkgold",[(x,y,-.22),(xx,yy,-.22),(xx,yy,.22),(x,y,.22)])
    for mat,y,h,d in [('gold',4.52,.07,.55),('carving',4.71,.32,.60),('ivory',4.90,.085,.73),('stone',5.00,.14,.83)]:
        s.box(mat,(0,y,0),(bays*span+.72,h,d),(bays*1.5,1))
    # A shaded ambulatory beyond the cusped facade gives each arcade real depth.
    s.block((0,4.76,-.75),(bays*span+.55,.39,1.86))
    s.box('stone',(0,4.89,-.76),(bays*span+.65,.17,1.82),(bays,1))
    for i in range(bays+1):
        x=-half+i*span
        s.box('relief',(x,1.02,-.04),(.49,.64,.52))
        if i%2==0:
            s.lathe('stone',x,-1.55,[(.0,.24),(.25,.27),(.35,.17),(4.51,.15),(4.84,.28)],12)
    for i in range(bays):
        if i==bays//2:continue
        x=-half+(i+.5)*span
        s.block((x,.41,-1.52),(span-.32,.86,.26))
        s.box('relief',(x,.41,-1.52),(span-.32,.77,.19))
        s.box('ivory',(x,.83,-1.52),(span-.25,.09,.27))
    s.place()


def kiosk(s,x,z,width=2.1):
    s.place((x,0,z));s.box("stone",(0,.12,0),(width+.35,.24,width+.35))
    for a in [-1,1]:
        for b in [-1,1]:
            s.lathe("carving",a*width*.40,b*width*.40,[(.24,.15),(.40,.13),(2.05,.09),(2.19,.20)],10)
    s.box("ivory",(0,2.23,0),(width,.18,width))
    s.lathe("stone",0,0,[(2.30,width*.50),(2.42,width*.54),(2.58,width*.51),(2.87,width*.41),(3.16,width*.25),(3.29,width*.08)],28,8)
    s.lathe("gold",0,0,[(3.28,.12),(3.37,.15),(3.49,.065),(3.67,.001)],16);s.place()


def skyline(s):
    # A painted distant horizon surrounds actual navigable geometry.
    s.zone='DistantHillPainting';s.place()
    for i in range(96):
        a=TAU*i/96;b=TAU*(i+1)/96
        x,z=80*math.sin(a),80*math.cos(a);xx,zz=80*math.sin(b),80*math.cos(b)
        u=i/96*3;v=(i+1)/96*3
        if (i//32)%2: u,v=1-(u%1),1-((i%32+1)/32)
        s.face('horizon',[(x,-15,z),(x,23,z),(xx,23,zz),(xx,-15,zz)],[(u,1),(u,0),(v,0),(v,1)])


def tree(s,x,z,size=1):
    s.place((x,0,z),rng.random()*TAU)
    s.block((0,.86*size,0),(.48*size,1.72*size,.48*size))
    def bough(a,b,radius,depth):
        a,b=np.asarray(a,dtype=float),np.asarray(b,dtype=float)
        sideways=np.array([rng.uniform(-.22,.22),rng.uniform(-.06,.06),rng.uniform(-.22,.22)])*size
        stations=[a, a*.70+b*.30+sideways*.66, a*.33+b*.67+sideways, b]
        s.bent_bough(stations,[radius*1.22,radius*.90,radius*.74,radius*.55],11 if depth==2 else 7)
        if depth:
            angle=rng.uniform(0,TAU)
            for branch in range(3 if depth==2 else 2):
                phi=angle+branch*(2.12 if depth==2 else 2.80)+rng.uniform(-.35,.35)
                span=size*(1.32 if depth==2 else .90)*rng.uniform(.70,1.3)
                tip=b+np.array([math.cos(phi)*span,size*rng.uniform(.50,1.0),math.sin(phi)*span])
                bough(b,tip,radius*.53,depth-1)
        else:
            for j in range(7):
                phi=TAU*(j/7+rng.random()*.13)
                length=size*rng.uniform(.83,1.39)
                side=np.array([math.cos(phi),0.,math.sin(phi)])*length*rng.uniform(.41,.67)
                stem=b+np.array([rng.uniform(-.20,.20),-.22,rng.uniform(-.22,.22)])*size
                along=np.array([-math.sin(phi),0.,math.cos(phi)])
                middle=stem+along*length*.54+np.array([0.,.48*length,0.])
                tip=stem+along*length+np.array([0.,length*rng.uniform(.01,.40),0.])
                shade=rng.uniform(.78,1.)
                s.face('leaves',[stem-side*.28,stem+side*.28,middle+side,middle-side],[(0,1),(1,1),(1,.5),(0,.5)],shade)
                s.face('leaves',[middle-side,middle+side,tip+side*.72,tip-side*.72],[(0,.5),(1,.5),(1,0),(0,0)],shade)
    top=(size*rng.uniform(-.34,.34),size*rng.uniform(1.38,2.19),size*rng.uniform(-.38,.38))
    bough((0,0,0),top,.25*size,2)
    for i in range(5):
        a=TAU*(i/5+rng.uniform(-.06,.06));d=np.array([math.sin(a),0.,math.cos(a)])
        s.bent_bough([d*.07*size+[0,.60*size,0],d*.27*size+[0,.13*size,0],d*.63*size,d*.88*size-[0,.04,0]],
                    [.15*size,.12*size,.06*size,.002],7)
    s.place()


def plant(s,x,z,y,size,kind):
    # Crossed, curved surfaces preserve the plant's volume as the player orbits.
    s.place((x,y,z),rng.uniform(0,TAU))
    u=(kind%2)*.5;v=(kind//2)*.5
    width=size*(1.36 if kind==1 else .95)
    for pose in range(3):
        angle=pose*math.pi/3
        side=np.array([math.cos(angle),0.,math.sin(angle)])*width*.53
        tilt=np.array([-math.sin(angle),0.,math.cos(angle)])*size*.19
        a=np.zeros(3);b=np.array([0,size*.47,0])+tilt*.15;c=np.array([0,size,0])+tilt
        shade=rng.uniform(.82,1.)
        for low,high,lo,hi,lo_u,hi_u in [(a,b,1.,.5,.58,.93),(b,c,.5,0.,.93,1.)]:
            s.face('herbs',[low-side*lo_u,low+side*lo_u,high+side*hi_u,high-side*hi_u],
                   [(u,v+lo*.5),(u+.5,v+lo*.5),(u+.5,v+hi*.5),(u,v+hi*.5)],shade)
    s.place()


def boulder(s,x,z,scale,level=-.05):
    s.place((x,level,z),rng.uniform(0,TAU))
    rings=[];sides=8
    for height,r in [(0,1.),(.37,.98),(.68,.64),(.77,.08)]:
        ring=[]
        for i in range(sides):
            angle=TAU*i/sides+.12*height
            ring.append((math.cos(angle)*r*scale[0]*rng.uniform(.88,1.10),height*scale[1]*(1+.14*math.sin(angle)),math.sin(angle)*r*scale[2]))
        rings.append(ring)
    for j in range(3):
        for i in range(sides):
            k=(i+1)%sides
            s.face('mossrock',[rings[j][k],rings[j][i],rings[j+1][i],rings[j+1][k]],shade=rng.uniform(.76,.98))
    s.place()


def flower_urn(s,x,z,scale):
    s.place((x,0,z))
    s.block((0,.32*scale,0),(.52*scale,.64*scale,.52*scale))
    s.lathe('terracotta',0,0,[(y*scale,r*scale) for y,r in [(0,.19),(.08,.24),(.14,.15),(.27,.28),(.46,.31),(.55,.24),(.60,.27),(.645,.265)]],20)
    s.lathe('gold',0,0,[(.54*scale,.255*scale),(.56*scale,.25*scale)],20);s.place()
    for i in range(5):
        a=TAU*i/5
        plant(s,x+math.sin(a)*.12*scale,z+math.cos(a)*.12*scale,.595*scale,rng.uniform(.34,.49)*scale,2 if i%3 else 1)


def city_pavilion(s,center,angle,width):
    """A two-storey residential pavilion above the garden wall, open below its domed chhatri."""
    s.place(center,angle)
    s.box('stone',(0,1.66,0),(width,3.32,width*.68),(3.,2.))
    s.box('relief',(0,.57,width*.343),(width*.985,.84,.10),(3,1))
    s.box('carving',(0,2.94,width*.347),(width*1.04,.33,.16),(4,1))
    for x in [-.35*width,0,.35*width]:
        s.box('darkgold',(x,1.88,width*.346),(.76,1.32,.09))
        s.box('teal',(x,1.87,width*.354),(.58,1.10,.08))
        for offset in (-.18,0,.18):s.box('gold',(x+offset,1.90,width*.365),(.033,1.12,.04))
    for y,h,overhang,mat in [(3.30,.19,.19,'carving'),(3.45,.12,.37,'ivory'),(3.56,.12,.48,'vermilion')]:
        s.box(mat,(0,y,0),(width+overhang,h,width*.68+overhang),(4,1))
    for ix in (-1,0,1):
        x=ix*width*.404
        for iz in (-1,1):
            z=iz*width*.257
            s.lathe('stone',x,z,[(3.60,.19),(3.79,.18),(3.92,.12),(5.06,.11),(5.22,.20),(5.32,.20)],14,6)
    s.box('relief',(0,5.37,0),(width*.95,.21,width*.63),(4,1))
    s.box('ivory',(0,5.54,0),(width*1.05,.16,width*.74),(3,1))
    s.lathe('stone',0,0,[(5.61,width*.349),(5.74,width*.377),(5.89,width*.377),(6.17,width*.32),(6.49,width*.21),(6.74,width*.035)],32,8)
    s.lathe('gold',0,0,[(6.72,.16),(6.78,.19),(6.93,.095),(7.02,.115),(7.31,.004)],14)
    for x in (-width*.40,width*.40):
        s.lathe('ivory',x,0,[(5.58,.27),(5.75,.31),(5.96,.18),(6.13,.02)],16)
    s.place()


def pennant(s,x,z,base,height,yaw):
    s.place((x,base,z),yaw)
    s.lathe('darkgold',0,0,[(0,.042),(height,.025),(height+.11,.061),(height+.21,.002)],10)
    for i in range(14):
        u=i/14;v=(i+1)/14
        def edge(t,top):
            hem=.38*(1.-t*.60)+.09*math.sin(t*math.pi)
            return (1.48*t,height-.07-.135*t+.058*math.sin(t*4.8)-(0 if top else hem),.19*math.sin(t*5.6)*t)
        s.face('banner',[edge(u,False),edge(v,False),edge(v,True),edge(u,True)],[(u,1),(v,1),(v,0),(u,0)])
    s.place()


def court_lamp(s,x,z):
    s.place((x,0,z))
    s.lathe('darkgold',0,0,[(0,.24),(.07,.25),(.11,.15),(.24,.115),(.30,.15),(.39,.064),(.82,.047),(.92,.13),(1.01,.075),(1.14,.065)],18)
    s.lathe('gold',0,0,[(1.12,.06),(1.17,.19),(1.21,.23),(1.25,.23),(1.26,.176),(1.205,.07)],22)
    s.lathe('gold',0,0,[(1.205,.032),(1.29,.052),(1.41,.005)],13)
    s.place()


def palais():
    s=Set();s.zone='MarbleCourt'
    s.ground('marble',-17,-19,17,19,-.012,(14,16))
    s.ground('inlay',-2.25,-1.9,2.25,2.6,-.006)
    for x in [-6.6,-6.47,6.47,6.6]:s.ground('darkgold',x,-15,x+.055,15,-.007)
    for z in [-7.7,7.7]:s.ground('carving',-6.45,z,6.45,z+.32,-.005,(8,1))
    for n,at,angle,bays in [('North',(0,0,-8.6),0,5),('South',(0,0,10.3),math.pi,5),
                             ('East',(9.,0,.85),-math.pi/2,5),('West',(-9.,0,.85),math.pi/2,5)]:
        s.zone=n+'Arcade';gallery(s,at,angle,bays)
    s.zone='GardenPavilions'
    for x,z in [(-12,-12),(12,-12),(-12,13),(12,13),(-17,-5),(16,3)]:kiosk(s,x,z)
    s.zone='RaisedDais';s.place((0,0,-5.8));s.block((0,.225,0),(5.40,.45,2.12))
    for i in range(3):s.box('stone',(0,.075+i*.14,0),(5.4-i*.36,.15,2.12-i*.23))
    s.box('carving',(0,.46,-.30),(1.55,.11,.83))
    s.box('crimson',(0,.58,-.30),(1.42,.16,.73))
    s.box('carving',(0,.97,-.71),(1.55,.94,.16))
    for sign in [-1,1]:
        s.lathe('gold',sign*.76,-.67,[(.43,.11),(1.44,.08),(1.53,.13),(1.70,.001)],16)
    s.place();s.zone='GardenTrees'
    for x,z,k in [(-13,-4,1.6),(14,-8,1.65),(-13,6,1.75),(13,10,1.45),(3,15,1.55),(-6,-15,1.65)]:tree(s,x,z,k)
    s.zone='CourtFlowerPots'
    for x in (-7.25,7.25):
        for z in (-6.8,-2.2,3.1,7.6):flower_urn(s,x,z,rng.uniform(.82,1.03))
    for x in (-3.18,3.18): flower_urn(s,x,-5.45,.94)
    s.zone='RoyalResidence'
    for c,a,w in [((-9,0,-16),.22,5.4),((10,0,-15),-.19,4.5),((19,0,1),-.95,4.0),((-18,0,9),.79,4.65)]:
        city_pavilion(s,c,a,w)
    s.zone='StateStandards'
    for x,z,y,angle in [(-9,-16,7.14,.5),(10,-15,7.03,-.4),(-8.9,4.3,4.91,.6),(9,-4.5,4.91,-.30)]:
        pennant(s,x,z,y,1.48,angle)
    s.zone='FestivalLights'
    for x in (-2.50,2.50):court_lamp(s,x,-4.62)
    skyline(s);s.save('janakas-courtyard')
    bake(s, ART / 'courtyard-light.webp')


def riverroad():
    s=Set();s.zone='Riverbank'
    shoreline=lambda z:-4.88+.48*math.sin(z*.29)+.18*math.cos(z*.74)
    opposite=lambda z:-18.2+.83*math.sin(z*.20+.40)
    s.ground('turf',5.9,-34,29,26,-.09,(9,22))
    s.ground('turf',-40,-34,-18.7,26,-.10,(8,22))
    for j in range(54):
        z=-33.+j*1.1;zz=z+1.1
        l, ll=shoreline(z),shoreline(zz)
        bank,bb=opposite(z),opposite(zz)
        def path_uv(x,d):return ((x+5.8)/12.2,(d+14.2)/29.1)
        quad=[(ll,-.017,zz),(6.4,-.017,zz),(6.4,-.017,z),(l,-.017,z)]
        s.face('path',quad,[path_uv(x,d) for x,_,d in quad])
        s.face('earth',[(ll-.92,-.244,zz),(ll,-.017,zz),(l,-.017,z),(l-.92,-.244,z)],
               [(0,zz*.53),(.5,zz*.53),(.5,z*.53),(0,z*.53)],.87)
        s.face('turf',[(-20,-.09,zz),(bb,-.08,zz),(bank,-.08,z),(-20,-.09,z)],[(0,zz*.33),(1,zz*.33),(1,z*.33),(0,z*.33)])
        s.face('earth',[(bb,-.08,zz),(bb+.97,-.29,zz),(bank+.97,-.29,z),(bank,-.08,z)],[(0,zz*.33),(.48,zz*.33),(.48,z*.33),(0,z*.33)],.84)
        s.zone='River'
        s.face('water',[(bb+.35,-.202,zz),(ll-.37,-.202,zz),(l-.37,-.202,z),(bank+.35,-.202,z)])
        s.zone='Riverbank'
    s.zone='RiverGarden'
    for i in range(220):
        z=rng.uniform(-15,17); side=rng.choice([-1,1])
        edge=2.9+.59*math.sin(z*.38)
        x=side*rng.uniform(edge,5.2 if side==-1 else 10.0)
        kind=3 if x< -4.55 else rng.choices([0,1,2],weights=[4,5,1])[0]
        plant(s,x,z,-.04,rng.uniform(.15,.54)*(1.36 if kind==3 else 1),kind)
    s.zone='RiverStones'
    for i in range(74):
        z=rng.uniform(-18,16);x=-5.02+.56*math.sin(z*.32)+rng.uniform(-.42,.52)
        scale=rng.uniform(.11,.58)
        boulder(s,x,z,(scale,scale*rng.uniform(.63,1.04),scale*rng.uniform(.66,1.35)), -.16 if x<shoreline(z) else -.07)
    for i in range(24):
        x=rng.choice([-1,1])*rng.uniform(3.2,5.9);z=rng.uniform(-9,14);scale=rng.uniform(.12,.46)
        boulder(s,x,z,(scale,scale*.69,scale*1.26))
    s.zone='RiverGate';gallery(s,(0,0,-9.),0,3,3.25)
    for x in [-6.25,6.25]:kiosk(s,x,-9.2,2.7)
    for side in [-1,1]:
        s.place((side*8.6,0,-9.));s.block((0,1.12,0),(4.8,2.32,.63));s.box('stone',(0,1.1,0),(4.8,2.2,.63));s.box('carving',(0,2.21,0),(4.94,.26,.81),(3,1))
        for bay in range(3):
            x=(bay-1)*1.47
            s.box('darkgold',(x,1.05,.324),(1.28,1.54,.055))
            s.box('relief',(x,1.07,.37),(1.15,1.37,.09))
            s.box('ivory',(x,.32,.41),(1.34,.075,.17))
            for post in (-.69,.69):
                s.lathe('stone',x+post,.36,[(0,.13),(.16,.16),(.28,.105),(1.86,.093),(1.98,.145),(2.11,.13)],12)
        for merlon in range(9):
            x=(merlon-4)*.51
            s.lathe('ivory',x,0,[(2.34,.147),(2.44,.152),(2.53,.122),(2.62,.018)],9)
    s.place()
    for i,(x,z,k) in enumerate([(-3.9,6.9,1.18),(5.9,4.2,1.56),(5.4,-3.1,1.42),(-4.4,-5.6,1.28),(6.8,12.9,1.66),
                               (-13,-12,1.44),(11,-12,1.60),(-6,16,1.75),(15,0,1.55),(14,10,1.42)]):
        s.zone='MangoGrove'+str(i//3);tree(s,x,z,k)
    s.zone='FarRiverGarden'
    for k in range(6):
        z=-21+k*7.3
        tree(s,opposite(z)-rng.uniform(.8,3.2),z,rng.uniform(1.08,1.72))
    for k in range(48):
        z=rng.uniform(-22,19)
        plant(s,opposite(z)+rng.uniform(-.6,.1),z,-.09,rng.uniform(.29,.66),3 if k%3 else 1)
    s.zone='GateMarkers'
    for z in [-7.3,-4.2,-1.1,2.,5.1,8.2]:
        s.place((-3.45,0,z));s.lathe('stone',0,0,[(0,.21),(.13,.24),(.20,.15),(.47,.13),(.52,.19),(.64,.001)],12)
    s.place();s.zone='PalaceBeyondTheGate'
    for c,a,w in [((-7.6,0,-14.5),.14,4.3),((7.2,0,-15),-.20,5.1),((-15,0,-21),.30,4.),((14,0,-20),-.3,4.3)]:city_pavilion(s,c,a,w)
    s.zone='WelcomeStandards'
    for x,z,y in [(-7.6,-14.5,7.05),(7.2,-15,7.05),(-4.87,-9.,4.97),(4.87,-9.,4.97)]:pennant(s,x,z,y,1.40,.5)
    for x in (-2.28,2.30): court_lamp(s,x,-8.45)
    skyline(s);s.save('river-gate')
    bake(s, ART / 'road-light.webp')


def wedding_pavilion():
    s=Set();s.zone='SacredFireCourt'
    s.ground('inlay',-2.12,-2.42,2.12,1.82,.007)
    s.place((0,0,-1.25))
    for y,w in [(.08,1.08),(.22,.92),(.30,.82)]:
        s.box('carving',(0,y,0),(w,.14,w))
    s.box('darkgold',(0,.386,0),(.69,.06,.69))
    for i in range(4):
        x=(i-1.5)*.102
        s.limb('bark',np.array([x,.41,-.23]),np.array([x+.05,.46,.23]),.052,.042,9)
    s.place();s.zone='EmbroideredCanopy'
    for x in [-2.52,2.52]:
        for z in [-2.65,2.05]:
            s.block((x,1.80,z),(.23,3.6,.23))
            s.lathe('gold',x,z,[(0,.20),(.10,.22),(.20,.12),(.35,.09),(3.21,.075),(3.37,.16),(3.57,.08),(3.77,.001)],16)
    s.box('crimson',(0,3.52,-.30),(5.25,.09,4.90))
    for center,yaw,width in [((0,0,2.05),0,5.04),((0,0,-2.65),math.pi,5.04),((-2.52,0,-.30),-math.pi/2,4.70),((2.52,0,-.30),math.pi/2,4.70)]:
        s.place(center,yaw)
        for i in range(40):
            x=-width/2+width*i/40;xx=x+width/40
            def hem(v):return 3.35-.31*abs(math.sin((v/width+.5)*math.pi*4))
            s.face('carving',[(x,hem(x),.02),(xx,hem(xx),.02),(xx,3.52,.02),(x,3.52,.02)],[(i/12,1),((i+1)/12,1),((i+1)/12,0),(i/12,0)])
            y=hem(x)-.06
            s.lathe('petal' if i%5 else 'creamflower',x,.025,[(y-.06,.022),(y-.025,.068),(y+.035,.065),(y+.065,.020)],6)
    s.place();s.save('wedding-pavilion')


if __name__ == '__main__':
    palais()
    riverroad()
    wedding_pavilion()
