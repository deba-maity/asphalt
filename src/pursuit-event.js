import {PatrolDrivers} from "./patrol-drivers.js";
import * as THREE from "three";
import {makeSceneryKit} from "./district-landmarks.js";
import {buildAircraft} from "./pursuit-aircraft.js";
import {blockCrossing, courseStation, inSpotlight, roadblockOpening, selectRoadblocks, spotlightTarget, underCover} from "./pursuit-course.js";

import {GetawayBoarding} from "./getaway-boarding.js";
import {gridSeconds,releaseSeconds,pickupDuration,dismountSeconds} from "./getaway-timeline.js";
export {pickupDuration} from "./getaway-timeline.js";

const clamp=THREE.MathUtils.clamp;
const sweepSeconds=2.4, burstSeconds=.84;

function barrierTexture(world) {
  const canvas=document.createElement("canvas");canvas.width=384;canvas.height=64;
  const ctx=canvas.getContext("2d");
  ctx.fillStyle="#d8d4ba";ctx.fillRect(0,0,384,64);
  ctx.fillStyle="#ed7d31";
  for(let x=-64;x<450;x+=72) {
    ctx.beginPath();ctx.moveTo(x,0);ctx.lineTo(x+34,0);ctx.lineTo(x-6,64);ctx.lineTo(x-40,64);ctx.fill();
  }
  ctx.fillStyle="#333b3f";ctx.fillRect(0,0,384,5);ctx.fillRect(0,59,384,5);
  for(const x of [8,376])for(const y of [10,54]){ctx.fillStyle="#555a57";ctx.fillRect(x-2,y-2,4,4);}
  const map=new THREE.CanvasTexture(canvas);map.colorSpace=THREE.SRGBColorSpace;
  return world.material({map,roughness:.7,metalness:.13});
}

function makeBlock(world,kit,block,materials) {
  const barrier=kit.assembly(world.group,"Patrol barricade");
  const s=block.openSide;
  barrier.group.position.set(block.x,world.roadSurfaceY,block.z);
  barrier.group.rotation.y=Math.atan2(-block.fx,-block.fz);
  const {stripes,metal,black,amber}=materials;
  const low=s>0?-10.4:-roadblockOpening,high=s>0?roadblockOpening:10.4;
  const half=(high-low)/2, midpoint=(low+high)/2;
  for(const center of [midpoint-half/2,midpoint+half/2]) {
    for(const y of [.62,1.12])barrier.box(stripes,[center,y,0],[half-.12,.34,.16]);
    for(const x of [center-half*.32,center+half*.32]){
      barrier.box(black,[x,.11,0],[.51,.22,1.03]);
      barrier.bar(metal,[x,.17,.39],[x,1.46,0],.071);
      barrier.bar(metal,[x,.17,-.39],[x,1.46,0],.071);
      barrier.add(kit.pipe,amber,[x,1.51,0],[.105,.16,.105]);
    }
  }
  barrier.finish();
  return barrier.group;
}

function bankForecourt(world,kit,line,materials) {
  const booth=kit.assembly(world.group,"Meridian Reserve night deposit");
  const side=new THREE.Vector3(-line.forward.z,0,line.forward.x);
  booth.group.position.copy(line.point).addScaledVector(side,13.85).addScaledVector(line.forward,3.6);
  booth.group.rotation.y=Math.atan2(-line.forward.x,-line.forward.z);
  const shell=world.material({color:0x2f4543,metalness:.34,roughness:.55});
  const cream=world.material({color:0xc0b8a4,roughness:.72});
  const screen=world.basic({color:0x9bdac6,toneMapped:false});
  const alarm=world.basic({color:0xff5948,toneMapped:false});
  booth.box(cream,[0,.10,0],[3.45,.20,2.65]);
  booth.box(shell,[.72,1.47,0],[.57,2.82,2.12]);
  booth.box(shell,[-.28,2.86,0],[2.55,.18,2.49]);
  booth.box(materials.metal,[.34,1.23,-.11],[.34,1.45,1.01]);
  booth.box(screen,[.15,1.67,-.11],[.04,.37,.57]);
  booth.box(materials.black,[.13,1.11,-.11],[.12,.06,.67]);
  for(const z of [-.86,.86])booth.add(kit.pipe,alarm,[-1.28,2.87,z],[.13,.12,.13]);
  booth.finish();
  const sign=booth.group.position.clone().addScaledVector(side,.72);
  sign.y+=2.12;
  world.addPanel(sign,booth.group.rotation.y,"MERIDIAN RESERVE","NIGHT DEPOSIT",2.42,1.04);
}

