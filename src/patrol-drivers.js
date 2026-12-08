import {MathUtils} from "three";
import {advanceRoute,angleDelta,routeStateAt} from "./route-motion.js";
import {roadHalfWidth} from "./road-projection.js";
import {roadblockOpening} from "./pursuit-course.js";
import {engineAcceleration} from "./driving.js";

const clamp=MathUtils.clamp;
const wrap=(n,length)=>((n%length)+length)%length;
export const patrolGap=(driver,other,length)=>wrap(other-driver+length*.5,length)-length*.5;
const distanceAt=(distances,state)=>MathUtils.lerp(distances[state.index],distances[state.index+1],state.progress);
const hulls=new WeakMap();

function footprint(mesh) {
  if(!hulls.has(mesh)){
    const points=mesh.userData.footprint?.points || [{x:1,z:2.2}];
    hulls.set(mesh,{width:Math.max(...points.map(p=>Math.abs(p.x)))*mesh.scale.x,
      length:Math.max(...points.map(p=>Math.abs(p.z)))*mesh.scale.z});
  }
  return hulls.get(mesh);
}

// Evaluate the entire lane change, including the lane still occupied by the
// rear bumper. A driver alongside cannot disappear from the passing decision.
export function choosePatrolLane({lane,preferred,speed,halfWidth,halfLength,others,opening,previous}){
  const bound=roadHalfWidth-halfWidth-.45;
  const options=[preferred,lane,previous??lane,-6.5,0,6.5];
  const horizon=clamp(15+speed*1.55,25,90);
  let best=null;
  for(const option of options){
    const target=clamp(option,-bound,bound);
    let cost=Math.abs(target-preferred)*.64+Math.abs(target-lane)*.19+Math.abs(target-(previous??lane))*.15;
    let limit=Infinity;
    for(const other of others){
      if(other.gap>horizon || other.gap<-(other.length+halfLength+7))continue;
      const width=halfWidth+other.width+.50, nose=other.gap-other.length-halfLength;
      const lateral=Math.abs(other.lane-target);
      if(lateral<width){
        const closing=Math.max(0,speed-other.speed);
        cost+=(1-clamp(Math.max(0,nose)/(horizon+closing),0,1))*(10+closing*.65);
        if(other.gap>0)limit=Math.min(limit,Math.sqrt(other.speed**2+18*Math.max(0,nose-2.1)));
      }
      if(other.gap<=halfLength+other.length+4 && (other.lane-lane)*(other.lane-target)<=0 &&
        Math.abs(target-lane)>.15)cost+=38;
    }
    if(opening){
      const inset=roadblockOpening+halfWidth+.35;
      if(opening.side*target<inset)cost+=38*(1-clamp(opening.gap/120,0,.78));
      // Brake until the mirrors clear the nose of the barrier. Maintain a
      // passable gap for the getaway car where two lanes become one.
      if(opening.side*lane<inset)limit=Math.min(limit,Math.sqrt(20*Math.max(0,opening.gap-halfLength-1.6)));
    }
    if(!best || cost<best.cost)best={cost,lane:target,cap:limit};
  }
  // Braking during the transition uses the current lane even when the next
  // lane is clear. Release the limit as soon as both outlines clear.
  for(const other of others)if(other.gap>0 && other.gap<horizon &&
    Math.abs(other.lane-lane)<halfWidth+other.width+.22){
    const room=Math.max(0,other.gap-other.length-halfLength-1.05);
    best.cap=Math.min(best.cap,Math.sqrt(other.speed**2+22*room));
  }
  return best;
}

function branchRoute(world,road) {
  const distances=[0], points=road.points;
  for(let i=1;i<points.length;i++)distances.push(distances[i-1]+points[i].distanceTo(points[i-1]));
  const stride=world.samples.length/world.route.length;
  const entry=world.sampleDistances[world.authorSegmentToRouteIndex(road.from)*stride];
  const exit=world.sampleDistances[world.authorSegmentToRouteIndex(road.to)*stride];
  return {road,distances,length:distances.at(-1),entry,exit,arc:wrap(exit-entry,world.courseLength)};
}

function locateBranch(unit,world) {
  const cut=unit.patrolCut,{road,length,distances,entry,arc}=cut.route,points=road.points;
  const at=Math.min(length,cut.travel);
  while(cut.index<points.length-2 && distances[cut.index+1]<at)cut.index++;
  const i=cut.index,a=points[i],b=points[i+1],v=(at-distances[i])/(distances[i+1]-distances[i] || 1);
  const dx=b.x-a.x,dz=b.z-a.z,h=Math.atan2(-dx,-dz);
  const f=MathUtils.smoothstep(at,0,10),exitFade=MathUtils.smoothstep(length-at,0,12);
  const lane=unit.patrol.lane*exitFade, ox=lane*Math.cos(h),oz=-lane*Math.sin(h);
  unit.patrol.x=MathUtils.lerp(a.x,b.x,v)+MathUtils.lerp(cut.offsetX,ox,f);
  unit.patrol.z=MathUtils.lerp(a.z,b.z,v)+MathUtils.lerp(cut.offsetZ,oz,f);
  unit.patrol.heading=cut.heading+angleDelta(cut.heading,h)*f;
  world.alignRoadSurface(unit,road,{index:i,fraction:v});
  return wrap(entry+arc*(i+v)/(points.length-1),world.courseLength);
}

