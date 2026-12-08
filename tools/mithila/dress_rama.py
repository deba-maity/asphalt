"""Fit Rama's Chapter I anatomy, hair and ornaments to the existing animated skeleton."""
from copy import deepcopy
import math
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(TOOLS))
from compile_performance_assets import Builder, ROOT, Source
from bake_ramayana_court_fit import compact_body
from forge_trial_costumes import Part
from author_ramayana_wedding import front_depth
from rama_portrait import coiffure, portrait
from rama_anatomy import upper_body, smooth_normals, carry_fit, join_neck, cKDTree
from rama_textiles import textiles, fitted_cords

ART = ROOT / "ramayana/mithila/space/art"
TAU = math.tau


def envelope(x, low, high):
    t = np.clip((x-low)/(high-low), 0., 1.)
    return t*t*(3.-2.*t)


def sculpt(points):
    """Add shoulder, triceps and calf volume without changing wrist, sole or neck registration."""
    p=np.array(points,float,copy=True)
    x,y,z=p.T.copy()
    a=np.abs(x)
    # Shape the torso and calf without displacing the neck, hands, or planted foot.
    chest=envelope(y,1.12,1.30)*(1.-envelope(y,1.43,1.55))*(1.-envelope(a,.18,.27))
    p[:,2]+=.009*chest*envelope(z,.027,.146)
    p[:,0]+=np.sign(x)*.009*chest*envelope(a,.062,.165)
    calf=np.exp(-((y-.36)/.115)**2)*envelope(a,.05,.14)*(1.-envelope(a,.27,.34))
    p[:,2]+=(z+.02)*.084*calf
    return p


def transport(points,normals):
    eps=.00015
    derivatives=np.stack([(sculpt(points+eps*np.eye(3)[i])-sculpt(points-eps*np.eye(3)[i]))/(2*eps)
                          for i in range(3)],axis=2)
    n=np.linalg.solve(derivatives.transpose(0,2,1),normals[:,:,None])[:,:,0]
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)


def ornament(build, materials, name, color, metallic=0.):
    materials.append(dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[*color,1],metallicFactor=metallic,roughnessFactor=.63)))
    return len(materials)-1


def add_part(build,mesh,part,material,bindings):
    if not part.verts:
        return
    joints=np.zeros((len(part.verts),4),np.uint16)
    weights=np.zeros((len(part.verts),4),np.float32)
    for i,position in enumerate(part.verts):
        for k,(joint,weight) in enumerate(bindings(position)):
            joints[i,k]=joint;weights[i,k]=weight
    attributes=dict(POSITION=build.array(part.verts,"VEC3"), NORMAL=build.array(part.normals,"VEC3"),
                    TEXCOORD_0=build.array(part.uv,"VEC2"), JOINTS_0=build.array(joints,"VEC4",5123),WEIGHTS_0=build.array(weights,"VEC4"))
    mesh['primitives'].append(dict(attributes=attributes,indices=build.array(part.indices,"SCALAR",5123),material=material))


