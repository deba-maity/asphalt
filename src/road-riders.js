import {Vector3,Quaternion} from "three";
import {getawayProps} from "./getaway-props.js";
import {getawayCastMember,getawayPerformer} from "./getaway-cast.js";
import {motorcyclePerformance} from "./motorcycle-performance.js";

// Keep the pub and road cast continuous. The contact rig still drives the
// suspension, grip and peg positions underneath the skinned characters.
export function dressRoadBike(bike,driver="driver",passenger=null){
  const data=bike.userData,rider=data.rider;
  if(!rider)return;
  if(data.roadCast?.driver===driver && data.roadCast?.passenger===passenger)return data.roadCast;
  data.roadCast?.dispose();
  const riding=motorcyclePerformance(bike),actors=[null,null],proxy=rider.group.children.slice();
  const pillion=data.pillion;let closed=false,lastTime=0;
  const cargo=pillion && driver==="lookout" && passenger==="courier"?getawayProps():null;
  const handle=new Vector3(),bagSize=new Vector3(),bagFrame=new Quaternion();
  if(cargo){pillion.add(cargo.bag);cargo.setOpen(0);cargo.bag.visible=false;}
  function carry(){
    riding.bagHandle(handle);
    (data.leanRig??data.roadRig).getWorldQuaternion(bagFrame);
    cargo.bag.position.set(0,-.246,0).applyQuaternion(bagFrame).add(handle);pillion.worldToLocal(cargo.bag.position);
    pillion.getWorldQuaternion(cargo.bag.quaternion).invert().multiply(bagFrame);
    pillion.getWorldScale(bagSize);cargo.bag.scale.set(1/bagSize.x,1/bagSize.y,1/bagSize.z);
    if(actors[1]?.root.visible){
      actors[1].reachFor("R",handle);actors[1].grasp("R",1);
    }
  }
  const state={driver,passenger,actors,update(time){
    lastTime=time;
    if(cargo)cargo.bag.visible=!!(bike.visible && rider.lod.visible && pillion?.visible);
    if(!bike.visible || !rider.lod.visible)return;
    const near=rider.lod.getCurrentLevel()===0;
    if(actors[1] && pillion){actors[1].root.visible=near;pillion.userData.proxy.visible=!near;}
    if(near)for(let i=0;i<actors.length;i++)if(actors[i] && (!i || pillion?.visible))riding.perform(actors[i],!!i,1,time);
    if(cargo?.bag.visible)carry();
  },dispose(){
    closed=true;cargo?.dispose();
    for(const actor of actors)actor?.dispose();
    for(const obj of proxy)obj.visible=true;
    if(pillion?.userData.proxy)pillion.userData.proxy.visible=true;
    if(data.roadCast===state)data.roadCast=null;
  }};
  data.roadCast=state;
  state.ready=Promise.all([driver,passenger].map((role,i)=>{
    if(!role || (i && !pillion))return;
    const load=cargo?getawayCastMember:getawayPerformer;
    return load(role,false).then(actor=>{
      if(closed){actor.dispose();return;}
      const parent=i?pillion:rider.group;parent.add(actor.root);actors[i]=actor;
      if(cargo)cargo.dress(actor);
      actor.root.name=i?"Pillion · "+role:"Rider · "+role;
      riding.perform(actor,!!i,1,lastTime);
      if(i)pillion.userData.proxy.visible=false;else for(const obj of proxy)obj.visible=false;
    }).catch(()=>{});
  }));
  return state;
}
