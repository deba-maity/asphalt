import * as THREE from "three";
import {clone} from "three/addons/utils/SkeletonUtils.js";
import {loadModel} from "./model-loader.js";

import driverFile from "./models/street-life/commuter.glb?url&race-model";
import partnerFile from "./models/street-life/pedestrian.glb?url&race-model";

const files={driver:driverFile,partner:partnerFile};
const crewModels=import.meta.glob("./models/crew/*.glb",{eager:true,import:"default",query:"?url&race-model"});
const pending=new Map();
const smooth=THREE.MathUtils.smoothstep;

export async function getawayPerformer(role) {
  const url=files[role] || crewModels["./models/crew/"+role+".glb"];
  if(!pending.has(url))pending.set(url,loadModel(url).catch(error=>{pending.delete(url);throw error;}));
  const source=await pending.get(url);
  const root=new THREE.Group(), body=clone(source.scene), bones={};
  body.scale.setScalar(.01);root.add(body);
  body.traverse(node=>{
    if(node.isSkinnedMesh){node.frustumCulled=false;node.castShadow=true;node.receiveShadow=true;}
    if(node.isBone)bones[(node.userData.name || node.name).replace(/[^a-z0-9]/gi,"")]=node;
  });
  const mixer=new THREE.AnimationMixer(body);
  const actions={};
  for(const action of source.animations.filter(c=>c.name==="walk" || c.name==="wait"))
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
  function pose(seconds,metres=0,pace=0,{climb=0,reach=0,talk=0,look=0,crouch=0}={}){
    for(let i=layerCount-1;i>=0;i--)layers[i].joint.quaternion.copy(layers[i].rotation);
    layerCount=0;
    const stride=pace>1.8?1.26:.80;
    const moving=THREE.MathUtils.clamp(pace*1.8,0,1);
    actions.walk.time=(metres/stride%1+1)%1*actions.walk.getClip().duration;
    actions.walk.setEffectiveWeight(moving);
    actions.wait.time=seconds%actions.wait.getClip().duration;actions.wait.setEffectiveWeight(1-moving);
    mixer.update(0);
    const running=smooth(pace,1.45,3.0), swing=Math.sin(metres/stride*Math.PI*2);
    accent(bones.Bip01Spine1,1,0,0,running*.20+climb*.32+reach*.22+crouch*.30);
    accent(bones.Bip01Head,0,1,0,look+talk*.13*Math.sin(seconds*2.3));
    accent(bones.Bip01Head,1,0,0,talk*.045*Math.sin(seconds*3.7));
    accent(bones.Bip01RUpperArm,1,0,0,-reach*.86-running*.23*swing-talk*.23);
    accent(bones.Bip01LUpperArm,1,0,0,-climb*.96+running*.23*swing-talk*.12);
    accent(bones.Bip01RForearm,1,0,0,-.55*running-reach*.55-talk*.41);
    accent(bones.Bip01LForearm,1,0,0,-.52*running-climb*.45);
    accent(bones.Bip01LThigh,1,0,0,-.85*climb);
    accent(bones.Bip01LCalf,1,0,0,1.15*climb);
    for(const side of ["R","L"]){accent(bones["Bip01"+side+"Thigh"],1,0,0,-.91*crouch);accent(bones["Bip01"+side+"Calf"],1,0,0,1.39*crouch);}
  }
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
    upper.getWorldPosition(shoulder);lower.getWorldPosition(elbow);hand.getWorldPosition(wrist);
    const a=shoulder.distanceTo(elbow),b=elbow.distanceTo(wrist);
    along.subVectors(destination,shoulder);
    const d=THREE.MathUtils.clamp(along.length(),Math.abs(a-b)+.001,a+b-.001);
    along.normalize();pole.subVectors(elbow,shoulder);pole.addScaledVector(along,-pole.dot(along));
    if(pole.lengthSq()<.00001)pole.set(side==="R"?-1:1,-.3,0);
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
  pose(0);return {root,body,bones,pose,reachFor,dispose};
}
