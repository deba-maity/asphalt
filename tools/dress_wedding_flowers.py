"""Lay the Mithila flower strings on the dressed shoulders and skin every flower to its resting surface."""
from copy import deepcopy
import numpy as np
from compile_performance_assets import ROOT,Source,Builder
from register_chapter_shoulders import cKDTree
from seat_chapter_cloth import Skin
from finish_chapter_travel_kit import interpolate_weights,unit
from bake_ramayana_court_fit import compact_body

def surface(s):
    # Include the shoulder cloth. Nearest bare skin is underneath several layers at this point.
    sheet=Skin.__new__(Skin)
    pos=[];nrm=[];bones=[];weight=[];tri=[];offset=0
    for pr in s.doc["meshes"][0]["primitives"]:
        if s.doc["materials"][pr["material"]]["name"] not in ["Skin","Choli","Drape","Indigo","WovenBorder","WovenGold"]:continue
        a=pr["attributes"];v=s.array(a["POSITION"]);f=s.array(pr["indices"]).reshape(-1,3)
        centers=v[f].mean(1);mask=(abs(centers[:,0])<.23)&(centers[:,1]>1.17)&(centers[:,1]<1.644)
        if not mask.any():continue
        tri.extend(f[mask]+offset);offset+=len(v)
        pos.extend(v);nrm.extend(s.array(a["NORMAL"]));bones.extend(s.array(a["JOINTS_0"]));weight.extend(s.array(a["WEIGHTS_0"]))
    sheet.p=np.array(pos);sheet.n=np.array(nrm);sheet.j=np.array(bones);sheet.w=np.array(weight)
    sheet.tri=np.array(tri);sheet.tree=cKDTree(sheet.p[sheet.tri].mean(1))
    return sheet

def locate(sheet,t):
    side=np.sin(t);front=np.cos(t)
    query=np.array([.106*side,1.523-.279*max(front,0.)**1.9+.012*max(-front,0.),.134*max(front,0.)+.084*min(front,0.)])
    normal=unit(np.array([.40*side,.12+.91*abs(side)**4,front]))
    tri=sheet.tri;f=sheet.p[tri]
    origin=query+normal*.155;direction=-normal
    ab=f[:,1]-f[:,0];ac=f[:,2]-f[:,0]
    h=np.cross(direction,ac);det=(ab*h).sum(1);valid=abs(det)>1.e-9
    inv=1/np.where(valid,det,1.)
    d=origin-f[:,0];v=(d*h).sum(1)*inv;cross=np.cross(d,ab)
    w=cross@direction*inv;dist=(ac*cross).sum(1)*inv
    good=valid&(v>=0)&(w>=0)&(v+w<=1)&(dist>.0)&(dist<.28)
    if not good.any():
        near,n,_,_=sheet.nearest(query[None,:]);return near[0]+n[0]*.009
    i=np.argmin(np.where(good,dist,np.inf))
    norm=unit((sheet.n[tri[i]]*np.array([1-v[i]-w[i],v[i],w[i]])[:,None]).sum(0))
    if norm@normal<0:norm=-norm
    return origin+direction*dist[i]+norm*.009

