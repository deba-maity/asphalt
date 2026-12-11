import {conversationDistance} from "./conversation-distance.js";
import * as THREE from "three";

const angle=(a,b)=>Math.atan2(Math.sin(b-a),Math.cos(b-a));
const vector=(x=0,z=0)=>new THREE.Vector3(x,0,z);

export function pubWalk(floor,driver,people,camera){
  const pos=vector(),target=vector(),ahead=vector(),ray=new THREE.Raycaster(),ground=new THREE.Plane(new THREE.Vector3(0,1,0),0);
  let state=null,path=null,travel=0,headingTo=null,lastGuest=null;
  let nearSince=0,focused=null;
  function begin(clock){
    if(state)return state;
    const {x,z}=driver.root.position;
    state={x,z,yaw:driver.root.rotation.y,distance:0,pace:0,vx:0,vz:0,age:clock,turnRate:0,eyeX:x,eyeZ:z,
      orbit:0,orbitGoal:0,pitch:0,pitchGoal:0,partner:null};
    return state;
  }
  function distance(role){const p=people.get(role).root.position;return Math.hypot(p.x-state.x,p.z-state.z);}
  const personalSpace=.52;
  function aisle(x,z){
    for(const {root} of people.values()){
      if(Math.hypot(root.position.x-x,root.position.z-z)<personalSpace)return false;
    }
    return true;
  }
  function nearest(){
    if(!state)return null;
    let best=null,score=Infinity;
    for(const [id,{root}] of people){
      const p=root.position,d=conversationDistance(p.x-state.x,p.z-state.z,state.yaw,1.83,lastGuest===id);
      if(d<score){best=id;score=d;}
    }
    if(best!==lastGuest)nearSince=state.age;
    if(best && best!==focused && state.age-nearSince>.35){
      people.get(best).focusFace();focused=best;
    }
    lastGuest=best;return best;
  }
  function visit(id){
    if(!state || !people.has(id))return false;
    const actor=people.get(id);actor.focusFace();const person=actor.root;
    const from=pos.set(state.x,0,state.z);
    let best=null,score=Infinity;
    for(const offset of [0,-.78,.78,-1.57,1.57,Math.PI]){
      const yaw=person.rotation.y+offset;
      const x=person.position.x+1.16*Math.sin(yaw),z=person.position.z+1.16*Math.cos(yaw);
      target.set(x,0,z);if(from.distanceTo(target)+Math.abs(offset)*.23>=score)continue;
      const route=floor.route(from,target,aisle);if(!route)continue;
      const cost=route.getLength()+Math.abs(offset)*.23;if(cost<score){best=route;score=cost;}
    }
    if(!best)return false;
    path=best;travel=0;headingTo=id;state.partner=null;return true;
  }
  function hit(x,y){
    if(!state)return;
    let best=null,score=Infinity;
    camera.updateMatrixWorld();
    for(const [id,actor] of people){
      actor.bones.Bip01Head.getWorldPosition(target);target.y-=.28;target.project(camera);
      const dx=(target.x-x)*camera.aspect,dy=target.y-y;
      const d=Math.hypot(dx,dy);
      if(target.z>=-1 && target.z<=1 && d<.22 && d<score){best=id;score=d;}
    }
    if(best){visit(best);return;}
    ray.setFromCamera({x,y},camera);
    if(!ray.ray.intersectPlane(ground,target))return;
    const route=floor.route(pos.set(state.x,0,state.z),target,aisle);
    if(route){path=route;travel=0;headingTo=null;state.partner=null;}
  }
  function talk(id=nearest()){
    if(!id || !state || distance(id)>2.05)return null;
    people.get(id).focusFace();path=null;headingTo=null;state.partner=id;state.vx=state.vz=0;return id;
  }
  function move(input,dt){
    if(!state)return;
    const s=state,magnitude=Math.hypot(input.x,input.z);
    if(!s.partner){
      s.orbitGoal-=input.lookX||0;s.pitchGoal=THREE.MathUtils.clamp(s.pitchGoal+(input.lookY||0),-.64,.71);
      s.orbit=THREE.MathUtils.damp(s.orbit,s.orbitGoal,19,dt);s.pitch=THREE.MathUtils.damp(s.pitch,s.pitchGoal,17,dt);
    }
    const c=Math.cos(s.orbit),u=Math.sin(s.orbit),moveX=input.x*c+input.z*u,moveZ=input.z*c-input.x*u;
    s.age+=dt;let arrived=null,dx=moveX,dz=moveZ,aimYaw=null,pace=input.run?2.65:1.45;
    if(magnitude>.13){
      path=null;headingTo=null;s.partner=null;aimYaw=Math.atan2(moveX,moveZ);
      pace*=THREE.MathUtils.smoothstep(Math.cos(s.yaw-aimYaw),.12,.91);
    }
    else if(path){
      const length=path.getLength(),remaining=length-travel;
      path.getPointAt(Math.min(1,(travel+.42)/Math.max(.001,length)),ahead);
      aimYaw=Math.atan2(ahead.x-s.x,ahead.z-s.z);
      const turn=Math.abs(angle(s.yaw,aimYaw));
      const cornerSpeed=1.53*THREE.MathUtils.smoothstep(Math.cos(turn),.12,.91);
      pace=Math.min(cornerSpeed,Math.max(.16,Math.sqrt(remaining*4.9)),s.pace+dt*3.9);
      travel=Math.min(length,travel+pace*dt);
      const p=path.getPointAt(travel/Math.max(.001,length),target);
      dx=p.x-s.x;dz=p.z-s.z;
      s.vx=dx/Math.max(dt,.0001);s.vz=dz/Math.max(dt,.0001);
      if(travel>=length-.005){arrived=headingTo;path=null;headingTo=null;}
    }
    if(magnitude>.13 || (!path && !arrived)){
      const norm=Math.max(1,magnitude),ease=1-Math.exp(-dt*(magnitude?7:13));
      s.vx+=(moveX*pace/norm-s.vx)*ease;s.vz+=(moveZ*pace/norm-s.vz)*ease;
    }
    let x=s.x+s.vx*dt,z=s.z+s.vz*dt;
    // Slide along a guest's shoulder when brushing past them. A direct
    // approach stops within speaking distance, with both sets of feet clear.
    if(magnitude>.13 || !path)for(const {root} of people.values()){
      const dx=x-root.position.x,dz=z-root.position.z,length=Math.hypot(dx,dz);
      if(length<personalSpace && length>.0001){
        x=root.position.x+personalSpace*dx/length;z=root.position.z+personalSpace*dz/length;
      }
    }
    const nx=floor.open(x,s.z)?x:s.x,nz=floor.open(nx,z)?z:s.z;
    const step=Math.hypot(nx-s.x,nz-s.z);s.distance+=step;s.pace=dt?step/dt:0;s.x=nx;s.z=nz;
    if(arrived && distance(arrived)<2.05)talk(arrived);
    const other=s.partner && people.get(s.partner).root.position;
    if(other || aimYaw!==null || s.pace>.05){
      const yaw=other?Math.atan2(other.x-s.x,other.z-s.z):aimYaw??Math.atan2(s.vx,s.vz);
      const delta=angle(s.yaw,yaw);
      const wanted=THREE.MathUtils.clamp(delta*(other?5.7:9.1),-4.7,4.7);
      s.turnRate=THREE.MathUtils.damp(s.turnRate,wanted,15,dt);
      const step=s.turnRate*dt;
      if(step*delta>=0 && Math.abs(step)>=Math.abs(delta)){s.yaw+=delta;s.turnRate=0;}
      else s.yaw+=step;
      s.look=THREE.MathUtils.clamp(delta*.30,-.40,.40);
    }else{
      s.turnRate=0;s.look=(s.look||0)*Math.exp(-dt*5);
    }
    const ease=1-Math.exp(-dt*6);s.eyeX+=(s.x-s.eyeX)*ease;s.eyeZ+=(s.z-s.eyeZ)*ease;
    return arrived && s.partner;
  }
  function settle(){if(state)state.vx=state.vz=state.pace=state.turnRate=0;}
  function leave(){if(state)state.partner=null;path=null;headingTo=null;}
  function end(){state=null;path=null;headingTo=null;}
  return {begin,move,visit,hit,nearest,talk,leave,end,settle,get state(){return state;},get destination(){return headingTo;},get navigating(){return !!path;}};
}
