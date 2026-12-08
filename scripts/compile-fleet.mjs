// Compile the attributed Vinish originals into independently streamed game rigs.
// node scripts/compile-fleet.mjs <directory of original GLBs> [slug ...]
import { readFile, mkdir } from "node:fs/promises";
import { resolve, join } from "node:path";
import { fileURLToPath } from "node:url";
import { Document, NodeIO } from "@gltf-transform/core";
import { MeshoptSimplifier } from "meshoptimizer";
import { Matrix3, Matrix4, Vector3 } from "three";
import { bakePrimitive, components } from "./mesh-bake.mjs";

const cars=["hot-hatchback","sport-sedan","wedge-supercar","classic-v8-fastback","electric-hypercar","rally-hatchback",
  "drag-coupe","gt-race-supercar","widebody-drift-coupe","hypercar","police-car",
  "monster-pickup","monster-muscle-car","monster-4x4","plated-sedan","armored-pickup","caged-suv"];
const bikes=["cruiser-motorcycle","enduro-motorcycle","cafe-racer","chopper","sport-motorcycle","adventure-motorcycle"];
const film=process.argv.includes("--film");
const names=process.argv.slice(3).filter(value=>value!=="--film");
const keys=names.length ? names : film?["hot-hatchback","sport-sedan"]:[...cars,...bikes];
const directory=process.argv[2];
if(!directory || keys.some(k=>!cars.includes(k)&&!bikes.includes(k))) throw Error("Pass the directory of source GLBs and optional supported slugs.");
const output=fileURLToPath(new URL(film?"../src/models/film-cars/":"../src/models/fleet/",import.meta.url));
await mkdir(output,{recursive:true});await MeshoptSimplifier.ready;
const io=new NodeIO();
const rotation=new Matrix4().makeRotationY(Math.PI);

function fixedRGB(material) {
  const color=material.getBaseColorFactor().slice(0,3), name=material.getName();
  if(!material.getBaseColorTexture()) return color;
  if(/Tyre_White/.test(name)) return [.72,.73,.66];
  if(/Tyre|Tread|Sidewall|Rubber|Grip/.test(name)) return [.023,.025,.026];
  if(/Carbon|Mesh_Hex|Plastic|Screen/.test(name)) return [.022,.029,.031];
  if(/Seat_Brown|Seat_Tooled|Seat_Tan|Trim_Tan/.test(name)) return [.14,.078,.045];
  if(/Seat|Belt|Carpet|Skin/.test(name)) return [.044,.050,.051];
  return [.13,.14,.145];
}

const closeFinishes=new Set(["Lens","Lens_Smoke","Lens_Clear","Projector","Alloy","Alloy_Dark","Chrome","Disc","Mirror","Tyre","Tread_Sport","Sidewall","Seat_Cloth","Seat","Skin","Screens","Carpet"]);
function surface(name,mat,primary,far,wheel,bike) {
  if(film && !far && closeFinishes.has(name))return "Film_"+name;
  if(["Lens","Lens_Red","Em_Cover","Lens_Clear"].includes(name)) return null; // Keep the diodes and reflectors inside these clear covers.
  if(name===primary) return "paint";
  if(name==="Em_Red" || name==="Em_Blue") return name==="Em_Red"?"policeRed":"policeBlue";
  if(/^(LED_Red|Lamp_Red)$/.test(name)) return "taillamp";
  if(/^(LED|Lamp_LED|Bulb)$/.test(name)) return far ? "surface" : "headlamp";
  if(far) return "surface";
  if(["Hazard","Plate_Worn","Scrap_Steel","Mx_Tread"].includes(name)) return name;
  if(name==="Glass" || name==="Glass_Car" || name==="Windscreen") return "glass";
  if(/Tyre|Tread|Sidewall/.test(name) && wheel && name!=="Tyre_White") return "tyre";
  if(name==="Plate" || name==="Plate_Car") return "plate";
  if(name==="Livery_Police" || name==="Livery_Num") return name;
  if(name==="Mesh_Hex" || name==="Mesh_Square") return "grille";
  if(name.startsWith("Paint_") || mat.getMetallicFactor()>.43 || /Chrome|Spoke|Polished|Alloy|Steel|Disc/.test(name)) return "metal";
  return "surface";
}
const carCabin=/^(Carpet|Headliner|Seat|Screen|Speaker|Belt|Pedal|Skin|Steering|Switch|Dash)/;
const barelyVisible=/^(Chassis|Spring|Damper|Bolt|Nipple|Pad|Wiper|Gasket|Frit|Lamp_Wall)/;
const v=new Vector3(),n=new Vector3(),xyz=[],uvElement=[];

