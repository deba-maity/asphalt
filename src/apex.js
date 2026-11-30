import { vehicleAsset } from "./vehicle-model.js";
const model=vehicleAsset(new URL("./models/apex.glb",import.meta.url).href);
export const loadApex=urgent=>model.load(urgent);

export function createApex(root,data,paint) {
  const bodies=[];
  const built=model.instance(root,data,paint,"Apex GT concept",34,(group,name,level)=>{
    bodies.push(group.getObjectByName(name+"_Chassis"));
    for(const axle of ["FL","FR","RL","RR"]){
      const prefix=name+"_Wheel_"+axle;
      const pivot=group.getObjectByName(prefix),spin=group.getObjectByName(prefix+"_Spin");
      data.wheels.push({pivot,spin,front:axle[0]==="F",radius:.384,lod:level});
    }
  });
  if(built){data.bodies=bodies;data.body=bodies[0];data.bodyRest=data.body.position.y;}
  return built;
}
