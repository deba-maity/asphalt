import * as THREE from "three";
import {getawayPerformer,mouthAt} from "./getaway-cast.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {patrolTorch} from "./patrol-torch.js";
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

// Select the clear end of the open door even when the stop is sandwiched
// between two cars. The close camera then stays on this side of the action.
function egressCamera(unit,path,bodies){
  const car=unit.mesh,door=path.points[0],local=new THREE.Vector3(),ray=new THREE.Vector3();
  const base=car.worldToLocal(door.clone()),subject=door.clone();subject.y+=1.05;
  let best=null,lowest=Infinity;
  for(const height of [1.48,2.03])for(const z of [-2.28,2.65,-3.25,3.38])for(const width of [.75,1.57]){
    const eye=car.localToWorld(new THREE.Vector3(base.x+path.side*width,height,base.z+z));
    let cost=(height-1.48)*2+Math.abs(z)*.09+width*.12;
    for(let j=0;j<12;j++){
      ray.lerpVectors(eye,subject,j/12);
      for(const body of bodies){
        body.mesh.worldToLocal(local.copy(ray));
        if(local.x>body.left && local.x<body.right && local.z>body.nose && local.z<body.tail &&
          local.y<(body.mesh.userData.footprint.top||1.55)+.05)cost+=j===0?8:1;
      }
    }
    if(cost<lowest){best=eye;lowest=cost;}
  }
  return best;
}

export class ArrestScene {
  constructor(world){
    this.world=world;
    this.group=new THREE.Group();this.group.visible=false;world.group.add(this.group);
    this.local=new THREE.Vector3();this.eye=new THREE.Vector3();this.focus=new THREE.Vector3();
    this.grip=new THREE.Vector3();this.handTarget=new THREE.Vector3();this.shoe=new THREE.Vector3();
    this.wash=new THREE.PointLight(0x587bff,0,10,2);
    this.wash.name="Patrol light reflected at the stop";this.group.add(this.wash);
    this.blue=new THREE.Color(0x517dff);this.red=new THREE.Color(0xff5649);
    this.officers=[];
    this.ready=Promise.all([0,1].map(async i=>{
      const actor=await getawayPerformer("officer",true);
      if(this.closed){actor.dispose();return;}
      this.officers[i]=actor;this.group.add(actor.root);
    })).catch(()=>{});
  }

