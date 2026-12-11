// Extract the original rigged faces before bake-street-life.mjs simplifies
// them for the street. Pass the crew, commuter and getaway staging folders.
// Each close-up reuses its stage character’s skeleton, UVs and animation.
import {Document,NodeIO} from "@gltf-transform/core";
import {fitNeckline} from "./fit-cinema-neckline.mjs";
import {faceShapes} from "./cinema-face-shapes.mjs";
import {mkdir} from "node:fs/promises";
import {join} from "node:path";
import {fileURLToPath} from "node:url";

const [crewDir,driverDir,getawayDir,facialDir]=process.argv.slice(2);
if(!facialDir)throw Error("Pass the crew, commuter, getaway and original facial FBX directories.");
// Hair behind the ear line is anchored at the scalp. Both the solid
// silhouette and the fine alpha strands use the same bind-space falloff.
function addHairMotion(doc,mesh,primitive,buffer){
  const p=primitive.getAttribute("POSITION"),side=new Float32Array(p.getCount()*3),trail=side.slice();
  function smooth(x,lo,hi){const t=Math.max(0,Math.min(1,(x-lo)/(hi-lo)));return t*t*(3-2*t);}
  let active=0;
  for(let i=0;i<p.getCount();i++){
    const [,back,height]=p.getElement(i,[]);
    const free=smooth(back,9.1,15.4)*(1-smooth(height,151,168));
    if(free<.002)continue;
    side[i*3]=2.9*free;trail[i*3+1]=1.9*free;trail[i*3+2]=.68*free;
    active++;
  }
  if(active<4)return;
  for(const [name,delta] of [["hairSide",side],["hairTrail",trail]]){
    const positions=doc.createAccessor(name).setBuffer(buffer).setType("VEC3").setArray(delta).setSparse(true);
    primitive.addTarget(doc.createPrimitiveTarget(name).setAttribute("POSITION",positions));
  }
  mesh.setWeights(primitive.listTargets().map(()=>0));
}
const models=fileURLToPath(new URL("../src/models/",import.meta.url));
const io=new NodeIO(),folder=join(models,"portraits");
await mkdir(folder,{recursive:true});
for(const role of ["mira","vega","hana","sable","jules","noor","driver","courier"]){
  const driver=role==="driver",filename=(driver?"commuter":role)+".glb";
  const teller=role==="courier";
  const src=await io.read(join(driver?driverDir:teller?getawayDir:crewDir,filename));
  const live=await io.read(join(models,driver?"street-life":teller?"getaway":"crew",filename));
  const source=src.getRoot().listNodes().find(node=>node.getMesh() && node.getSkin());
  const target=live.getRoot().listNodes().find(node=>node.getMesh() && node.getSkin());
  const joints=source.getSkin().listJoints(),cast=target.getSkin().listJoints();
  const bind=source.getSkin().getInverseBindMatrices(),liveBind=target.getSkin().getInverseBindMatrices();
  const remap=joints.map((j,i)=>{
    const k=cast.findIndex(node=>node.getName()===j.getName());
    if(k<0)throw Error(role+" has no joint "+j.getName());
    if(bind.getElement(i,[]).some((v,n)=>Math.abs(v-liveBind.getElement(k,[])[n])>.001))throw Error(role+" bind differs at "+j.getName());
    return k;
  });
  const doc=new Document(),buffer=doc.createBuffer(),scene=doc.createScene();
  const animate=await faceShapes(facialDir,role);
  for(const primitive of source.getMesh().listPrimitives()){
    const surface=primitive.getMaterial().getName();
    const matching=target.getMesh().listPrimitives().find(p=>p.getMaterial().getName()===surface);
    if(!matching || !(surface.endsWith("_head") || surface.endsWith("_opacity") || surface.endsWith("_body")))continue;
    const copy=(src,indices=false)=>{
      const a=src.getArray();
      return doc.createAccessor().setType(src.getType()).setArray(indices?Uint8Array.from(a,v=>remap[v]):a.slice()).setNormalized(src.getNormalized()).setBuffer(buffer);
    };
    const dst=doc.createPrimitive();
    for(const name of primitive.listSemantics())dst.setAttribute(name,copy(primitive.getAttribute(name),name==="JOINTS_0"));
    dst.setIndices(copy(primitive.getIndices()));
    const mesh=doc.createMesh(surface).addPrimitive(dst);
    if(surface.endsWith("_head") || surface.endsWith("_opacity"))animate(doc,mesh,dst,buffer,surface);
    if(surface.endsWith("_head") && !driver && !teller)fitNeckline(doc,dst,matching,buffer);
    if(!driver && !teller && (surface.endsWith("_head") || surface.endsWith("_opacity")))addHairMotion(doc,mesh,dst,buffer);
    scene.addChild(doc.createNode(surface).setMesh(mesh));
  }
  await io.write(join(folder,role+".glb"),doc);
  console.log(role,doc.getRoot().listMeshes().map(m=>m.getName()+" "+m.listPrimitives()[0].getAttribute("POSITION").getCount()).join(", "));
}
