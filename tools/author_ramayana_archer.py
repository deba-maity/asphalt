"""Fit an original woodland archer to the shared motion rig, entirely offline."""
from copy import deepcopy
from pathlib import Path
import math
import shutil

import numpy as np
from PIL import Image
from compile_performance_assets import Builder, Source, ROOT, CACHE, OUT
from forge_trial_costumes import Part
from fit_ramayana_anatomy import character_surface, skin_maps

DEST = ROOT / "ramayana" / "actors"
TAU = math.tau

def mix_row(a,b,t):
    return a*(1-t)+b*t

def authored_body():
    target = Source(OUT / "rayan.glb")
    build = Builder()
    build.doc.update(nodes=deepcopy(target.doc["nodes"]), scenes=deepcopy(target.doc["scenes"]), scene=0, meshes=[])
    skin = deepcopy(target.doc["skins"][0])
    inverse = target.array(skin["inverseBindMatrices"])
    skin["inverseBindMatrices"] = build.array(inverse, "MAT4")
    build.doc["skins"] = [skin]
    # Reuse the existing rig hierarchy exactly. Its two former mesh nodes become empty sockets.
    for node in build.doc["nodes"]:
        node.pop("mesh", None)
        node.pop("skin", None)
    names = [target.doc["nodes"][i]["name"] for i in skin["joints"]]
    v,n,skin_uv,joints,wt,faces=character_surface(target)
    # The higher-detail Rocketbox portrait seats inside the original neck opening.
    face_centres = v[faces].mean(1)
    head_mass=np.sum(np.where(joints==names.index("Head"),wt,0),axis=1)
    keep = (face_centres[:,1]<1.61) & (head_mass[faces].mean(1)<.32)
    # The portrait supplies the jaw and throat. Its neck socket meets this edge
    # inside the collar to avoid a second lower face appearing on head turns.
    side_limb=np.array([n.startswith(("upperarm","lowerarm","hand","thumb","middle","pinky","index","ring")) for n in names])
    torso_mask=(wt*side_limb[joints]).sum(1)<.18
    # Concealed upper legs and the base character's undergarment never intersect the new dhoti.
    keep &= (face_centres[:,1]>.995) | (face_centres[:,1]<.40) | (np.abs(face_centres[:,0])>.34)
    ids, idx = np.unique(faces[keep].ravel(), return_inverse=True)
    DEST.mkdir(parents=True, exist_ok=True)
    skin_maps(DEST)
    build.doc["images"] = [{"uri":"skin.webp"},{"uri":"skin-normal.webp"}]
    build.doc["textures"] = [{"source":0},{"source":1}]
    materials = [{"name":"Skin","pbrMetallicRoughness":{"baseColorTexture":{"index":0},
                 "baseColorFactor":[.32,.185,.112,1],"metallicFactor":0,"roughnessFactor":.82},
                 "normalTexture":{"index":1,"scale":.35}}]
    for name, color, metallic in [
        ("Saffron",[.85,.78,.66,1],0),("Indigo",[.95,.95,1,1],0),
        ("WovenGold",[.42,.225,.064,1],.48),("Hair",[.83,.76,.69,1],0),
        ("Leather",[.55,.44,.34,1],0),("Fletching",[.41,.38,.27,1],0)]:
        materials.append({"name":name,"doubleSided":True,
                          "pbrMetallicRoughness":{"baseColorFactor":color,"metallicFactor":metallic,
                          "roughnessFactor":.58 if metallic else .86}})
    for material,path in [(1,"ochre-weave.webp"),(2,"brocade.webp"),(4,"knotted-fibre.webp"),(5,"quiver-hide.webp")]:
        texture_id=len(build.doc["images"])
        build.doc["images"].append({"uri":path})
        build.doc["textures"].append({"source":texture_id})
        materials[material]["pbrMetallicRoughness"]["baseColorTexture"]={"index":texture_id}
    build.doc["materials"] = materials
    parts = []
    def emit(points,normals,uv,bones,weights,tris,mat):
        parts.append({"attributes":{"POSITION":build.array(points),"NORMAL":build.array(normals),
                      "TEXCOORD_0":build.array(uv),"JOINTS_0":build.array(bones,"VEC4",5123),
                      "WEIGHTS_0":build.array(weights,"VEC4")},"material":mat,
                      "indices":build.array(tris.flatten(),"SCALAR",5123)})
    emit(v[ids],n[ids],skin_uv[ids],joints[ids],wt[ids],idx,0)
    garment = {i:Part() for i in range(1,7)}
    bindings = {}
    def bind_range(material, first, callback):
        for vi in range(first,len(garment[material].verts)):
            bindings[material,vi]=callback
    # Tailored divided dhoti. Both cuffs close around their own calf. Fine folds spiral
    # around each leg towards the tucked waist and continue into the woven border.
    for sign in (-1,1):
        def rings(t):
            y=.390+.670*t
            rx=np.interp(t,[0,.08,.48,.82,1],[.079,.094,.142,.155,.125])
            rz=np.interp(t,[0,.08,.5,.83,1],[.077,.105,.15,.175,.135])
            cx=sign*np.interp(t,[0,.3,1],[.174,.165,.113])
            result=[]
            for i in range(53):
                a=TAU*i/52
                pleat=.010*math.sin(9*a+2.4*t)+.005*math.sin(15*a-1.8*t)
                result.append([cx+(rx+pleat)*math.sin(a),y+.022*math.sin(a+sign*t),-.013+(rz+pleat)*math.cos(a)])
            return result
        garment[1].grid([rings(t) for t in np.linspace(0,1,25)],0,closed=True)
        garment[3].grid([rings(t) for t in (.016,.038)],0,closed=True)
    # Ribcage envelope measured from the actual bare body at this height and azimuth.
    def thorax(y,a,margin):
        cs=math.cos(a); sn=math.sin(a)
        subset=v[(abs(v[:,1]-y)<.042)&(abs(v[:,0])<.278)&torso_mask]
        radius=np.hypot(subset[:,0],subset[:,2]+.01)
        angle=np.arctan2(subset[:,0],subset[:,2]+.01)
        mask=np.cos(angle-a)>.94
        if mask.any(): r=float(np.quantile(radius[mask],.93))
        else: r=1/math.sqrt((sn/.206)**2+(cs/.142)**2)
        return [(r+margin)*sn,y,-.01+(r+margin)*cs]
    def belt(y):
        return [thorax(y+.009*math.sin(TAU*k/64),TAU*k/64,.022) for k in range(65)]
    garment[1].grid([belt(y) for y in np.linspace(.967,1.103,13)],0,closed=True)
    for y in (.982,1.081):
        garment[3].grid([belt(y),belt(y+.009)],0,closed=True)
    # Indigo uttariya spirals from the right hip to the left shoulder and
    # descends over the shoulder blade. Both hems follow the same folded surface.
    def torso_weights(point):
        y=point[1]
        keys=["pelvis","spine_01","spine_02","spine_03","clavicle_l"]
        heights=[1.01,1.11,1.25,1.44,1.58]
        a=min(3,max(0,int(np.searchsorted(heights,y)-1)))
        f=np.clip((y-heights[a])/(heights[a+1]-heights[a]),0,1)
        return {keys[a]:1-f,keys[a+1]:f}
    def shell_profile(y,angle):
        # Intersect the horizontal radial ray with skin triangles, keeping the
        # shoulder against the torso when the archer raises his leading arm.
        pts=v[faces[torso_mask[faces].all(1)]]
        band=(pts[:,:,1].min(1)<=y)&(pts[:,:,1].max(1)>=y)
        region=pts[band]
        if not len(region):return .11
        edges=[]
        for a,b in [(0,1),(1,2),(2,0)]:
            lo=region[:,a];hi=region[:,b]
            crosses=(lo[:,1]-y)*(hi[:,1]-y)<=0
            t=(y-lo[:,1])/(hi[:,1]-lo[:,1]+1e-9)
            edges.append(np.where(crosses[:,None],lo+(hi-lo)*t[:,None],np.nan))
        e=np.stack(edges,axis=1)
        valid=np.isfinite(e[:,:,0])
        first=e[np.arange(len(e)),np.argmax(valid,axis=1)][:,[0,2]]
        last=e[np.arange(len(e)),2-np.argmax(valid[:,::-1],axis=1)][:,[0,2]]
        first[:,1]+=.012;last[:,1]+=.012
        ray=np.array([math.sin(angle),math.cos(angle)])
        perp=np.array([-ray[1],ray[0]])
        fa=first@perp;fb=last@perp
        hit=(fa*fb<=0)&(abs(fa-fb)>1e-7)
        proj=(first+(last-first)*(fa/(fa-fb+1e-10))[:,None])@ray
        hit&=(proj>.055)&(proj<.293)
        return float(proj[hit].max()) if hit.any() else float(np.linalg.norm(np.array(thorax(y,angle,0))[[0,2]]))
    def sash(a,u):
        y=1.302+.235*math.sin(a)+.17*(u-.5)
        radius=shell_profile(y,a)
        folded=.020+.006*math.cos(5*math.pi*u+.9*math.sin(2*a))
        return [(radius+folded)*math.sin(a),y,(radius+folded)*math.cos(a)-.012]
    # Smooth the measured radii along the cloth's warp, then add the two fine selvages.
    sash_rows=np.array([[sash(TAU*i/64,u) for i in range(64)] for u in np.linspace(0,1,13)])
    for _ in range(3):
        sash_rows=.56*sash_rows+.22*np.roll(sash_rows,1,axis=1)+.22*np.roll(sash_rows,-1,axis=1)
    sash_rows=np.concatenate([sash_rows,sash_rows[:,:1]],axis=1)
    def fitted_torso(point):
        d=np.sum((v-point)**2,axis=1)
        d[~torso_mask]=100.
        near=np.argpartition(d,6)[:6]
        coeff=1./np.maximum(.00003,d[near])
        weights=np.zeros(len(names))
        np.add.at(weights,joints[near].ravel(),(wt[near]*coeff[:,None]).ravel())
        rank=np.argsort(-weights)[:4]
        return {names[k]:weights[k]/weights[rank].sum() for k in rank if weights[k]>0}
    garment[2].grid(sash_rows,0,closed=True)
    bind_range(2,0,fitted_torso)
    for row in [1,10]:
        first=len(garment[3].verts)
        garment[3].grid([sash_rows[row]*[1.007,1,1.007],
                         mix_row(sash_rows[row],sash_rows[row+1],.22)*[1.007,1,1.007]],0,closed=True)
        bind_range(3,first,fitted_torso)
    # Thin bronze kadas and cord at the upper arm.
    for sign in (-1,1):
        for x0,band in [(.656,.026),(.335,.023)]:
            rows=[]
            for k in (0,.20,.8,1):
                x=sign*(x0+k*band)
                sample=v[(abs(v[:,0]-x)<.026)&(v[:,1]>1.28)]
                lo=sample[:,1:].min(0);hi=sample[:,1:].max(0)
                cy,cz=(lo+hi)*.5
                ry,rz=(hi-lo)*.51+(.0025+.0015*math.sin(math.pi*k))
                rows.append([[x,cy+ry*math.sin(TAU*i/28),cz+rz*math.cos(TAU*i/28)] for i in range(29)])
            garment[3].grid(rows,0,closed=True)
    # Gather the back hair into a compact, cord-bound topknot. Its mesh rides the head.
    hair=garment[4]
    head_only=lambda point:{"Head":1.}
    for lock in range(7):
        path=[]
        for t in np.linspace(0.,1.,54):
            angle=TAU*(lock/7+t*1.33)
            radius=(.032+.022*math.sin(math.pi*t))*(1.-.61*t**3)
            x=.010*t+radius*math.cos(angle)
            y=1.839+.076*t+.007*math.sin(angle-.5)
            z=-.056-.023*t+.83*radius*math.sin(angle)
            path.append([x,y,z])
        hair.tube(path,.0135,0,sides=11)
    first=len(garment[3].verts)
    tie=[[.001+.049*math.cos(a),1.858+.003*math.sin(a-.2),-.064+.043*math.sin(a)] for a in np.linspace(0,TAU,37)]
    garment[3].tube(tie,.0031,0,sides=7)
    bind_range(3,first,head_only)
    # A slung quiver reads from the follow camera. A bone bound backing panel,
    # leather lacing, reed shafts and individually cut fletchings share the body rig.
    qa=np.array([.166,1.003,-.152])
    qb=np.array([-.198,1.54,-.160])
    axis=(qb-qa)/np.linalg.norm(qb-qa)
    lat=np.cross(axis,[0,0,1.]);lat/=np.linalg.norm(lat)
    deep=np.cross(axis,lat)
    def quiver_ring(t,r):
        center=qa+(qb-qa)*t
        return [center+r*(lat*math.cos(a)+deep*math.sin(a)) for a in np.linspace(0,TAU,33)]
    fixed=lambda p:{"spine_03":1.}
    first=len(garment[5].verts)
    garment[5].grid([quiver_ring(t,r) for t,r in [(0,.036),(.04,.056),(.12,.061),(.48,.067),(.92,.078),(1.,.079),(1.015,.076),(1.015,.062),(.98,.062)]],0,closed=True)
    bind_range(5,first,fixed)
    for t,r in [(.07,.057),(.18,.064),(.88,.078),(.969,.080)]:
        first=len(garment[3].verts)
        garment[3].grid([quiver_ring(t,r),quiver_ring(t+.013,r+.002)],0,closed=True)
        bind_range(3,first,fixed)
    for k in range(4):
        angle=TAU*k/5
        offset=(lat*math.cos(angle)+deep*math.sin(angle))*.041
        end=qb+axis*(.187+.062*math.sin(angle+.3))+offset*1.35
        foot=qb-axis*.12+offset
        first=len(garment[5].verts)
        garment[5].tube([foot,end],.0053,0,sides=8)
        bind_range(5,first,fixed)
        first=len(garment[6].verts)
        for j in range(3):
            a=TAU*j/3+angle
            wing=lat*math.cos(a)+deep*math.sin(a)
            rows=[]
            for vj in np.linspace(0.,1.,9):
                p=end-axis*(.02+vj*.085)
                flap=.013*math.sin(math.pi*vj)**.7+.003
                rows.append([p,p+wing*flap-axis*.010])
            garment[6].grid(rows,0,outward=lat)
        bind_range(6,first,fixed)
    # A tucked length of handwoven cloth hangs from the rear right hip. These
    # four joints use offline motion curves shared by the selected action clips.
    tail_names=["SashRoot","SashMiddle","SashFold","SashHem"]
    anchor=np.array([-.172,1.075,-.118])
    end=np.array([-.245,.617,-.169])
    offset_bones=[]
    pelvis_id=names.index("pelvis")
    parent_world=np.linalg.inv(inverse[pelvis_id].reshape(4,4).T)
    parent_node=skin["joints"][pelvis_id]
    for i,bone in enumerate(tail_names):
        world=parent_world.copy()
        world[:3,3]=anchor+(end-anchor)*(i/3)
        local=np.linalg.inv(parent_world)@world
        node_id=len(build.doc["nodes"])
        build.doc["nodes"].append({"name":bone,"translation":local[:3,3].tolist()})
        build.doc["nodes"][parent_node].setdefault("children",[]).append(node_id)
        skin["joints"].append(node_id)
        names.append(bone)
        offset_bones.append(np.linalg.inv(world).T.flatten())
        parent_node=node_id
        parent_world=world
    skin["inverseBindMatrices"]=build.array(np.vstack((inverse,offset_bones)),"MAT4")
    def panel(t,u):
        c=anchor+(end-anchor)*t
        fold=.016*math.sin(3.1*math.pi*u+1.8*t)+.006*math.cos(5.4*math.pi*u-t)
        return c + np.array([.103*(u-.5)-.027*math.sin(t*math.pi),
            .014*(u-.5)*t+.012*math.cos(math.pi*u)*t*t,
            -.093*(u-.5)-.049*math.sin(t*math.pi)-fold])
    def tail_bind(point):
        k=np.clip((anchor[1]-point[1])/(anchor[1]-end[1])*3,0,2.999)
        i=int(k);f=k-i
        return {tail_names[i]:1.-f,tail_names[i+1]:f}
    rows=np.array([[panel(t,u) for u in np.linspace(0,1,14)] for t in np.linspace(0,1,33)])
    first=len(garment[2].verts)
    garment[2].grid(rows,0,outward=[-.6,0,-.8])
    bind_range(2,first,tail_bind)
    for u in [.07,.90]:
        first=len(garment[3].verts)
        garment[3].grid([[panel(t,k)+[-.001,0,-.001] for k in [u,u+.024]] for t in np.linspace(0,1,33)],0,outward=[-.6,0,-.8])
        bind_range(3,first,tail_bind)
    # A double cotton belt fixes the loose panel against the waist.
    for y in (1.064,1.085):
        first=len(garment[2].verts)
        garment[2].grid([belt(y),belt(y+.014)],0,closed=True)
        bind_range(2,first,torso_weights)
    for mat, part in garment.items():
        if not part.verts: continue
        points=np.array(part.verts)
        matched=[]
        weights=[]
        for vi,point in enumerate(points):
            if (mat,vi) in bindings:
                ws=bindings[mat,vi](point)
                matched.append(([names.index(k) for k in ws]+[0]*4)[:4])
                weights.append((list(ws.values())+[0]*4)[:4])
                continue
            if mat==4:
                matched.append([names.index("Head"),0,0,0]);weights.append([1,0,0,0]);continue
            distance=((v-point)**2).sum(1)
            if point[1]<.96: distance[v[:,0]*point[0]<0]=100.
            nearest=np.argpartition(distance,8)[:8]
            coeff=1/np.maximum(.00004,distance[nearest])
            sw=np.zeros(len(names))
            np.add.at(sw,joints[nearest].ravel(),(wt[nearest]*coeff[:,None]).ravel())
            rank=np.argsort(-sw)[:4]
            matched.append(rank);weights.append(sw[rank]/sw[rank].sum())
        emit(points,np.array(part.normals),np.array(part.uv),matched,weights,np.array(part.indices),mat)
    build.doc["meshes"]=[{"name":"WoodlandArcher","primitives":parts}]
    old=next(i for i,node in enumerate(target.doc["nodes"]) if node.get("mesh")==0)
    build.doc["nodes"][old].update(name="WoodlandArcher",mesh=0,skin=0)
    build.write(DEST/"rama.glb")
    shutil.copy2(OUT/"textures/wayfarer-skin-normal.webp",DEST/"portrait-skin-normal.webp")
    hide=Image.open(OUT/"textures/pilgrim-leather.webp").convert("RGB")
    hide.thumbnail((512,512))
    hide.save(DEST/"quiver-hide.webp",quality=91)
    y,x=np.mgrid[:512,:512]
    random=np.random.default_rng(2)
    threads=(.91+.034*np.sin(x*math.pi*.47)+.038*np.sin(y*math.pi*.32)+
             .028*np.cos(TAU*x/128)+random.normal(0,.018,x.shape))
    border=(y<12)|(y>492)|((y>473)&(y<479))
    tones=np.where(border[:,:,None],np.array([152,92,42]),np.array([170,103,47]))
    Image.fromarray(np.uint8(np.clip(tones*threads[:,:,None],0,255))).save(DEST/"ochre-weave.webp",quality=93)

if __name__=="__main__":
    authored_body()
