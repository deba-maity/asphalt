import * as THREE from "three";
import { loadModel } from "./model-loader.js";

// Cache the source geometry across garage previews, opponents and rematches.
// Only paint and active lights belong to a particular vehicle.
const waiting=[];
let loading=false;
function next(){
  if(loading || !waiting.length) return;
  loading=true;
  const {task,resolve,reject}=waiting.shift();
  Promise.resolve().then(task).then(resolve,reject).finally(()=>{
    loading=false;setTimeout(next,0);
  });
}
export function scheduleModelLoad(task,urgent=false) {
  return new Promise((resolve,reject)=>{
    const item={task,resolve,reject};
    if(urgent) waiting.unshift(item);else waiting.push(item);
    next();
  });
}

export function vehicleAsset(url) {
  let template, request;
  return {
    get loaded(){return !!template;},
    load(urgent=false){
      if(!request) request=scheduleModelLoad(()=>loadModel(url),urgent).then(gltf=>{
        template=gltf.scene;
        template.traverse(node=>{if(node.isMesh) node.material.userData.sharedVehicle=true;});
      }).catch(error=>{request=null;throw error;});
      return request;
    },
    instance(root,data,paint,name,distance,configure) {
      if(!template) return false;
      const lod=new THREE.LOD(), lamps=new Map();
      lod.name=name;root.add(lod);
      for(const [index,level] of ["Showroom","Street"].entries()){
        const group=template.getObjectByName(level).clone(true);
        lod.addLevel(group,index?distance:0,.15);
        configure(group,level,index,template.userData);
        group.traverse(node=>{
          if(!node.isMesh) return;
          node.userData.vehiclePart=true;
          const mat=node.material, id=mat.name;
          if(id==="NS_paint") {
            if(mat.normalMap) {
              paint.normalMap=mat.normalMap;paint.normalScale.set(.62,.62);
              paint.roughness=.53;paint.clearcoat=.29;
            }
            node.material=paint;
          }
          const strobe=id==="NS_policeRed" || id==="NS_policeBlue";
          if(!strobe && id!=="NS_headlamp" && id!=="NS_taillamp") return;
          if(!lamps.has(id)){
            const lamp=mat.clone();lamp.userData={disposeWithActor:true};
            if(strobe) {data.police??=[];data.police[id==="NS_policeBlue"?0:1]=lamp;}
            else (id==="NS_headlamp"?data.headLights:data.brakeLights).push(lamp);
            lamps.set(id,lamp);
          }
          node.material=lamps.get(id);
        });
      }
      data.detail=lod;data.asset=name;
      return true;
    },
  };
}