  begin(game,air,units){
    this.air=air;this.time=0;this.units=units.slice(0,2);this.group.visible=!air;
    this.doors=air?[]:this.units.map(a=>{a.speed=0;a.parkedForArrest=true;return rigBoardingDoors(a.mesh);});
    if(!air){
      this.torch??=patrolTorch(this.group);
      const bodies=[game.player,...units].map(a=>groundBody(a.mesh));
      this.paths=this.units.map((a,i)=>officerWalk(a,this.doors[i],game.player,bodies));
      this.egressEye=this.units.length?egressCamera(this.units[0],this.paths[0],bodies):null;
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
    if(this.units.length){
      const car=this.units[0].mesh;
      const sweep=game.reducedMotion?.42:.5+.5*Math.sin(this.time*6.7);
      this.wash.color.lerpColors(this.blue,this.red,sweep);
      this.wash.intensity=game.reducedMotion?6:4+11*sweep*sweep;
      car.localToWorld(this.wash.position.set(-.75+1.5*sweep,1.64,-.12));
    }
    for(const [i,unit] of this.units.entries()){
      const t=Math.max(0,this.time-i*.34),car=unit.mesh,door=this.doors[i];
      const actor=this.officers[i],open=smooth(t,.18,.93)*(1-smooth(t,2.45,3.25));
      // Step out on the free side of the patrol car and approach the driver's window.
      const path=this.paths[i],seat=path.side;door.open(seat<0?open:0,seat>0?open:0);
      if(!actor)continue;
      const out=smooth(t,.46,1.76),walk=smooth(t,1.72,3.85);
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
      actor.root.visible=t>.41;
      actor.root.position.set(this.local.x,(unit.surfaceY??car.position.y)+.025-(1-out)*.6,this.local.z);
      actor.root.rotation.y=yaw;
      const u=THREE.MathUtils.clamp((t-1.72)/(3.85-1.72),0,1);
      actor.pose(t,path.travelled*walk,path.travelled*6*u*(1-u)/2.13,{crouch:1-out,reach:open*(1-walk)*.63,talk:i===0?.60*smooth(t,3.30,3.60)*(1-smooth(t,3.90,4.42)):0,nod:.13*Math.sin(smooth(t,3.38,4.22)*Math.PI),mouth:i===0?mouthAt("patrol-busted",t-3.52):0});
      if(t<1.92){
        actor.enterSeat(1-out,seat);
        // Plant the outside boot by the sill before the hips rise off the seat.
        const plant=smooth(t,.62,1.03)*(1-smooth(t,1.49,1.92));
        car.localToWorld(this.shoe.set(seat*(door.halfWidth+.41),0,door.doorZ+.12));
        this.shoe.y=(unit.surfaceY??car.position.y)+.098;
        actor.stepFoot(seat<0?"R":"L",this.shoe,.11*(1-out),plant);
      }
      const holding=smooth(t,.54,.86)*(1-smooth(t,1.61,1.94));
      if(holding){
        const side=seat<0?"L":"R";
        door.handle(seat,this.handTarget);
        actor.bones["Bip01"+side+"Hand"].getWorldPosition(this.grip).lerp(this.handTarget,holding);
        actor.reachFor(side,this.grip);actor.grasp(side,holding*.70);
      }
      if(t>2.64){
        this.local.copy(p);this.local.y+=game.player.spec.kind==="bike"?1.48:1.04;
        actor.attend(this.local,.75*smooth(t,2.64,3.37));
      }
      if(i===0)this.torch.draw(t,actor,game.player.mesh,game.player.spec.kind==="bike");
      if(i===0 && t>3.23){
        actor.speak("patrol-busted",t-3.52);
        const gesture=smooth(t,3.23,3.64)*(1-smooth(t,4.24,5.31));
        this.handTarget.set(-.28,1.09+gesture*.31,.24+gesture*.22);
        actor.root.localToWorld(this.handTarget);
        actor.bones.Bip01RHand.getWorldPosition(this.grip).lerp(this.handTarget,gesture);
        actor.reachFor("R",this.grip);
      }else if(i===1 && t>2.82){
        // The second officer checks in over the shoulder radio while the lead speaks.
        const press=smooth(t,2.82,3.51)*(1-smooth(t,4.19,5.08));
        actor.bones.Bip01LClavicle.getWorldPosition(this.handTarget);
        this.handTarget.y-=.055;
        actor.bones.Bip01RHand.getWorldPosition(this.grip).lerp(this.handTarget,press);
        actor.reachFor("R",this.grip);actor.grasp("R",.49*press,true);
      }
    }
    if(this.time>=3.52 && !this.spoken){
      this.spoken=true;this.voice=playVoice("patrol-busted",game.audio.enabled);
    }
    return this.time>=5.65;
  }

  camera(game){
    const car=game.player.mesh,p=car.position;
    let field=51;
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
      if(this.time>=.50 && this.time<=2.82 && who?.visible && this.egressEye){
        const rise=smooth(this.time,.54,1.78),advance=smooth(this.time,1.70,2.82);
        this.focus.copy(this.paths[0].points[0]).lerp(who.position,.24+.71*advance);
        this.focus.y=(game.player.surfaceY??p.y)+.84+.36*rise;
        this.eye.copy(this.egressEye);this.eye.y+=.13*rise;
        this.local.subVectors(who.position,this.paths[0].points[0]);this.local.y=0;
        this.eye.addScaledVector(this.local,.44*advance);
        field=game.camera.aspect<1?57:46+.85*rise;
      }
      if(this.time>2.82 && who?.visible){
        const settle=game.reducedMotion?1:smooth(this.time,2.82,4.84);
        this.officers[0].bones.Bip01LEye.getWorldPosition(this.focus);
        this.focus.y-=.19;
        this.local.subVectors(p,who.position);this.local.y=0;this.local.normalize();
        // From the driver's window, let the last footfall settle before the line.
        this.eye.copy(this.focus).addScaledVector(this.local,1.66-.25*settle);
        this.eye.x+=this.local.z*.37;this.eye.z-=this.local.x*.37;
        this.eye.y+=.10-.035*settle;
        field=game.camera.aspect<1?52:45-3.4*settle;
      }
    }
    game.camera.position.copy(this.eye);game.camera.lookAt(this.focus);
    game.camera.fov=field;game.camera.updateProjectionMatrix();
  }

  pause(paused){
    if(!this.voice)return;
    if(paused){this.resumeVoice=!this.voice.paused && !this.voice.ended;this.voice.pause();}
    else if(this.resumeVoice && !document.hidden){
      this.resumeVoice=false;this.voice.play().catch(()=>{});
    }
  }

  dispose(){
    this.closed=true;this.torch?.dispose();this.voice?.pause();for(const d of this.doors??[])d.dispose();
    for(const actor of this.officers)actor?.dispose();this.group.removeFromParent();
  }
}
