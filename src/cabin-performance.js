import * as THREE from "three";

const {smoothstep:smooth,lerp}=THREE.MathUtils;

// Keep the performers attached to this particular vehicle through the ignition,
// flag drop and braking. Geometry anchors also accommodate the taller cabs.
export function cabinPerformance(car,doors){
  const target=new THREE.Vector3(),joint=new THREE.Vector3(),sight=new THREE.Vector3();
  const web=new THREE.MeshStandardMaterial({color:0x292a29,roughness:.9,side:THREE.DoubleSide});
  const metal=new THREE.MeshStandardMaterial({color:0x918b7e,metalness:.75,roughness:.31});
  const lockGeometry=new THREE.BoxGeometry(.040,.047,.014);
  const belts=[-1,1].map(side=>{
    const geometry=new THREE.BufferGeometry();
    geometry.setAttribute("position",new THREE.Float32BufferAttribute(new Float32Array(8*3),3).setUsage(THREE.DynamicDrawUsage));
    geometry.setIndex([0,1,2,2,1,3,2,3,4,4,3,5,4,5,6,6,5,7]);
    const strip=new THREE.Mesh(geometry,web),tongue=new THREE.Mesh(lockGeometry,metal);
    strip.frustumCulled=false;car.add(strip,tongue);
    return {side,strip,tongue,positions:geometry.attributes.position};
  });
  const anchors=Array.from({length:4},()=>new THREE.Vector3()),chest=new THREE.Vector3(),sideways=new THREE.Vector3();
  function webbing(actor,passenger,buckled){
    const {strip,tongue,positions,side}=belts[passenger?1:0];
    strip.visible=tongue.visible=true;
    const socket=anchors[3];
    socket.set(side*(doors.halfWidth*.37-.17),doors.seatY+.12,doors.seatZ-.13);
    anchors[0].set(side*doors.halfWidth*.78,Math.min(car.userData.footprint.top-.13,doors.seatY+.79),doors.seatZ+.22);
    car.worldToLocal(actor.bones[passenger?"Bip01RClavicle":"Bip01LClavicle"].getWorldPosition(anchors[1]));
    anchors[1].x+=side*.115;anchors[1].y+=.017;anchors[1].z-=.071;
    car.worldToLocal(actor.bones.Bip01Spine2.getWorldPosition(chest));
    chest.z-=.144;
    socket.lerp(anchors[0],1-buckled);
    socket.z-=.10*Math.sin(buckled*Math.PI);
    anchors[1].lerp(anchors[0],1-buckled);anchors[2].lerpVectors(anchors[1],socket,.46);
    anchors[2].z=lerp(anchors[2].z,Math.min(chest.z,anchors[2].z-.044),buckled);
    for(let j=0;j<4;j++){
      const a=anchors[j],b=anchors[j===3?2:j+1];
      sideways.subVectors(b,a);if(j===3)sideways.negate();
      sideways.set(-sideways.y,sideways.x,0).normalize().multiplyScalar(.021);
      positions.setXYZ(2*j,a.x-sideways.x,a.y-sideways.y,a.z);
      positions.setXYZ(2*j+1,a.x+sideways.x,a.y+sideways.y,a.z);
    }
    positions.needsUpdate=true;strip.geometry.computeVertexNormals();
    tongue.position.copy(socket);tongue.rotation.set(-.21,side*.31,side*.36);
    return socket;
  }
  function sit(actor,passenger,weight,clock,launch,arrival,partner){
    if(!weight)return;
    const side=passenger?1:-1,seatX=side*doors.halfWidth*.37;
    const recoil=smooth(launch,0,.16)*(1-smooth(launch,.17,.77));
    const brake=arrival?smooth(clock,1.55,2.42)*(1-smooth(clock,2.48,3.10)):0;
    car.localToWorld(target.set(seatX,doors.seatY+.10,doors.seatZ+.030*recoil));
    actor.bones.Bip01Pelvis.getWorldPosition(joint);
    actor.root.position.addScaledVector(target.sub(joint),weight);
    actor.root.updateWorldMatrix(true,false);
    const glance=partner?smooth(clock,-1.04,-.63)*(1-smooth(clock,-.31,.25)):0;
    sight.set(lerp(seatX,side*-doors.halfWidth*.85,glance),doors.seatY+.78-.065*brake,
      lerp(doors.doorZ-3.4,doors.seatZ-.035,glance));
    actor.attend(car.localToWorld(sight),weight*(.58+.39*glance));
    actor.speak(null,0,weight*(.07+.40*glance));
    const delay=passenger?.18:0;
    const pull=arrival?1-smooth(clock,2.72+delay,3.26+delay):smooth(clock,-1.48+delay,-.42+delay);
    const latch=webbing(actor,passenger,pull);
    const graspBelt=arrival?smooth(clock,2.59+delay,2.86+delay)*(1-smooth(clock,3.13+delay,3.54+delay)):smooth(clock,-1.68+delay,-1.25+delay)*(1-smooth(clock,-.39+delay,-.13+delay));
    for(const [hand,sign] of [["L",-1],["R",1]]){
      if(passenger){
        target.set(seatX+sign*.115,doors.seatY+.17,doors.seatZ-.26);
        if(hand==="R"){
          const brace=(.35+.65*recoil)*(1-brake);
          target.x=lerp(target.x,doors.halfWidth*.83,brace);
          target.y+=.20*brace;target.z+=.04*brace;
        }
        car.localToWorld(target);
      }else doors.wheelGrip(sign,target,.040*Math.sin(clock*1.15)*(1-recoil));
      if(hand===(passenger?"L":"R") && graspBelt){
        car.localToWorld(joint.copy(latch));target.lerp(joint,graspBelt);
      }
      actor.bones["Bip01"+hand+"Hand"].getWorldPosition(joint).lerp(target,weight);
      actor.reachFor(hand,joint);actor.grasp(hand,weight*(passenger?.22:.74));
      car.localToWorld(target.set(seatX+sign*.12,doors.seatY-.14,doors.seatZ-.50-(hand==="R"&&!passenger?.09:0)));
      actor.stepFoot(hand,target,-.16,weight);
    }
  }
  return {sit,reset(){for(const b of belts)b.strip.visible=b.tongue.visible=false;},
    dispose(){for(const b of belts){b.strip.geometry.dispose();b.strip.removeFromParent();b.tongue.removeFromParent();}
      web.dispose();metal.dispose();lockGeometry.dispose();}};
}
