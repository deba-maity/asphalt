import {routeStateAt} from "./route-motion.js";
import {nearestPointOnPath} from "./road-projection.js";

const clamp=(n,lo,hi)=>Math.max(lo,Math.min(hi,n));
export const roadblockOpening=2.1;

export function courseStation(world,distance) {
  const state=routeStateAt(world.sampleDistances,distance,0);
  const a=world.samples[state.index],b=world.samples[(state.index+1)%world.samples.length];
  const length=Math.hypot(b.x-a.x,b.z-a.z)||1;
  return {x:a.x+(b.x-a.x)*state.progress,z:a.z+(b.z-a.z)*state.progress,y:world.roadSurfaceY,
    fx:(b.x-a.x)/length,fz:(b.z-a.z)/length,index:state.index};
}

export function underCover(world,position,distance) {
  if(world.nearCrossStreet(position,6))return true;
  return world.tunnelSpans.some(tunnel=>{
    const gap=Math.abs(tunnel.center-distance)%world.courseLength;
    return Math.min(gap,world.courseLength-gap)<tunnel.half+12;
  });
}

export function selectRoadblocks(world, departureDistance) {
  const length=world.courseLength, count=world.controlRoute.length;
  const runLength=length-departureDistance+world.timingOffset;
  const stride=world.samples.length/count;
  const options=[];
  for(let i=0;i<world.samples.length;i+=2){
    const at=world.sampleDistances[i], progress=(at-departureDistance+length)%length;
    if(progress<270 || progress>runLength-240)continue;
    const section=i/stride;
    if(world.shortcutRoads.some(road=>section>=road.from-.30 && section<=road.to+.28))continue;
    const p=courseStation(world,at), before=courseStation(world,at-55), after=courseStation(world,at+23);
    if(before.fx*p.fx+before.fz*p.fz<.94 || after.fx*p.fx+after.fz*p.fz<.88 || underCover(world,p,at))continue;
    options.push({...p,distance:at,progress});
  }
  const blocks=[];
  for(const fraction of [.18,.47,.76]){
    let best=null;
    for(const p of options){
      if(blocks.some(other=>Math.abs(other.progress-p.progress)<runLength*.16))continue;
      if(!best || Math.abs(p.progress-runLength*fraction)<Math.abs(best.progress-runLength*fraction))best=p;
    }
    if(best)blocks.push({...best,openSide:blocks.length%2===0?1:-1,passed:false});
  }
  return blocks;
}

// Intersect the swept centre of the vehicle with the barricade plane. Local
// lateral distance is positive on the driver's right while driving forward.
export function blockCrossing(block,from,to) {
  const longitudinal=p=>(p.x-block.x)*block.fx+(p.z-block.z)*block.fz;
  const a=longitudinal(from),b=longitudinal(to);
  if(a>=0 || b<0 || a===b)return null;
  const t=-a/(b-a);
  const x=from.x+(to.x-from.x)*t-block.x,z=from.z+(to.z-from.z)*t-block.z;
  const lane=-x*block.fz+z*block.fx;
  return Math.abs(lane)<=14.4?lane:null;
}

// A salvo is tied to one painted patch of road. Its position and deck height
// stay fixed throughout the warning and burst, including when the driver turns.
export function spotlightTarget(world,player) {
  const pos=player.mesh.position, ahead=clamp(Math.max(0,player.speed)*2.4,0,106);
  if(Math.abs(player.speed)<3){
    const yaw=player.mesh.rotation.y;
    return {x:pos.x,y:player.surfaceY??pos.y,z:pos.z,fx:-Math.sin(yaw),fz:-Math.cos(yaw)};
  }
  const branch=player.roadBranch;
  let here,target;
  if(branch){
    const pts=branch.points,loc=nearestPointOnPath(pos,pts,false);
    let i=loc.index,part=loc.fraction,remaining=ahead;
    const direction=(a,b,t,j)=>{
      const length=Math.hypot(b.x-a.x,b.z-a.z)||1;
      return {x:a.x+(b.x-a.x)*t,z:a.z+(b.z-a.z)*t,y:branch.heightProfile[j]*(1-t)+branch.heightProfile[j+1]*t,fx:(b.x-a.x)/length,fz:(b.z-a.z)/length};
    };
    here=direction(pts[i],pts[i+1],part,i);
    for(;i<pts.length-1;i++,part=0){
      const segment=Math.hypot(pts[i+1].x-pts[i].x,pts[i+1].z-pts[i].z);
      if(remaining<=segment*(1-part) && segment>.01){
        target=direction(pts[i],pts[i+1],part+remaining/segment,i);break;
      }
      remaining-=segment*(1-part);
    }
    if(!target || world.nearCrossStreet(target,8))return null;
  }else{
    if(!Number.isFinite(player.courseDistance))return null;
    const at=(player.courseDistance+ahead)%world.courseLength;
    here=courseStation(world,player.courseDistance);target=courseStation(world,at);
    if(underCover(world,target,at))return null;
    for(const road of world.shortcutRoads){
      if(!road.elevated)continue;
      const hit=nearestPointOnPath(target,road.points,false);
      if(hit.distance<12 && road.heightProfile[hit.index]>target.y+2)return null;
    }
  }
  const lane=clamp(Math.round((-(pos.x-here.x)*here.fz+(pos.z-here.z)*here.fx)/3.6)*3.6,-6.8,6.8);
  target.lane=lane;
  target.x-=target.fz*lane;
  target.z+=target.fx*lane;
  return target;
}

export function inSpotlight(target,player) {
  const p=player.mesh.position,dx=p.x-target.x,dz=p.z-target.z;
  return Math.abs((player.surfaceY??p.y)-target.y)<1.6 &&
    Math.abs(-dx*target.fz+dz*target.fx)<2.65 && Math.abs(dx*target.fx+dz*target.fz)<10;
}
