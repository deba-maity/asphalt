"""Cut the three Rama costumes at the waist and sew one continuous woven overfold around the hips."""
from copy import deepcopy
import numpy as np
from PIL import Image
from compile_performance_assets import ROOT,Source,Builder
from seat_chapter_cloth import components
from bake_ramayana_court_fit import compact_body
from finish_chapter_travel_kit import interpolate_weights,unit
from tailor_road_wrappings import WIDTHS

FOLDER=ROOT/"ramayana/actors"

def finish_skirt(src,builder,pr,tri,bone_count):
    data={k:list(src.array(i)) for k,i in pr["attributes"].items()}
    targets=[{k:list(src.array(i)) for k,i in target.items()} for target in pr.get("targets",[])]
    points=np.asarray(data["POSITION"])
    angle=np.arctan2(points[:,0],points[:,2]+.008)
    # Decimated skirt triangles can span over ten centimetres. Cut the edges
    # themselves so no hidden corner can project through the woven band in a lunge.
    signed=points[:,1]-(.974+.007*np.sin(angle-.57)+.003*np.sin(2*angle+.8))
    cuts={};faces=[]
    def crossing(i,j):
        key=tuple(sorted((i,j)))
        if key in cuts:return cuts[key]
        t=signed[i]/(signed[i]-signed[j]);index=len(data["POSITION"]);cuts[key]=index
        skin=np.zeros(bone_count)
        for vertex,factor in [(i,1-t),(j,t)]:
            np.add.at(skin,data["JOINTS_0"][vertex],data["WEIGHTS_0"][vertex]*factor)
        joints=np.argsort(-skin,kind="stable")[:4]
        for name,rows in data.items():
            if name=="JOINTS_0":value=joints
            elif name=="WEIGHTS_0":value=skin[joints]/skin[joints].sum()
            else:value=rows[i]*(1-t)+rows[j]*t
            rows.append(value)
        for target in targets:
            for rows in target.values():rows.append(rows[i]*(1-t)+rows[j]*t)
        return index
    for source in tri:
        ring=[]
        for i,j in zip(source,np.roll(source,-1)):
            if signed[i]<=0:ring.append(i)
            if (signed[i]<0)!=(signed[j]<0):ring.append(crossing(i,j))
        for k in range(1,len(ring)-1):faces.extend([ring[0],ring[k],ring[k+1]])
    used,indices=np.unique(faces,return_inverse=True)
    for name,rows in data.items():
        values=np.asarray(rows)[used]
        if name=="POSITION":
            a=np.arctan2(values[:,0],values[:,2]+.008)
            distance=values[:,1]-(.938+.007*np.sin(a-.57)+.003*np.sin(2*a+.8))
            tuck=.021*np.clip(distance/.036,0,1)**2
            values[:,0]-=tuck*np.sin(a);values[:,2]-=tuck*np.cos(a)
        typ,ct=WIDTHS[name]
        if name=="COLOR_0":typ="VEC"+str(values.shape[1])
        pr["attributes"][name]=builder.array(values,typ,ct)
    for target,values in zip(pr.get("targets",[]),targets):
        for name,rows in values.items():target[name]=builder.array(np.asarray(rows)[used])
    pr["indices"]=builder.array(indices,"SCALAR",5123)

def brocade(file,colors):
    h,w=160,1024
    y,x=np.indices((h,w));u=x/w;v=y/(h-1)
    a,b,c=np.array(colors,float)
    grain=np.asarray(Image.open(FOLDER/"brocade.webp").convert("L").resize((w,h)),float)
    warp=1.+(grain-np.median(grain))*.0018+.040*np.cos(2*np.pi*(v*77.+np.sin(u*64)*.10))
    ribbon=((v<.070)|(v>.925)|((v>.11)&(v<.135))|((v>.865)&(v<.890)))
    loop=np.abs(np.sin(u*np.pi*30))**1.26
    lattice=np.minimum(abs(v-(.30+.40*loop)),abs(v-(.70-.40*loop)))<.015
    bead=((np.cos(u*np.pi*60)>.47)&(abs(v-.50)<.027))
    rgb=np.where(ribbon[:,:,None],b,np.where((lattice|bead)[:,:,None],c,a))*warp[:,:,None]
    Image.fromarray(np.uint8(np.clip(rgb,0,255))).save(FOLDER/file,quality=95,method=6)