// Feather the footprint into the road. The centre stays readable over both asphalt and dirt.
function searchlightTexture() {
  const canvas = document.createElement("canvas");
  canvas.width = canvas.height = 64;
  const ctx = canvas.getContext("2d");
  const glow = ctx.createRadialGradient(32,32,2,32,32,32);
  glow.addColorStop(0,"rgba(255,255,255,.94)");
  glow.addColorStop(.54,"rgba(255,255,255,.75)");
  glow.addColorStop(.83,"rgba(255,255,255,.22)");
  glow.addColorStop(1,"rgba(255,255,255,0)");
  ctx.fillStyle = glow;ctx.fillRect(0,0,64,64);
  return new THREE.CanvasTexture(canvas);
}

function targetMark(world,map) {
  const root = new THREE.Group();
  const paint = world.basic({map,color:0xffd59a,transparent:true,opacity:.5,depthWrite:false,toneMapped:false});
  const disk = new THREE.Mesh(world.trackGeometry(new THREE.PlaneGeometry(2,2)),paint);
  disk.rotation.x=-Math.PI/2;disk.scale.set(4.2,13.6,1);disk.position.y=.07;
  root.add(disk);root.visible=false;root.name="Air patrol warning";
  world.group.add(root);
  return {root,paint};
}

function extractionPad(world,kit) {
  const pad=kit.assembly(world.group,"Kite Two landing lights");
  const forward=world.finishForward,line=world.finishLine;
  // The line of approach lights is the scoring plane. The pilot sets down
  // just beyond the stopped car, with clear space for the rotors.
  const side=new THREE.Vector3(-forward.z,0,forward.x);
  pad.group.position.copy(line).addScaledVector(forward,9.4).addScaledVector(side,2.7);
  pad.group.position.y=world.roadSurfaceY+.08;
  pad.group.rotation.y=world.finishYaw;
  const mint=world.basic({color:0x94ffe2,toneMapped:false});
  const white=world.basic({color:0xf6e3b4,toneMapped:false});
  const ring=new THREE.Mesh(world.trackGeometry(new THREE.RingGeometry(3.45,3.68,48).rotateX(-Math.PI/2)),mint);
  pad.group.add(ring);
  for(const x of [-.96,.96])pad.box(white,[x,.012,0],[.34,.023,3.1]);
  pad.box(white,[0,.012,0],[2.20,.023,.36]);
  for(const x of [-5.40,5.40])for(const z of [-4.4,0,4.4])
    pad.add(kit.pipe,mint,[x,.08,z],[.23,.12,.23]);
  for (const x of [-10,-7,-4,4,7,10]) pad.box(mint,[x+2.7,.015,-9.4],[1.2,.025,.23]);
  pad.finish();pad.group.visible=false;
  return pad.group;
}

function streaks(world) {
  const positions=new Float32Array(4*3);
  const geometry=world.trackGeometry(new THREE.BufferGeometry());
  geometry.setAttribute("position",new THREE.BufferAttribute(positions,3).setUsage(THREE.DynamicDrawUsage));
  geometry.setIndex([0,1,2,0,2,3]);
  const material=world.basic({color:0xffcf7d,transparent:true,opacity:.94,side:THREE.DoubleSide,depthWrite:false,toneMapped:false});
  const lines=new THREE.Mesh(geometry,material);
  lines.frustumCulled=false;lines.visible=false;lines.name="Air patrol tracers";world.group.add(lines);
  return lines;
}

