import * as THREE from "three";
import strideCapture from "./cinematic/sidewalk-stride.json" with {type:"json"};
import {clone} from "three/addons/utils/SkeletonUtils.js";
import seatCapture from "./cinematic/getaway-seat.json" with {type:"json"};
import runCapture from "./cinematic/getaway-run.json" with {type:"json"};
import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};
import {loadModel} from "./model-loader.js";
import {acquireCloseup} from "./closeup-material.js";
import {sampleSpeech} from "./scene-speech.js";

import driverFile from "./models/street-life/commuter.glb?url&race-model";
import partnerFile from "./models/street-life/pedestrian.glb?url&race-model";

import officerFile from "./models/officer.glb?url&race-model";

import courierFile from "./models/getaway/courier.glb?url&race-model";
import lookoutFile from "./models/getaway/lookout.glb?url&race-model";
const files={driver:driverFile,partner:partnerFile,officer:officerFile,courier:courierFile,lookout:lookoutFile};
const crewModels=import.meta.glob("./models/crew/*.glb",{eager:true,import:"default",query:"?url&race-model"});
const pending=new Map();
const smooth=THREE.MathUtils.smoothstep;

function requestModel(url){
  if(!pending.has(url))pending.set(url,loadModel(url).catch(error=>{pending.delete(url);throw error;}));
  return pending.get(url);
}

export function warmStreetCast(){
  return Promise.all([driverFile,courierFile,...Object.values(crewModels)].map(requestModel));
}

export function warmGetawayCast(){return Promise.all([requestModel(courierFile),requestModel(lookoutFile),requestModel(driverFile)]);}

export function mouthAt(line,seconds){
  const samples=phrasing[line];
  if(!samples || seconds<0 || seconds*20>=samples.length)return 0;
  const frame=seconds*20,i=Math.floor(frame);
  return THREE.MathUtils.lerp(Number(samples[i]),Number(samples[i+1]??0),frame-i)/9;
}

