"""Fit Rama's waist layers and sling, and hang his travelling kit from a five-joint suspension."""
from copy import deepcopy
import numpy as np
from PIL import Image
from compile_performance_assets import ROOT,Source,Builder
from seat_chapter_cloth import Skin,components
from bake_ramayana_court_fit import compact_body
from tailor_road_wrappings import WIDTHS

FOLDER=ROOT/"ramayana/actors"
def unit(v):return v/np.maximum(1e-9,np.linalg.norm(v,axis=-1,keepdims=True))

def store(b,pr,data,faces,morph):
    for key,array in data.items():
        typ,ct=WIDTHS[key]
        if key=="COLOR_0":typ="VEC"+str(array.shape[1])
        pr["attributes"][key]=b.array(array,typ,ct)
    pr["indices"]=b.array(faces.ravel(),"SCALAR",5123)
    pr["targets"][0]["POSITION"]=b.array(morph,"VEC3")

def belt_points(p,cloth,tri,source):
    # Intersect a radial ray with the skirt at exactly this height. Transfer the
    # surface's bone weights and draw corrective to keep the layered hems together.
    index=[];bar=[];dest=[]
    for pos in p:
        origin=np.array([0.,pos[1],-.008])
        ray=unit((pos-origin)[[0,2]])
        faces=tri[(cloth[tri,1].min(1)<=pos[1])&(cloth[tri,1].max(1)>=pos[1])]
        hits=[]
        for f in faces:
            v=cloth[f];seg=[];weights=[]
            for j,k in [(0,1),(1,2),(2,0)]:
                dy=v[k,1]-v[j,1]
                if abs(dy)<1e-8:continue
                s=(pos[1]-v[j,1])/dy
                if 0<=s<1:
                    seg.append((v[j]*(1-s)+v[k]*s-origin)[[0,2]])
                    weights.append(np.eye(3)[j]*(1-s)+np.eye(3)[k]*s)
            if len(seg)!=2:continue
            normal=np.array([-ray[1],ray[0]])
            a,b=seg@normal
            if a*b>0 or abs(a-b)<1e-8:continue
            t=a/(a-b);r=((1-t)*seg[0]+t*seg[1])@ray
            if r>0:hits.append((r,f,weights[0]*(1-t)+weights[1]*t))
        if hits:
            r,f,w=max(hits,key=lambda h:h[0])
        else:
            f=tri[np.linalg.norm(cloth[tri].mean(1)-pos,axis=1).argmin()]
            w=np.array([1/3]*3);r=np.linalg.norm((pos-origin)[[0,2]])
        dest.append(origin+np.array([ray[0],0,ray[1]])*(r+source))
        index.append(f);bar.append(w)
    return np.array(dest),np.array(index),np.array(bar)

def interpolate_weights(j,w,ids,bary,n):
    mass=np.zeros((len(ids),n))
    np.add.at(mass,(np.arange(len(ids))[:,None,None],j[ids]),w[ids]*bary[:,:,None])
    best=np.argsort(-mass,axis=1,kind="stable")[:,:4]
    values=np.take_along_axis(mass,best,1)
    return best,values/np.maximum(1e-8,values.sum(1,keepdims=True))

