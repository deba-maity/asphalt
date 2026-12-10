import * as THREE from "three";
import {needsService, serviceSeconds} from "./race-format.js";

const pullIn = .65;
export function beginService(game, actor) {
  if (!needsService(actor.spec,actor.passengerId,actor.lap,game.lapGoal())) return;
  const world=game.world, pos=actor.mesh.position, forward=world.finishForward;
  const slot=game.actors.indexOf(actor), lateral=(slot%2 ? 1 : -1)*8.2;
  const along=5-Math.floor(slot/2)*6;
  actor.pit={elapsed:0,fromX:pos.x,fromZ:pos.z,fromYaw:actor.mesh.rotation.y,
    x:world.finishLine.x + forward.x*along + forward.z*lateral,
    z:world.finishLine.z + forward.z*along - forward.x*lateral,
    yaw:game.routeAngle(0),entrySpeed:actor.speed};
  actor.boosting=actor.drifting=false;actor.nitroSpool=actor.nitroPressure=0;
  actor.velocityX=actor.velocityZ=actor.steerInput=actor.slip=0;
}

export function advanceService(game, actor, dt) {
  const pit=actor.pit;
  if (!pit) return false;
  pit.elapsed += dt;
  const t=Math.min(1,pit.elapsed/pullIn), blend=t*t*(3-2*t);
  const pos=actor.mesh.position;
  pos.x=THREE.MathUtils.lerp(pit.fromX,pit.x,blend);
  pos.z=THREE.MathUtils.lerp(pit.fromZ,pit.z,blend);
  const turn=pit.yaw-pit.fromYaw;
  actor.mesh.rotation.y=actor.heading=pit.fromYaw+Math.atan2(Math.sin(turn),Math.cos(turn))*blend;
  actor.speed=pit.entrySpeed*(1-t);
  actor.onRoad=game.world.constrainToRoad(actor);
  game.alignActorToRoad(actor);
  if (pit.elapsed + 1e-8 >= pullIn+serviceSeconds) {
    actor.pit=null;
    actor.speed=actor.velocityX=actor.velocityZ=0;
    actor.boost=100;actor.boostEmpty=false;
  }
  return true;
}

export const pullingIntoPit = pit => Boolean(pit && pit.elapsed + 1e-8 < pullIn);
export const serviceRemaining = pit => pit ? Math.min(serviceSeconds,Math.max(0,pullIn+serviceSeconds-pit.elapsed)) : 0;

export function paintPitBoxes(world) {
  const canvas=document.createElement("canvas"); canvas.width=128;canvas.height=384;
  const ctx=canvas.getContext("2d");
  ctx.strokeStyle="#e8ab60";ctx.lineWidth=5;ctx.strokeRect(6,5,116,374);
  ctx.fillStyle="#e8ab60";ctx.textAlign="center";ctx.font="bold 33px sans-serif";
  for(const y of [52,177,302]) {ctx.fillText("PIT",64,y);ctx.fillRect(13,y+24,102,3);}
  const texture=new THREE.CanvasTexture(canvas); texture.colorSpace=THREE.SRGBColorSpace;
  const mat=world.basic({map:texture,transparent:true,opacity:.79,depthWrite:false});
  const geometry=world.trackGeometry(new THREE.PlaneGeometry(3.5,18));
  geometry.rotateX(-Math.PI/2);
  for(const side of [-1,1]) {
    const strip=new THREE.Mesh(geometry,mat), forward=world.finishForward;
    strip.name="Service bays";
    strip.position.copy(world.finishLine).addScaledVector(forward,-1);
    strip.position.x+=forward.z*8.2*side;strip.position.z-=forward.x*8.2*side;
    strip.position.y=world.roadSurfaceY+.024;
    strip.rotation.y=world.finishYaw;
    world.group.add(strip);
  }
}
