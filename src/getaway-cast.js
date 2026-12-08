import * as THREE from "three";
import {clone} from "three/addons/utils/SkeletonUtils.js";
import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};
import {loadModel} from "./model-loader.js";

import driverFile from "./models/street-life/commuter.glb?url&race-model";
import partnerFile from "./models/street-life/pedestrian.glb?url&race-model";

import officerFile from "./models/officer.glb?url&race-model";

const files={driver:driverFile,partner:partnerFile,officer:officerFile};
const crewModels=import.meta.glob("./models/crew/*.glb",{eager:true,import:"default",query:"?url&race-model"});
const pending=new Map();
const smooth=THREE.MathUtils.smoothstep;

function requestModel(url){
  if(!pending.has(url))pending.set(url,loadModel(url).catch(error=>{pending.delete(url);throw error;}));
  return pending.get(url);
}

export function mouthAt(line,seconds){
  const samples=phrasing[line];
  if(!samples || seconds<0 || seconds*20>=samples.length)return 0;
  const frame=seconds*20,i=Math.floor(frame);
  return THREE.MathUtils.lerp(Number(samples[i]),Number(samples[i+1]??0),frame-i)/9;
}

export async function getawayPerformer(role) {
  const url=files[role] || crewModels["./models/crew/"+role+".glb"];
  const [source,motion]=await Promise.all([requestModel(url),requestModel(role==="officer"?driverFile:url)]);
  const root=new THREE.Group(), body=clone(source.scene), bones={};
  body.scale.setScalar(.01);root.add(body);
  body.traverse(node=>{
    if(node.isSkinnedMesh){node.frustumCulled=false;node.castShadow=true;node.receiveShadow=true;}
    if(node.isBone)bones[(node.userData.name || node.name).replace(/[^a-z0-9]/gi,"")]=node;
  });
  const mixer=new THREE.AnimationMixer(body);
  const actions={};
  for(const action of motion.animations.filter(c=>c.name==="walk" || c.name==="wait"))
    actions[action.name]=mixer.clipAction(action).play();
  // Layer gestures after sampling the existing full-body performance. Preserve
  // bone roll by applying each accent in the character's local space.
  const layers=[],delta=new THREE.Quaternion(),q=new THREE.Quaternion(),axis=new THREE.Vector3();
  let layerCount=0;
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
  function pose(seconds,metres=0,pace=0,{climb=0,reach=0,talk=0,look=0,crouch=0,dance=0,cheer=0,drink=0,mouth=0,beat=seconds*6.04}={}){
    for(let i=layerCount-1;i>=0;i--)layers[i].joint.quaternion.copy(layers[i].rotation);
    layerCount=0;
    const running=smooth(pace,1.5,2.85),stride=THREE.MathUtils.lerp(.80,1.78,running);
    const moving=THREE.MathUtils.clamp(pace*1.8,0,1);
    actions.walk.time=(metres/stride%1+1)%1*actions.walk.getClip().duration;
    actions.walk.setEffectiveWeight(moving);
    actions.wait.time=seconds%actions.wait.getClip().duration;actions.wait.setEffectiveWeight(1-moving);
    mixer.update(0);
    const cycle=(metres/stride%1+1)%1,swing=Math.sin(cycle*Math.PI*2);
    body.position.y=running*(.030-.043*Math.cos(cycle*Math.PI*4)) - dance*.034*(1-Math.cos(beat));
    accent(bones.Bip01Spine1,1,0,0,running*.20+climb*.32+reach*.22+crouch*.30);
    accent(bones.Bip01Head,0,1,0,look+talk*.13*Math.sin(seconds*2.3));
    accent(bones.Bip01Head,1,0,0,talk*.045*Math.sin(seconds*3.7));
    accent(bones.Bip01MJaw,1,0,0,mouth*.29);
    accent(bones.Bip01MBottomLip,1,0,0,mouth*.075);
    const blink=Math.max(0,1-Math.abs((seconds+.85)%3.76-.16)/.088);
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
    for(const side of ["R","L"]){accent(bones["Bip01"+side+"Thigh"],1,0,0,-.91*crouch);accent(bones["Bip01"+side+"Calf"],1,0,0,1.39*crouch);}
  }
  const gesture=new THREE.Vector3(),sip=new THREE.Vector3();
  const shoulder=new THREE.Vector3(),elbow=new THREE.Vector3(),wrist=new THREE.Vector3();
  const along=new THREE.Vector3(),pole=new THREE.Vector3(),bend=new THREE.Vector3(),from=new THREE.Vector3(),to=new THREE.Vector3();
  function aimJoint(bone,child,destination){
    bone.getWorldPosition(from);child.getWorldPosition(to);to.sub(from).normalize();
    from.subVectors(destination,from).normalize();
    bone.parent.getWorldQuaternion(q).invert();
    to.applyQuaternion(q);from.applyQuaternion(q);
    rememberJoint(bone);
    bone.quaternion.premultiply(delta.setFromUnitVectors(to,from));
  }
  function reachFor(side,destination){
    const upper=bones["Bip01"+side+"UpperArm"],lower=bones["Bip01"+side+"Forearm"],hand=bones["Bip01"+side+"Hand"];
    solve(upper,lower,hand,destination,side==="R"?-1:1);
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
    mixer.stopAllAction();mixer.uncacheRoot(body);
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
  pose(0);
  for(const side of ["L","R"]){
    const foot=bones["Bip01"+side+"Foot"];
    contacts.push({hip:bones["Bip01"+side+"Thigh"],knee:bones["Bip01"+side+"Calf"],foot,
      ankle:root.worldToLocal(foot.getWorldPosition(new THREE.Vector3())),rotation:foot.getWorldQuaternion(new THREE.Quaternion())});
  }
  return {root,body,bones,pose,reachFor,dispose};
}