def finish():
    path=FOLDER/"rama.glb";s=Source(path)
    if s.doc["asset"].get("extras",{}).get("suspendedJourneyKit"):return
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0])
    skin=b.doc["skins"][0];nodes=b.doc["nodes"];joint_nodes=skin["joints"]
    names=[nodes[i]["name"] for i in joint_nodes]
    rest=list(np.linalg.inv(s.array(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1)))
    def add_joint(name,parent,point):
        world=np.eye(4);world[:3,3]=point
        local=np.linalg.inv(rest[parent])@world
        nodes[joint_nodes[parent]].setdefault("children",[]).append(len(nodes))
        joint_nodes.append(len(nodes));nodes.append({"name":name,"matrix":local.T.ravel().tolist()})
        rest.append(world);names.append(name)
        return len(rest)-1
    qa=np.array([.166,1.003,-.152]);qb=np.array([-.198,1.54,-.160])
    axis=unit(qb-qa);lat=unit(np.cross(axis,[0,0,1.]));back=np.cross(axis,lat)
    root=add_joint("TravelQuiver",names.index("spine_03"),qb*.72+qa*.28)
    shaft=[];ends=[]
    for k in range(4):
        angle=np.pi*2*k/5
        offset=(lat*np.cos(angle)+back*np.sin(angle))*.041
        point=qb+axis*(.187+.062*np.sin(angle+.3))+offset*1.35
        shaft.append(add_joint("TravelReed"+str(k),root,qb+offset))
        ends.append(point)
    skin["inverseBindMatrices"]=b.array(np.linalg.inv(np.stack(rest)).transpose(0,2,1).reshape(-1,16),"MAT4")
    prims={b.doc["materials"][pr["material"]]["name"]:pr for pr in b.doc["meshes"][0]["primitives"]}
    def load(pr):
        return {k:s.array(a).copy() for k,a in pr["attributes"].items()},s.array(pr["indices"]).reshape(-1,3),s.array(pr["targets"][0]["POSITION"]).copy()
    skirt,skirt_tri,skirt_morph=load(prims["Saffron"])
    painter=Skin(s)
    for mat in ["Indigo","WovenGold","Leather","Fletching"]:
        pr=prims[mat];data,tri,morph=load(pr);v=data["POSITION"];groups=components(v,tri)
        for label in np.unique(groups):
            mask=groups==label;points=v[mask];lo=points.min(0);hi=points.max(0)
            if mat in ["Indigo","WovenGold"] and lo[1]>.94 and hi[1]<1.13 and hi[0]-lo[0]>.31:
                dest,ids,bar=belt_points(points,skirt["POSITION"],skirt_tri,.008 if mat=="Indigo" else .011)
                v[mask]=dest
                j,w=interpolate_weights(skirt["JOINTS_0"],skirt["WEIGHTS_0"],ids,bar,len(names))
                data["JOINTS_0"][mask]=j;data["WEIGHTS_0"][mask]=w
                morph[mask]=(skirt_morph[ids]*bar[:,:,None]).sum(1)
            bag=mat=="WovenGold" and hi[2]<-.057 and lo[2]<-.168 and np.ptp(points[:,1])<.15
            if mat not in ["Fletching","Leather"] and not bag:continue
            bone=root
            if mat=="Fletching" or (mat=="Leather" and lo[1]>1.35):
                tail=points[np.argmax(points[:,1])]
                k=np.argmin(np.linalg.norm(ends-tail,axis=1))
                bone=shaft[k]
                if mat=="Fletching":
                    rel=points-ends[k]
                    height=(rel@axis)[:,None]*axis
                    v[mask]=ends[k]+height+(rel-height)*1.38
            data["JOINTS_0"][mask]=[bone,0,0,0]
            data["WEIGHTS_0"][mask]=[1,0,0,0]
            morph[mask]=0.
        if mat=="Leather":
            # The front band runs over the right shoulder and meets the leather case at both ends.
            line=np.array([[.153,1.027,-.096],[.207,1.066,-.012],[.173,1.112,.094],[.085,1.189,.15],
                           [-.033,1.307,.15],[-.122,1.427,.125],[-.164,1.503,.061],[-.161,1.535,-.009],[-.159,1.492,-.107],[-.175,1.460,-.128]])
            from scipy.interpolate import CubicSpline
            t=np.linspace(0,1,64);path_curve=CubicSpline(np.linspace(0,1,len(line)),line)(t)
            hit,normal,ids,bar=painter.nearest(path_curve)
            tang=unit(np.gradient(hit,axis=0));side=unit(np.cross(normal,tang))
            vertices=[];faces=[]
            for i,point in enumerate(hit):
                for u in [-1.,-.78,.78,1.]:
                    clearance=.013+.006*(1.-abs(u))+.013*np.exp(-((t[i]-.52)/.12)**2)
                    vertices.append(point+normal[i]*clearance+side[i]*u*.024)
                if i:
                    for k in range(3):
                        a=(i-1)*4+k
                        faces.extend([[a,a+1,a+4],[a+1,a+5,a+4]])
            vertices=np.array(vertices);f=np.array(faces)
            n=np.tile(normal[:,None,:],(1,4,1)).reshape(-1,3)
            reverse=(np.cross(vertices[f[:,1]]-vertices[f[:,0]],vertices[f[:,2]]-vertices[f[:,0]])*n[f[:,0]]).sum(1)<0.
            f[reverse]=f[reverse,::-1]
            j,w=interpolate_weights(painter.j,painter.w,ids,bar,len(names))
            pigment=np.ones((len(vertices),data["COLOR_0"].shape[1]))
            pigment[:,:3]=np.tile([[.68,.60,.53],[1.,.96,.83],[1.,.96,.83],[.68,.60,.53]],(len(t),1))
            extra={"POSITION":vertices,"NORMAL":n,"TEXCOORD_0":np.column_stack((np.tile([0.,.11,.88,1.],len(t)),np.repeat(t*4.6,4))),
                   "JOINTS_0":np.repeat(j,4,axis=0),"WEIGHTS_0":np.repeat(w,4,axis=0),"COLOR_0":pigment}
            tri=np.concatenate((tri,f+len(v)));morph=np.vstack((morph,np.zeros_like(vertices)))
            for key in extra:data[key]=np.concatenate((data[key],extra[key]))
        store(b,pr,data,tri,morph)
    feather=b.doc["materials"][prims["Fletching"]["material"]]["pbrMetallicRoughness"]
    feather["baseColorFactor"]=[.94,.88,.77,1.]
    # The dark terminal bands and light barbs stay legible at playing distance.
    y,x=np.mgrid[:128,:256];u=x/255.;v=y/127.
    bar=.22+.64*((v>.20)&(v<.39))+.51*((v>.54)&(v<.69))
    fiber=np.cos(2*np.pi*(u*21+v*17))*.062
    colors=np.array([216,196,148])[None,None,:]-(bar-fiber)[:,:,None]*[119,127,110]
    Image.fromarray(np.uint8(np.clip(colors,0,255))).save(FOLDER/"reed-plumage.webp",quality=93)
    images=b.doc["images"];tex=b.doc["textures"]
    feather["baseColorTexture"]={"index":len(tex)};tex.append({"source":len(images)});images.append({"uri":"reed-plumage.webp"})
    b.doc["asset"]["extras"]["suspendedJourneyKit"]=1
    compact_body(b);b.write(path)
    print("Fitted band, sling and travelling kit",len(names),"joints")

if __name__=="__main__":finish()