def build(id):
    path=ROOT/"ramayana/actors"/(id+"-wedding.glb");s=Source(path)
    if s.doc["asset"].get("extras",{}).get("mithilaFlowers"):return
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0]);sheet=surface(s)
    pr=next(pr for pr in b.doc["meshes"][0]["primitives"] if b.doc["materials"][pr["material"]]["name"]=="TiedFlowers")
    names=[b.doc["nodes"][k]["name"] for k in b.doc["skins"][0]["joints"]]
    base=np.array([locate(sheet,t) for t in np.linspace(0,2*np.pi,185,endpoint=False)])
    for _ in range(5):base=.5*base+.25*(np.roll(base,-1,axis=0)+np.roll(base,1,axis=0))
    loop=np.vstack([base,base[0]])
    lengths=np.r_[0,np.cumsum(np.linalg.norm(np.diff(loop,axis=0),axis=1))]
    at=np.linspace(0,lengths[-1],74,endpoint=False)
    curve=np.stack([np.interp(at,lengths,loop[:,i]) for i in range(3)],axis=1)
    hit,norm,verts,bary=sheet.nearest(curve)
    centers=hit+norm*.0100
    # Prevent a sharp corner where the projection changes from shoulder to folded silk.
    centers=.57*centers+.215*(np.roll(centers,1,0)+np.roll(centers,-1,0))
    j,ww=interpolate_weights(sheet.j,sheet.w,verts,bary,len(names))
    chain=names.index("GarlandEnd")
    mass=np.zeros((len(centers),len(names)));np.add.at(mass,(np.arange(len(j))[:,None],j),ww)
    free=np.clip((1.408-centers[:,1])/.165,0,.96)*.22
    mass*=1-free[:,None];mass[:,chain]+=free
    j=np.argsort(-mass,axis=1,kind="stable")[:,:4];ww=np.take_along_axis(mass,j,1);ww/=ww.sum(1,keepdims=True)
    pos=[];ns=[];colors=[];faces=[];bind=[]
    tangent=unit(np.roll(centers,-1,0)-np.roll(centers,1,0))
    across=unit(np.cross(tangent,norm));out=unit(np.cross(across,tangent))
    def patch(points,ids,shades,attachment,normal):
        off=len(pos);points=np.array(points);ids=np.array(ids)
        generated=np.zeros_like(points)
        for tri in ids:
            a,r,s=points[tri];face=np.cross(r-a,s-a)
            if face@normal<0:tri[:]=tri[::-1];face=-face
            generated[tri]+=face
        pos.extend(points);ns.extend(unit(generated));colors.extend(shades);bind.extend(attachment);faces.extend(ids+off)
    for i,c in enumerate(centers):
        v=out[i];x=across[i];y=tangent[i]
        orange=i%14 in (1,2,3,4)
        pigment=np.array([.79,.26,.028]) if orange else np.array([.77,.70,.54])
        radius=.0166 if orange else .0141
        twist=i*2.392
        for tier,count in [(0,6),(1,5)]:
            for petal in range(count):
                a=2*np.pi*petal/count+twist+.54*tier
                radial=x*np.cos(a)+y*np.sin(a);side=-x*np.sin(a)+y*np.cos(a)
                span=radius*(1-.39*tier)*(.93+.08*np.sin(i+petal*1.71))
                root=c+v*(.001+.006*tier);lip=root+radial*span*.68+v*(.0048+.0017*np.sin(i+petal))
                coords=[root,lip-side*span*.35,root+radial*span*.50+v*.0086,lip+side*span*.35,root+radial*span+v*.0041]
                patch(coords,[[0,1,2],[0,2,3],[1,4,2],[2,4,3]],pigment[None,:]*np.array([.51,.77,1.12,.91,1.02])[:,None],[i]*5,v)
        if i%5==0:
            end=c+x*(.022 if i%2 else -.022)-y*.014+v*.002
            patch([c-v*.002,c+(end-c)*.52+y*.006,end,c+(end-c)*.52-y*.006],
                  [[0,1,2],[0,2,3]],np.array([[.075,.14,.043],[.13,.26,.070],[.17,.29,.069],[.08,.20,.041]]),[i]*4,v)
        k=(i+1)%len(centers)
        for q in range(5):
            a=q*2*np.pi/5;d=(q+1)*2*np.pi/5
            ray=lambda ii,angle:(across[ii]*np.cos(angle)+out[ii]*np.sin(angle))*.0032
            points=[c+ray(i,a),centers[k]+ray(k,a),centers[k]+ray(k,d),c+ray(i,d)]
            patch(points,[[0,1,2],[0,2,3]],[[.325,.203,.074]]*4,[i,k,k,i],ray(i,(a+d)/2))
    ids=np.array(bind)
    pr["attributes"]={"POSITION":b.array(pos),"NORMAL":b.array(ns),"COLOR_0":b.array(np.clip(colors,0,1)),"JOINTS_0":b.array(j[ids],"VEC4",5123),"WEIGHTS_0":b.array(ww[ids],"VEC4")}
    pr["indices"]=b.array(np.array(faces).ravel(),"SCALAR",5123)
    b.doc["asset"]["extras"]["mithilaFlowers"]=1
    compact_body(b);b.write(path)
    print(id,len(faces),"flower and cord triangles")

if __name__=="__main__":
    for actor in ("sita","rama"):build(actor)
