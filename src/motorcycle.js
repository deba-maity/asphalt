import * as THREE from "three";
import { vehicleAsset } from "./vehicle-model.js";
import { fleetModel } from "./fleet.js";
import { createRider } from "./rider.js";

import superbikeURL from "./models/superbike.glb?url&race-model";
import nakedURL from "./models/naked.glb?url&race-model";

const models={
  superbike:vehicleAsset(superbikeURL),
  naked:vehicleAsset(nakedURL),
};
// Centre of the rider's peg or floorboard top, measured on each source model
// in chassis coordinates. Passenger pegs are farther back.
const footrests={
  superbike:[.285,.655,.289],naked:[.293,.564,.213],
  "cruiser-motorcycle":[.302,.338,-.361],"chopper":[.344,.488,-.707],
  "enduro-motorcycle":[.277,.560,.274],"cafe-racer":[.309,.598,.494],
  "sport-motorcycle":[.321,.644,.486],"adventure-motorcycle":[.324,.583,.365],
};
export const loadMotorcycle=(kind,urgent)=>(models[kind]||fleetModel(kind)).load(urgent);

export function createMotorcycle(root,data,paint,materials) {
  const kind=data.spec.asset, original=Boolean(models[kind]), naked=kind==="naked", scale=1.52;
  const forks=[], bodies=[];
  const built=(models[kind]||fleetModel(kind)).instance(root,data,paint,data.spec.name,27,(group,name,level,rig)=>{
    bodies.push(group.getObjectByName(name+"_Body"));
    const fork=group.getObjectByName(name+"_Fork");
    forks.push(fork);
    for(const front of [true,false]){
      const axle=(front?"Front":"Rear");
      const prefix=name+(original?"_":"_Wheel_")+axle;
      const spin=group.getObjectByName(prefix);
      let pivot=group.getObjectByName(prefix+"_Pivot");
      if(!pivot) {
        pivot=new THREE.Group();
        pivot.position.copy(spin.position);spin.position.set(0,0,0);
        group.add(pivot);pivot.add(spin);
      }
      data.wheels.push({pivot,spin,front,radius:pivot.position.y,lod:level});
      if(!level && front) data.frontFork=pivot;
    }
    if(!level) {
      const grip=rig.grip || (naked?[.341*scale,1.083*scale,-.298*scale]:[.212*scale,.914*scale,-.392*scale]);
      data.gripWidth=grip[0];data.gripHeight=grip[1];data.gripOffset=grip[2]-fork.position.z;
      data.saddleY=rig.hipY;data.hipZ=rig.hipZ;data.footrest=footrests[kind];
    }
  });
  if(!built) return false;
  data.handlebars=forks[0];data.bikeParts={forks,bodies};
  const frame=new THREE.Group();
  frame.position.y=.64;root.add(frame);
  createRider(frame,data,materials);
  return true;
}
