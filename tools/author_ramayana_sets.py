"""Batch terrain, architectural details and foreground vegetation into static glTF surfaces."""
from pathlib import Path
import math
import shutil
import random
import numpy as np
from PIL import Image
from compile_performance_assets import Builder, Source, ROOT

OUT = ROOT/"ramayana/sets"
ART = ROOT/"ramayana/art"
TAU = 2*math.pi
rng = random.Random(8974)

class Set:
    def __init__(self):
        self.b=Builder()
        self.b.doc.update(nodes=[],meshes=[],scenes=[{"nodes":[]}],scene=0)
        self.materials={}
        self.group={}
    def material(self,name,color=(1,1,1),texture=None,alpha=False,unlit=False,rough=.9,metallic=0):
        p={"baseColorFactor":[*color,1],"roughnessFactor":rough,"metallicFactor":metallic}
        mat={"name":name,"pbrMetallicRoughness":p,"doubleSided":True}
        if texture:
            tex=len(self.b.doc["images"])
            self.b.doc["images"].append({"uri":texture})
            self.b.doc["textures"].append({"source":tex})
            p["baseColorTexture"]={"index":tex}
        if alpha: mat.update(alphaMode="MASK",alphaCutoff=.46)
        if unlit:
            self.b.doc["extensionsUsed"]=["KHR_materials_unlit"]
            mat["extensions"]={"KHR_materials_unlit":{}}
        self.materials[name]=len(self.b.doc["materials"])
        self.b.doc["materials"].append(mat)
    def surface(self,group,mat):
        return self.group.setdefault(group,{}).setdefault(mat,[[],[],[],[],[]])
    def emit(self,group,mat,v,n,uv,ids,col=None):
        s=self.surface(group,mat)
        start=len(s[0])
        s[0].extend(v);s[1].extend(n);s[2].extend(uv)
        s[3].extend([[1,1,1,1]]*len(v) if col is None else col)
        s[4].extend((np.array(ids)+start).ravel())
    def grid(self,group,mat,xyz,uv=None,col=None,flip=False):
        a=np.array(xyz,dtype=float);h,w=a.shape[:2]
        n=np.cross(np.gradient(a,axis=0),np.gradient(a,axis=1))
        n/=np.maximum(1e-8,np.linalg.norm(n,axis=2,keepdims=True))
        ii=np.arange(w*h).reshape(h,w)[:-1,:-1].flatten()
        tris=np.stack([ii,ii+w,ii+1,ii+1,ii+w,ii+w+1],axis=1)
        if flip: n=-n;tris=tris.reshape(-1,3)[:,::-1]
        if uv is None:
            y,x=np.mgrid[0:h,0:w]
            uv=np.stack([x/(w-1),1-y/(h-1)],axis=2)
        self.emit(group,mat,a.reshape(-1,3),n.reshape(-1,3),np.array(uv).reshape(-1,2),tris,
                  None if col is None else np.array(col).reshape(-1,4))
    def box(self,group,mat,center,size,repeat=None):
        x,y,z=center; a,b,c=np.array(size)*.5
        corners=np.array([[i*a+x,j*b+y,k*c+z] for i,j,k in
            [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]])
        for face in [(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(3,7,6,2),(0,1,5,4)]:
            v=corners[list(face)]
            n=np.cross(v[1]-v[0],v[2]-v[0]);n/=max(1e-9,np.linalg.norm(n))
            uv=[(0,0),(1,0),(1,1),(0,1)]
            if repeat:
                horizontal=np.array([1,0,0]) if abs(n[0])<.5 else np.array([0,0,1])
                vertical=np.array([0,1,0]) if abs(n[1])<.5 else np.array([0,0,1])
                uv=np.c_[(v@horizontal)*repeat[0],(v@vertical)*repeat[1]]
            self.emit(group,mat,v,[n]*4,uv,[0,1,2,0,2,3])
    def lathe(self,group,mat,x,z,profile,steps=24):
        rows=[]
        for y,r in profile:
            rows.append([[x+r*math.sin(theta),y,z+r*math.cos(theta)] for theta in np.linspace(0,TAU,steps+1)])
        self.grid(group,mat,rows,flip=True)
    def save(self,path):
        for name,materials in self.group.items():
            primitives=[]
            for mat,(v,n,uv,c,tri) in materials.items():
                attrs={key:self.b.array(arr,kind) for key,arr,kind in
                       [("POSITION",v,"VEC3"),("NORMAL",n,"VEC3"),("TEXCOORD_0",uv,"VEC2"),("COLOR_0",c,"VEC4")]}
                primitives.append({"attributes":attrs,"indices":self.b.array(tri,"SCALAR",5125 if len(v)>65535 else 5123),
                                   "material":self.materials[mat]})
            i=len(self.b.doc["meshes"])
            self.b.doc["meshes"].append({"name":name,"primitives":primitives})
            self.b.doc["nodes"].append({"name":name,"mesh":i})
            self.b.doc["scenes"][0]["nodes"].append(i)
        self.b.write(OUT/path)

def land(x,z):
    side=np.clip((np.abs(x)-7)/8,0,1)
    return side*(.30+.23*np.sin(z*.39)+.51*np.sin(x*.33+z*.18))

def forest():
    art=Set()
    art.material("ForestFloor",texture="../art/leaf-floor.webp")
    art.material("SalTrees",texture="../art/sal-canopy.webp",alpha=True,unlit=True)
    art.material("Brush",(.36,.42,.13))
    art.material("GoldGrass",(.53,.42,.16))
    art.material("RiverRock",texture="rock.webp")
    art.material("Rill",(.17,.31,.285),rough=.34)
    art.material("Cloudlight",(.60,.64,.46),unlit=True)
    art.material("Wood",(.21,.109,.047))
    z,x=np.mgrid[-76:39:1.0,-40:41:1.0]
    y=land(x,z)
    xyz=np.stack([x,y,z],axis=2)
    # Bake broad canopy occlusion and small sun pools into the terrain mesh.
    shade=np.clip(.71+.19*np.sin(x*.27+z*.21)+.11*np.cos(x*.78-z*.41)+.12*np.sin(x*.85+z*.65),.35,1.)
    path=np.exp(-((x-np.sin(z*.19)*2.5)/3.4)**2)
    col=np.stack([shade*(.91+.15*path),shade*(.87+.11*path),shade*.79,np.ones_like(x)],axis=2)
    art.grid("Earth","ForestFloor",xyz,np.stack([x/3.7,z/3.7],axis=2),col)
    # Camera-facing mid-distance trees bake all leaves into one alpha-test surface.
    trees=[]
    for z0 in np.arange(-74,32,5.8):
        for sign in (-1,1):
            trees.append((sign*rng.uniform(18,35),z0+rng.uniform(-3,3),rng.uniform(8.0,15.0)))
    trees += [(rng.uniform(-28,28),rng.uniform(-76,-62),rng.uniform(8,15)) for _ in range(16)]
    for xx,zz,ht in trees:
        yaw=rng.uniform(-.78,.78);dx=math.cos(yaw)*ht*.50;dz=math.sin(yaw)*ht*.50
        yy=float(land(xx,zz))-.12;shade=rng.uniform(.42,.63)
        cc=np.repeat([[[shade*.82,shade*.96,shade*.93,1]]],4,axis=0).reshape(2,2,4)
        art.grid("SalGroveFar","SalTrees",
                 [[[xx-dx,yy,zz-dz],[xx+dx,yy,zz+dz]],[[xx-dx,yy+ht,zz-dz],[xx+dx,yy+ht,zz+dz]]],col=cc)
    rocks=Source(ROOT/"art_reference/assets/court/rock_moss_set_01/shore_rocks.glb")
    for i in range(68):
        xx=rng.choice([-1,1])*rng.uniform(5.4,14);zz=rng.uniform(-57,15)
        if i<16:xx=rng.uniform(-3,4);zz=rng.uniform(-26,-23.7)
        primitive=rocks.doc["meshes"][i%6]["primitives"][0]
        a=primitive["attributes"]
        v=rocks.array(a["POSITION"]);n=rocks.array(a["NORMAL"]);uv=rocks.array(a["TEXCOORD_0"])
        theta=rng.uniform(0,TAU);rot=np.array([[math.cos(theta),0,-math.sin(theta)],[0,1,0],[math.sin(theta),0,math.cos(theta)]])
        sz=rng.uniform(.072,.19) if i<16 else rng.uniform(.32,.87)
        scale=np.array([sz,sz*.65,sz]);pos=(v*scale)@rot
        pos+=np.array([xx,float(land(xx,zz))-.10,zz])
        # A baked cool underside seats each rock against the shaded forest floor.
        bright=np.clip(.48+.40*(n@rot)[:,1]+.09*np.sin(pos[:,0]*3.2),.40,.99)
        tint=np.stack([bright*.79,bright*.88,bright*.79,np.ones_like(bright)],axis=1)
        zone=int((zz+60)//16)
        bank="East" if xx>0 else "West"
        art.emit(f"MossStone{bank}{zone}","RiverRock",pos,n@rot,uv,rocks.array(primitive["indices"]),tint)
    xx=np.linspace(-18,14,101); rows=[]
    for u in (-1.,-.65,-.18,.32,.74,1.):
        rows.append([[v,.016+.0015*math.sin(v*.67+u),-24.92+math.sin(v*.5)*.63+.11*math.sin(v*2.10)+u*(.87+.19*math.cos(.42*v))] for v in xx])
    art.grid("ShallowRun","Rill",rows)
    for i in range(36):
        x0=rng.uniform(-12,11);z0=-24.6+math.sin(x0*.5)*.63
        length=rng.uniform(.05,.31)
        art.grid("RiverLight","Cloudlight",[[[x0,.020,z0],[x0+length,.020,z0+.01]],[[x0,.020,z0+.018],[x0+length,.020,z0+.013]]])
    art.save("godavari.glb")

def court():
    s=Set()
    s.material("Paving",texture="../art/court-floor.webp")
    s.material("Sandstone",(.81,.75,.64),"carved-sandstone.webp")
    s.material("Lotus",(.83,.76,.68),"carved-lotus.webp")
    s.material("Vines",(.81,.75,.68),"carved-vine.webp")
    s.material("Copper",(.83,.72,.61),"carved-bronze.webp",rough=.48,metallic=.33)
    s.material("Indigo",(.59,.66,.78),"../actors/brocade.webp")
    s.material("Cedar",(.205,.092,.045))
    s.material("Marigold",(.83,.357,.048))
    s.material("Braziers",(.99,.72,.26),unlit=True)
    z,x=np.mgrid[-16:15:1.,-18:19:1.]
    shade=np.clip(.63+.26*np.cos((x+z)*.51)+.09*np.sin(z*.98),.39,1)
    c=np.stack([shade,shade*.93,shade*.82,np.ones_like(x)],axis=2)
    s.grid("CourtFloor","Paving",np.stack([x,x*0,z],axis=2),np.stack([x/3.8,z/3.8],axis=2),c)
    for xx in (-6.7,6.7):
        for zz in np.arange(-12,12,4.25):
            base=[(0,.57),(.16,.58),(.22,.50),(.32,.49),(.38,.39),(.51,.37),(.63,.42),(.72,.375),
                  (.82,.32),(1.0,.31),(2.77,.26),(3.1,.30),(3.22,.37),(3.37,.35),(3.51,.46),(3.62,.575)]
            s.lathe("Columns","Sandstone",xx,zz,base,40)
            # Carved cylindrical collars, square backed beam ends and fluted shafts.
            s.lathe("Carving","Lotus",xx,zz,[(.20,.527),(.235,.529),(.39,.424)],40)
            s.lathe("Carving","Vines",xx,zz,[(.74,.38),(.78,.373),(.94,.326)],40)
            s.lathe("Carving","Lotus",xx,zz,[(3.10,.315),(3.24,.39),(3.47,.46)],40)
            rows=[]
            for t in np.linspace(0,1,7):
                ring=[]
                for a in np.linspace(0,TAU,97):
                    r=.308-.046*t+.023*math.sin(12*a)**2*math.sin(math.pi*t)
                    ring.append([xx+r*math.sin(a),1.01+1.76*t,zz+r*math.cos(a)])
                rows.append(ring)
            s.grid("FlutedShaft","Sandstone",rows,flip=True)
            for y,r in [(.54,.40),(.69,.41),(2.94,.31),(3.32,.38)]:
                s.lathe("Rings","Copper",xx,zz,[(y,r),(y+.026,r+.018),(y+.048,r)],32)
            s.box("Lintels","Vines",(xx,3.76,zz),(.82,.36,4.28))
            for h,width in [(3.55,.88),(3.68,1.09),(3.81,1.31)]:
                s.box("Capital","Lotus",(xx,h,zz),(width,.14,width))
            cloth=[]
            for t in np.linspace(0,1,21):
                row=[]
                for u in np.linspace(0,1,25):
                    z=zz-1.68+(u-.5)*1.22
                    x=xx+(.052+.041*t)*math.cos(u*7*math.pi+.42*math.sin(4*t))
                    y=3.54-1.48*t-t*.25*(1.-abs(2*u-1))+.035*math.cos(9*u)*t
                    row.append([x,y,z])
                cloth.append(row)
            s.grid("BrocadeStandards","Indigo",cloth)
            s.grid("WovenBorder","Copper",np.array(cloth)[-3:,:,:]+[np.sign(-xx)*.002,0,0])
    # The eight-wheeled ceremonial chest stands behind the officiant's position.
    s.box("Chest","Cedar",(0,.37,2.28),(2.42,.42,.93))
    for xx in (-.91,-.30,.30,.91):
        for zz in (1.77,2.78):
            # Turned wheel and iron hub, laid on its side at the chest axle.
            angles=np.linspace(0,TAU,27)
            wheel=[]
            for depth,rad in [(-.062,.12),(-.046,.169),(-.028,.186),(.030,.186),(.055,.167),(.064,.118)]:
                wheel.append([[xx+rad*math.cos(a),.191+rad*math.sin(a),zz+depth] for a in angles])
            s.grid("ChariotWheels","Cedar",wheel)
            s.box("WheelAxles","Copper",(xx,.191,zz),(.083,.083,.152))
    s.box("ChestClasp","Copper",(0,.37,1.802),(.23,.21,.025))
    for offset in (-.81,.81):
        s.box("ChestBands","Copper",(offset,.37,1.803),(.095,.42,.025))
    for x0 in (-2.8,2.8):
        for z0 in (-2.6,3.6):
            s.lathe("Lamps","Copper",x0,z0,[(0,.19),(.08,.20),(.13,.065),(.71,.035),(.75,.23),(.82,.29),(.85,.28)],22)
            s.lathe("Wicks","Braziers",x0,z0,[(.83,.07),(.90,.055),(1.02,.014),(1.06,.001)],12)
    for i in range(240):
        theta=rng.uniform(0,TAU);rad=rng.uniform(1.45,5)
        xx=rad*math.cos(theta);zz=rad*math.sin(theta)
        s.emit("Petals","Marigold",[(xx,.012,zz),(xx+.034,.009,zz-.008),(xx+.051,.014,zz+.031)],[(0,1,0)]*3,[(0,0)]*3,[0,2,1])
    s.save("janaka-hall.glb")

if __name__=="__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    with Image.open(ROOT/"art_reference/assets/court/rock_moss_set_01/textures/rock_moss_set_01_diff_1k.jpg") as im:
        im.thumbnail((768,768));im.save(OUT/"rock.webp",quality=87)
    forest()
    court()
