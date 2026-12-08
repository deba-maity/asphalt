import * as THREE from "three";
import {getawayPerformer,mouthAt} from "./getaway-cast.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {playVoice} from "./street-meet.js";

const smooth=THREE.MathUtils.smoothstep;
const lerp=THREE.MathUtils.lerp;

function groundBody(mesh){
  const points=mesh.userData.footprint.points;
  const x=points.map(p=>p.x),z=points.map(p=>p.z);
  return {mesh,left:Math.min(...x)-.24,right:Math.max(...x)+.24,
    nose:Math.min(...z)-.24,tail:Math.max(...z)+.24};
}

function officerWalk(unit,door,player,bodies){
  const car=unit.mesh,own=bodies.find(b=>b.mesh===car),target=player.mesh.position;
  const pos=(x,z)=>car.localToWorld(new THREE.Vector3(x,0,z));
  const scratch=new THREE.Vector3(),local=new THREE.Vector3();
  function clear(point){
    return bodies.every(b=>{
      b.mesh.worldToLocal(local.copy(point));
      return local.x<b.left || local.x>b.right || local.z<b.nose || local.z>b.tail;
    });
  }
  let best=null;
  // A blocked door can open on the other side. Sample the short walk around the
  // bumper before the cut so neither officer steps through either parked car.
  for(const side of [-1,1]){
    const x=side*(door.halfWidth+.57),exit=pos(x,door.doorZ);
    for(const corner of [null,own.nose-.14,own.tail+.14]){
      const points=[exit],stops=corner===null?[target]:[pos(x,corner),target];
      let travelled=0,score=clear(exit)?0:100;
      for(const stop of stops){
        const last=points.at(-1),length=Math.hypot(stop.x-last.x,stop.z-last.z);
        let advance=0;
        const max=Math.min(3.15-travelled,length);
        for(let d=.08;d<=max;d+=.08){
          scratch.copy(last).lerp(stop,d/length);
          if(!clear(scratch))break;
          advance=d;
        }
        if(advance>.01){points.push(last.clone().lerp(stop,advance/length));travelled+=advance;}
        if(advance<length-.09)break;
      }
      score+=Math.hypot(points.at(-1).x-target.x,points.at(-1).z-target.z)+.045*travelled;
      if(!best || score<best.score)best={side,points,travelled,score};
    }
  }
  return best;
}

export class ArrestScene {
  constructor(world){
    this.world=world;
    this.group=new THREE.Group();this.group.visible=false;world.group.add(this.group);
    this.local=new THREE.Vector3();this.eye=new THREE.Vector3();this.focus=new THREE.Vector3();
    this.officers=[];
    this.ready=Promise.all([0,1].map(async i=>{
      const actor=await getawayPerformer("officer");
      if(this.closed){actor.dispose();return;}
      this.officers[i]=actor;this.group.add(actor.root);
    })).catch(()=>{});
  }

  begin(game,air,units){
    this.air=air;this.time=0;this.units=units.slice(0,2);this.group.visible=!air;
    this.doors=air?[]:this.units.map(a=>{a.speed=0;a.parkedForArrest=true;return rigBoardingDoors(a.mesh);});
    if(!air){
      const bodies=[game.player,...units].map(a=>groundBody(a.mesh));
      this.paths=this.units.map((a,i)=>officerWalk(a,this.doors[i],game.player,bodies));
    }
    game.player.speed=0;game.player.velocityX=0;game.player.velocityZ=0;
    game.audio.rotorLevel(0);game.audio.loopLevel("siren",air?.06:.19);
    game.getaway.lines.visible=false;game.getaway.patrol.flash.visible=false;
    game.getaway.mark.root.visible=false;game.getaway.target=null;
    if(air){game.audio.burst(95,.58,.38);game.shake=.45;}
    this.step(game,0);
  }

