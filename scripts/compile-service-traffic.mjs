// Compile the original Vinish City Bus and Panel Van for distant street use.
import { Document, NodeIO } from "@gltf-transform/core";
import { MeshoptSimplifier } from "meshoptimizer";
import { Vector3, Matrix3, Matrix4 } from "three";
import { join } from "node:path";
import { bakePrimitive } from "./mesh-bake.mjs";
import { writeFile } from "node:fs/promises";

const directory=process.argv[2];
if(!directory) throw Error("Pass the directory with city-bus.glb and panel-van.glb");
const io=new NodeIO(),bundle={};await MeshoptSimplifier.ready;
const binary=a=>Buffer.from(a.buffer,a.byteOffset,a.byteLength).toString("base64");
const hidden=/^(Grab|Seat|Strap|Screen|Belt|Pedal|Chassis|Damper|Bolt|Nut|Headliner|Lining|Floor|Ply|Tape|Crate|Carton|Steering|Drum)/;
const v=new Vector3(),n=new Vector3(),out=[];
for(const [type,file,scale] of [["bus","city-bus",.90],["van","panel-van",.96]]){
  const gltf=await io.read(join(directory,file+".glb"));
  const parts=new Map(),doc=new Document(),buffer=doc.createBuffer(),material=doc.createMaterial();
  for(const node of gltf.getRoot().listNodes()){
    const name=node.getName();if(!node.getMesh() || name==="Steering_Wheel") continue;
    const matrix=new Matrix4().makeRotationY(Math.PI).multiply(new Matrix4().fromArray(node.getWorldMatrix()));
    const normal=new Matrix3().getNormalMatrix(matrix), wheel=/^Wheel_(Front|Rear)_([LR])$/.exec(name);
    const mount=wheel?"Wheel_"+wheel[1][0]+wheel[2]:"Body";
    const pivot=wheel?new Vector3().setFromMatrixPosition(matrix).multiplyScalar(scale):new Vector3();
    if(!parts.has(mount)) parts.set(mount,{mount,pivot,positions:[],normals:[],indices:[],colors:[]});
    const part=parts.get(mount);
    for(const prim of node.getMesh().listPrimitives()){
      const mat=prim.getMaterial(),id=mat.getName();
      if(hidden.test(id)||["Lens","Lens_Dim","Glass_Clear"].includes(id)) continue;
      const base=mat.getBaseColorFactor().slice(0,3);
      const pos=prim.getAttribute("POSITION"),nor=prim.getAttribute("NORMAL");
      const start=part.positions.length/3;
      for(let i=0;i<pos.getCount();i++){
        v.fromArray(pos.getElement(i,out)).applyMatrix4(matrix).multiplyScalar(scale);
        n.fromArray(nor.getElement(i,out)).applyNormalMatrix(normal);
        let rgb=base;
        if(id==="Paint_White") rgb=[1,0,1];
        else if(id==="Livery_City") rgb=v.y<.95?[.043,.150,.204]:[.60,.64,.64];
        else if(id.startsWith("Glass")) {
          const cabin=.5+.5*Math.sin(v.z*3.1+v.x*.4);
          rgb=[.12+cabin*.075,.16+cabin*.062,.18+cabin*.045];
        }else if(id==="Signs" || id==="Lamp_Amber") rgb=[.86,.43,.11];
        else if(id==="Lamp_Red") rgb=[.83,.035,.026];
        else if(/^(LED|Projector|Reflector|Light)$/.test(id)) rgb=[.90,.92,.82];
        else if(/Tyre|Tread|Sidewall|Rubber/.test(id)) rgb=[.025,.028,.03];
        else if(mat.getBaseColorTexture()) rgb=/Roof|Metal|Steel|Rim|Alu/.test(id)?[.28,.30,.31]:[.045,.056,.061];
        v.sub(pivot);part.positions.push(v.x,v.y,v.z);part.normals.push(n.x,n.y,n.z);part.colors.push(...rgb);
      }
      for(const i of prim.getIndices().getArray()) part.indices.push(start+i);
    }
  }
  const result=[];
  for(const part of parts.values()){
    const p=bakePrimitive(doc,buffer,part,material,part.mount==="Body" ? .008 : .003,.32,true,.035);
    const position=p.getAttribute("POSITION").getArray(),normal=p.getAttribute("NORMAL").getArray();
    result.push({mount:part.mount,point:part.pivot.toArray(),position:binary(Int16Array.from(position,x=>Math.round(x*1000))),
      normal:binary(Int8Array.from(normal,x=>Math.round(x*127))),color:binary(p.getAttribute("COLOR_0").getArray()),
      index:binary(Uint16Array.from(p.getIndices().getArray()))});
  }
  if(result[0].mount!=="Body" || result.length!==5) throw Error("Incomplete service rig: "+file);
  bundle[type]=result;
}
const target=new URL("../src/models/service-traffic.json",import.meta.url);
await writeFile(target,JSON.stringify(bundle)+"\n");
console.log("Service vehicles",JSON.stringify(bundle).length,"bytes");
