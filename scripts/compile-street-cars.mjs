// Reuse the credited fleet models for kerbside parking and road traffic.
// These small, synchronous rigs are ready when the district first appears.
import { NodeIO, Document } from "@gltf-transform/core";
import { MeshoptSimplifier } from "meshoptimizer";
import { writeFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { bakePrimitive } from "./mesh-bake.mjs";

const io=new NodeIO(), bundle={};
await MeshoptSimplifier.ready;
const binary=array=>Buffer.from(array.buffer,array.byteOffset,array.byteLength).toString("base64");
for(const [key,slug] of [["coupe","classic-v8-fastback"],["hatch","rally-hatchback"]]){
  const path=fileURLToPath(new URL("../src/models/fleet/"+slug+".glb",import.meta.url));
  const gltf=await io.read(path), doc=new Document(),buffer=doc.createBuffer(),mat=doc.createMaterial();
  const rigs=[];
  for(const mount of ["Body","Wheel_FL","Wheel_FR","Wheel_RL","Wheel_RR"]){
    const node=gltf.getRoot().listNodes().find(n=>n.getName()==="Street_"+mount);
    const positions=[],normals=[],indices=[],colors=[];
    for(const prim of node.getMesh().listPrimitives()){
      const material=prim.getMaterial(), main=material.getName()==="NS_paint";
      const vertex=prim.getAttribute("POSITION"),normal=prim.getAttribute("NORMAL"),color=prim.getAttribute("COLOR_0");
      const first=positions.length/3;
      for(let i=0;i<vertex.getCount();i++){
        positions.push(...vertex.getElement(i,[]));normals.push(...normal.getElement(i,[]));
        // Reserved magenta identifies the paintable body panels after simplification.
        colors.push(...(main?[1,0,1]:color?color.getElement(i,[]):material.getBaseColorFactor().slice(0,3)));
      }
      for(const i of prim.getIndices().getArray()) indices.push(first+i);
    }
    const p=bakePrimitive(doc,buffer,{positions,normals,indices,colors},mat,mount==="Body" ? .37 : .31,.12,true,.012);
    const pos=p.getAttribute("POSITION").getArray(),nor=p.getAttribute("NORMAL").getArray();
    const point=node.getWorldTranslation().map(v=>Math.round(v*1000)/1000);
    rigs.push({mount,point,position:binary(Int16Array.from(pos,v=>Math.round(v*1000))),
      normal:binary(Int8Array.from(nor,v=>Math.round(v*127))),color:binary(p.getAttribute("COLOR_0").getArray()),
      index:binary(Uint16Array.from(p.getIndices().getArray()))});
  }
  bundle[key]=rigs;
}
const output=new URL("../src/models/street-traffic.json",import.meta.url);
await writeFile(output,JSON.stringify(bundle)+"\n");
console.log("Street traffic geometry",JSON.stringify(bundle).length,"bytes");