def hair_chain(build,source,bones):
    skin=build.doc['skins'][0]; nodes=build.doc['nodes']
    inverse=list(source.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    parent='Head'
    for name,y,z in [('BraidNape',1.728,-.092),('BraidMiddle',1.635,-.125),('BraidEnd',1.545,-.137)]:
        rest=np.eye(4);rest[:3,3]=[0.,y,z]
        parent_index=bones[parent]
        local=inverse[parent_index]@rest
        nodes[skin['joints'][parent_index]].setdefault('children',[]).append(len(nodes))
        bones[name]=len(skin['joints']);skin['joints'].append(len(nodes))
        nodes.append(dict(name=name,matrix=local.T.ravel().tolist()))
        inverse.append(np.linalg.inv(rest));parent=name
    skin['inverseBindMatrices']=build.array(np.asarray(inverse).transpose(0,2,1).reshape(-1,16),'MAT4')


def finish_travel_kit(build, source, bones):
    """Paint the sheath and sling into one atlas, retaining the four moving reeds."""
    hide = Image.open(ROOT / "ramayana/actors/quiver-hide.webp").convert("RGB").resize((512, 512))
    grain = np.asarray(hide, dtype=float)
    sling = Image.fromarray(np.uint8(grain * [.81, .72, .64]))
    light = grain.mean(axis=2) - grain.mean()
    oxblood = [113, 51, 33] + light[:, :, None] * [.73, .56, .42]
    sheath = Image.fromarray(np.uint8(np.clip(oxblood, 0, 255)))
    ink = ImageDraw.Draw(sheath)
    brass, stamp, jade = (224, 169, 80), (72, 34, 28), (58, 103, 86)
    for y in (44, 88, 402, 447):
        ink.rectangle((0, y, 511, y + 8), fill=stamp)
        ink.line((0, y + 2, 511, y + 2), fill=brass, width=3)
    for y in (66, 426):
        for x in range(-32, 544, 32):
            ink.polygon(((x-13,y),(x,y-9),(x+13,y),(x,y+9)), fill=jade, outline=brass, width=2)
    # A continuous lotus-scroll winds between the bound rims of the case.
    for strip in range(-1, 5):
        path = []
        for j in range(111):
            y = 93 + j * 2.74
            path.append((strip * 128 + 64 + 38 * math.sin((y-93)*TAU/286), y))
        ink.line(path, fill=stamp, width=8)
        ink.line(path, fill=brass, width=3)
        for j in (18, 43, 72, 97):
            x, y = path[j]
            sign = 1 if j in (18,72) else -1
            leaf = [(x + sign * (32*t + 9*math.sin(math.pi*t)), y-26*t + 5*math.sin(math.pi*t))
                    for t in np.linspace(0,1,12)]
            leaf += [(x + sign*(32*t-8*math.sin(math.pi*t)), y-26*t-3*math.sin(math.pi*t))
                     for t in np.linspace(1,0,12)]
            ink.polygon(leaf, fill=jade)
            ink.line(leaf+[leaf[0]], fill=brass, width=2)
    atlas=Image.new("RGB",(1024,512))
    atlas.paste(sling,(0,0))
    atlas.paste(sheath,(512,0))
    atlas.save(ART/"archer-leather.webp",quality=94,method=4)

    primitives={build.doc["materials"][p["material"]]["name"]: p for p in build.doc["meshes"][0]["primitives"]}
    leather=primitives["Leather"]; attrs=leather["attributes"]
    joints=source.array(attrs["JOINTS_0"]).astype(int)
    weights=source.array(attrs["WEIGHTS_0"])
    dominant=joints[np.arange(len(joints)),weights.argmax(axis=1)]
    positions=source.array(attrs["POSITION"])
    uv=source.array(attrs["TEXCOORD_0"]).copy()
    case=dominant==bones["TravelQuiver"]
    # Keep two texels of padding at the duplicated circumferential seam.
    uv[:,0]=.002+.496*uv[:,0]
    uv[case,0]+=.5
    base=np.array([.166,1.003,-.152])
    axis=np.array([-.198,1.54,-.160])-base
    uv[case,1]=np.clip((positions[case]-base)@axis/np.dot(axis,axis),.004,.996)
    attrs["TEXCOORD_0"]=build.array(uv,"VEC2")
    dye=build.doc["materials"][leather["material"]]["pbrMetallicRoughness"]
    dye["baseColorFactor"]=[1,1,1,1]
    tex=build.doc["textures"][dye["baseColorTexture"]["index"]]
    build.doc["images"][tex["source"]]["uri"]="archer-leather.webp"

    plume=primitives["Fletching"]["attributes"]
    vane=source.array(plume["POSITION"]).copy()
    vane_joints=source.array(plume["JOINTS_0"]).astype(int)
    plume_bones=vane_joints[np.arange(len(vane)),source.array(plume["WEIGHTS_0"]).argmax(axis=1)]
    for i in range(4):
        bone=bones["TravelReed"+str(i)]
        shaft=positions[dominant==bone]
        centre=shaft.mean(axis=0)
        direction=np.linalg.svd(shaft-centre,full_matrices=False)[2][0]
        rows=plume_bones==bone
        offset=vane[rows]-centre
        vane[rows]-=.23*(offset-np.outer(offset@direction,direction))
    plume["POSITION"]=build.array(vane,"VEC3")


def dress(name,output):
    source=Source(ROOT/"ramayana/actors"/(name+".glb"))
    b=Builder();b.doc=deepcopy(source.doc);b.binary=bytearray(source.buffers[0])
    for im in b.doc['images']:
        if 'uri' in im:im['uri']='../../../actors/'+im['uri']
    skin=b.doc['skins'][0];bones={b.doc['nodes'][n]['name']:i for i,n in enumerate(skin['joints'])}
    hair_chain(b,source,bones)
    if name=='rama': finish_travel_kit(b,source,bones)
    mesh=b.doc['meshes'][0];materials=b.doc['materials']
    # The golden-deer field draw is outside this chapter. Its unused morph makes the Web renderer
    # skin the entire walking body as a blend-shape mesh, including the braid and clothing.
    if mesh.get('extras',{}).get('targetNames')==['DrawForm']:
        mesh.pop('weights',None);mesh.pop('extras',None)
        for prim in mesh['primitives']:prim.pop('targets',None)
        for node in b.doc['nodes']:
            if 'mesh' in node:node.pop('weights',None)
    body=next(pr for pr in mesh['primitives'] if materials[pr['material']]['name']=='Skin')
    base=body['attributes']
    original=source.array(base['POSITION'])
    fitted,binding_j,binding_w,active=upper_body(source,body)
    index=cKDTree(original)
    triangle=source.array(body['indices']).reshape(-1,3)
    skin_points=sculpt(fitted)
    surface_normals=smooth_normals(skin_points,triangle,source.array(base['NORMAL']),active)
    # Keep the same bind correction on cloth that lies directly against the body.
    for pr in list(mesh['primitives']):
        mat=materials[pr['material']]
        label=mat['name']
        a=pr['attributes']
        if label=='Hair':
            mesh['primitives'].remove(pr)
            continue
        if label=='Fletching' and name=='rama': continue
        p=source.array(a['POSITION'])
        if label=='WovenGold':
            faces=source.array(pr['indices']).reshape(-1,3)
            centre=p[faces].mean(1)
            keep=(centre[:,1]<1.65)&~((abs(centre[:,0])>.29)&(centre[:,1]>1.22))
            pr['indices']=b.array(faces[keep].ravel(),'SCALAR',5123)
        if pr is body:
            # Remove the dark recesses baked under the superseded cuffs and shoulder fit.
            colors=source.array(a['COLOR_0'])
            colors[active,:3]=.74+.26*colors[active,:3]
            join_neck(b,pr,source,original,skin_points,surface_normals,colors,binding_j,binding_w,bones)
            mat['pbrMetallicRoughness']['baseColorFactor']=[.49,.264,.137,1.]
        else:
            moved=carry_fit(p,original,fitted,index) if label in ('Indigo','WovenGold','Leather') else p
            a['POSITION']=b.array(sculpt(moved))
            a['NORMAL']=b.array(transport(p,source.array(a['NORMAL'])))
        if name!='rama-wedding' and label in ('Indigo','Saffron','JourneyBrocade'):
            settings=mat['pbrMetallicRoughness']
            tex=b.doc['textures'][settings['baseColorTexture']['index']]
            b.doc['images'][tex['source']]['uri']='rama-ochre-dhoti.webp' if label=='Saffron' else 'rama-teal-wrap.webp'
            settings['baseColorFactor']=[1.,1.,1.,1.]
            settings['metallicFactor']=0.
            settings['roughnessFactor']=.90
    hair,locks,gold=coiffure()
    amber=Part();cord=Part()
    head=lambda pos:[(bones['Head'],1.)]
    def draped(pos):
        y=pos[1]
        for high,low,upper,lower in [(1.79,1.695,'Head','BraidNape'),(1.695,1.605,'BraidNape','BraidMiddle'),(1.605,1.505,'BraidMiddle','BraidEnd')]:
            if y>=low:
                w=float(envelope(y,low,high))
                return [(bones[upper],w),(bones[lower],1.-w)]
        return [(bones['BraidEnd'],1.)]
    hair_material=ornament(b,materials,'SweptHair',[1.,1.,1.])
    image_id=len(b.doc['images'])
    b.doc['images'].append({'uri':'rama-hair-pigment.webp'})
    tex_id=len(b.doc['textures'])
    b.doc['textures'].append({'source':image_id})
    materials[hair_material]['pbrMetallicRoughness']['baseColorTexture']={'index':tex_id}
    add_part(b,mesh,hair,hair_material,head)
    add_part(b,mesh,locks,hair_material,draped)
    add_part(b,mesh,gold,ornament(b,materials,'KnotBinding',[.67,.401,.129],.34),head)
    fitted_cords(b,mesh,skin_points,surface_normals,triangle,binding_j,binding_w,
                 ornament(b,materials,'BraidedBindings',[.14,.063,.028]))
    # Two distinct bead sizes read as a hand-knotted mala in close-up, with a simple pendant.
    body=next(p for p in source.doc['meshes'][0]['primitives'] if materials[p['material']]['name']=='Skin')
    a=body['attributes'];flesh=skin_points
    joint_ids=binding_j; weights=binding_w
    cover=[]
    for pr in source.doc['meshes'][0]['primitives']:
        if materials[pr['material']]['name'] not in ['Skin','Indigo','Drape','WovenGold','JourneyBrocade']: continue
        p0=source.array(pr['attributes']['POSITION'])
        pos=skin_points if pr is body else sculpt(carry_fit(p0,original,fitted,index))
        triangles=pos[source.array(pr['indices']).reshape(-1,3)]; center=triangles.mean(axis=1)
        cover.extend(triangles[(center[:,1]>1.25)&(center[:,1]<1.58)&(abs(center[:,0])<.21)])
    cover=np.asarray(cover)
    necklace=[]; binding=[]
    for j in range(65):
        angle=TAU*j/64
        front=max(0.,math.cos(angle))
        x=.115*math.sin(angle);y=1.528-.228*front**1.85
        z=-.010+(.177 if front else .085)*math.cos(angle)
        if front>.06:
            fit=front_depth(cover,x,y)+.0095
            weight=float(envelope(front,.06,.48));z=z*(1.-weight)+fit*weight
        point=np.array([x,y,z]);necklace.append(point)
        dist=np.linalg.norm(flesh-point,axis=1);near=np.argpartition(dist,6)[:6]
        importance=1./np.maximum(.004,dist[near])**2;importance/=importance.sum()
        mix=np.zeros(len(bones))
        np.add.at(mix,joint_ids[near],weights[near]*importance[:,None]);ranking=np.argsort(-mix)[:4]
        binding.append(list(zip(ranking,mix[ranking]/mix[ranking].sum())))
    necklace=np.asarray(necklace)
    cord.tube(necklace,.0031,0,sides=5)
    for j,a in enumerate(np.linspace(-1.64,1.64,35)):
        k=round((a%TAU)/TAU*64)%64
        x,y,z=necklace[k];r=.0085+.0016*math.cos(a*3)
        if j==17:r=.014
        rows=[]
        for v in np.linspace(-math.pi/2+.03,math.pi/2-.03,6):
            rows.append([[x+r*math.cos(v)*math.sin(u),y+r*1.13*math.sin(v),z+r*math.cos(v)*math.cos(u)] for u in np.linspace(0,TAU,9)])
        amber.grid(rows,0,closed=True)
    def torso(point):
        return binding[int(np.argmin(np.linalg.norm(necklace-point,axis=1)))]
    add_part(b,mesh,cord,ornament(b,materials,'MalaThread',[.19,.075,.038]),torso)
    add_part(b,mesh,amber,ornament(b,materials,'Rudraksha',[.47,.192,.051],.13),torso)
    b.doc['asset']['generator']='Mithila character workshop'
    compact_body(b);b.write(ART/(output+'.glb'))


if __name__=='__main__':
    portrait()
    textiles()
    for src,dst in [('rama','rama-river'),('rama-court','rama-palace'),('rama-wedding','rama-marriage')]:
        dress(src,dst)
