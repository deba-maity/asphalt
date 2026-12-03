"""Dress three fitted MakeHuman performers for the close and medium dialogue shots."""
from copy import deepcopy
import math
import numpy as np
from compile_performance_assets import Source,Builder,ROOT
from forge_trial_costumes import Part
from fit_ramayana_anatomy import character_surface,skin_maps
from ramayana_tailoring import Torso,cut_blouse

DEST=ROOT/"ramayana/actors"
TAU=math.tau

def make(actor):
    target=Source(DEST/"rama.glb")
    b=Builder()
    b.doc.update(nodes=deepcopy(target.doc["nodes"]),scenes=deepcopy(target.doc["scenes"]),scene=0,meshes=[])
    skin=deepcopy(target.doc["skins"][0])
    skin["inverseBindMatrices"]=b.array(target.array(skin["inverseBindMatrices"]),"MAT4")
    b.doc["skins"]=[skin]
    female=actor=="sita"
    elder=actor=="vishvamitra"
    v,n,uv,joints,weight,faces=character_surface(target,"female" if female else "male",.14 if female or elder else .42)
    names=[b.doc["nodes"][i]["name"] for i in skin["joints"]]
    centers=v[faces].mean(1)
    heads=(weight*(joints==names.index("Head"))).sum(1)[faces].mean(1)
    skin_stem="sita-skin" if female else "skin"
    if female:skin_maps(DEST,"female",skin_stem)
    def mat(name,tint,texture="",metal=0.,rough=.82,normal_tex=""):
        material={"name":name,"doubleSided":True,"pbrMetallicRoughness":{"baseColorFactor":[*tint,1.],"metallicFactor":metal,"roughnessFactor":rough}}
        def tex(fname):
            index=len(b.doc["textures"])
            b.doc["images"].append({"uri":fname+".webp"});b.doc["textures"].append({"source":index})
            return {"index":index}
        if texture: material["pbrMetallicRoughness"]["baseColorTexture"]=tex(texture)
        if normal_tex:material["normalTexture"]=dict(tex(normal_tex),scale=.27)
        b.doc["materials"].append(material)
        return len(b.doc["materials"])-1
    skinmat=mat("Skin",(.65,.41,.27) if female else ((.47,.31,.22) if elder else (.60,.39,.25)),skin_stem,normal_tex=skin_stem+"-normal")
    cloth=mat("Drape",(.96,.92,.87) if not elder else (.93,.86,.74),
              "sari-cotton" if female else ("ascetic-cotton" if elder else "forest-uttariya"))
    edging=mat("WovenBorder",(.89,.78,.57) if not elder else (.63,.46,.31),"woven-selvage",.12,.66)
    hair=mat("Hair",(.82,.75,.69) if not elder else (.83,.79,.76),
             "grey-fibre" if elder else ("straight-fibre" if female else "knotted-fibre"),rough=.64)
    gold=mat("Jewellery",(.66,.405,.128),metal=.65,rough=.43)
    upper=mat("Choli",(.78,.60,.55),"sari-cotton",rough=.90) if female else cloth
    dark=mat("Beads",(.15,.058,.021),rough=.72)
    parts=[]
    def emit(p,norms,uvs,j,w,tri,m):
        if len(tri)==0:return
        parts.append({"attributes":{key:b.array(ar,typ,code) for key,ar,typ,code in [
            ("POSITION",p,"VEC3",5126),("NORMAL",norms,"VEC3",5126),("TEXCOORD_0",uvs,"VEC2",5126),
            ("JOINTS_0",j,"VEC4",5123),("WEIGHTS_0",w,"VEC4",5126)]},
            "indices":b.array(np.asarray(tri).ravel(),"SCALAR",5123),"material":m})
    # Continuous anatomy supplies shoulders, fingers and detailed hands. Replace concealed skin
    # with opaque fitted textiles, keeping their skinning identical across the sleeve seam.
    good=(centers[:,1]<1.615)&(heads<.32)
    good&=(centers[:,1]>.984)|(centers[:,1]<.18)|(abs(centers[:,0])>.34)
    if female:
        cut_blouse(v,n,uv,joints,weight,faces[good],emit,skinmat,upper)
    else:
        ids,idx=np.unique(faces[good].ravel(),return_inverse=True)
        emit(v[ids],n[ids],uv[ids],joints[ids],weight[ids],idx,skinmat)
    # Surface-fitting landmarks are chosen from the torso only, excluding the extended arms.
    arm=np.array([name.startswith(("upperarm","lowerarm","hand","thumb","middle","index","ring","pinky")) for name in names])
    torso=(weight*arm[joints]).sum(1)<.38
    wrap=Torso(v,faces,torso).wrap
    accessories=[]
    def build_part(material,rows,attach=None,closed=False):
        p=Part();p.grid(rows,0,closed=closed)
        accessories.append((material,p,attach))
    def wire(material,pts,r,attach=None,sides=10):
        p=Part();p.tube(pts,r,0,sides=sides)
        accessories.append((material,p,attach))
    def sphere(material,center,radii,attach=None,steps=16):
        center=np.array(center);radii=np.array(radii)
        build_part(material,[[center+radii*[math.cos(lat)*math.sin(a),math.sin(lat),math.cos(lat)*math.cos(a)]
                             for a in np.linspace(0,TAU,steps+1)] for lat in np.linspace(-1.55,1.55,11)],attach,True)
    aa=np.linspace(0,TAU,49)
    def lower(y):
        t=np.clip((y-.11)/.93,0,1)
        return [[(.26-.068*t+.011*math.sin(12*a+1.2*t))*math.sin(a),
                 y+.013*math.cos(2*a)*(1.-t),
                 -.014+(.21-.061*t+.010*math.sin(12*a+1.2*t))*math.cos(a)] for a in aa]
    build_part(cloth,[lower(y) for y in np.linspace(.10 if female or elder else .29,1.047,27)],closed=True)
    base=.116 if female or elder else .308
    for start in [base,base+.035]:
        build_part(edging,[np.array(lower(y))*[1.009,1,1.009] for y in [start,start+.013]],closed=True)
    # A folded pallu rises from the right hip, crosses the chest, and returns down the back.
    def scarf(a,u):
        middle=1.261+.208*math.sin(a)
        width=.145 if elder else (.101 if female else .080)
        y=middle+width*(u-.5)*2
        return wrap(y,a,.021+.006*math.sin(u*TAU*2+.8*math.cos(a)))
    def smooth_ring(r):
        ring=np.array(r[:-1]);radius=np.sqrt(ring[:,0]**2+(ring[:,2]+.012)**2)
        softened=.50*radius+.25*np.roll(radius,1)+.25*np.roll(radius,-1)
        ring[:,0]*=softened/radius;ring[:,2]=(ring[:,2]+.012)*softened/radius-.012
        return np.concatenate([ring,ring[:1]])
    rows=lambda us:[smooth_ring([scarf(a,u) for a in aa]) for u in us]
    build_part(cloth,rows(np.linspace(0,1,21)),closed=True)
    for y in [.017,.930]:
        build_part(edging,[[p*[1.007,1,1.007] for p in row] for row in rows([y,y+.040])],closed=True)
    build_part(edging,[[wrap(y,a,.024) for a in aa] for y in np.linspace(.987,1.034,5)],closed=True)
    # Neck ornament and rudraksha beads move with the chest. The low point follows gravity.
    path=smooth_ring([wrap(1.550-.112*max(0,math.cos(a))**1.5,a,.019) for a in np.linspace(0,TAU,61)])
    wire(dark if elder else gold,path,.0033)
    for i in range(0,len(path)-1,2 if elder else 5):
        sphere(dark if elder else gold,path[i],(.010,.012,.009) if elder else (.005,.007,.005),None,10)
    for side in (-1,1):
        if not female:continue
        hoop_center=np.array([side*.074,1.676,.014])
        wire(gold,[hoop_center+[.015*math.cos(a),.023*math.sin(a),.004*math.cos(a)] for a in np.linspace(0,TAU,29)],.0029,"Head")
        sphere(gold,hoop_center+[0,-.023,0],(.006,.008,.006),"Head",12)
    if female:
        # Each lock is a continuous taper woven around the same centreline.
        for strand in range(3):
            rows=[]
            for t in np.linspace(0,1,69):
                turn=TAU*(strand/3+t*4.15)
                taper=1-.58*t
                cx=.044*t+.022*taper*math.cos(turn)
                cz=-.077-.055*math.sin(min(t*2.5,1)*math.pi*.5)+.011*taper*math.sin(turn)
                cy=1.775-.442*t
                rows.append([[cx+.019*taper*math.cos(a),cy,cz+.016*taper*math.sin(a)] for a in np.linspace(0,TAU,19)])
            build_part(hair,rows,"Head",True)
        sphere(edging,[.044,1.342,-.133],[.014,.011,.014],"Head",14)
    else:
        # Rope-like coils wind out of the painted scalp. The sage's own facial UV carries his short beard.
        count=6 if elder else 5
        for lock in range(count):
            centre=[]
            for t in np.linspace(0,1,43):
                a=TAU*(t*1.04+lock/count)
                rad=(.040 if elder else .038)*(.36+.64*math.sin(math.pi*t)**.45)
                centre.append([rad*math.cos(a),1.798+.053*t+.009*math.sin(a),-.075+rad*.70*math.sin(a)])
            wire(hair,centre,.013 if elder else .011,"Head",12)
        wire(edging,[[.030*math.cos(a),1.820+.003*math.sin(a),-.078+.024*math.sin(a)] for a in aa],.003,"Head",8)
    # Transfer a smooth four-bone skin to each fitted piece. A spatial hash limits authoring cost.
    cells={}
    for ix,cell in enumerate(np.floor(v/.08).astype(int)):cells.setdefault(tuple(cell),[]).append(ix)
    neighbourhood={}
    def bind(point):
        cell=tuple(np.floor(point/.08).astype(int))
        if cell not in neighbourhood:
            selected=[]
            for dx in (-1,0,1):
                for dy in (-1,0,1):
                    for dz in (-1,0,1):selected.extend(cells.get((cell[0]+dx,cell[1]+dy,cell[2]+dz),[]))
            neighbourhood[cell]=np.asarray(selected,dtype=int) if selected else np.arange(len(v))
        ids=neighbourhood[cell];d=np.sum((v[ids]-point)**2,axis=1)
        kk=min(8,len(ids));idx=np.argpartition(d,kk-1)[:kk]
        weights=np.zeros(len(names));np.add.at(weights,joints[ids[idx]].ravel(),(weight[ids[idx]]/np.maximum(.00006,d[idx,None])).ravel())
        top=np.argsort(-weights)[:4]
        return top,weights[top]/weights[top].sum()
    pieces={}
    for m,p,attach in accessories:
        if attach:
            jj=np.tile([names.index(attach),0,0,0],(len(p.verts),1))
            ww=np.tile([1.,0.,0.,0.],(len(p.verts),1))
        else:jj,ww=zip(*(bind(point) for point in p.verts))
        out=pieces.setdefault(m,[[],[],[],[],[],[]])
        off=len(out[0])
        for data,part in zip(out,[p.verts,p.normals,p.uv,jj,ww,np.array(p.indices)+off]):data.extend(part)
    for m,(p,nrm,coords,j,w,idx) in pieces.items():emit(p,nrm,coords,j,w,idx,m)
    b.doc["meshes"]=[{"name":"Performer","primitives":parts}]
    for node in b.doc["nodes"]:
        if node.get("mesh")==0:node["name"]="Performer"
    b.write(DEST/(actor+".glb"))
    print(actor,len(parts),flush=True)

if __name__=="__main__":
    for actor in ["sita","vishvamitra","lakshmana"]:make(actor)