export class Getaway {
  constructor(world,difficulty) {
    this.world=world;
    this.crew=new GetawayBoarding(world);
    this.drivers=new PatrolDrivers(world,difficulty);
    const kit=makeSceneryKit(world);
    const materials={stripes:barrierTexture(world),metal:world.material({color:0x647179,roughness:.61,metalness:.45}),
      black:world.material({color:0x323435,roughness:.87}),amber:world.basic({color:0xffc461,toneMapped:false})};
    this.departureGate=world.map.getaway.departureGate;
    const sample=this.departureGate*world.samples.length/world.route.length;
    this.departureDistance=world.sampleDistances[sample];
    bankForecourt(world,kit,world.gateLines[this.departureGate],materials);
    this.startFraction=(this.departureDistance-world.timingOffset)/world.courseLength;
    this.blocks=selectRoadblocks(world,this.departureDistance);
    for(const block of this.blocks)block.mesh=makeBlock(world,kit,block,materials);
    this.patrol=buildAircraft(world);
    this.pickup=buildAircraft(world,true);
    this.pad=extractionPad(world,kit);
    const spotlightMap=searchlightTexture();
    this.mark=targetMark(world,spotlightMap);this.lines=streaks(world);
    const cone=world.trackGeometry(new THREE.ConeGeometry(1,1,18,1,true));
    this.beam=new THREE.Mesh(cone,world.basic({color:0xffe8b7,transparent:true,opacity:.080,side:THREE.DoubleSide,depthWrite:false}));
    this.beam.visible=false;this.beam.name="Patrol searchlight";world.group.add(this.beam);
    this.beamEnd=new THREE.Vector3();this.beamAxis=new THREE.Vector3();this.up=new THREE.Vector3(0,1,0);
    this.target=null;this.salvoTime=0;this.nextSalvo=8;
    this.trackingTime=0;this.airContact=false;this.airReportAt=0;this.sweep=new THREE.Vector3();
    this.aimWish=new THREE.Vector3();this.impactPoint=new THREE.Vector3();
    const poolMat=world.basic({map:spotlightMap,color:0xf3e9ca,transparent:true,opacity:.40,depthWrite:false,toneMapped:false});
    this.lightPool=new THREE.Mesh(world.trackGeometry(new THREE.PlaneGeometry(2,2)),poolMat);
    this.lightPool.name="Air patrol light footprint";this.lightPool.scale.set(4.9,6.4,1);this.lightPool.rotation.x=-Math.PI/2;
    this.lightPool.visible=false;world.group.add(this.lightPool);
    this.interval={easy:16,medium:13,hard:10}[difficulty]??13;
    this.damage={easy:5,medium:7,hard:9}[difficulty]??7;
    this.blocksCleared=0;this.blocksHit=0;
    this.bursts=0;this.airHits=0;
    this.focus=new THREE.Vector3();this.desired=new THREE.Vector3();this.view=new THREE.Vector3();
    this.pickupTime=0;this.notice="";this.noticeUntil=0;this.nextBlock=null;
  }

  departure(game){
    const t=gridSeconds+releaseSeconds-game.countdown;
    if(t>=0 && t<releaseSeconds)this.crew.stage(game,t,false);
    else if(t>=releaseSeconds)this.crew.stow();
  }

  dispose(){this.crew.dispose();}