def fit(id,tex):
    dest=FOLDER/(id+".glb");s=Source(dest)
    if s.doc["asset"].get("extras",{}).get("joinedWaist"):return
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0])
    prims=b.doc["meshes"][0]["primitives"];n=len(b.doc["skins"][0]["joints"])
    by={b.doc["materials"][p["material"]]["name"]:p for p in prims}
    traveller=id=="lakshmana"
    skirt=by["Drape" if traveller else "Saffron"];a=skirt["attributes"]
    pts=s.array(a["POSITION"]);faces=s.array(skirt["indices"]).reshape(-1,3)
    joints=s.array(a["JOINTS_0"]);weights=s.array(a["WEIGHTS_0"])
    label=components(pts,faces);loose=abs(pts[:,0])>.001
    for k in np.unique(label):
        piece=pts[label==k];loose[label==k]=piece[:,1].min()<.6
    if traveller:
        skin=by["Skin"];body=skin["attributes"]
        upper=s.array(body["POSITION"]);body_faces=s.array(skin["indices"]).reshape(-1,3)
        faces=np.concatenate((faces[loose[faces[:,0]]],len(pts)+body_faces))
        loose=np.concatenate((np.ones(len(pts),bool),np.zeros(len(upper),bool)))
        pts=np.concatenate((pts,upper))
        joints=np.concatenate((joints,s.array(body["JOINTS_0"])))
        weights=np.concatenate((weights,s.array(body["WEIGHTS_0"])))
    def radial(t,middle):
        a=pts[t[:,0]];ab=pts[t[:,1]]-a;ac=pts[t[:,2]]-a
        origin=np.array([0.,middle[1],-.008]);direction=np.array([np.sin(middle[0]),0.,np.cos(middle[0])])
        h=np.cross(direction,ac);det=(ab*h).sum(1);ok=abs(det)>1.e-9;inv=1/np.where(ok,det,1)
        d=origin-a;v=(d*h).sum(1)*inv;q=np.cross(d,ab);w=q@direction*inv;r=(ac*q).sum(1)*inv
        good=ok&(v>=0)&(w>=0)&(v+w<=1)&(r>0)
        if not good.any():return None
        i=np.argmax(np.where(good,r,-1.))
        return r[i],t[i],np.array([1.-v[i]-w[i],v[i],w[i]])
    bands=[];rows=12;cols=64
    for row in range(rows):
        f=row/(rows-1)
        ring=[]
        for col in range(cols):
            ang=2*np.pi*col/cols
            y=.957+.145*f+.007*np.sin(ang-.57)+.003*np.sin(2*ang+.8)
            band=faces[(pts[faces,1].min(1)<=y)&(pts[faces,1].max(1)>=y)]
            all_hit=radial(band,(ang,y))
            cloth_hit=radial(band[~loose[band[:,0]]],(ang,y))
            if all_hit is None:
                # The slanted uppermost edge uses the final complete cross section.
                y2=np.clip(y,.971,1.085)
                band=faces[(pts[faces,1].min(1)<=y2)&(pts[faces,1].max(1)>=y2)]
                all_hit=radial(band,(ang,y2));cloth_hit=radial(band[~loose[band[:,0]]],(ang,y2))
            if cloth_hit is None:cloth_hit=all_hit
            if all_hit is None:raise ValueError((id,y,col))
            blend=np.clip((f-.17)/.56,0.,1.);blend=blend**2*(3.-2*blend)
            r=(1.-blend)*all_hit[0]+blend*cloth_hit[0]+.007+.0035*np.cos(5*np.pi*f+.22*np.sin(3*ang))
            ring.append((r,y,all_hit if f<.44 else cloth_hit))
        bands.append(ring)
    # Average the overfold in azimuth so the two leg seams underneath leave a curved silhouette.
    rad=np.array([[item[0] for item in row] for row in bands])
    for _ in range(3):rad=.54*rad+.23*(np.roll(rad,-1,1)+np.roll(rad,1,1))
    v=[];uv=[];f=[];ids=[];bar=[]
    for row,ring in enumerate(bands):
        for col in range(cols+1):
            k=col%cols;ang=2*np.pi*k/cols
            _,y,hit=ring[k];r=rad[row,k]
            v.append([np.sin(ang)*r,y,-.008+np.cos(ang)*r]);uv.append([col/cols,row/(rows-1)])
            ids.append(hit[1]);bar.append(hit[2])
            if row and col:
                i=row*(cols+1)+col;f.extend([[i-cols-2,i-cols-1,i-1],[i-1,i-cols-1,i]])
    v=np.array(v);f=np.array(f);ids=np.array(ids);bar=np.array(bar)
    norm=np.zeros_like(v)
    for i in range(3):np.add.at(norm,f[:,i],np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]))
    for row in range(rows):
        start=row*(cols+1);norm[start]=norm[start+cols]=norm[start]+norm[start+cols]
    j,ww=interpolate_weights(joints,weights,ids,bar,n)
    attr={"POSITION":b.array(v),"NORMAL":b.array(unit(norm)),"TEXCOORD_0":b.array(uv,"VEC2"),"JOINTS_0":b.array(j,"VEC4",5123),"WEIGHTS_0":b.array(ww,"VEC4")}
    mat=len(b.doc["materials"]);idx=len(b.doc["textures"])
    b.doc["textures"].append({"source":len(b.doc["images"])});b.doc["images"].append({"uri":tex})
    b.doc["materials"].append({"name":"JourneyBrocade","doubleSided":True,"pbrMetallicRoughness":{"baseColorTexture":{"index":idx},"roughnessFactor":.76}})
    pr={"attributes":attr,"material":mat,"indices":b.array(f.ravel(),"SCALAR",5123)}
    if skirt.get("targets"):
        d=s.array(skirt["targets"][0]["POSITION"])
        pr["targets"]=[{"POSITION":b.array((d[ids]*bar[:,:,None]).sum(1))}]
    prims.append(pr)
    for material in (["Drape","WovenBorder"] if traveller else ["Saffron","Indigo","WovenGold"]):
        pr=by[material];a=pr["attributes"];p=s.array(a["POSITION"]);t=s.array(pr["indices"]).reshape(-1,3)
        groups=components(p,t);keep=np.ones(len(t),bool)
        for k in np.unique(groups):
            q=p[groups==k];lo=q.min(0);hi=q.max(0)
            if lo[1]>(.91 if traveller else .94) and hi[1]<1.14 and np.ptp(q[:,0])>.30:keep[groups[t[:,0]]==k]=False
        if material=="Drape":
            low=np.zeros(len(t),bool)
            for k in np.unique(groups):
                if p[groups==k,1].min()<.6:low[groups[t[:,0]]==k]=True
            cut=deepcopy(pr)
            finish_skirt(s,b,cut,t[keep&low],n)
            prims.append(cut)
            keep&=~low
        if material=="Saffron":
            finish_skirt(s,b,pr,t[keep],n)
            continue
        used,ind=np.unique(t[keep].ravel(),return_inverse=True)
        for key,aidx in list(a.items()):
            val=s.array(aidx)[used];typ,ct=WIDTHS[key];a[key]=b.array(val,"VEC"+str(val.shape[1]) if key=="COLOR_0" else typ,ct)
        pr["indices"]=b.array(ind,"SCALAR",5123)
        for target in pr.get("targets",[]):
            for key,old in list(target.items()):target[key]=b.array(s.array(old)[used])
    b.doc["asset"]["extras"]["joinedWaist"]=1
    compact_body(b);b.write(dest)

if __name__=="__main__":
    palettes={"river":([32,91,133],[205,157,74],[143,162,143]),"mithila":([140,65,43],[210,170,82],[186,128,71]),
              "silk":([143,63,49],[210,175,101],[216,156,87])}
    for id,name in [("rama","river"),("rama-court","mithila"),("rama-wedding","silk")]:
        tex="threaded-waist-"+name+".webp";brocade(tex,palettes[name]);fit(id,tex)
    tex="threaded-waist-sal.webp"
    brocade(tex,([48,88,63],[184,142,78],[154,151,99]))
    fit("lakshmana",tex)