export class PatrolDrivers {
  constructor(world,difficulty) {
    this.world=world;
    this.reaction={easy:.34,medium:.24,hard:.16}[difficulty]??.24;
    this.sightRange={easy:75,medium:88,hard:102}[difficulty]??88;
    this.lastSeen=null;this.reacquiredUntil=0;
    this.branches=new Map(world.shortcutRoads.map(road=>[road,branchRoute(world,road)]));
  }

  spawnPosition(game,slot,station,lane){
    const world=this.world,base=station-(slot===0?46:73+slot*13);
    for(let offset=0;offset<world.courseLength;offset+=11)for(const side of [lane,-lane,0]){
      const path=routeStateAt(world.sampleDistances,base-offset,side);advanceRoute(world.samples,path,0);
      const clear=actor=>Math.hypot(actor.mesh.position.x-path.x,actor.mesh.position.z-path.z)>8.5;
      if(game.actors.every(clear) && world.traffic.every(clear))return path;
    }
    return null;
  }

  // Use the actual deck, heading and body dimensions to protect the last
  // metre of a pass. The slower route planner provides normal braking.
  clearStep(game,unit,laneChange,travel,dt){
    const own=footprint(unit.mesh),pos=unit.mesh.position,h=unit.patrol.heading;
    const si=Math.sin(h),co=Math.cos(h);
    let shift=laneChange,metres=travel;
    const check=other=>{
      if(other===unit || other===game.player)return;
      const p=other.mesh.position,dx=p.x-pos.x,dz=p.z-pos.z;
      if(dx*dx+dz*dz>16*16 || Math.abs(p.y-pos.y)>1.65)return;
      const ahead=-si*dx-co*dz,right=co*dx-si*dz, box=footprint(other.mesh);
      const angle=other.mesh.rotation.y-h,c=Math.abs(Math.cos(angle)),s=Math.abs(Math.sin(angle));
      const long=own.length+box.length*c+box.width*s+.36,wide=own.width+box.width*c+box.length*s+.32;
      if(Math.abs(ahead)<long+.5 && right*shift>0){
        shift=Math.sign(shift)*Math.min(Math.abs(shift),Math.max(0,Math.abs(right)-wide));
      }
      if(ahead>.02 && Math.abs(right-shift)<wide){
        const room=Math.max(0,ahead-long);
        metres=Math.min(metres,room);
        if(room<travel)unit.speed=Math.min(unit.speed,Math.max(0,other.speed||0)+room/Math.max(dt,.001));
      }
    };
    for(const other of game.actors)if(other.police)check(other);
    for(const other of this.world.traffic)check(other);
    return {shift,metres};
  }

  observation(game,unit,gap) {
    const p=game.player,path=unit.patrol,here=unit.mesh.position,there=p.mesh.position;
    const dx=there.x-here.x,dz=there.z-here.z,range=Math.hypot(dx,dz);
    const forward=-Math.sin(path.heading)*dx-Math.cos(path.heading)*dz;
    const branch=p.roadBranch || p.cut?.road || null,same=branch===(unit.patrolCut?.route.road??null);
    // A folded-back hairpin or a separate overhead deck can put two icons
    // close on the map even though the drivers cannot see one another.
    const visible=unit.disabledFor<=0 && range<=this.sightRange && forward>=-36
      && (same || Math.abs(here.y-there.y)<2.8)
      && (!same || Math.abs(gap)<27 || range>Math.abs(gap)*.82);
    if(visible){
      if(this.lastSeen && game.time-this.lastSeen.time>3.3)this.reacquiredUntil=game.time+1.8;
      this.lastSeen={time:game.time,station:p.courseDistance??this.world.mainLocation(p).distance,
        speed:Math.max(0,p.speed),branch};
    }
    unit.hasVisual=visible;
    return this.lastSeen;
  }

