import { vehicleAsset } from "./vehicle-model.js";

const urls=import.meta.glob("./models/fleet/*.glb",{eager:true,query:"?url&race-model",import:"default"});
const closeups=import.meta.glob("./models/film-cars/*.glb",{eager:true,query:"?url&race-model",import:"default"});
const assets=new Map();
export function filmFleet(slug){
  const url=closeups["./models/film-cars/"+slug+".glb"];
  if(!url)return null;
  if(!assets.has(url))assets.set(url,vehicleAsset(url));
  return assets.get(url);
}
export function fleetModel(slug) {
  if(!assets.has(slug)) {
    const url=urls["./models/fleet/"+slug+".glb"];
    assets.set(slug,vehicleAsset(url));
  }
  return assets.get(slug);
}

export function createFleetCar(root,data,paint,film=false) {
  const bodies=[],wings=[];
  const closeup=film?filmFleet(data.spec.asset):null;
  const model=closeup?.loaded?closeup:fleetModel(data.spec.asset);
  data.filmDetail=!!(closeup && model===closeup);
  const built=model.instance(root,data,paint,data.spec.name,29,(group,level,index,rig)=>{
    const body=group.getObjectByName(level+"_Body");
    bodies.push(body);
    const wing=body.getObjectByName(level+"_Aero");
    if(wing) wings.push(wing);
    for(const axle of ["FL","FR","RL","RR"]) {
      const name=level+"_Wheel_"+axle;
      const pivot=group.getObjectByName(name+"_Pivot"),spin=group.getObjectByName(name);
      data.wheels.push({pivot,spin,front:axle[0]==="F",radius:pivot.position.y,lod:index});
    }
    data.nozzle=rig.nozzle;data.roofY=rig.roofY;
  });
  if(built){
    data.bodies=bodies;data.body=bodies[0];data.bodyRest=data.body.position.y;
    if(wings.length){
      data.wings=wings;data.activeWing=wings[0];data.wingRest=wings[0].position.y;data.wingTravel=.015;
    }
  }
  return built;
}