  blocksAt(game,previous) {
    const p=game.player, pos=p.mesh.position, s=p.courseDistance;
    this.nextBlock=null;
    for(const block of this.blocks) {
      if(block.passed)continue;
      const dx=pos.x-block.x,dz=pos.z-block.z;
      const inRange=dx*dx+dz*dz<195*195;
      block.mesh.visible=inRange;
      if(!inRange || p.roadBranch || Math.abs(p.surfaceY-this.world.roadSurfaceY)>1.2)continue;
      const distance=(block.distance-s+this.world.courseLength)%this.world.courseLength;
      if(distance<Math.max(92,Math.abs(p.speed)*3.5) && (!this.nextBlock || distance<this.nextBlock.distance)) {
        this.nextBlock={distance,side:block.openSide};
      }
      const lane=blockCrossing(block,previous,pos);
      if(lane===null)continue;
      block.passed=true;block.passedAt=game.time;this.nextBlock=null;
      const body=p.mesh.userData.footprint;
      // Project the actual tyre/bumper outline onto the open edge. A bike or
      // a car at an angle can clear a different amount of the same opening.
      let clipped=false;
      const yaw=p.mesh.rotation.y, c=Math.cos(yaw), sn=Math.sin(yaw);
      const scale=p.mesh.scale;
      for (const point of body?.points || [{x:0,z:0}]) {
        const x=point.x*scale.x, z=point.z*scale.z;
        const lateral=-(x*c+z*sn)*block.fz+(-x*sn+z*c)*block.fx;
        if((lane+lateral)*block.openSide<roadblockOpening){clipped=true;break;}
      }
      if(clipped) {
        this.blocksHit++;
        p.health=Math.max(0,p.health-(p.spec.kind==="monster"?3:7));
        p.speed*=.70;p.velocityX*=.70;p.velocityZ*=.70;
        block.struckAt=game.time;block.mesh.visible=true;
        game.effects?.emit(pos,0xe8a963,12,5);
        game.audio.burst(175,.21,.32);game.shake=.65;
        this.notice="BARRIER IMPACT";
      }else{
        this.blocksCleared++;this.notice="ROADBLOCK CLEARED";
        game.audio.blip(500,.09);
      }
      this.noticeUntil=game.elapsed+1.7;
    }
    for(const block of this.blocks){
      if (!block.passed) continue;
      if (block.struckAt == null) {
        // Dispatch pulls the barrier off the road once the getaway car clears it.
        const release=THREE.MathUtils.smoothstep(game.time-block.passedAt,.5,3.2);
        block.mesh.position.x=block.x+block.fz*block.openSide*13.5*release;
        block.mesh.position.z=block.z-block.fx*block.openSide*13.5*release;
        block.mesh.visible=pos.distanceToSquared(block.mesh.position)<195*195;
        continue;
      }
      const t=game.time-block.struckAt;
      block.mesh.rotation.z=-block.openSide*Math.min(1.38,t*3);
      block.mesh.position.y=this.world.roadSurfaceY-Math.min(.50,t*.55);
      block.mesh.visible=t<2.2;
    }
  }

  holdTraffic(game) {
    const time=game.time;
    for (const car of this.world.traffic) {
      car.barrierLimit=Infinity;
      const p=car.mesh.position, heading=car.mesh.rotation.y;
      const fx=-Math.sin(heading),fz=-Math.cos(heading);
      // Drivers ease to the shoulder on their own side when the siren approaches.
      for (const unit of game.actors) {
        if (!unit.police || unit.disabledFor>0) continue;
        const dx=p.x-unit.mesh.position.x,dz=p.z-unit.mesh.position.z;
        if (dx*dx+dz*dz<72*72 && dx*fx+dz*fz>-8) {car.yieldUntil=time+3.5;break;}
      }
      for(const block of this.blocks){
        if(block.passed && time>=block.passedAt+(block.struckAt==null?3.2:1))continue;
        const x=p.x-block.x,z=p.z-block.z, ahead=-x*fx-z*fz;
        if(ahead<0 || ahead>80 || Math.abs(fx*block.fx+fz*block.fz)<.85)continue;
        car.yieldUntil=time+3.5;
        if(ahead>48)continue;
        const lane=-x*block.fz+z*block.fx;
        if(Math.abs(lane)>11 || lane*block.openSide>roadblockOpening+1.45)continue;
        const radius=car.mesh.userData.footprint?.radius??2.4;
        const cap=Math.sqrt(7.5*Math.max(0,ahead-radius-2.2));
        car.barrierLimit=Math.min(car.barrierLimit,cap);
      }
    }
  }