function compileLevel(source,doc,buffer,root,level,build,settings) {
  const {bike,scale,primary,slug}=settings, far=level==="Street";
  const parts=new Map(), pivots=new Map(), geometry=new Map();
  for(const node of source.getRoot().listNodes()){
    const name=node.getName(),wheel=name.startsWith("Wheel_");
    if(!node.getMesh() || name==="Side_Stand" || (far && name==="Steering_Wheel")) continue;
    const world=rotation.clone().multiply(new Matrix4().fromArray(node.getWorldMatrix()));
    const normal=new Matrix3().getNormalMatrix(world);
    if(wheel || name==="Fork"){
      const center=new Vector3().setFromMatrixPosition(world).multiplyScalar(scale);
      pivots.set(name,center);
    }
    for(const prim of node.getMesh().listPrimitives()){
      const material=prim.getMaterial(),id=material.getName();
      if(!bike && ((far && carCabin.test(id)) || (!film || far) && /^(Pedal|Carpet|Speaker|Belt|Screens|Steering)/.test(id))) continue;
      if(far && barelyVisible.test(id)) continue;
      const mat=surface(id,material,primary,far,wheel,bike);
      if(!mat) continue;
      const fixed=mat==="metal" || mat==="surface";
      const textured=mat.startsWith("Film_") && !!(material.getBaseColorTexture() || material.getNormalTexture()) || mat==="plate" || mat==="grille" || mat.startsWith("Livery_") || mat==="Hazard" || mat==="Plate_Worn" || mat==="Scrap_Steel" || mat==="Mx_Tread" || (mat==="paint" && build.worn);
      const rgb=fixedRGB(material);
      if(far && id.startsWith("Glass")){rgb[0]=.022;rgb[1]=.046;rgb[2]=.060;}
      if(far && /^(LED|Lamp_LED|Bulb)$/.test(id)){rgb[0]=.78;rgb[1]=.91;rgb[2]=1;}
      const position=prim.getAttribute("POSITION"), normals=prim.getAttribute("NORMAL"), texcoord=prim.getAttribute("TEXCOORD_0");
      const srcIndices=prim.getIndices().getArray(), weights=[0,0,0];
      for(let i=0;i<position.getCount();i++){
        v.fromArray(position.getElement(i,xyz)).applyMatrix4(world).multiplyScalar(scale);
        weights[0]+=Math.abs(v.x);weights[1]+=v.y;weights[2]+=v.z;
        if(build.worn && !far && !wheel && Math.abs(v.z)<.13 && Math.abs(v.x)<.3 && !id.startsWith("Spike")) build.roofY=Math.max(build.roofY,v.y);
        if(bike && name==="Body" && id.startsWith("Seat") && Math.abs(v.x)<.20 && Math.abs(v.z-build.hipZ)<.19)
          build.saddle=Math.max(build.saddle,v.y);
        if(!far && !bike && id==="Exhaust" && v.z>1.5 && (!build.exhaust || v.z>build.exhaust[2]))
          build.exhaust=v.toArray();
      }
      // Source pivots can sit at the steering head, including rake. Axles and
      // fork geometry are flattened to world metres for independent steering.
      const hub=wheel?pivots.get(name):name==="Fork"?build.front:undefined;
      const brake=wheel && /^(Pad|Caliper)/.test(id);
      const group=brake?(far?"Body":name+"_Brake"):wheel?name:name==="Fork"?"Fork":"Body";
      const offset=group==="Body"?null:hub;
      if((id==="Grip" || (id==="Seat_Brown" && slug==="cafe-racer")) && name==="Fork")
        build.grip=weights.map(x=>x/position.getCount());
      const splits=[[group,offset,srcIndices]];
      if(build.aero && name==="Body" && id==="Carbon"){
        const stationary=[],moving=[];
        for(const solid of components(position.getArray(),srcIndices)){
          const blade=solid.hi[2]<-1.78 && solid.lo[1]>build.aero.y-.063;
          const dest=blade?moving:stationary;
          for(const i of solid.indices) dest.push(i);
        }
        splits.length=0;splits.push([group,offset,stationary],["Aero",build.aero,moving]);
      }
      for(const [mount,mountOffset,indices] of splits){
        if(!indices.length) continue;
        const key=mount+"/"+mat;
        if(!parts.has(key)) parts.set(key,{group:mount,mat,positions:[],normals:[],indices:[],vertices:new Map(),colors:fixed?[]:null,uvs:textured?[]:null});
        const part=parts.get(key);
        const remap=new Map();
        for(const i of new Set(indices)){
          v.fromArray(position.getElement(i,xyz)).applyMatrix4(world).multiplyScalar(scale);
          if(mountOffset) v.sub(mountOffset);
          n.fromArray(normals.getElement(i,xyz)).applyNormalMatrix(normal);
          const uv=textured&&texcoord ? texcoord.getElement(i,uvElement) : null;
          const hash=[v.x,v.y,v.z,n.x,n.y,n.z,...(fixed?rgb:[]),...(uv||[])].map(x=>Math.round(x*1e5)).join(",");
          let to=part.vertices.get(hash);
          if(to===undefined){
            to=part.positions.length/3;part.vertices.set(hash,to);
            part.positions.push(v.x,v.y,v.z);part.normals.push(n.x,n.y,n.z);
            if(fixed) part.colors.push(...rgb);
            if(textured) part.uvs.push(...(uv||[0,0]));
          }
          remap.set(i,to);
        }
        for(const idx of indices) part.indices.push(remap.get(idx));
      }
    }
  }
  const mounts=new Map();
  const parent=id=>{
    if(!mounts.has(id)){
      const node=doc.createNode(level+"_"+id);
      const point=id==="Fork"?build.front:id==="Aero"?build.aero:pivots.get(id);
      if(point) node.setTranslation(point.toArray());
      if(id==="Aero") parent("Body").addChild(node);
      else if(id.endsWith("_Brake")) parent(id.replace("_Brake","")+"_Pivot").addChild(node);
      else if(id.startsWith("Wheel_") && !id.endsWith("_Pivot")) parent(id+"_Pivot").addChild(node);
      else root.addChild(node);
      if(id.endsWith("_Pivot")) node.setTranslation(pivots.get(id.replace("_Pivot","")).toArray());
      if(id.startsWith("Wheel_") && !id.endsWith("_Pivot")) node.setTranslation([0,0,0]);
      mounts.set(id,node);
    }
    return mounts.get(id);
  };
  let triangles=0;
  for(const part of parts.values()){
    const small=part.group.includes("Wheel");
    const ratio=far ? (small ? .017 : .019) : film ? .94 : (small ? .064 : .125);
    const p=bakePrimitive(doc,buffer,part,build.mats.get(part.mat),ratio,far ? .13 : film ? .0006 : .035,far || !film && ["tyre","surface","metal"].includes(part.mat),far ? .035 : .00001);
    if(!p) continue;
    const node=parent(part.group);
    if(!geometry.has(node)){
      const mesh=doc.createMesh(part.group);node.setMesh(mesh);geometry.set(node,mesh);
    }
    geometry.get(node).addPrimitive(p);triangles+=p.getIndices().getCount()/3;
  }
  return triangles;
}

