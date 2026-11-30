import * as THREE from "three";
import { vehicleAsset } from "./vehicle-model.js";
import { createRider } from "./rider.js";

const models={
  superbike:vehicleAsset(new URL("./models/superbike.glb",import.meta.url).href),
  naked:vehicleAsset(new URL("./models/naked.glb",import.meta.url).href),
};
export const loadMotorcycle=kind=>models[kind].load();

export function createMotorcycle(root,data,paint,materials) {
  const kind=data.spec.asset, naked=kind==="naked", scale=1.52;
  const forks=[], bodies=[];
  const built=models[kind].instance(root,data,paint,naked?"Trellis street motorcycle":"Faired racing motorcycle",27,(group,name,level)=>{
    bodies.push(group.getObjectByName(name+"_Body"));
    const fork=group.getObjectByName(name+"_Fork");
    forks.push(fork);
    for(const front of [true,false]){
      const spin=group.getObjectByName(name+(front?"_Front":"_Rear"));
      const pivot=new THREE.Group();
      pivot.position.copy(spin.position);spin.position.set(0,0,0);
      group.add(pivot);pivot.add(spin);
      data.wheels.push({pivot,spin,front,radius:pivot.position.y,lod:level});
      if(!level&&front) data.frontFork=pivot;
    }
  });
  if(!built) return false;
  const grip=naked?[.341,1.083,.298]:[.212,.914,.392];
  data.handlebars=forks[0];
  data.gripWidth=grip[0]*scale;
  data.gripHeight=grip[1]*scale;
  data.gripOffset=-grip[2]*scale-data.handlebars.position.z;
  data.bikeParts={forks,bodies};
  const frame=new THREE.Group();
  frame.position.y=.64;root.add(frame);
  createRider(frame,data,materials);
  return true;
}
