import * as THREE from "three";
import {makeSignalFlag} from "./signal-flag.js";
import {raceSideline,roadSpectators} from "./race-sideline.js";
import {getawayPerformer} from "./getaway-cast.js";
import {playVoice} from "./street-meet.js";

const stands=new URL("./cinematic/street-grid-mix.mp3",import.meta.url).href;
const {smoothstep:smooth,lerp}=THREE.MathUtils;
export async function startGrid(world,passenger,renderer,stagingActive){
  const group=new THREE.Group();world.group.add(group);group.name="Street race starting grid";
  group.position.copy(world.finishLine);group.rotation.y=Math.atan2(world.finishForward.x,world.finishForward.z);
  const places=roadSpectators(),groundRay=new THREE.Raycaster(),down=new THREE.Vector3(0,-1,0),foot=new THREE.Vector3();
  for(const surface of world.gridPavement)surface.updateWorldMatrix(true,false);
  function pavement(x,z){
    group.localToWorld(foot.set(x,3,z));groundRay.set(foot,down);
    const hit=groundRay.intersectObjects(world.gridPavement,false)[0];
    if(!hit)return {y:world.roadSurfaceY-world.finishLine.y,sx:0,sz:0};
    const n=foot.copy(hit.face.normal).transformDirection(hit.object.matrixWorld);
    return {y:group.worldToLocal(hit.point).y,sx:-n.x/n.y,sz:-n.z/n.y};
  }
  // Each mark samples the physical road, including its camber. Spread those
  // raycasts over frames when the pub camera is already running.
  const crossing=[];
  let slice=performance.now();
  for(let i=0;i<places.length+17;i++){
    if(stagingActive && performance.now()-slice>2.4){
      await new Promise(requestAnimationFrame);
      if(!stagingActive()){group.removeFromParent();return null;}
      slice=performance.now();
    }
    if(i<places.length){const p=places[i];p.y=pavement(p.x,p.z).y;}
    else{const t=(i-places.length)/16;crossing.push(pavement(3.76+2.22*t,.83+.52*t));}
  }
  const crowd=raceSideline(group,places,renderer),pole=makeSignalFlag();group.add(pole.group);
  const point=new THREE.Vector3(),knuckles=new THREE.Vector3(),axis=new THREE.Vector3(),up=new THREE.Vector3(0,1,0);
  const cameraMark=new THREE.Vector3(),aim=new THREE.Vector3();
  let closed=false,actor,previous=-Infinity,spoken=false,voice,ambience;
  function resume(clip){if(clip?.paused && !clip.ended && !document.hidden)clip.play().catch(()=>{});}
  function pause(paused){for(const clip of [voice,ambience]){if(paused)clip?.pause();else resume(clip);}}
  let role,ready,selection=0;
  function selectStarter(passenger){
    const selected=passenger==="vega"?"hana":"vega";
    if(role===selected)return;
    role=selected;const request=++selection;
    const replacement=getawayPerformer(role,true).then(person=>{
      if(closed || request!==selection){person.dispose();return;}
      actor?.dispose();actor=person;group.add(actor.root);previous=-Infinity;
    }).catch(()=>{});
    ready=Promise.all([crowd.ready,replacement]);
  }
  selectStarter(passenger);
  function update(game){
    const countdown=game.phase==="countdown",time=countdown?-game.countdown:game.elapsed;
    const range=game.player.mesh.position.distanceToSquared(group.position);
    group.visible=range<115*115;if(!group.visible)return;
    const launch=time<5 && game.player.lap===0;
    crowd.update(game.reducedMotion?0:game.time,launch?smooth(time,-2.65,-.23):.15+.60*(range<34*34));
    if(!spoken && countdown && time>=-2.85){
      if(game.audio.enabled && !document.hidden){ambience=new Audio(stands);ambience.volume=.69;resume(ambience);}
      spoken=true;voice=playVoice("party-call",game.audio.enabled);
    }
    if(time-previous+.0001<1/(range<45*45?30:12) && time>=previous)return;
    previous=time;
    const lift=smooth(time,-3.0,-1.58),swing=smooth(time,-.57,.02),recover=smooth(time,.08,1.10);
    const stepTime=THREE.MathUtils.clamp((time+.27)/1.99,0,1),clear=stepTime*stepTime*(3-2*stepTime);
    const x=3.76+2.22*clear,z=.83+.52*clear;
    let gripX=x,gripY=1.23,gripZ=z;
    if(actor){
      // She turns on the loaded foot before stepping out of the launch lane,
      // then looks back at the field from the sideline.
      const travelYaw=Math.atan2(2.22,.52),turn=smooth(time,-1.09,.12);
      const index=Math.min(15,Math.floor(clear*16)),a=crossing[index],b=crossing[index+1],part=clear*16-index;
      actor.root.position.set(x,lerp(a.y,b.y,part),z);
      actor.root.rotation.y=lerp(-1.11,travelYaw,turn)-1.94*smooth(time,1.84,3.46);
      const stride=Math.hypot(2.22,.52),pace=stride*6*stepTime*(1-stepTime)/1.99;
      actor.pose(game.reducedMotion?0:time+4,stride*clear,pace,{nod:-.12*lift+.16*swing-.10*recover,gradeX:lerp(a.sx,b.sx,part),gradeZ:lerp(a.sz,b.sz,part)});
      const hand=point.set(-.24-.12*lift-.28*swing+.12*recover,.96+1.02*lift-.94*swing+.09*recover,.27+.27*swing);
      actor.reachFor("R",actor.root.localToWorld(hand));actor.grasp("R",.83);
      actor.root.localToWorld(point.set(.29+.13*(1-lift),1.01+.38*(1-lift),.30));actor.reachFor("L",point);
      actor.attend(game.player.mesh.getWorldPosition(point),.61);actor.speak(countdown?"party-call":null,time+2.85,.36);
      actor.bones.Bip01RFinger11.getWorldPosition(point);actor.bones.Bip01RFinger02.getWorldPosition(knuckles);point.lerp(knuckles,.42);
      group.worldToLocal(point);gripX=point.x;gripY=point.y;gripZ=point.z;
    }
    pole.group.position.set(gripX,gripY,gripZ);
    axis.set(-.54-.17*lift+.22*recover,.32+1.02*lift-1.83*swing,.19+.19*swing).normalize();
    pole.group.quaternion.setFromUnitVectors(up,axis);pole.group.rotateY(-.34);
    pole.set(launch?"checkered":"furled",game.reducedMotion?0:time+3.2);
  }
  function frame(game,desired,look){
    if(game.reducedMotion && game.phase!=="countdown")return;
    if(game.player.lap>0 || game.phase!=="countdown" && (game.phase!=="play" || game.elapsed>=1.65))return;
    const t=game.phase==="countdown"?-game.countdown:game.elapsed;
    const blend=1-smooth(t,.05,1.65),move=game.reducedMotion?1:smooth(t,-2.72,-.40);
    const phone=game.camera.aspect<1;
    cameraMark.set(lerp(5.40,6.76,move),lerp(1.62,2.04,move),lerp(4.20,6.65,move));
    aim.set(lerp(3.36,phone?1.65:.60,move),lerp(1.34,1.06,move),lerp(.42,phone?-1.45:-3.55,move));
    group.localToWorld(cameraMark);group.localToWorld(aim);
    desired.lerp(cameraMark,blend);look.lerp(aim,blend);
  }
  return {group,get ready(){return ready;},selectStarter,update,frame,pause,
    dispose(){closed=true;pause(true);actor?.dispose();pole.dispose();crowd.dispose();group.removeFromParent();}};
}