export function seatAt(channel,progress){
  const keys=seatCapture[channel],frame=THREE.MathUtils.clamp(progress,0,1)*(keys.length-1),first=Math.floor(frame);
  return THREE.MathUtils.lerp(keys[first],keys[Math.min(keys.length-1,first+1)],frame-first)*.001;
}
export async function getawayPerformer(role,closeup=false) {
  const url=files[role] || crewModels["./models/crew/"+role+".glb"];
  const [source,motion]=await Promise.all([requestModel(url),requestModel(role==="officer"?driverFile:url)]);
  const root=new THREE.Group(), body=clone(source.scene), bones={};
  body.scale.setScalar(.01);root.add(body);
  body.traverse(node=>{
    if(node.isSkinnedMesh){node.frustumCulled=false;node.castShadow=true;node.receiveShadow=true;}
    if(node.isBone)bones[(node.userData.name || node.name).replace(/[^a-z0-9]/gi,"")]=node;
  });
  let portrait,portraitRequest,retired=false;
  const faces=[];body.traverse(n=>{if(n.isSkinnedMesh && n.material?.name.endsWith("_head"))faces.push(n);});
  const faceBase=faces[0]?.material;
  function focusFace(){
    if(!faceBase || retired)return;
    return portraitRequest??=acquireCloseup(faceBase).then(detail=>{
      if(!detail)return;
      if(retired){detail.release();return;}
      portrait=detail;for(const face of faces)face.material=detail.material;
    });
  }
  if(closeup)await focusFace();
  const mixer=new THREE.AnimationMixer(body);
  const actions={};
  for(const action of motion.animations.filter(c=>c.name==="walk" || c.name==="wait"))
    actions[action.name]=mixer.clipAction(action).play();
  // Layer gestures after sampling the existing full-body performance. Preserve
  // bone roll by applying each accent in the character's local space.
  const layers=[],delta=new THREE.Quaternion(),q=new THREE.Quaternion(),axis=new THREE.Vector3();
  const blinkOffset=Array.from(role).reduce((phase,c)=>(phase*1.47+c.charCodeAt(0)*.037)%3.76,0);
  let layerCount=0,lastMouth=0;
  const shifts=[];let shiftCount=0;
  function rememberJoint(joint){
    const layer=layers[layerCount] ??= {joint:null,rotation:new THREE.Quaternion()};
    layer.joint=joint;layer.rotation.copy(joint.quaternion);layerCount++;
  }
  function accent(joint,x,y,z,angle){
    if(!joint || !angle)return;
    rememberJoint(joint);
    joint.parent.getWorldQuaternion(q).invert().multiply(root.getWorldQuaternion(delta));
    axis.set(x,y,z).applyQuaternion(q).normalize();
    joint.quaternion.premultiply(delta.setFromAxisAngle(axis,angle));
  }
  function pose(seconds,metres=0,pace=0,{climb=0,reach=0,talk=0,look=0,nod=0,crouch=0,dance=0,cheer=0,drink=0,mouth=0,beat=seconds*6.04,hurry=0}={}){
    for(let i=shiftCount-1;i>=0;i--)shifts[i].joint.position.copy(shifts[i].position);
    shiftCount=0;lastMouth=mouth;
    for(let i=layerCount-1;i>=0;i--)layers[i].joint.quaternion.copy(layers[i].rotation);
    layerCount=0;
    const running=(1-hurry)*smooth(pace,1.5,2.85),stride=THREE.MathUtils.lerp(.80,1.78,running);
    const moving=THREE.MathUtils.clamp(pace*1.8,0,1);
    actions.walk.time=(metres/stride%1+1)%1*actions.walk.getClip().duration;
    actions.walk.setEffectiveWeight(moving);
    actions.wait.time=seconds%actions.wait.getClip().duration;actions.wait.setEffectiveWeight(1-moving);
    mixer.update(0);
    const cycle=(metres/stride%1+1)%1,swing=Math.sin(cycle*Math.PI*2);
    body.position.x=0;
    body.position.y=running*(.030-.043*Math.cos(cycle*Math.PI*4)) - dance*.034*(1-Math.cos(beat));
    accent(bones.Bip01Spine1,1,0,0,running*.20+climb*.32+reach*.22+crouch*.30);
    accent(bones.Bip01Head,0,1,0,look+talk*.13*Math.sin(seconds*2.3));
    accent(bones.Bip01Head,1,0,0,nod+talk*.045*Math.sin(seconds*3.7));
    accent(bones.Bip01MJaw,1,0,0,mouth*.14);
    accent(bones.Bip01MBottomLip,1,0,0,mouth*.044);
    const blink=Math.max(0,1-Math.abs((seconds+blinkOffset)%3.76-.16)/.088);
    for(const side of ["L","R"])accent(bones["Bip01"+side+"EyeBlinkTop"],1,0,0,blink*.38);
    accent(bones.Bip01RUpperArm,1,0,0,-reach*.86-running*.23*swing-talk*.23);
    accent(bones.Bip01LUpperArm,1,0,0,-climb*.96+running*.23*swing-talk*.12);
    accent(bones.Bip01RForearm,1,0,0,-.55*running-reach*.55-talk*.41);
    accent(bones.Bip01LForearm,1,0,0,-.52*running-climb*.45);
    accent(bones.Bip01LThigh,1,0,0,-.85*climb);
    accent(bones.Bip01LCalf,1,0,0,1.15*climb);
    if(running>.05 && contacts.length){
      for(const [i,leg] of contacts.entries()){
        const phase=(cycle+i*.5)%1,stance=.41;
        const track=phase<stance? .5-phase/stance : smooth((phase-stance)/(1-stance),0,1)-.5;
        const lift=phase<stance?0:Math.sin(Math.PI*(phase-stance)/(1-stance));
        gesture.copy(leg.ankle);gesture.z+=track*stride*stance*running;
        gesture.y+=lift*lift*.27*running;
        placeFoot(leg,gesture,.27*lift*running);
      }
    }
    if(dance && contacts.length){
      for(const [i,leg] of contacts.entries()){
        const lift=Math.max(0,Math.sin(beat+i*Math.PI));
        gesture.copy(leg.ankle);gesture.x+=dance*(i?1:-1)*(.05+.13*lift);
        gesture.z+=dance*.11*Math.sin(beat*.5+i*Math.PI);
        gesture.y+=dance*.095*lift*lift;placeFoot(leg,gesture,.14*lift*dance);
      }
    }
    if(dance || cheer || drink){
      const groove=Math.sin(beat),backbeat=Math.sin(beat*.5),bounce=(1-Math.cos(beat))*.5;
      accent(bones.Bip01Pelvis,0,1,0,dance*.23*backbeat);
      accent(bones.Bip01Spine1,0,0,1,dance*.17*groove+cheer*.04*backbeat);
      accent(bones.Bip01Spine2,0,1,0,-dance*.22*backbeat);
      accent(bones.Bip01Head,1,0,0,dance*.12*bounce-drink*.12);
      for(const [side,sign] of [["R",-1],["L",1]]){
        accent(bones["Bip01"+side+"Thigh"],1,0,0,-dance*(.09+.21*Math.max(0,sign*groove)));
        accent(bones["Bip01"+side+"Calf"],1,0,0,dance*(.16+.32*Math.max(0,sign*groove)));
        const lift=.5+.5*Math.sin(beat*.5+sign*1.6);
        const hand=gesture.set(sign*(.29+dance*(.04+.17*Math.cos(beat*.5+sign))+.14*cheer),
          1.00+dance*(.13+.44*lift)+cheer*(.72+.12*groove),
          .22+dance*(.06+.16*Math.cos(beat+sign)));
        if(side==="R" && drink)hand.lerp(sip.set(-.05,1.52,.15),drink);
        reachFor(side,root.localToWorld(hand));
      }
    }
    if(hurry && contacts.length && pace>.42)capturedRun(metres,hurry*smooth(pace,.42,2.10));
    for(const side of ["R","L"]){accent(bones["Bip01"+side+"Thigh"],1,0,0,-.91*crouch);accent(bones["Bip01"+side+"Calf"],1,0,0,1.39*crouch);}
  }
  const identity=new THREE.Quaternion();
  const faceOrigin=new THREE.Vector3(),faceDirection=new THREE.Vector3(),desired=new THREE.Vector3(),headBasis=new THREE.Quaternion();
  const normal=new THREE.Vector3(),parentTurn=new THREE.Quaternion(),inverseParent=new THREE.Quaternion(),turn=new THREE.Quaternion();
  const shapes=new Float32Array(5),faceShift=new THREE.Vector3(),localShift=new THREE.Vector3();
  function shiftFace(joint,x,y,z){
    if(!joint || !(x || y || z))return;
    const slot=shifts[shiftCount]??={joint:null,position:new THREE.Vector3()};
    shiftCount++;slot.joint=joint;slot.position.copy(joint.position);
    // Bone translations are in model units. Express a displacement in metres
    // in the head's frame before converting both endpoints to the parent.
    bones.Bip01Head.getWorldQuaternion(headBasis);
    faceShift.set(x,y,z).applyQuaternion(restFaceFrame).applyQuaternion(headBasis);
    joint.getWorldPosition(localShift);faceShift.add(localShift);
    joint.position.copy(joint.parent.worldToLocal(faceShift));
  }
  function speak(line,time,smile=0){
    const active=sampleSpeech(line,time,shapes);
    if(active){
      accent(bones.Bip01MJaw,1,0,0,shapes[0]-.14*lastMouth);
      shiftFace(bones.Bip01MUpperLip,0,shapes[1],shapes[3]);
      shiftFace(bones.Bip01MBottomLip,0,shapes[2],shapes[3]*.85);
    }
    for(const [side,sign] of [["L",1],["R",-1]]){
      const spread=(active?shapes[4]:0)+smile*.0035;
      shiftFace(bones["Bip01"+side+"MouthCorner"],sign*spread,.0035*smile,active?shapes[3]*.54:0);
      shiftFace(bones["Bip01"+side+"Cheek"],0,.0022*smile,0);
    }
  }
  function attend(point,weight=1){
    const head=bones.Bip01Head;
    bones.Bip01LEye.getWorldPosition(faceOrigin);
    faceOrigin.lerp(bones.Bip01REye.getWorldPosition(normal),.5);
    desired.subVectors(point,faceOrigin).normalize();
    head.getWorldQuaternion(headBasis);
    faceDirection.set(0,0,1).applyQuaternion(restFaceFrame).applyQuaternion(headBasis);
    turn.setFromUnitVectors(faceDirection,desired);
    const angle=turn.angleTo(identity);
    turn.slerp(identity,1-weight*Math.min(1,.54/Math.max(angle,.001)));
    head.parent.getWorldQuaternion(parentTurn);
    turn.premultiply(inverseParent.copy(parentTurn).invert()).multiply(parentTurn);
    rememberJoint(head);head.quaternion.premultiply(turn);
  }
  const gesture=new THREE.Vector3(),sip=new THREE.Vector3();
  const shoulder=new THREE.Vector3(),elbow=new THREE.Vector3(),wrist=new THREE.Vector3();
  const along=new THREE.Vector3(),pole=new THREE.Vector3(),bend=new THREE.Vector3(),from=new THREE.Vector3(),to=new THREE.Vector3();
  function aimJoint(bone,child,destination,weight=1){
    bone.getWorldPosition(from);child.getWorldPosition(to);to.sub(from).normalize();
    from.subVectors(destination,from).normalize();
    bone.parent.getWorldQuaternion(q).invert();
    to.applyQuaternion(q);from.applyQuaternion(q);
    rememberJoint(bone);
    delta.setFromUnitVectors(to,from);
    if(weight<1)delta.slerp(identity,1-weight);
    bone.quaternion.premultiply(delta);
  }
  function reachFor(side,destination){
    const upper=bones["Bip01"+side+"UpperArm"],lower=bones["Bip01"+side+"Forearm"],hand=bones["Bip01"+side+"Hand"];
    solve(upper,lower,hand,destination,side==="R"?-1:1);
  }
  function pointAt(side,destination,weight){
    aimJoint(bones["Bip01"+side+"Hand"],bones["Bip01"+side+"Finger12"],destination,weight);
  }
  function leanOnBike(weight,driver){
    const pitch=weight*(driver?.65:.37);
    accent(bones.Bip01Pelvis,1,0,0,pitch*.38);
    accent(bones.Bip01Spine,1,0,0,pitch*.38);
    accent(bones.Bip01Spine1,1,0,0,pitch*.24);
    accent(bones.Bip01Neck,1,0,0,-pitch*.74);
  }
  function enterSeat(progress,side){
    const influence=smooth(progress,0,.17);
    const pitch=seatAt("spine",progress)*influence;
    const lean=seatAt("shoulder",progress)*side*influence;
    // Use the full measured bend across the hips, lumbar and thoracic
    // joints. The neck straightens relative to the chest beneath the roof.
    accent(bones.Bip01Pelvis,1,0,0,pitch*.32);
    accent(bones.Bip01Spine,1,0,0,pitch*.33);
    accent(bones.Bip01Spine1,1,0,0,pitch*.28);
    accent(bones.Bip01Spine2,1,0,0,pitch*.07);
    accent(bones.Bip01Spine1,0,0,1,lean*.67);
    accent(bones.Bip01Neck,1,0,0,seatAt("head",progress)*influence*.75-pitch*.70);
    accent(bones.Bip01Head,0,1,0,-side*.18*Math.sin(progress*Math.PI));
  }
  const across=new THREE.Vector3(),toward=new THREE.Vector3(),knuckleNormal=new THREE.Vector3();
  function grasp(side,strength,indexStraight=false){
    const prefix="Bip01"+side+"Finger";
    // Curl around the knuckles' own transverse axis so a turned wrist
    // keeps hold of its strap as the elbow and shoulder move.
    const index=bones[prefix+"1"],little=bones[prefix+"4"],middle=bones[prefix+"2"];
    if(!index || !little || !middle)return;
    across.copy(little.getWorldPosition(toward)).sub(index.getWorldPosition(shoulder)).normalize();
    if(side==="R")across.negate();
    const wrist=bones["Bip01"+side+"Hand"];
    toward.copy(middle.getWorldPosition(shoulder)).sub(wrist.getWorldPosition(elbow)).normalize();
    knuckleNormal.crossVectors(across,toward).normalize();
    // Inside is towards the thumb pad, mirrored for the other hand.
    if(knuckleNormal.dot(bones[prefix+"0"].getWorldPosition(shoulder).sub(elbow))<0)across.negate();
    for(let finger=indexStraight?2:1;finger<=4;finger++)for(const [joint,angle] of [["",.43],["1",.69],["2",.42]]){
      const bone=bones[prefix+finger+joint];if(!bone)continue;
      rememberJoint(bone);bone.parent.getWorldQuaternion(q).invert();
      axis.copy(across).applyQuaternion(q);bone.quaternion.premultiply(delta.setFromAxisAngle(axis,angle*strength));
    }
  }
  function solve(upper,lower,hand,destination,sign){
    upper.getWorldPosition(shoulder);lower.getWorldPosition(elbow);hand.getWorldPosition(wrist);
    const a=shoulder.distanceTo(elbow),b=elbow.distanceTo(wrist);
    along.subVectors(destination,shoulder);
    const d=THREE.MathUtils.clamp(along.length(),Math.abs(a-b)+.001,a+b-.001);
    along.normalize();pole.subVectors(elbow,shoulder);pole.addScaledVector(along,-pole.dot(along));
    if(pole.lengthSq()<.00001)pole.set(sign,-.3,0);
    const k=(a*a-b*b+d*d)/(2*d);
    bend.copy(shoulder).addScaledVector(along,k).addScaledVector(pole.normalize(),Math.sqrt(Math.max(0,a*a-k*k)));
    aimJoint(upper,lower,bend);aimJoint(lower,hand,destination);
  }
  function dispose(){
    if(retired)return;retired=true;portrait?.release();mixer.stopAllAction();mixer.uncacheRoot(body);
    const skeletons=new Set();body.traverse(n=>{if(n.skeleton)skeletons.add(n.skeleton);});
    for(const skeleton of skeletons)skeleton.dispose();
    root.removeFromParent();
  }
  const contacts=[],footRotation=new THREE.Quaternion();
  function placeFoot(leg,target,roll){
    solve(leg.hip,leg.knee,leg.foot,root.localToWorld(target),1);
    rememberJoint(leg.foot);
    leg.foot.parent.getWorldQuaternion(q).invert();root.getWorldQuaternion(footRotation);
    leg.foot.quaternion.copy(q).multiply(footRotation).multiply(leg.rotation);
    accent(leg.foot,1,0,0,roll);
  }
  const runnerDirection=new THREE.Vector3(),runnerEnd=new THREE.Vector3(),runnerFrame=new THREE.Quaternion();
  const anchor=new THREE.Vector3(),previousSole=new THREE.Quaternion();
  function capturedRun(metres,weight){
    const phase=THREE.MathUtils.euclideanModulo(metres/runCapture.stride,1)*runCapture.frames;
    const first=Math.floor(phase),next=(first+1)%runCapture.frames,f=phase-first;
    function sample(key,channel=0,width=1){
      const values=runCapture.tracks[key];
      return THREE.MathUtils.lerp(values[first*width+channel],values[next*width+channel],f)*.001;
    }
    root.getWorldQuaternion(runnerFrame);
    accent(bones.Bip01Spine1,1,0,0,sample("lean",0,3)*weight);
    accent(bones.Bip01Spine1,0,0,1,sample("lean",1,3)*weight);
    accent(bones.Bip01Spine2,0,1,0,sample("lean",2,3)*weight);
    let sole=Infinity;
    for(const leg of contacts){
      for(const [key,a,b] of leg.runJoints){
        runnerDirection.set(sample(key,0,3),sample(key,1,3),sample(key,2,3)).normalize().applyQuaternion(runnerFrame);
        a.getWorldPosition(runnerEnd).add(runnerDirection);aimJoint(a,b,runnerEnd,weight);
      }
      const pitch=sample(leg.side+"roll");
      const foot=leg.foot;previousSole.copy(foot.quaternion);
      rememberJoint(foot);foot.parent.getWorldQuaternion(q).invert();
      foot.quaternion.copy(q).multiply(runnerFrame).multiply(leg.rotation);
      accent(foot,1,0,0,pitch);
      if(weight<1)foot.quaternion.slerp(previousSole,1-weight);
      foot.getWorldPosition(anchor);root.worldToLocal(anchor);
      const contactDepth=leg.ankle.y*Math.cos(pitch)+(pitch>0?.17:-.064)*Math.sin(pitch);
      sole=Math.min(sole,anchor.y-contactDepth);
    }
    body.position.y+=(sample("flight")-sole)*weight;
  }

  function bodyTake(frame,weight=1){
    // Directions are expressed in the captured pelvis frame, so each partner keeps their own proportions.
    root.getWorldQuaternion(runnerFrame);
    body.position.y+=frame[3]*weight;
    accent(bones.Bip01Spine1,1,0,0,frame[4]*.75*weight);
    accent(bones.Bip01Spine2,0,1,0,frame[5]*.85*weight);
    accent(bones.Bip01Spine1,0,0,1,frame[6]*.85*weight);
    if(frame.length>=40){
      accent(bones.Bip01Neck,0,1,0,frame[37]*weight*.35);
      accent(bones.Bip01Head,0,1,0,frame[37]*weight*.65);
      accent(bones.Bip01Head,1,0,0,frame[38]*weight);
      accent(bones.Bip01Head,0,0,1,frame[39]*weight*.78);
    }
    for(const [i,leg] of contacts.entries()){
      let offset=7+15*i;
      for(const [,upper,lower] of leg.runJoints){
        runnerDirection.fromArray(frame,offset).normalize().applyQuaternion(runnerFrame);
        upper.getWorldPosition(runnerEnd).add(runnerDirection);
        aimJoint(upper,lower,runnerEnd,weight);offset+=3;
      }
      // World-space ankle marks keep the support shoe on the street during the weight transfer.
      gesture.set(frame[offset],leg.ankle.y+frame[offset+1],frame[offset+2]);
      if(weight<1)gesture.lerp(root.worldToLocal(leg.foot.getWorldPosition(anchor)),1-weight);
      const roll=frame.length>=42?-frame[40+i]:Math.min(.38,frame[offset+1]*2.2);
      placeFoot(leg,gesture,roll*weight);
    }
  }

  const streetFrame=new Float32Array(42);
  function sidewalk(metres,pace,variant=0){
    const weight=smooth(pace,.025,.58);
    if(!weight)return;
    const length=strideCapture.stride*(variant?.93:1);
    const f=THREE.MathUtils.euclideanModulo(metres/length+(variant?.47:0),1)*(strideCapture.frames.length-1);
    const i=Math.floor(f),a=strideCapture.frames[i],b=strideCapture.frames[i+1]||a;
    for(let j=0;j<streetFrame.length;j++)streetFrame[j]=THREE.MathUtils.lerp(a[j],b[j],f-i)*.001;
    // A step is sampled by its travelled metres, including on a bend or while braking.
    streetFrame[21]*=length/strideCapture.stride;streetFrame[36]*=length/strideCapture.stride;
    root.rotation.y+=streetFrame[2]*weight;body.position.x=streetFrame[0]*weight;
    bodyTake(streetFrame,weight);
  }
  function stepFoot(side,target,roll,weight){
    const leg=contacts.find(item=>item.side===side);
    if(!leg || weight<=0)return;
    const current=leg.foot.getWorldPosition(anchor).lerp(target,weight);
    placeFoot(leg,root.worldToLocal(current),roll*weight);
  }
  const restFaceFrame=new THREE.Quaternion();
  pose(0);bones.Bip01Head.getWorldQuaternion(restFaceFrame).invert();
  for(const side of ["L","R"]){
    const foot=bones["Bip01"+side+"Foot"];
    const limb=name=>bones["Bip01"+side+name];
    const runJoints=[["thigh","Thigh","Calf"],["shin","Calf","Foot"],["upper","UpperArm","Forearm"],["forearm","Forearm","Hand"]]
      .map(([key,a,b])=>[side+key,limb(a),limb(b)]);
    contacts.push({side,runJoints,hip:bones["Bip01"+side+"Thigh"],knee:bones["Bip01"+side+"Calf"],foot,
      ankle:root.worldToLocal(foot.getWorldPosition(new THREE.Vector3())),rotation:foot.getWorldQuaternion(new THREE.Quaternion())});
  }
  return {root,body,bones,pose,focusFace,sidewalk,bodyTake,attend,speak,reachFor,pointAt,grasp,enterSeat,leanOnBike,stepFoot,dispose};
}