  airAt(game,dt) {
    const player=game.player,pos=player.mesh.position,yaw=player.mesh.rotation.y;
    const chopper=this.patrol.group,t=game.elapsed;
    const active=game.heat>=3;
    chopper.visible=t>1.0 && (active || t<(this.airExitAt??0));
    if(active)this.airExitAt=t+3.5;
    const forwardX=-Math.sin(yaw),forwardZ=-Math.cos(yaw);
    const side=(this.world.map.id==="neon"?5:12)*Math.sin(t*.072+.7);
    const altitude=active?23:34;
    if(!player.roadBranch && Number.isFinite(player.courseDistance)){
      const anchor=courseStation(this.world,player.courseDistance+38);
      const roof=this.world.tunnelSpans.some(tunnel=>Math.abs(tunnel.center-player.courseDistance)<tunnel.half+48);
      this.desired.set(anchor.x-anchor.fz*side,pos.y+altitude+(roof?5:0)+.55*Math.sin(t*.29),anchor.z+anchor.fx*side);
    }else{
      this.desired.set(pos.x+forwardX*37-forwardZ*side,pos.y+altitude,pos.z+forwardZ*37+forwardX*side);
    }
    if(!this.airReady || chopper.position.distanceToSquared(this.desired)>140*140){
      chopper.position.copy(this.desired);this.airReady=true;
    }else chopper.position.lerp(this.desired,-Math.expm1(-dt*1.45));
    const heading=Math.atan2(forwardX,forwardZ)+.23*Math.sin(t*.072+.7);
    const delta=Math.atan2(Math.sin(heading-chopper.rotation.y),Math.cos(heading-chopper.rotation.y));
    chopper.rotation.y+=delta*(-Math.expm1(-dt*2));
    chopper.rotation.z=game.reducedMotion?0:clamp(-delta*.22,-.16,.16);
    this.patrol.animate(game.time,game.reducedMotion);
    const rotorSide=clamp((-(chopper.position.x-pos.x)*forwardZ+(chopper.position.z-pos.z)*forwardX)/25,-.72,.72);
    game.audio.rotorLevel(chopper.visible?(this.target ? .62 : .38):0,.99+.015*Math.sin(t*.3),rotorSide);
    let nearest=130, patrolSide=0;
    for (const unit of game.actors) {
      if (!unit.police) continue;
      const dx=unit.mesh.position.x-pos.x,dz=unit.mesh.position.z-pos.z;
      const metres=Math.hypot(dx,dz);
      if (metres<nearest) {nearest=metres;patrolSide=clamp((-dx*forwardZ+dz*forwardX)/Math.max(6,metres),-.8,.8);}
    }
    game.audio.loopLevel("siren", .52*(1-nearest/130)**1.3,.94+.05*(1-nearest/130),patrolSide);
    if(this.nextBlock){
      // Give the open lane to the driver for the entire roadblock approach.
      this.target=null;
      this.nextSalvo=Math.max(this.nextSalvo,t+3.2);
    }
    const covered=underCover(this.world,pos,player.courseDistance??0);
    if(!active || covered)this.target=null;
    if(active && !covered && !this.target && !this.nextBlock && t>=this.nextSalvo && player.next!==0) {
      this.target=spotlightTarget(this.world,player);
      this.nextSalvo=t+(this.target?this.interval:1.4);
      if(this.target){
        this.salvoTime=0;this.airHit=false;this.pulse=-1;this.impactPulse=-1;
        this.mark.root.position.set(this.target.x,this.target.y,this.target.z);
        this.mark.root.rotation.y=Math.atan2(this.target.fx,this.target.fz);
        game.audio.blip(488,.13);
      }
    }
    this.mark.root.visible=!!this.target;
    this.beam.visible=chopper.visible && active && !covered;
    this.lightPool.visible=this.beam.visible && !this.target;
    const focused=t%13<5.5;
    const across=focused?1.6*Math.sin(t*.75):9*Math.sin(t*.78);
    const lead=(focused?1.2:10+5*Math.cos(t*.54))+Math.max(0,player.speed)*.24;
    this.aimWish.set(pos.x+forwardX*lead-forwardZ*across,(player.surfaceY??0)+.08,pos.z+forwardZ*lead+forwardX*across);
    if(this.target)this.aimWish.set(this.target.x,this.target.y+.085,this.target.z);
    const spot=this.sweep;
    if(!this.sweepReady || spot.distanceToSquared(this.aimWish)>110*110)spot.copy(this.aimWish);
    else spot.lerp(this.aimWish,-Math.expm1(-dt*4.1));
    this.sweepReady=this.beam.visible;
    this.trackingTime=this.beam.visible && Math.hypot(pos.x-spot.x,pos.z-spot.z)<4.1 ? Math.min(2,this.trackingTime+dt) : 0;
    this.airContact=this.trackingTime>=1.1;
    if(this.airContact && t>=this.airReportAt){
      this.airReportAt=t+1;
      this.drivers.lastSeen={time:game.time,station:player.courseDistance??0,speed:Math.max(0,player.speed),branch:player.roadBranch};
    }
    if(this.beam.visible){
      this.lightPool.position.copy(spot);
      this.beam.material.opacity=this.target ? .075 : .043;
      const end=this.beamEnd.copy(spot);
      const axis=this.beamAxis.copy(chopper.position).sub(end);
      this.beam.position.copy(end).addScaledVector(axis,.5);
      this.beam.scale.set(3.8,axis.length(),3.8);
      this.beam.quaternion.setFromUnitVectors(this.up,axis.normalize());
    }
    this.lines.visible=false;this.patrol.flash.visible=false;
    if(!this.target)return;
    this.salvoTime+=dt;
    const firing=this.salvoTime>=sweepSeconds;
    this.mark.paint.color.setHex(firing?0xffac65:0xffdf9c);
    this.mark.paint.opacity=game.reducedMotion ? .46 : .46+.06*Math.sin(this.salvoTime*4);
    if(firing && this.salvoTime<sweepSeconds+burstSeconds){
      const age=this.salvoTime-sweepSeconds, period=.17;
      const pulse=Math.floor(age/period), sinceShot=age-pulse*period;
      if(this.pulse!==pulse){
        this.pulse=pulse;this.bursts+=Number(pulse===0);
        const across=Math.sin(pulse*3.4+1.2)*1.85, along=Math.cos(pulse*3.7)*5.1;
        const mark=this.target;
        this.impactPoint.set(mark.x+mark.fx*along-mark.fz*across,mark.y+.11,mark.z+mark.fz*along+mark.fx*across);
        game.audio.burst(340+pulse*13,.11,.21,rotorSide);
        game.audio.burst(1280-pulse*32,.043,.12,rotorSide);
      }
      if(sinceShot<.076 && !game.reducedMotion){
        this.patrol.flash.getWorldPosition(this.focus);
        this.drawFire(this.focus,this.impactPoint,sinceShot/.076);
        this.patrol.flash.visible=sinceShot<.037;
      }
      if(sinceShot>=.056 && this.impactPulse!==pulse){
        this.impactPulse=pulse;
        game.effects?.emit(this.impactPoint,0xddb583,game.reducedMotion?1:4,2.1,{life:.19,scale:.27,opacity:.59});
        if(!this.airHit && inSpotlight(this.target,player)){
          this.airHit=true;this.airHits++;player.health=Math.max(0,player.health-this.damage);
          this.notice="AIR PATROL HIT";this.noticeUntil=t+1.45;
          if(!game.reducedMotion)game.shake=.38;
        }
      }
    }else if(this.salvoTime>=sweepSeconds+burstSeconds){
      this.target=null;this.mark.root.visible=false;
    }
  }

