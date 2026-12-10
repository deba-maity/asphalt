import * as THREE from "three";
import {getawayPerformer,mouthAt} from "./getaway-cast.js";
import {setRoadGrade,heightBesideVehicle} from "./road-projection.js";
import {walkingRoute} from "./meet-path.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {patrolUniform} from "./patrol-uniform.js";
import {patrolTorch} from "./patrol-torch.js";
import {shoeSounds} from "./footsteps.js";
import {playVoice} from "./street-meet.js";

const smooth=THREE.MathUtils.smoothstep;
const lerp=THREE.MathUtils.lerp;

function groundBody(mesh,shape=mesh.userData.footprint){
  const points=shape.points;
  const x=points.map(p=>p.x),z=points.map(p=>p.z);
  return {mesh,left:Math.min(...x)-.24,right:Math.max(...x)+.24,
    nose:Math.min(...z)-.24,tail:Math.max(...z)+.24};
}

function officerWalk(unit,door,player,bodies,maxWalk=3.15){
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
        const max=Math.min(maxWalk-travelled,length);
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
  if(best.travelled>.01){
    best.curve=walkingRoute(best.points,(a,b)=>{
      const n=Math.max(1,Math.ceil(a.distanceTo(b)/.085));
      for(let i=0;i<=n;i++)if(!clear(scratch.lerpVectors(a,b,i/n)))return false;
      return true;
    },.44);
    best.travelled=best.curve.getLength();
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
    this.world=world;this.footing={};
    this.group=new THREE.Group();this.group.visible=false;world.group.add(this.group);
    this.local=new THREE.Vector3();this.eye=new THREE.Vector3();this.focus=new THREE.Vector3();
    this.heel=new THREE.Vector3();this.ahead=new THREE.Vector3();
    this.grip=new THREE.Vector3();this.handTarget=new THREE.Vector3();this.shoe=new THREE.Vector3();
    this.wash=new THREE.PointLight(0x587bff,0,10,2);
    this.wash.name="Patrol light reflected at the stop";this.group.add(this.wash);
    this.blue=new THREE.Color(0x517dff);this.red=new THREE.Color(0xff5649);
    this.officers=[];this.soles=shoeSounds();
    this.ready=Promise.all([0,1].map(async i=>{
      const actor=await getawayPerformer(i?"patrolPartner":"officer",true);
      if(this.closed){actor.dispose();return;}
      if(i)this.uniform=patrolUniform(actor);
      this.officers[i]=actor;actor.root.visible=false;this.group.add(actor.root);
    })).catch(()=>{});
  }

  tryFootStop(game,unit){
    if(!this.officers[0] || game.time<(unit.nextFootAttempt||0))return false;
    unit.nextFootAttempt=game.time+3;
    const near=actor=>Math.abs(actor.mesh.position.y-unit.mesh.position.y)<2.1 &&
      actor.mesh.position.distanceToSquared(unit.mesh.position)<28**2;
    const bodies=[game.player,...game.actors.filter(a=>a.police&&near(a)),
      ...this.world.traffic.filter(near)].map(a=>groundBody(a.mesh));
    for(const obstacle of this.world.destructibles){
      if(!obstacle.userData.alive || obstacle.position.distanceToSquared(unit.mesh.position)>30**2)continue;
      for(const shape of obstacle.userData.footprints)bodies.push(groundBody(obstacle,shape));
    }
    const door=rigBoardingDoors(unit.mesh),path=officerWalk(unit,door,game.player,bodies,28);
    const target=game.player.mesh.position,end=path.points.at(-1);
    const radius=(game.player.mesh.userData.footprint.radius||2.1)+.5;
    if(!path.curve || end.distanceToSquared(target)>radius**2){door.dispose();return false;}
    // The driver retains control while the officer covers the actual distance.
    // Hold the cruiser until its driver returns through the same door.
    this.air=false;this.time=0;this.units=[unit];this.doors=[door];this.paths=[path];
    this.onFoot={unit,origin:target.clone(),returning:false,yaw:undefined,metres:0};
    this.walkSeconds=Math.max(2.13,path.travelled/1.65);
    unit.parkedForArrest=true;unit.speed=0;
    this.group.visible=true;
    if(this.officers[1])this.officers[1].root.visible=false;
    this.torch??=patrolTorch(this.group);
    return true;
  }

  releaseFootStop(){
    if(!this.onFoot)return;
    this.onFoot.unit.parkedForArrest=false;this.onFoot.unit.thinkIn=0;
    for(const door of this.doors)door.dispose();
    this.doors=[];this.onFoot=null;this.walkSeconds=2.13;this.group.visible=false;
    this.soles.pause();
  }

  walkToStoppedDriver(game,dt){
    const foot=this.onFoot;
    if(!foot)return false;
    if(Math.abs(game.player.speed)>2.6 || game.player.mesh.position.distanceToSquared(foot.origin)>2.5**2 ||
        foot.unit.disabledFor>0)foot.returning=true;
    this.step(game,foot.returning?-dt:dt);
    if(foot.returning && this.time<=0){this.releaseFootStop();return false;}
    if(!foot.returning && this.time>=1.72+this.walkSeconds){
      const radius=(game.player.mesh.userData.footprint.radius||2.1)+.7;
      if(this.officers[0].root.position.distanceToSquared(game.player.mesh.position)<radius**2)return true;
      foot.returning=true;
    }
    return false;
  }

  begin(game,air,units){
    const approached=this.onFoot && !this.onFoot.returning && !air;
    if(approached){
      this.onFoot=null;this.time=1.72+this.walkSeconds;
      this.lineDelay=.65;
    }else{
      this.releaseFootStop();
      this.walkSeconds=2.13;this.lineDelay=0;
      this.air=air;this.time=0;this.units=units.slice(0,2);this.group.visible=!air;
      this.doors=air?[]:this.units.map(a=>{a.speed=0;a.parkedForArrest=true;return rigBoardingDoors(a.mesh);});
      if(!air){
        this.torch??=patrolTorch(this.group);
        const bodies=[game.player,...units].map(a=>groundBody(a.mesh));
        this.paths=this.units.map((a,i)=>officerWalk(a,this.doors[i],game.player,bodies));
        this.egressEye=this.units.length?egressCamera(this.units[0],this.paths[0],bodies):null;
      }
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
    const duration=this.walkSeconds||2.13,extra=duration-2.13;
    if(this.units.length){
      const car=this.units[0].mesh;
      const sweep=game.reducedMotion?.42:.5+.5*Math.sin(this.time*6.7);
      this.wash.color.lerpColors(this.blue,this.red,sweep);
      this.wash.intensity=game.reducedMotion?6:4+11*sweep*sweep;
      car.localToWorld(this.wash.position.set(-.75+1.5*sweep,1.64,-.12));
    }
    for(const [i,unit] of this.units.entries()){
      const t=Math.max(0,this.time-i*.34),car=unit.mesh,door=this.doors[i];
      const beat=t-extra-(this.lineDelay||0);
      const actor=this.officers[i],open=smooth(t,.18,.93)*(1-smooth(t,2.45,3.25));
      // Step out on the free side of the patrol car and approach the driver's window.
      const path=this.paths[i],seat=path.side;door.open(seat<0?open:0,seat>0?open:0);
      if(!actor)continue;
      const out=smooth(t,.46,1.76),walk=smooth(t,1.72,1.72+duration);
      this.local.set(seat*lerp(door.halfWidth*.32,door.halfWidth+.57,out),0,door.doorZ+.15*(1-out));
      car.localToWorld(this.local);
      const exitYaw=car.rotation.y+seat*Math.PI/2;
      let yaw=exitYaw;
      if(path.curve){
        if(walk>0)path.curve.getPoint(walk,this.local);
        // Turn toward the clear side before pushing off, then look a short
        // step past the bumper while the hips and supporting foot follow.
        path.curve.getPoint(Math.max(0,walk-.13/path.travelled),this.heel);
        path.curve.getPoint(Math.min(1,walk+.24/path.travelled),this.ahead);
        const heading=Math.atan2(this.ahead.x-this.heel.x,this.ahead.z-this.heel.z);
        yaw+=Math.atan2(Math.sin(heading-yaw),Math.cos(heading-yaw))*smooth(t,1.35,2.19);
      }
      const facing=Math.atan2(p.x-this.local.x,p.z-this.local.z);
      yaw+=Math.atan2(Math.sin(facing-yaw),Math.cos(facing-yaw))*smooth(beat,3.0,3.84);
      const foot=this.onFoot;
      if(foot){
        if(foot.returning && t>1.55)yaw+=Math.PI*smooth(t,1.55,2.1);
        const last=foot.yaw??yaw,delta=Math.atan2(Math.sin(yaw-last),Math.cos(yaw-last));
        yaw=last+THREE.MathUtils.clamp(delta,-4*Math.abs(dt),4*Math.abs(dt));
        foot.yaw=yaw;
      }
      actor.root.visible=t>.41;
      const support=walk>0?this.world.roadSupportAt(this.local,unit.surfaceY,unit.roadBranch):null;
      setRoadGrade(this.footing,support?.road,support?.center.index);
      const floor=walk>0?(support?.height??this.world.roadSurfaceY):heightBesideVehicle(unit,this.local);
      actor.root.position.set(this.local.x,floor+.004-(1-out)*.6,this.local.z);
      actor.root.rotation.y=yaw;
      const u=THREE.MathUtils.clamp((t-1.72)/duration,0,1);
      const pace=path.travelled*6*u*(1-u)/duration;
      if(foot)foot.metres+=pace*Math.abs(dt);
      actor.pose(game.time,foot?foot.metres:path.travelled*walk,pace,{gradeX:this.footing.roadSlopeX,gradeZ:this.footing.roadSlopeZ,crouch:1-out,reach:open*(1-walk)*.63,talk:i===0 && !foot ? .60*smooth(beat,3.30,3.60)*(1-smooth(beat,3.90,4.42)):0,nod:foot?0:.13*Math.sin(smooth(beat,3.38,4.22)*Math.PI),mouth:i===0 && !foot ?mouthAt("patrol-busted",beat-3.52):0});
      this.soles.sync(actor,game.audio.enabled,i?.16:.20);
      if(t<1.92){
        actor.enterSeat(1-out,seat);
        // Plant the outside boot by the sill before the hips rise off the seat.
        const plant=smooth(t,.62,1.03)*(1-smooth(t,1.49,1.92));
        car.localToWorld(this.shoe.set(seat*(door.halfWidth+.41),0,door.doorZ+.12));
        this.shoe.y=heightBesideVehicle(unit,this.shoe)+.098;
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
      if(foot)continue;
      if(i===0 && beat>3.23){
        actor.speak("patrol-busted",beat-3.52);
        const gesture=smooth(beat,3.23,3.64)*(1-smooth(beat,4.24,5.31));
        this.handTarget.set(-.28,1.09+gesture*.31,.24+gesture*.22);
        actor.root.localToWorld(this.handTarget);
        actor.bones.Bip01RHand.getWorldPosition(this.grip).lerp(this.handTarget,gesture);
        actor.reachFor("R",this.grip);
      }else if(i===1 && t>2.82){
        // The second officer checks in over the shoulder radio while the lead speaks.
        const press=smooth(t,2.82,3.51)*(1-smooth(t,4.19,5.08));
        this.uniform.button(this.handTarget);
        actor.bones.Bip01RHand.getWorldPosition(this.grip).lerp(this.handTarget,press);
        actor.reachFor("R",this.grip);actor.grasp("R",.49*press,true);
      }
    }
    if(!this.onFoot && this.time>=3.52+extra+(this.lineDelay||0) && !this.spoken){
      this.spoken=true;this.voice=playVoice("patrol-busted",game.audio.enabled);
    }
    return this.time>=5.65+extra+(this.lineDelay||0);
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
    if(paused)this.soles.pause();
    if(!this.voice)return;
    if(paused){this.resumeVoice=!this.voice.paused && !this.voice.ended;this.voice.pause();}
    else if(this.resumeVoice && !document.hidden){
      this.resumeVoice=false;this.voice.play().catch(()=>{});
    }
  }

  dispose(){
    this.closed=true;this.soles.pause();this.uniform?.dispose();this.torch?.dispose();this.voice?.pause();for(const d of this.doors??[])d.dispose();
    for(const actor of this.officers)actor?.dispose();this.group.removeFromParent();
  }
}
