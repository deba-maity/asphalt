import * as THREE from "three";
import { GLTFLoader } from "three/addons/loaders/GLTFLoader.js";

// Cache the source geometry across garage previews, opponents and rematches.
// Only paint and active lights belong to a particular vehicle.
export function vehicleAsset(url) {
  let template, request;
  return {
    load(){
      if(!request) request=new GLTFLoader().loadAsync(url).then(gltf=>{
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
        configure(group,level,index);
        group.traverse(node=>{
          if(!node.isMesh) return;
          node.userData.vehiclePart=true;
          const mat=node.material, id=mat.name;
          if(id==="NS_paint") node.material=paint;
          if(id!=="NS_headlamp" && id!=="NS_taillamp") return;
          if(!lamps.has(id)){
            const lamp=mat.clone();lamp.userData.disposeWithActor=true;
            (id==="NS_headlamp"?data.headLights:data.brakeLights).push(lamp);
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
