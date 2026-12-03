"""Build Hanuman's independent vanara figure on the action rig with a seven-link tail."""
from copy import deepcopy
import math
from pathlib import Path
import numpy as np
from PIL import Image
from compile_performance_assets import Source,Builder,OUT,ROOT
from fit_ramayana_anatomy import character_surface
from forge_trial_costumes import Part

DEST=ROOT/"ramayana/actors"
TAU=math.tau
TAIL=np.array([[0,.981,-.135],[.03,1.002,-.305],[.067,1.062,-.505],
               [.10,1.176,-.694],[.138,1.349,-.795],[.166,1.531,-.765],
               [.205,1.626,-.652],[.232,1.600,-.537]])
TAIL_NAMES=["Tail%02d"%i for i in range(len(TAIL))]

def generate():
    target=Source(OUT/"rayan.glb")
    rama=Source(DEST/"rama.glb")
    b=Builder()
    b.doc.update(nodes=deepcopy(target.doc["nodes"]),scenes=deepcopy(target.doc["scenes"]),scene=0)
    skin=deepcopy(target.doc["skins"][0])
    for node in b.doc["nodes"]:
        node.pop("mesh",None);node.pop("skin",None)
    names=[target.doc["nodes"][n]["name"] for n in skin["joints"]]
    rest=target.array(target.doc["skins"][0]["inverseBindMatrices"])
    parent=names.index("pelvis");parent_id=skin["joints"][parent]
    transform=np.linalg.inv(rest[parent].reshape(4,4).T);extra=[]
    for i,center in enumerate(TAIL):
        following=transform.copy();following[:3,3]=center
        local=np.linalg.inv(transform)@following
        node_id=len(b.doc["nodes"])
        b.doc["nodes"].append({"name":TAIL_NAMES[i],"translation":local[:3,3].tolist()})
        b.doc["nodes"][parent_id].setdefault("children",[]).append(node_id)
        parent_id=node_id;transform=following
        names.append(TAIL_NAMES[i]);skin["joints"].append(node_id)
        extra.append(np.linalg.inv(following).T.flatten())
    skin["inverseBindMatrices"]=b.array(np.vstack([rest,extra]),"MAT4")
    b.doc["skins"]=[skin]
    mats=[("RussetFur","vanara-body.webp",[.94,.91,.85],.81,0),
          ("CrimsonWrap","../sets/madder-border.webp",[.97,.88,.83],.88,0),
          ("Bronze","../sets/carved-bronze.webp",[.88,.72,.47],.46,.44),
          ("Portrait","vanara-face.webp",[.84,.77,.65],.82,0),
          ("Mane","vanara-fur.webp",[.88,.80,.68],.85,0),
          ("Muzzle",None,[.129,.082,.065],.73,0),
          ("Amber",None,[.33,.134,.040],.32,0),
          ("Pupil",None,[.021,.013,.009],.21,0),
          ("EyeGlint",None,[.78,.71,.47],.35,0)]
    b.doc["images"]=[];b.doc["textures"]=[]
    for label,file,mult,rough,metal in mats:
        m={"baseColorFactor":[*mult,1],"metallicFactor":metal,"roughnessFactor":rough}
        if file:
            i=len(b.doc["textures"]);b.doc["images"].append({"uri":file})
            b.doc["textures"].append({"source":i});m["baseColorTexture"]={"index":i}
        b.doc["materials"].append({"name":label,"doubleSided":True,"pbrMetallicRoughness":m})
    parts=[]
    def emit(v,n,uv,j,w,tris,material):
        a={name:b.array(arr,typ,5123 if name=="JOINTS_0" else 5126) for name,arr,typ in
           [("POSITION",v,"VEC3"),("NORMAL",n,"VEC3"),("TEXCOORD_0",uv,"VEC2"),("JOINTS_0",j,"VEC4"),("WEIGHTS_0",w,"VEC4")]}
        parts.append({"attributes":a,"indices":b.array(np.asarray(tris).ravel(),"SCALAR",5123),"material":material})
    v,n,uv,j,w,tris=character_surface(target,muscle=.78)
    mid=v[tris].mean(1)
    groups=tris[((mid[:,1]<1.59)|(abs(mid[:,0])>.31))&((mid[:,1]>.993)|(mid[:,1]<.402)|(abs(mid[:,0])>.33))]
    ids,order=np.unique(groups.ravel(),return_inverse=True)
    emit(v[ids],n[ids],uv[ids],j[ids],w[ids],order,0)
    costume=rama.doc["meshes"][0]["primitives"][1]
    attrs=costume["attributes"]
    emit(*(rama.array(attrs[key]) for key in ["POSITION","NORMAL","TEXCOORD_0","JOINTS_0","WEIGHTS_0"]),
        rama.array(costume["indices"]),1)
    geometry={key:Part() for key in range(2,9)};bindings={}
    def grid(key,rows,bone="Head",flip=None):
        part=geometry[key];start=len(part.verts)
        part.grid(rows,0,closed=True,outward=flip)
        for i in range(start,len(part.verts)):bindings[key,i]=bone
    def ellipse(key,center,radii,bone="Head"):
        c=np.array(center);rx,ry,rz=radii
        rows=[]
        for q in np.linspace(-1.569,1.569,20):
            rows.append([c+[rx*math.cos(q)*math.sin(a),ry*math.sin(q),rz*math.cos(q)*math.cos(a)] for a in np.linspace(-math.pi,math.pi,39)])
        grid(key,rows,bone)
    def tube(key,points,radii,bone):
        rows=[];pts=np.array(points);x=np.array([1.,0,0])
        for i,point in enumerate(pts):
            d=pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]
            d/=max(1e-7,np.linalg.norm(d))
            if abs(x@d)>.91:x=np.array([0.,1.,0.])
            x-=d*(d@x);x/=max(1e-8,np.linalg.norm(x));z=np.cross(x,d)
            rows.append([point+radii[i]*(x*math.cos(a)+z*math.sin(a)) for a in np.linspace(0,TAU,23)])
        grid(key,rows,bone)
    # Skull, malar planes, brow ridge and projecting premaxilla form one continuous surface.
    sections=np.array([[1.554,.059,.054,.015],[1.59,.085,.104,.020],
        [1.618,.094,.139,.023],[1.655,.100,.155,.021],[1.691,.097,.15,.020],
        [1.725,.102,.109,.019],[1.76,.108,.093,.009],[1.800,.105,.097,-.004],
        [1.838,.094,.091,-.011],[1.877,.064,.058,-.011],[1.891,.013,.014,-.015]])
    rows=[]
    for y in np.linspace(sections[0,0],sections[-1,0],48):
        rx,rz,cz=[np.interp(y,sections[:,0],sections[:,i]) for i in [1,2,3]]
        row=[]
        for a in np.linspace(-math.pi,math.pi,69):
            front=max(0.,math.cos(a))
            sn=math.sin(a)
            cheek=.016*math.exp(-((y-1.69)/.049)**2)*abs(sn)**.67
            muzzle=.020*math.exp(-((y-1.668)/.046)**2)*front**4
            row.append([(rx+cheek)*sn,y,cz+rz*math.cos(a)+muzzle])
        rows.append(row)
    grid(3,rows)
    # Place the photographic eye, nose and muzzle landmarks on the sculpted planes.
    for i,p in enumerate(geometry[3].verts):
        row,column=divmod(i,69)
        a=abs(-math.pi+TAU*column/68)
        u=np.interp(a,[0,.52,1.54,math.pi],[0,.116,.37,.484])
        tx=.5+(-u if column<34 else u)
        ty=np.interp(p[1],[1.554,1.635,1.688,1.752,1.809,1.891],[.963,.720,.588,.442,.253,.058])
        geometry[3].uv[i]=(tx,ty)
    for sign in [-1,1]:
        ellipse(4,[sign*.108,1.744,-.009],[.038,.064,.025])
        ellipse(5,[sign*.128,1.746,.008],[.019,.042,.012])
        ellipse(6,[sign*.054,1.752,.099],[.024,.016,.009])
        ellipse(7,[sign*.053,1.752,.107],[.010,.013,.0045])
        ellipse(8,[sign*.053-.004,1.757,.1105],[.0034,.0034,.0015])
        tube(4,[[sign*.015,1.775,.105],[sign*.050,1.779,.10],[sign*.081,1.769,.084]],[.006,.010,.005],"Head")
        ellipse(5,[sign*.023,1.688,.184],[.011,.007,.005])
        # A series of tapered locks around the cheek overlaps the neck and shoulders.
        for i in range(7):
            a=.78+.17*i
            p=np.array([sign*.097*math.sin(a),1.761-.006*i,.089*math.cos(a)])
            tube(4,[p,p+[sign*.029,-.048,-.007],p+[sign*(.038+.005*math.sin(i)),-.111,-.020]],
                 [.021,.024,.0015],"Head")
    tube(5,[[-.048,1.643,.151],[-.025,1.637,.172],[0,1.635,.177],[.025,1.637,.172],[.048,1.643,.151]],
         [.003,.004,.004,.004,.003],"Head")
    # A narrow ancient diadem leaves the forehead and tilak visible.
    band=[]
    for y,r in [(1.809,1.),(1.813,1.035),(1.829,1.),(1.835,.97)]:
        band.append([[.105*r*math.sin(a),y+.003*math.cos(a),-.010+.103*r*math.cos(a)] for a in np.linspace(0,TAU,57)])
    grid(2,band)
    for sign in [-1,1]:
        for cx,r,width,bone in [(.328,.072,.026,"upperarm"),(.654,.047,.035,"lowerarm")]:
            rr=[]
            for t in [0,.15,.85,1.]:
                rr.append([[sign*(cx+t*width),1.445+r*math.sin(a),-.010+r*math.cos(a)] for a in np.linspace(0,TAU,33)])
            grid(2,rr,bone+("_l" if sign==1 else "_r"))
    def tail_weights(point):
        nearest=int(np.argmin(np.linalg.norm(TAIL-point,axis=1)))
        return TAIL_NAMES[nearest]
    dense=[];radii=[]
    for k in range((len(TAIL)-1)*5+1):
        t=k/5;i=min(len(TAIL)-2,int(t));f=t-i
        p0=TAIL[max(0,i-1)];p1=TAIL[i];p2=TAIL[i+1];p3=TAIL[min(len(TAIL)-1,i+2)]
        dense.append(.5*((2*p1)+(-p0+p2)*f+(2*p0-5*p1+4*p2-p3)*f*f+(-p0+3*p1-3*p2+p3)*f**3))
        radii.append(.046-.023*t/(len(TAIL)-1))
    tube(4,dense,radii,tail_weights)
    for key,part in geometry.items():
        if not part.verts:continue
        ji=[];we=[]
        for i,p in enumerate(part.verts):
            bind=bindings[key,i]
            if callable(bind):
                ds=np.linalg.norm(TAIL-p,axis=1)
                ids=np.argsort(ds)[:2]
                mix=1./np.maximum(.001,ds[ids])**2;mix/=mix.sum()
                ji.append([names.index(TAIL_NAMES[ii]) for ii in ids]+[0,0]);we.append([*mix,0,0])
            else:ji.append([names.index(bind),0,0,0]);we.append([1,0,0,0])
        emit(part.verts,part.normals,part.uv,ji,we,part.indices,key)
    b.doc["meshes"]=[{"name":"Hanuman","primitives":parts}]
    old=next(i for i,x in enumerate(target.doc["nodes"]) if x.get("mesh")==0)
    b.doc["nodes"][old].update(name="Hanuman",mesh=0,skin=0)
    b.write(DEST/"hanuman.glb")

if __name__=="__main__":generate()
