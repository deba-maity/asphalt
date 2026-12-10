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
  superbike:[.334,.652,.176],naked:[.293,.564,.213],
  "cruiser-motorcycle":[.302,.338,-.361],"chopper":[.344,.488,-.707],
  "enduro-motorcycle":[.277,.560,.274],"cafe-racer":[.309,.598,.494],
  "sport-motorcycle":[.321,.644,.486],"adventure-motorcycle":[.324,.583,.365],
};
const rearFootrests={
  superbike:[.289,.727,.547],naked:[.289,.727,.547],
  "cruiser-motorcycle":[.299,.523,.699],"adventure-motorcycle":[.313,.871,.722],
  "enduro-motorcycle":[.302,.770,.762],"sport-motorcycle":[.323,.790,.926],
  "cafe-racer":[.310,.720,.887],chopper:[.345,.490,.850],
};
const accessoryPegs=new Set(["enduro-motorcycle","sport-motorcycle","cafe-racer","chopper"]);
const tube=new THREE.CylinderGeometry(1,1,1,12);
const up=new THREE.Vector3(0,1,0);

function fitPassengerPegs(root,peg,materials){
  const hardware=new THREE.Group();
  hardware.name="Passenger footrests";root.add(hardware);
  function strut(start,end,radius,material){
    const piece=new THREE.Mesh(tube,material),delta=end.clone().sub(start);
    piece.position.copy(start).lerp(end,.5);
    piece.scale.set(radius,delta.length(),radius);
    piece.quaternion.setFromUnitVectors(up,delta.normalize());
    piece.castShadow=true;piece.receiveShadow=true;hardware.add(piece);
  }
  const [x,y,z]=peg;
  for(const side of [-1,1]){
    const at=(dx,dy,dz)=>new THREE.Vector3(side*(x+dx),y+dy,z+dz);
    const hinge=at(-.070,-.022,0);
    strut(at(-.155,.135,-.12),hinge,.018,materials.chrome);
    strut(at(-.135,.100,.095),hinge,.013,materials.chrome);
    strut(hinge,at(.078,-.022,0),.017,materials.chrome);
    strut(at(-.048,-.022,0),at(.062,-.022,0),.022,materials.rubber);
  }
  return hardware;
}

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
      data.saddleY=rig.hipY;data.hipZ=rig.hipZ;data.footrest=footrests[kind];data.rearFootrest=rearFootrests[kind];
    }
  });
  if(!built) return false;
  if(accessoryPegs.has(kind))data.passengerPegHardware=fitPassengerPegs(root,data.rearFootrest,materials);
  data.handlebars=forks[0];data.bikeParts={forks,bodies};
  const frame=new THREE.Group();
  frame.position.y=.64;root.add(frame);
  createRider(frame,data,materials);
  return true;
}