  drawFire(origin,impact,head) {
    const attr=this.lines.geometry.attributes.position;
    const x=impact.x-origin.x, y=impact.y-origin.y, z=impact.z-origin.z;
    const length=Math.hypot(x,z)||1;
    const tail=Math.max(0,head-.14);
    for(let corner=0;corner<4;corner++){
      const front=corner===1 || corner===2, fraction=front?head:tail;
      const width=(corner<2?-1:1)*(front?.031:.012);
      attr.setXYZ(corner,origin.x+x*fraction-z/length*width,origin.y+y*fraction,origin.z+z*fraction+x/length*width);
    }
    attr.needsUpdate=true;this.lines.visible=true;
  }

  update(game,dt,previous) {
    this.blocksAt(game,previous);
    this.trafficClock=(this.trafficClock||0)-dt;
    if(this.trafficClock<=0){this.holdTraffic(game);this.trafficClock=.15;}
    this.airAt(game,dt);
    const p=game.player;
    const close=p.next===0 || p.next>this.world.route.length-4;
    this.pad.visible=close;
    this.pickup.group.visible=close;
    if(close) {
      this.pickup.group.position.copy(this.pad.position);
      this.pickup.group.position.y+=6.8+.16*Math.sin(game.time*1.3);
      this.pickup.group.rotation.y=this.world.finishYaw+1.05;
      this.pickup.animate(game.time,game.reducedMotion);
    }
  }