async function compile(slug){
  const source=await io.readBinary(await readFile(join(resolve(directory),slug+".glb")));
  const doc=new Document(),buffer=doc.createBuffer(),scene=doc.createScene(slug), mats=new Map();
  const sourceMats=source.getRoot().listMaterials(), bike=bikes.includes(slug), scale=bike?1.52:1;
  const primaries={"monster-pickup":"Mx_Orange","monster-muscle-car":"Mx_Red","monster-4x4":"Mx_Blue",
    "plated-sedan":"Rust_Blue","armored-pickup":"Rust_Red","caged-suv":"Rust_Teal","cruiser-motorcycle":"Paint_Teal","sport-motorcycle":"Paint_White","enduro-motorcycle":"Plastic_Red","adventure-motorcycle":"Paint_Sand"};
  const primary=primaries[slug] || sourceMats.find(m=>m.getName().startsWith("Paint_"))?.getName();
  const make=(id,r,m,c=[1,1,1])=>{const mat=doc.createMaterial("NS_"+id).setBaseColorFactor([...c,1]).setRoughnessFactor(r).setMetallicFactor(m);mats.set(id,mat);return mat;};
  make("paint",.27,.61);make("surface",.69,.14);make("metal",.33,.68);make("tyre",.84,.024,[.019,.022,.025]);
  make("glass",.14,.42,[.055,.105,.13]).setAlphaMode("BLEND").setBaseColorFactor([.04,.082,.102,.69]);
  make("headlamp",.23,.12,[.84,.92,1]).setEmissiveFactor([.65,.83,1]);
  make("taillamp",.23,.12,[.75,.012,.027]).setEmissiveFactor([.78,.008,.015]);
  make("policeRed",.25,.2,[.76,.014,.025]).setEmissiveFactor([1,.012,.02]);
  make("policeBlue",.25,.2,[.008,.09,.8]).setEmissiveFactor([.01,.12,1]);
  const textures=slug==="police-car" ? [["plate","Plate_Car"],["grille","Mesh_Square"],["Livery_Police","Livery_Police"],["Livery_Num","Livery_Num"]] : [["plate","Plate"],["grille","Mesh_Hex"]];
  for(const [id,sourceName] of textures){
    const mat=make(id,.57,.29),old=sourceMats.find(m=>m.getName()===sourceName)?.getBaseColorTexture();
    if(old){
      const t=doc.createTexture(sourceName).setMimeType(old.getMimeType()).setImage(old.getImage());mat.setBaseColorTexture(t);
      if(id==="grille") mat.setAlphaMode("MASK").setAlphaCutoff(.46);
    }
  }
  for(const id of ["Hazard","Plate_Worn","Scrap_Steel","Mx_Tread"]){
    const old=sourceMats.find(m=>m.getName()===id);
    if(!old)continue;
    const mat=make(id,old.getRoughnessFactor(),old.getMetallicFactor(),old.getBaseColorFactor().slice(0,3));
    const img=old.getBaseColorTexture();
    if(img)mat.setBaseColorTexture(doc.createTexture(id).setMimeType(img.getMimeType()).setImage(img.getImage()));
  }
  if(film){
    const copies=new Map();
    function texture(source){
      if(!copies.has(source))copies.set(source,doc.createTexture(source.getName()).setMimeType(source.getMimeType()).setImage(source.getImage()));
      return copies.get(source);
    }
    for(const src of sourceMats.filter(m=>closeFinishes.has(m.getName()))){
      const target=make("Film_"+src.getName(),src.getRoughnessFactor(),src.getMetallicFactor());
      target.setBaseColorFactor(src.getBaseColorFactor()).setEmissiveFactor(src.getEmissiveFactor());
      target.setAlphaMode(src.getAlphaMode()).setAlphaCutoff(src.getAlphaCutoff()).setDoubleSided(src.getDoubleSided());
      if(src.getBaseColorTexture())target.setBaseColorTexture(texture(src.getBaseColorTexture()));
      if(src.getNormalTexture())target.setNormalTexture(texture(src.getNormalTexture())).setNormalScale(src.getNormalScale());
    }
  }
  const worn=primary?.startsWith("Rust_");
  if(worn) {
    const normal=sourceMats.find(m=>m.getName()===primary).getNormalTexture();
    if(normal)mats.get("paint").setNormalTexture(doc.createTexture("Weathered paint").setMimeType(normal.getMimeType()).setImage(normal.getImage()));
  }
  const frontNode=source.getRoot().listNodes().find(n=>n.getName()==="Wheel_Front");
  const build={mats,worn,roofY:0,front:frontNode?new Vector3(...frontNode.getWorldTranslation()).applyMatrix4(rotation).multiplyScalar(scale):null};
  build.aero=slug==="wedge-supercar"?new Vector3(0,1.06,1.94):slug==="gt-race-supercar"?new Vector3(0,1.15,1.96):null;
  build.hipZ=["cruiser-motorcycle","chopper"].includes(slug) ? .55 : .37;
  build.saddle=-Infinity;
  const counts=[];
  for(const level of ["Showroom","Street"]){
    const root=doc.createNode(level);scene.addChild(root);
    counts.push(compileLevel(source,doc,buffer,root,level,build,{bike,scale,primary,slug}));
  }
  const rigInfo={};
  if(bike) {
    if(!build.grip || !Number.isFinite(build.saddle)) throw Error("Missing rider contact points: "+slug);
    Object.assign(rigInfo,{grip:build.grip,hipZ:build.hipZ,hipY:build.saddle+.11});
  }else if(build.exhaust) rigInfo.nozzle=build.exhaust;
  if(build.roofY>0)rigInfo.roofY=build.roofY;
  scene.setExtras(rigInfo);
  doc.getRoot().getAsset().copyright=source.getRoot().getAsset().copyright+"; Nightshift adaptation.";
  await io.write(join(output,slug+".glb"),doc);
  console.log(slug,...counts,build.grip?.map(x=>x.toFixed(3)).join("/")||"");
}
for(const slug of keys) await compile(slug);