  snapshot(game,unit,station,gap) {
    const w=this.world,p=game.player,path=unit.patrol,cut=unit.patrolCut,slot=unit.patrolSlot;
    const report=this.observation(game,unit,gap);
    const age=report?game.time-report.time:Infinity,tracked=age<3.3;
    const branch=tracked?report.branch:null;
    const same=unit.hasVisual && branch===(cut?.route.road??null);
    const own=footprint(unit.mesh),others=[];
    const push=(actor,arc,lane,speed)=>{
      const delta=patrolGap(station,arc,w.courseLength);
      if(delta>100 || delta< -18)return;
      others.push({...footprint(actor.mesh),gap:delta,lane,speed:Math.max(0,speed)});
    };
    const aDistance=p.courseDistance??w.mainLocation(p).distance;
    let signedLane=unit.patrolLane,lateralVelocity=0;
    if(same){
      const center=cut?null:routeStateAt(w.sampleDistances,aDistance,0);
      if(center)advanceRoute(w.samples,center,0);
      const {x,z,heading}=center || path, c=Math.cos(heading),s=Math.sin(heading);
      signedLane=(cut?path.lane:0)+(p.mesh.position.x-x)*c-(p.mesh.position.z-z)*s;
      lateralVelocity=(p.velocityX??0)*c-(p.velocityZ??0)*s;
      if(slot!==0 && Math.abs(gap)<95)push(p,aDistance,signedLane,p.speed);
    }
    for(const actor of game.actors){
      if(actor===unit || !actor.police || actor.patrolCut?.route!==cut?.route)continue;
      const arc=actor.patrolCut?actor.patrolStation:distanceAt(w.sampleDistances,actor.patrol);
      if(Number.isFinite(arc))push(actor,arc,actor.patrol.lane,actor.speed);
    }
    if(!cut)for(const car of w.traffic)push(car,distanceAt(w.sampleDistances,car),car.lane,car.speed);
    let opening=null;
    if(!cut)for(const b of game.getaway.blocks){
      if(b.passed && game.time>=b.passedAt+(b.struckAt==null?3.2:1))continue;
      const ahead=wrap(b.distance-station,w.courseLength);
      if(ahead<103 && (!opening || ahead<opening.gap))opening={gap:ahead,side:b.openSide};
    }
    const regroup=unit.regroupTime>0,wing=slot===1 || slot===3;
    let mode=tracked?"chase":"search", preferred=unit.patrolLane, spacing=0;
    let chaseBranch;
    if(cut){
      preferred=clamp(path.lane,-2.5,2.5);mode="cut";
    } else if(branch){
      const candidate=this.branches.get(branch);
      const approach=candidate?wrap(candidate.entry-station,w.courseLength):Infinity;
      if(candidate && slot===0 && !regroup && approach<96 && gap>=-4 && gap<112){
        chaseBranch=candidate;preferred=0;mode="entry";
      } else {
        mode="merge";preferred=slot%2?-5.4:5.4;spacing=wing?-4:9+slot*2;
      }
    } else if(same && !regroup && Math.abs(gap)<58){
      const forecast=clamp(signedLane+clamp(lateralVelocity*(.44-this.reaction*.55),-2.1,2.1),-9,9);
      if(!slot){preferred=forecast;mode="close";}
      else if(wing){preferred=clamp(forecast+(slot===1?-1:1)*3.9,-7.4,7.4);spacing=slot===1?-4:6;mode="wing";}
      else {preferred=(slot===2?1:-1)*4.6;spacing=slot===2?12:19;mode="cover";}
    } else spacing=slot?5+slot*2:0;
    if(!regroup && same && tracked && !cut && !branch && Math.abs(p.speed)<9 && gap>-13 && gap<64 && unit.disabledFor<=0){
      // The first cruiser holds the bumper. A second pulls alongside the stopped vehicle.
      // Keep using the regular swept-body clearance and tyre-limited steering.
      const sideLane=signedLane+(slot%2?-1:1)*3.35;
      preferred=slot?clamp(sideLane,-8.0,8.0):signedLane;
      spacing=slot===0?3.6:slot===1?-2.8:slot===2?5.5:10;
      mode="contain";
    }
    if(regroup){preferred=unit.patrolLane;spacing=unit.regroupAhead?-12:14;mode="regroup";}
    if(opening && mode!=="contain"){preferred=opening.side*(5.6+.25*(slot%3));spacing=slot?10+slot*4:4;mode="barrier";}
    const plan=choosePatrolLane({lane:path.lane,preferred,speed:unit.speed,halfWidth:own.width,halfLength:own.length,
      others,opening,previous:unit.patrolPlan?.lane});
    if(cut)plan.lane=clamp(plan.lane,-4.1,4.1);
    return {...plan,spacing,mode,chaseBranch,tracked,report};
  }

