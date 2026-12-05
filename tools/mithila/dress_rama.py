"""Fit Rama's Chapter I silhouette, long hair and ornaments to the existing animated skeleton."""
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
    # Rest-pose arm sections follow the upper-arm to wrist axis.
    arm=envelope(a,.166,.264)*(1.-envelope(a,.64,.715))*envelope(y,1.27,1.37)
    delta=.22*np.exp(-((a-.265)/.084)**2)
    bicep=.165*np.exp(-((a-.369)/.077)**2)
    extensor=.102*np.exp(-((a-.547)/.079)**2)
    shoulder_axis=1.446+.026*np.exp(-((a-.27)/.095)**2)
    p[:,1]+=(y-shoulder_axis)*(delta+bicep+extensor)*arm
    p[:,2]+=(z+.011)*(delta+bicep*1.17+extensor*.88)*arm
    chest=envelope(y,1.15,1.31)*(1.-envelope(y,1.41,1.55))*(1.-envelope(a,.165,.259))
    p[:,2]+=.016*chest*envelope(z,.027,.146)
    p[:,0]+=np.sign(x)*.006*chest*envelope(a,.059,.15)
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


def lock_rows(curve,widths,sides=8):
    rows=[]
    guide=np.array([1.,0.,0.])
    for i,point in enumerate(curve):
        tangent=curve[min(i+1,len(curve)-1)]-curve[max(0,i-1)]
        tangent/=np.linalg.norm(tangent)
        guide=guide-tangent*np.dot(guide,tangent)
        if np.linalg.norm(guide)<.01:guide=np.cross(tangent,[0,0,1])
        guide/=np.linalg.norm(guide)
        cross=np.cross(tangent,guide)
        rows.append([point+widths[i]*(guide*math.cos(TAU*j/sides)+.57*cross*math.sin(TAU*j/sides))
                     for j in range(sides+1)])
    return rows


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
        vane[rows]+=.60*(offset-np.outer(offset@direction,direction))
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
    for pr in mesh['primitives']:
        if name=='rama' and materials[pr['material']]['name']=='Fletching': continue
        a=pr['attributes'];points=source.array(a['POSITION']).astype(float);normals=source.array(a['NORMAL']).astype(float)
        a['POSITION']=b.array(sculpt(points),'VEC3')
        a['NORMAL']=b.array(transport(points,normals),'VEC3')
    hair=Part();highlight=Part();gold=Part();amber=Part();cord=Part()
    # Locks emerge below the bound crown, follow the nape, then drape over the moving collar.
    # Overlap along the rear hairline lets the portrait turn while the lower tresses lag against the shoulder.
    mantle=[]
    for j in range(12):
        t=j/11
        row=[]
        for angle in np.linspace(math.pi*.48,math.pi*1.52,39):
            behind=max(0.,-math.cos(angle))
            radius=.080+.032*math.sin(t*2.35)+.007*t
            fringe=(.014*math.sin(8*angle+.28)+.008*math.cos(13*angle))*t**3
            y=1.832-(.219+.080*behind)*t+fringe
            x=(radius+.006*math.sin(t*8.+angle*6.))*math.sin(angle)
            z=radius*.95*math.cos(angle)-.026-.027*t
            row.append([x,y,z])
        mantle.append(row)
    hair.grid(mantle,0,along=2.5,across=1.,outward=np.array([0,0,-1]))
    for i in range(19):
        angle=math.pi*.50+math.pi*i/18
        length=.206+.088*math.sin(math.pi*i/18)+.024*math.sin(i*1.6)
        wave=i*1.58
        curve=[];width=[]
        for k in range(15):
            t=k/14
            radius=.096+.027*math.sin(t*math.pi*.88)+.011*t*t
            x=radius*math.sin(angle)+.007*t*math.sin(11*t+wave)
            z=.96*radius*math.cos(angle)-.026-.021*t-.007*math.sin(wave+t*12)*t
            y=1.813-length*t+.012*math.sin(angle)
            x+=.014*t*math.sin(8.1*t+wave)
            curve.append(np.array([x,y,z]))
            width.append((.0105+.0022*math.sin(i*1.44))*(.65+.42*math.sin(t*2.9))*(1.-.91*t**3))
        hair.grid(lock_rows(curve,width),0,closed=True)
        if i%2==0:
            ridge=[q+np.array([math.sin(angle),0.,math.cos(angle)])*w*.56 for q,w in zip(curve,width)]
            highlight.grid(lock_rows(ridge,[max(.00065,w*.13) for w in width],5),0,closed=True)
    # Two fine chased bands bind the crown. The side earrings swing with the head and clear the jaw.
    for dy in (0.,.007):
        crown=[]
        for j in range(45):
            a=TAU*j/44
            crown.append([.096*math.sin(a),1.800+dy+.012*math.cos(a),-.020+.100*math.cos(a)])
        gold.tube(crown,.0027,0,sides=6)
    for sx in (-1.,1.):
        gold.tube([[sx*(.092+.012*math.cos(a)),1.668+.017*math.sin(a),.018+.008*math.cos(a)] for a in np.linspace(0,TAU,19)],.0029,0,sides=6)
    head=lambda pos:[(bones['Head'],1.)]
    def draped(pos):
        y=pos[1]
        for high,low,upper,lower in [(1.79,1.695,'Head','BraidNape'),(1.695,1.605,'BraidNape','BraidMiddle'),(1.605,1.505,'BraidMiddle','BraidEnd')]:
            if y>=low:
                w=float(envelope(y,low,high))
                return [(bones[upper],w),(bones[lower],1.-w)]
        return [(bones['BraidEnd'],1.)]
    hair_material=ornament(b,materials,'MidnightHair',[.91,.84,.81])
    texture=len(b.doc['textures'])
    b.doc['textures'].append({'source':len(b.doc['images'])})
    b.doc['images'].append({'uri':'../../../actors/straight-fibre.webp'})
    materials[hair_material]['pbrMetallicRoughness']['baseColorTexture']={'index':texture}
    add_part(b,mesh,hair,hair_material,draped)
    add_part(b,mesh,highlight,ornament(b,materials,'HairFilament',[.055,.032,.018]),draped)
    add_part(b,mesh,gold,ornament(b,materials,'HeadGold',[.72,.44,.13],.57),head)
    # Two distinct bead sizes read as a hand-knotted mala in close-up, with a simple pendant.
    body=next(p for p in source.doc['meshes'][0]['primitives'] if materials[p['material']]['name']=='Skin')
    a=body['attributes'];flesh=sculpt(source.array(a['POSITION']))
    joint_ids=source.array(a['JOINTS_0']).astype(int); weights=source.array(a['WEIGHTS_0'])
    cover=[]
    for pr in source.doc['meshes'][0]['primitives']:
        if materials[pr['material']]['name'] not in ['Skin','Indigo','Drape','WovenGold','JourneyBrocade']: continue
        pos=sculpt(source.array(pr['attributes']['POSITION']))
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
    for src,dst in [('rama','rama-river'),('rama-court','rama-palace'),('rama-wedding','rama-marriage')]:
        dress(src,dst)
