import * as THREE from "three";

const angle=(a,b)=>Math.atan2(Math.sin(b-a),Math.cos(b-a));
const vector=(x=0,z=0)=>new THREE.Vector3(x,0,z);

export function pubWalk(floor,driver,people,camera){
  const pos=vector(),target=vector(),ray=new THREE.Raycaster(),ground=new THREE.Plane(new THREE.Vector3(0,1,0),0);
  let state=null,path=null,travel=0,headingTo=null;
  function begin(clock){
    if(state)return state;
    const {x,z}=driver.root.position;
    state={x,z,yaw:driver.root.rotation.y,distance:0,pace:0,vx:0,vz:0,age:clock,eyeX:x,eyeZ:z,partner:null};
    return state;
  }
  function distance(role){const p=people.get(role).root.position;return Math.hypot(p.x-state.x,p.z-state.z);}
  function nearest(){return state?[...people.keys()].filter(id=>distance(id)<1.83).sort((a,b)=>distance(a)-distance(b))[0]:null;}
  function visit(id){
    if(!state || !people.has(id))return false;
    const actor=people.get(id);actor.focusFace();const person=actor.root;
    const from=pos.set(state.x,0,state.z);
    let best=null,score=Infinity;
    for(const offset of [0,-.78,.78,-1.57,1.57,Math.PI]){
      const yaw=person.rotation.y+offset;
      const x=person.position.x+1.16*Math.sin(yaw),z=person.position.z+1.16*Math.cos(yaw);
      target.set(x,0,z);if(from.distanceTo(target)+Math.abs(offset)*.23>=score)continue;
      const route=floor.route(from,target);if(!route)continue;
      const cost=route.getLength()+Math.abs(offset)*.23;if(cost<score){best=route;score=cost;}
    }
    if(!best)return false;path=best;travel=0;headingTo=id;state.partner=null;return true;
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
    const route=floor.route(pos.set(state.x,0,state.z),target);
    if(route){path=route;travel=0;headingTo=null;state.partner=null;}
  }
  function talk(id=nearest()){
    if(!id || !state || distance(id)>2.05)return null;
    people.get(id).focusFace();path=null;headingTo=null;state.partner=id;state.vx=state.vz=0;return id;
  }
  function move(input,dt){
    if(!state)return;
    const s=state,magnitude=Math.hypot(input.x,input.z);
    s.age+=dt;let arrived=null,dx=input.x,dz=input.z,pace=input.run?2.65:1.45;
    if(magnitude>.13){path=null;headingTo=null;s.partner=null;}
    else if(path){
      const length=path.getLength(),remaining=length-travel;
      pace=Math.min(1.48,Math.max(.24,remaining*3.4),s.pace+dt*3.9);
      travel=Math.min(length,travel+pace*dt);
      const p=path.getPointAt(travel/Math.max(.001,length),target);
      dx=p.x-s.x;dz=p.z-s.z;
      const m=Math.hypot(dx,dz);if(m>.0001){s.vx=dx/Math.max(dt,.0001);s.vz=dz/Math.max(dt,.0001);}
      if(travel>=length-.005){arrived=headingTo;path=null;headingTo=null;}
    }
    if(magnitude>.13 || (!path && !arrived)){
      const norm=Math.max(1,magnitude),ease=1-Math.exp(-dt*(magnitude?7:13));
      s.vx+=(input.x*pace/norm-s.vx)*ease;s.vz+=(input.z*pace/norm-s.vz)*ease;
    }
    const x=s.x+s.vx*dt,z=s.z+s.vz*dt;
    const nx=floor.open(x,s.z)?x:s.x,nz=floor.open(nx,z)?z:s.z;
    const step=Math.hypot(nx-s.x,nz-s.z);s.distance+=step;s.pace=dt?step/dt:0;s.x=nx;s.z=nz;
    if(arrived && distance(arrived)<2.05)talk(arrived);
    const other=s.partner && people.get(s.partner).root.position;
    if(other || s.pace>.05){
      const yaw=other?Math.atan2(other.x-s.x,other.z-s.z):Math.atan2(s.vx,s.vz);
      s.yaw+=angle(s.yaw,yaw)*(1-Math.exp(-dt*(other?6.0:9.1)));
    }
    const ease=1-Math.exp(-dt*6);s.eyeX+=(s.x-s.eyeX)*ease;s.eyeZ+=(s.z-s.eyeZ)*ease;
    return arrived && s.partner;
  }
  function leave(){if(state)state.partner=null;path=null;headingTo=null;}
  function end(){state=null;path=null;headingTo=null;}
  return {begin,move,visit,hit,nearest,talk,leave,end,get state(){return state;},get destination(){return headingTo;}};
}