  move(game,unit,dt) {
    const w=this.world,player=game.player,path=unit.patrol;
    let at=unit.patrolCut?unit.patrolStation:distanceAt(w.sampleDistances,path);
    const playerAt=player.courseDistance??w.mainLocation(player).distance;
    const gap=patrolGap(at,playerAt,w.courseLength),prevSpeed=unit.speed,prevLane=path.lane;
    const prevYaw=unit.mesh.rotation.y;
    unit.pursuitGap=gap;
    unit.regroupTime=Math.max(0,unit.regroupTime-dt);
    unit.thinkIn=(unit.thinkIn||0)-dt;
    if(!unit.patrolPlan || unit.thinkIn<=0){
      unit.patrolPlan=this.snapshot(game,unit,at,gap);
      unit.thinkIn=this.reaction*(1+(unit.patrolSlot%3)*.08);
    }
    const plan=unit.patrolPlan,loose=!!unit.patrolCut || !!w.gravelSegments?.[path.index];
    const skill=clamp(1+(unit.skill-.87)*.6,.88,1.16);
    const top=unit.spec.maxSpeed/5.7*(.78+(game.heat-1)*.041)*skill;
    const corner=unit.patrolCut?top*.76:(w.trafficLimits?.[path.index]??17)*3.2+8;
    const report=plan.report;
    const estimated=report?report.station+Math.min(3.3,Math.max(0,game.time-report.time))*report.speed:at;
    const reportedGap=patrolGap(at,estimated,w.courseLength);
    const pace=plan.tracked?report.speed+(reportedGap-plan.spacing)*.66:top*(.70+(unit.patrolSlot%3)*.045);
    const speedLimit=Math.min(top*(loose?.79:1),corner);
    let target=clamp(pace,0,speedLimit);
    if(plan.tracked && reportedGap< -25)target=Math.min(corner,top*.45);
    if(unit.regroupTime>0){
      // Finish an overtake after making contact on a bend. Slowing down to
      // fall behind while already ahead can pin both bumpers indefinitely.
      target=unit.regroupAhead ? Math.min(speedLimit,Math.max(target,8,player.speed+3))
        : Math.min(target,Math.max(0,player.speed-7));
    }
    if(unit.disabledFor>0)target=0;
    target=Math.min(target,plan.cap);
    const brake=5+unit.spec.braking*.12;
    unit.speed+=clamp(target-unit.speed,-brake*dt,engineAcceleration(unit.spec)*dt);
    const lane=unit.disabledFor>0?Math.sign(unit.patrolLane)*(unit.patrolCut?4.2:8.6):plan.lane;
    const change=Math.min(4.1,unit.speed*.42)*dt;
    const requested=clamp((lane-path.lane)*(1-Math.exp(-2.9*dt)),-change,change);
    const safe=this.clearStep(game,unit,requested,Math.max(0,(prevSpeed+unit.speed)*.5)*dt,dt);
    path.lane+=safe.shift;
    let travel=safe.metres;
    const previousCut=unit.patrolCut?.route;
    if(!unit.patrolCut && plan.chaseBranch && !unit.disabledFor){
      const route=plan.chaseBranch,remaining=wrap(route.entry-at,w.courseLength);
      if(remaining<=travel){
        advanceRoute(w.samples,path,remaining);travel-=remaining;
        unit.patrolCut={route,travel:0,index:0,heading:path.heading,
          offsetX:path.x-route.road.points[0].x,offsetZ:path.z-route.road.points[0].z};
        unit.thinkIn=0;
      }
    }
    if(unit.patrolCut){
      const cut=unit.patrolCut,available=cut.route.length-cut.travel;
      cut.travel+=Math.min(travel,available);at=locateBranch(unit,w);
      if(travel<available)travel=0;
      else{
        travel-=available;Object.assign(path,routeStateAt(w.sampleDistances,cut.route.exit,0));
        unit.patrolCut=null;unit.thinkIn=0;
      }
    }
    if(!unit.patrolCut){
      advanceRoute(w.samples,path,travel);w.alignRoadSurface(unit,null,null);at=distanceAt(w.sampleDistances,path);
    }
    unit.patrolStation=at;
    unit.mesh.position.set(path.x,unit.roadHeight,path.z);
    const lateral=previousCut===unit.patrolCut?.route?path.lane-prevLane:0;
    const yaw=path.heading-Math.atan2(lateral,Math.max(.04,unit.speed*dt));
    unit.mesh.rotation.y=prevYaw+angleDelta(prevYaw,yaw)*(1-Math.exp(-11*dt));
    const yawRate=angleDelta(prevYaw,unit.mesh.rotation.y)/Math.max(dt,.001);
    unit.acceleration=(unit.speed-prevSpeed)/Math.max(dt,.001);
    unit.onGravel=loose;
    Object.assign(unit.mesh.userData,{acceleration:unit.acceleration,yawRate,onGravel:loose});
    return clamp(Math.atan(2.7*yawRate/Math.max(2,unit.speed))/.35,-1,1);
  }
}