  step(game,dt){
    this.time+=dt;
    if(this.air){
      if(this.time>=(this.smokeAt??0)){
        this.smokeAt=this.time+.14;
        this.local.set(0,.80,-1.12);game.player.mesh.localToWorld(this.local);
        game.effects?.emit(this.local,0x5c5c61,2,.55,{life:.85,scale:.58,opacity:.52});
      }
      return this.time>=2.1;
    }
    const p=game.player.mesh.position;
    for(const [i,unit] of this.units.entries()){
      const t=Math.max(0,this.time-i*.34),car=unit.mesh,door=this.doors[i];
      const actor=this.officers[i],open=smooth(t,.18,.93)*(1-smooth(t,2.45,3.25));
      // Step out on the free side of the patrol car and approach the driver's window.
      const path=this.paths[i],seat=path.side;door.open(seat<0?open:0,seat>0?open:0);
      if(!actor)continue;
      const out=smooth(t,.59,1.78),walk=smooth(t,1.72,3.85);
      this.local.set(seat*lerp(door.halfWidth*.32,door.halfWidth+.57,out),0,door.doorZ+.15*(1-out));
      car.localToWorld(this.local);
      let moved=path.travelled*walk,yaw=car.rotation.y+seat*Math.PI/2;
      if(walk>0){
        this.local.copy(path.points[0]);
        for(let segment=1;segment<path.points.length;segment++){
          const end=path.points[segment],from=path.points[segment-1],dx=end.x-from.x,dz=end.z-from.z;
          const length=Math.hypot(dx,dz),step=Math.min(moved,length);
          this.local.lerpVectors(from,end,step/length);yaw=Math.atan2(dx,dz);
          moved-=step;if(moved<=0)break;
        }
      }
      const facing=Math.atan2(p.x-this.local.x,p.z-this.local.z);
      yaw+=Math.atan2(Math.sin(facing-yaw),Math.cos(facing-yaw))*smooth(t,3.0,3.84);
      actor.root.visible=t>.74;
      actor.root.position.set(this.local.x,(unit.surfaceY??car.position.y)+.025-(1-out)*.6,this.local.z);
      actor.root.rotation.y=yaw;
      const u=THREE.MathUtils.clamp((t-1.72)/(3.85-1.72),0,1);
      actor.pose(t,path.travelled*walk,path.travelled*6*u*(1-u)/2.13,{crouch:1-out,reach:open*(1-walk)*.63,talk:smooth(t,3.3,3.8)*.80,mouth:i===0?mouthAt("patrol-busted",t-3.52):0});
      if(i===0 && t>3.23){
        const gesture=smooth(t,3.23,3.64)*(1-smooth(t,4.24,5.31));
        this.local.set(-.28,1.09+gesture*.31,.24+gesture*.22);
        actor.reachFor("R",actor.root.localToWorld(this.local));
      }
    }
    if(this.time>=3.52 && !this.spoken){
      this.spoken=true;this.voice=playVoice("patrol-busted",game.audio.enabled);
    }
    return this.time>=5.65;
  }

  camera(game){
    const car=game.player.mesh,p=car.position;
    if(this.air || !this.units.length){
      this.eye.set(-3.9,1.10,5.8);car.localToWorld(this.eye);
      this.focus.copy(p);this.focus.y+=.7;
    }else{
      const unit=this.units[0].mesh,who=this.officers[0]?.root;
      this.local.set(-1,0,0).transformDirection(unit.matrixWorld);
      const center=this.focus.copy(unit.position).lerp(p,.43);
      if(who?.visible && this.time>1.4)center.lerp(who.position,.40);
      center.y=(game.player.surfaceY??p.y)+1.02;
      const wide=1-smooth(this.time,1.2,3.45);
      this.eye.copy(center).addScaledVector(this.local,5.4+wide*1.9);
      this.local.set(0,0,1).transformDirection(unit.matrixWorld);
      this.eye.addScaledVector(this.local,3.2+wide*.45);this.eye.y+=.59+wide*.28;
      if(this.time>2.82 && who?.visible){
        this.focus.copy(who.position);this.focus.y+=1.45;
        this.local.subVectors(p,who.position);this.local.y=0;this.local.normalize();
        this.eye.copy(this.focus).addScaledVector(this.local,2.05);
        this.eye.x+=this.local.z*.46;this.eye.z-=this.local.x*.46;this.eye.y+=.32;
      }
    }
    game.camera.position.copy(this.eye);game.camera.lookAt(this.focus);
    game.camera.fov=51;game.camera.updateProjectionMatrix();
  }

  pause(paused){
    if(!this.voice)return;
    if(paused){this.resumeVoice=!this.voice.paused && !this.voice.ended;this.voice.pause();}
    else if(this.resumeVoice && !document.hidden){
      this.resumeVoice=false;this.voice.play().catch(()=>{});
    }
  }

  dispose(){
    this.closed=true;this.voice?.pause();for(const d of this.doors??[])d.dispose();
    for(const actor of this.officers)actor?.dispose();this.group.removeFromParent();
  }
}