  callout(time) {
    if(this.nextBlock)return "ROADBLOCK · "+(this.nextBlock.side>0?"RIGHT":"LEFT")+" OPEN · "+Math.ceil(this.nextBlock.distance/5)*5+" M";
    if(this.noticeUntil>time)return this.notice;
    if(this.target)return this.salvoTime<sweepSeconds?"AIR UNIT · MARKED LANE":"AIR UNIT · BURST";
    if(this.airContact)return "AIR UNIT HAS VISUAL";
    return "";
  }

  beginPickup(game) {
    this.pickupTime=0;
    this.lightPool.visible=false;this.airContact=false;
    game.audio.loopLevel("siren",0);
    this.target=null;this.mark.root.visible=false;this.lines.visible=false;this.beam.visible=false;this.patrol.group.visible=false;
    this.crew.stow();
    this.pad.visible=true;this.pickup.group.visible=true;
    this.pickup.group.position.copy(this.pad.position);this.pickup.group.position.y+=6.8;
    this.world.passedArch.visible=false;
    this.world.gateBeacon.visible=false;
    this.world.branchGate.visible=false;
    for (const marker of this.world.markers) marker.visible=false;
    for (const unit of this.world.traffic) unit.mesh.visible=false;
    game.player.speed=game.player.velocityX=game.player.velocityZ=0;
    game.player.boosting=false;game.player.drifting=false;
    game.keys={};
  }

  lift(game,dt) {
    this.pickupTime=Math.min(pickupDuration,this.pickupTime+dt);
    const t=this.pickupTime, chopper=this.pickup.group;
    if(t<dismountSeconds)this.crew.stage(game,t,true);else this.crew.stow(false);
    const rise=THREE.MathUtils.smoothstep(t,dismountSeconds+5.9,pickupDuration);
    const land=THREE.MathUtils.smoothstep(t,0,1.65);
    chopper.position.copy(this.pad.position).addScaledVector(this.world.finishForward,28*rise);
    chopper.position.y+=6.80-5.20*land+14*rise;
    chopper.rotation.y=this.world.finishYaw+1.05-.70*rise;
    chopper.rotation.z=game.reducedMotion?0:.12*Math.sin(rise*Math.PI);
    this.pickup.animate(game.time,game.reducedMotion);
    game.audio.rotorLevel(.72-.28*rise,.95+.11*rise);
    return t>=pickupDuration;
  }

  frameDeparture(game) {
    const line=this.world.gateLines[this.departureGate], side=this.view.set(-line.forward.z,0,line.forward.x);
    const pan=game.reducedMotion?0:THREE.MathUtils.smoothstep(releaseSeconds+gridSeconds-game.countdown,0,releaseSeconds);
    const car=game.player.mesh.position;
    game.camera.position.copy(car).addScaledVector(line.forward,5.4+pan*1.1).addScaledVector(side,-5.6+pan*.9);
    game.camera.position.y+=1.44+pan*.35;
    this.focus.copy(car).addScaledVector(side,2.4);this.focus.y+=1.05;
    game.camera.lookAt(this.focus);game.camera.fov=58;game.camera.updateProjectionMatrix();
  }

  framePickup(camera,player) {
    if(this.pickupTime<dismountSeconds && player){
      const p=player.mesh.position,angle=player.mesh.rotation.y,side=this.view.set(Math.cos(angle),0,-Math.sin(angle));
      const front=this.desired.set(-Math.sin(angle),0,-Math.cos(angle));
      camera.position.copy(p).addScaledVector(side,6.3).addScaledVector(front,2.4);camera.position.y+=2.1;
      this.focus.copy(p).lerp(this.pad.position,.16);this.focus.y+=.85;camera.lookAt(this.focus);camera.fov=50;camera.updateProjectionMatrix();return;
    }
    const f=this.world.finishForward,p=this.world.finishLine;
    const side=this.view.set(-f.z,0,f.x);
    const rise=THREE.MathUtils.smoothstep(this.pickupTime,3.5,pickupDuration);
    camera.position.copy(p).addScaledVector(f,-6.3).addScaledVector(side,-6.3);
    camera.position.y+=3.35+rise*2;
    this.focus.copy(this.pickup.group.position);this.focus.y+=.6;
    camera.lookAt(this.focus);camera.fov=58;camera.updateProjectionMatrix();
  }
}
