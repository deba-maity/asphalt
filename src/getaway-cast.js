import * as THREE from "three";
import {walkingPerformance} from "./walking-performance.js";
import {clone} from "three/addons/utils/SkeletonUtils.js";
import seatCapture from "./cinematic/getaway-seat.json" with {type:"json"};
import runCapture from "./cinematic/getaway-run.json" with {type:"json"};
import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};
import {loadModel} from "./model-loader.js";
import {acquireCloseup,acquirePortraitGeometry,dressPerformer} from "./closeup-material.js";
import {sampleSpeech} from "./scene-speech.js";

import driverFile from "./models/street-life/commuter.glb?url&race-model";
import partnerFile from "./models/street-life/pedestrian.glb?url&race-model";

import officerFile from "./models/officer.glb?url&race-model";
import starterFile from "./models/starter.glb?url&race-model";
import porterFile from "./models/street-life/marlow-porter.glb?url&race-model";

import courierFile from "./models/getaway/courier.glb?url&race-model";
import lookoutFile from "./models/getaway/lookout.glb?url&race-model";
const files={porter:porterFile,driver:driverFile,partner:partnerFile,officer:officerFile,courier:courierFile,lookout:lookoutFile,
  mechanic:courierFile,knox:driverFile,switch:courierFile,reyes:partnerFile,jett:lookoutFile,nine:starterFile};
const crewModels=import.meta.glob("./models/crew/*.glb",{eager:true,import:"default",query:"?url&race-model"});
import patrolPartnerFile from "./models/getaway/patrol-partner.glb?url&race-model";
files.patrolPartner=patrolPartnerFile;
const pending=new Map();
const smooth=THREE.MathUtils.smoothstep;

function requestModel(url){
  if(!pending.has(url))pending.set(url,loadModel(url).catch(error=>{pending.delete(url);throw error;}));
  return pending.get(url);
}

export function warmStreetCast(){
  return Promise.all([driverFile,courierFile,...Object.values(crewModels)].map(requestModel));
}

export function warmGetawayCast(){return Promise.all([requestModel(crewModels["./models/crew/noor.glb"]),requestModel(driverFile)]);}

export function getawayCastMember(role,closeup=false,beforeRig){
  return getawayPerformer(role,closeup,beforeRig,role==="courier"?"noor":"driver");
}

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
export async function getawayPerformer(role,closeup=false,beforeRig,appearance=role) {
  const url=files[appearance] || crewModels["./models/crew/"+appearance+".glb"];
  const [source,motion]=await Promise.all([requestModel(url),requestModel(role==="officer" || role==="nine"?driverFile:url)]);
  if(beforeRig && !await beforeRig())return null;
  const root=new THREE.Group(), body=clone(source.scene), bones={};
  body.scale.setScalar(.01);root.add(body);
  body.traverse(node=>{
    if(node.isSkinnedMesh){
      node.frustumCulled=false;node.castShadow=true;node.receiveShadow=true;
      // Unculled performers only need a centre for transparent draw ordering.
      // glTF has already calculated bounds from the original vertex extents.
      if(node.geometry.boundingSphere)node.boundingSphere=node.geometry.boundingSphere.clone();
    }
    if(node.isBone)bones[(node.userData.name || node.name).replace(/[^a-z0-9]/gi,"")]=node;
  });
  let portrait,portraitGeometry,portraitRequest,retired=false;
  const faces=[],surfaces=[],expressiveFaces=[],hairMeshes=[];body.traverse(n=>{
    if(!n.isSkinnedMesh)return;
    surfaces.push([n,n.material.name]);if(n.material.name.endsWith("_head"))faces.push(n);
  });
  const faceBase=faces[0]?.material;
  function focusFace(){
    if(!faceBase || retired)return;
    return portraitRequest??=Promise.all([acquireCloseup(faceBase),acquirePortraitGeometry(appearance)]).then(([skin,geometry])=>{
      if(retired){skin?.release();geometry?.release();return;}
      portrait=skin;portraitGeometry=geometry;
      if(skin)for(const face of faces)face.material=skin.material;
      if(geometry)for(const [mesh,name] of surfaces){
        const original=geometry.parts.get(name);if(!original)continue;
        mesh.geometry=original;
        if(original.userData.faceShapes){
          mesh.updateMorphTargets();mesh.morphTargetDictionary=original.userData.faceShapes;
          if(mesh.morphTargetDictionary.blinkL!==undefined)expressiveFaces.push(mesh);
          if(mesh.morphTargetDictionary.hairSide!==undefined)hairMeshes.push(mesh);
        }
      }
    });
  }
  const hairEye=new THREE.Vector3(),earLine=new THREE.Vector3(),lastHairRoot=new THREE.Vector3();
  let hairTime=-Infinity,hairAngle=0,hairRoll=0,hairSpeed=0;
  const sway={value:0,velocity:0},trail={value:0,velocity:0};
  function spring(state,goal,dt){
    const decay=Math.exp(-11*dt),offset=state.value-goal,slope=state.velocity+11*offset;
    state.value=goal+(offset+slope*dt)*decay;state.velocity=(state.velocity-11*slope*dt)*decay;
  }
  function settleHair(time){
    if(!hairMeshes.length)return;
    bones.Bip01LEye.getWorldPosition(earLine);bones.Bip01REye.getWorldPosition(hairEye);
    earLine.sub(hairEye).normalize();
    const angle=Math.atan2(earLine.z,earLine.x),dt=time-hairTime,distance=root.position.distanceTo(lastHairRoot);
    if(dt>0 && dt<.17 && distance<.65){
      const speed=distance/dt,turn=Math.atan2(Math.sin(angle-hairAngle),Math.cos(angle-hairAngle))/dt;
      const side=THREE.MathUtils.clamp(.40*turn+.16*(earLine.y-hairRoll)/dt,-1,1);
      const back=THREE.MathUtils.clamp(.09*(speed-hairSpeed)/dt+.12*speed,-.74,.94);
      spring(sway,side,dt);spring(trail,back,dt);hairSpeed=speed;
    }else if(dt!==0){sway.value=sway.velocity=trail.value=trail.velocity=hairSpeed=0;}
    lastHairRoot.copy(root.position);hairAngle=angle;hairRoll=earLine.y;hairTime=time;
    for(const mesh of hairMeshes){
      mesh.morphTargetInfluences[mesh.morphTargetDictionary.hairSide]=sway.value;
      mesh.morphTargetInfluences[mesh.morphTargetDictionary.hairTrail]=trail.value;
    }
  }
  const lowerLip=new THREE.Vector3();
  function lipContact(out){
    const face=faces[0],points=face?.geometry.userData.lipVertices;
    if(!points){
      bones.Bip01MUpperLip.getWorldPosition(out);
      return out.lerp(bones.Bip01MBottomLip.getWorldPosition(lowerLip),.32);
    }
    // Sample the deformed skin while the two actors are still finding
    // their marks. The renderer updates these matrices later in the frame.
    face.updateWorldMatrix(true,false);face.updateMatrixWorld();
    const {skinIndex,skinWeight}=face.geometry.attributes;
    for(const vertex of points)for(let slot=0;slot<4;slot++){
      if(skinWeight.getComponent(vertex,slot)>0)face.skeleton.bones[skinIndex.getComponent(vertex,slot)].updateWorldMatrix(true,false);
    }
    face.getVertexPosition(points[0],out);face.getVertexPosition(points[1],lowerLip);
    return face.localToWorld(out.lerp(lowerLip,.36));
  }
  function performShape(name,amount){
    if(!name || amount<=.0001)return;
    for(const face of expressiveFaces){
      const k=face.morphTargetDictionary[name];
      if(k!==undefined)face.morphTargetInfluences[k]=Math.max(face.morphTargetInfluences[k],Math.min(1,amount));
    }
  }
  const [wardrobe]=await Promise.all([dressPerformer(body,appearance),closeup && focusFace()]);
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
  const rootMatrix=new THREE.Matrix4(),rootOrientation=new THREE.Quaternion();
  const rootPosition=new THREE.Vector3(),rootScale=new THREE.Vector3();
  function accent(joint,x,y,z,angle){
    if(!joint || !angle)return;
    rememberJoint(joint);
    // Reading the joint has already updated every ancestor. Reuse the
    // root's orientation for all gestures performed at this transform.
    joint.parent.getWorldQuaternion(q).invert();
    if(!rootMatrix.equals(root.matrixWorld)){
      rootMatrix.copy(root.matrixWorld).decompose(rootPosition,rootOrientation,rootScale);
    }
    q.multiply(rootOrientation);
    axis.set(x,y,z).applyQuaternion(q).normalize();
    joint.quaternion.premultiply(delta.setFromAxisAngle(axis,angle));
  }
  const walking=walkingPerformance(role),restingHands={L:[],R:[]};
  let lastStride=0;
  const footfall={count:0,side:"L",pace:0};
  function pose(seconds,metres=0,pace=0,{climb=0,reach=0,talk=0,look=0,nod=0,crouch=0,dance=0,cheer=0,drink=0,mouth=0,beat=seconds*6.04,hurry=0,onFoot=true,gradeX=0,gradeZ=0}={}){
    const helmet=root.userData.roadHelmet;
    if(onFoot && helmet)root.userData.fitHelmetHair(false);
    if(helmet && (helmet.parent===root || helmet.parent?.parent===bones.Bip01Head))helmet.visible=false;
    for(let i=shiftCount-1;i>=0;i--)shifts[i].joint.position.copy(shifts[i].position);
    shiftCount=0;lastMouth=mouth;
    for(const face of expressiveFaces)face.morphTargetInfluences.fill(0);
    for(let i=layerCount-1;i>=0;i--)layers[i].joint.quaternion.copy(layers[i].rotation);
    layerCount=0;
    const running=onFoot?smooth(pace,hurry?1.55:1.92,hurry?2.75:3.14):0;
    const stride=THREE.MathUtils.lerp(1.32,runCapture.stride,running);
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
    if(expressiveFaces.length){
      const age=(seconds+blinkOffset)%(3.49+blinkOffset*.18);
      for(const [i,side] of ["L","R"].entries()){
        const t=age-.012*i;
        performShape("blink"+side,smooth(t,.06,.125)*(1-smooth(t,.151,.272)));
      }
    }else for(const side of ["L","R"])accent(bones["Bip01"+side+"EyeBlinkTop"],1,0,0,blink*.38);
    accent(bones.Bip01RUpperArm,1,0,0,-reach*.86-running*.23*swing-talk*.23);
    accent(bones.Bip01LUpperArm,1,0,0,-climb*.96+running*.23*swing-talk*.12);
    accent(bones.Bip01RForearm,1,0,0,-.55*running-reach*.55-talk*.41);
    accent(bones.Bip01LForearm,1,0,0,-.52*running-climb*.45);
    accent(bones.Bip01LThigh,1,0,0,-.85*climb);
    accent(bones.Bip01LCalf,1,0,0,1.15*climb);
    let contactStep=false;
    if(contacts.length && onFoot && !dance){
      const upright=(1-crouch)*(1-climb)*(1-cheer*.8);
      if(pace<.42 && upright>.01)idleBalance(seconds,(1-smooth(pace,.04,.42))*upright);
      const step=walking.move(root,seconds,metres,pace,running,runCapture.stride);
      if(step)lastStride=step.phase;
      const footPace=Math.max(pace,(step?.pivot??0)*.55);
      contactStep=!!step && footPace>.12 && climb<.08 && crouch<.18;
      if(step && running<1)applyWalk(step,1-running,gradeX!==0 || gradeZ!==0);
      else releaseSteps();
      if(running>0)capturedRun(step?.phase??metres/runCapture.stride,running,step?.reset);
      else for(const leg of contacts)for(const mark of leg.runSupport)mark.planted=false;
      for(const [i,leg] of contacts.entries()){
        const support=THREE.MathUtils.lerp(step?.pose[42+i]??0,leg.runWeight||0,running);
        leg.support=contactStep?support:0;
        if(!step || step.reset || footPace<.23){leg.loaded=support>.45;continue;}
        if(support<.22)leg.loaded=false;
        if(support>.62 && !leg.loaded){
          leg.loaded=true;footfall.count++;footfall.side=leg.side;footfall.pace=footPace;
        }
      }
    }else{walking.reset();releaseSteps();}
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
    if(onFoot && contacts.length && !dance){
      const relaxed=(1-Math.max(cheer,reach,climb,drink))*(1-.60*crouch);
      const phase=metres*4.32+blinkOffset;
      curlFingers("L",relaxed*(.16+.043*Math.sin(phase)));
      curlFingers("R",relaxed*(.19-.039*Math.sin(phase)));
    }
    for(const side of ["R","L"]){accent(bones["Bip01"+side+"Thigh"],1,0,0,-.91*crouch);accent(bones["Bip01"+side+"Calf"],1,0,0,1.39*crouch);}
    if(onFoot && contacts.length && (contactStep || gradeX || gradeZ))followGround(gradeX,gradeZ,contactStep);
  }
  const identity=new THREE.Quaternion();
  const faceOrigin=new THREE.Vector3(),faceDirection=new THREE.Vector3(),desired=new THREE.Vector3(),headBasis=new THREE.Quaternion();
  const normal=new THREE.Vector3(),parentTurn=new THREE.Quaternion(),inverseParent=new THREE.Quaternion(),turn=new THREE.Quaternion();
  const shapes=new Float32Array(5),faceShift=new THREE.Vector3(),timing={};
  const syllables={A:"lips",B:"tongue",C:"wide",D:"open",E:"round",F:"narrow",G:"teeth",H:"tongue"};
  const headSpace=new THREE.Matrix3(),otherFaceSpace=new THREE.Matrix3();
  function shiftFace(joint,x,y,z){
    if(!joint || !(x || y || z))return;
    const slot=shifts[shiftCount]??={joint:null,position:new THREE.Vector3()};
    shiftCount++;slot.joint=joint;slot.position.copy(joint.position);
    // A local displacement uses the inverse linear transform, including any
    // nonuniform scale. All cheek and mouth-corner offsets share the head.
    let space=headSpace;
    if(joint.parent!==bones.Bip01Head){
      joint.parent.updateWorldMatrix(true,false);
      space=otherFaceSpace.setFromMatrix4(joint.parent.matrixWorld).invert();
    }
    faceShift.set(x,y,z).applyQuaternion(restFaceFrame).applyQuaternion(headBasis).applyMatrix3(space);
    joint.position.add(faceShift);
  }
  function speak(line,time,smile=0){
    const active=sampleSpeech(line,time,shapes,timing);
    if(!active && !smile)return;
    if(expressiveFaces.length){
      if(active){
        // The captured lip and tongue shapes already include the jaw opening.
        accent(bones.Bip01MJaw,1,0,0,-.14*lastMouth);
        const level=.76;
        if(timing.from===timing.to)performShape(syllables[timing.from],level);
        else{
          performShape(syllables[timing.from],(1-timing.blend)*level);
          performShape(syllables[timing.to],timing.blend*level);
        }
      }
      performShape("smileL",smile*.65);performShape("smileR",smile*.52);
      performShape("cheeks",smile*.26);
      return;
    }
    const head=bones.Bip01Head;
    head.getWorldQuaternion(headBasis);
    headSpace.setFromMatrix4(head.matrixWorld).invert();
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
  function expression({brow=0,asymmetry=0,squint=0,inhaling=0}){
    const head=bones.Bip01Head;
    head.getWorldQuaternion(headBasis);headSpace.setFromMatrix4(head.matrixWorld).invert();
    if(expressiveFaces.length){
      performShape("browUp",brow*.66);performShape("browDown",-brow*.58);performShape("cheeks",squint*.56);
    }
    const boneWeight=expressiveFaces.length?.27:1;
    shiftFace(bones.Bip01MMiddleEyebrow,0,brow*.003*boneWeight,0);
    for(const side of ["L","R"]){
      const lift=brow*boneWeight+(side==="L"?asymmetry:-asymmetry);
      shiftFace(bones["Bip01"+side+"InnerEyebrow"],0,lift*.004,0);
      shiftFace(bones["Bip01"+side+"OuterEyebrow"],0,(lift+squint*.21)*.003,0);
      shiftFace(bones["Bip01"+side+"EyeBlinkBottom"],0,squint*.0021,0);
      shiftFace(bones["Bip01"+side+"Cheek"],0,squint*.0028*boneWeight,0);
    }
    accent(bones.Bip01Spine2,1,0,0,-inhaling*.027);
    accent(bones.Bip01LClavicle,0,0,1,inhaling*.035);
    accent(bones.Bip01RClavicle,0,0,1,-inhaling*.035);
  }
  function attend(point,weight=1,eyeWeight=0,neckLimit=.54){
    if(weight<=0 && eyeWeight<=0)return;
    const head=bones.Bip01Head;
    bones.Bip01LEye.getWorldPosition(faceOrigin);
    faceOrigin.lerp(bones.Bip01REye.getWorldPosition(normal),.5);
    desired.subVectors(point,faceOrigin).normalize();
    head.getWorldQuaternion(headBasis);
    faceDirection.set(0,0,1).applyQuaternion(restFaceFrame).applyQuaternion(headBasis);
    turn.setFromUnitVectors(faceDirection,desired);
    const angle=turn.angleTo(identity);
    turn.slerp(identity,1-weight*Math.min(1,neckLimit/Math.max(angle,.001)));
    head.parent.getWorldQuaternion(parentTurn);
    turn.premultiply(inverseParent.copy(parentTurn).invert()).multiply(parentTurn);
    rememberJoint(head);head.quaternion.premultiply(turn);
    if(eyeWeight<=0)return;
    // An eye turn precedes the slower neck movement. Use the remaining
    // angle after the head turns so a held look never overshoots the face.
    head.getWorldQuaternion(headBasis);
    faceDirection.set(0,0,1).applyQuaternion(restFaceFrame).applyQuaternion(headBasis);
    for(const eye of [bones.Bip01LEye,bones.Bip01REye]){
      eye.getWorldPosition(faceOrigin);desired.subVectors(point,faceOrigin).normalize();
      turn.setFromUnitVectors(faceDirection,desired);
      turn.slerp(identity,1-eyeWeight*Math.min(1,.18/Math.max(.001,turn.angleTo(identity))));
      eye.parent.getWorldQuaternion(parentTurn);
      turn.premultiply(inverseParent.copy(parentTurn).invert()).multiply(parentTurn);
      rememberJoint(eye);eye.quaternion.premultiply(turn);
    }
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
  function reachFor(side,destination,bendToward,shoulderFreedom=0){
    const upper=bones["Bip01"+side+"UpperArm"],lower=bones["Bip01"+side+"Forearm"],hand=bones["Bip01"+side+"Hand"];
    if(shoulderFreedom){
      upper.getWorldPosition(shoulder);lower.getWorldPosition(elbow);hand.getWorldPosition(wrist);
      const span=shoulder.distanceTo(elbow)+elbow.distanceTo(wrist);
      const extension=shoulder.distanceTo(destination)/span;
      aimJoint(bones["Bip01"+side+"Clavicle"],upper,destination,shoulderFreedom*smooth(extension,.90,1.09));
    }
    solve(upper,lower,hand,destination,side==="R"?-1:1,bendToward);
  }
  const contactRotation=new THREE.Quaternion(),contactOffset=new THREE.Vector3(),contactWrist=new THREE.Vector3();
  const forearmAxis=new THREE.Vector3(),palmAxis=new THREE.Vector3(),palmSpan=new THREE.Vector3(),palmTurn=new THREE.Quaternion();
  function holdHand(side,mark,bendToward,freedom=.22,softWrist=false){
    const prefix="Bip01"+side,hand=bones[prefix+"Hand"],middle=bones[prefix+"Finger2"];
    hand.getWorldQuaternion(contactRotation);hand.getWorldPosition(contactWrist);
    bones[prefix+"Finger21"].getWorldPosition(contactOffset).sub(contactWrist);
    contactWrist.subVectors(mark,contactOffset);
    reachFor(side,contactWrist,bendToward,freedom);
    rememberJoint(hand);hand.parent.getWorldQuaternion(q).invert();
    hand.quaternion.copy(q).multiply(contactRotation);
    if(!softWrist)return;

    const upper=bones[prefix+"UpperArm"],lower=bones[prefix+"Forearm"];
    upper.getWorldPosition(shoulder);lower.getWorldPosition(elbow);hand.getWorldPosition(wrist);
    forearmAxis.subVectors(wrist,elbow).normalize();
    palmAxis.subVectors(middle.getWorldPosition(from),wrist).normalize();
    palmSpan.subVectors(bones[prefix+"Finger1"].getWorldPosition(from),bones[prefix+"Finger4"].getWorldPosition(to)).normalize();
    const flex=palmAxis.angleTo(forearmAxis),sideBend=Math.asin(Math.min(1,Math.abs(forearmAxis.dot(palmSpan))));
    if(flex<.70 && sideBend<.26)return;

    // Solve shoulder–elbow–finger first, then elbow–wrist–finger.
    // A bounded bend fixes the elbow-to-contact length. Both triangles share
    // the fingertip, so straightening the wrist cannot slide it off a sleeve.
    const upperLength=shoulder.distanceTo(elbow),lowerLength=elbow.distanceTo(wrist),handLength=contactOffset.length();
    const wristAngle=Math.min(.56,contactOffset.angleTo(forearmAxis)*Math.min(1,.25/Math.max(.001,sideBend)));
    const distal=Math.sqrt(lowerLength**2+handLength**2+2*lowerLength*handLength*Math.cos(wristAngle));
    along.subVectors(mark,shoulder);
    const span=THREE.MathUtils.clamp(along.length(),Math.abs(upperLength-distal)+.0001,upperLength+distal-.0001);
    along.normalize();pole.subVectors(bendToward??elbow,shoulder);
    pole.addScaledVector(along,-pole.dot(along)).normalize();
    const upperProjection=(upperLength**2+span**2-distal**2)/(2*span);
    elbow.copy(shoulder).addScaledVector(along,upperProjection)
      .addScaledVector(pole,Math.sqrt(Math.max(0,upperLength**2-upperProjection**2)));
    along.subVectors(mark,elbow).normalize();
    pole.copy(contactOffset).addScaledVector(along,-contactOffset.dot(along)).normalize();
    const lowerProjection=(lowerLength**2+distal**2-handLength**2)/(2*distal);
    wrist.copy(elbow).addScaledVector(along,lowerProjection)
      .addScaledVector(pole,-Math.sqrt(Math.max(0,lowerLength**2-lowerProjection**2)));
    palmTurn.setFromUnitVectors(contactOffset.normalize(),palmAxis.subVectors(mark,wrist).normalize());
    aimJoint(upper,lower,elbow);aimJoint(lower,hand,wrist);
    hand.parent.getWorldQuaternion(q).invert();hand.quaternion.copy(q).multiply(palmTurn).multiply(contactRotation);
  }
  const palmSide=new THREE.Vector3(),palmLong=new THREE.Vector3(),palmUp=new THREE.Vector3();
  const palmMatrix=new THREE.Matrix4(),oldPalm=new THREE.Quaternion(),newPalm=new THREE.Quaternion();
  const palmLength={L:0,R:0},ankleHeight={L:0,R:0};
  function palmOrientation(across,long,out){
    palmSide.copy(across).normalize();palmLong.copy(long).addScaledVector(palmSide,-long.dot(palmSide)).normalize();
    palmUp.crossVectors(palmLong,palmSide);
    return out.setFromRotationMatrix(palmMatrix.makeBasis(palmSide,palmUp,palmLong));
  }
  function turnPalm(side,across,long,weight){
    if(weight<=.001)return;
    const prefix="Bip01"+side,hand=bones[prefix+"Hand"];
    bones[prefix+"Finger1"].getWorldPosition(shoulder).sub(bones[prefix+"Finger4"].getWorldPosition(elbow));
    bones[prefix+"Finger2"].getWorldPosition(wrist).sub(hand.getWorldPosition(bend));
    palmOrientation(shoulder,wrist,oldPalm);palmOrientation(across,long,newPalm);
    const turn=newPalm.multiply(oldPalm.invert()).slerp(identity,1-weight);
    hand.parent.getWorldQuaternion(q);
    turn.premultiply(delta.copy(q).invert()).multiply(q);
    rememberJoint(hand);hand.quaternion.premultiply(turn);
  }
  function pointAt(side,destination,weight){
    aimJoint(bones["Bip01"+side+"Hand"],bones["Bip01"+side+"Finger12"],destination,weight);
  }
  function leanOnBike(weight,driver,bank=0,brake=0,look=0,overShoulder=0){
    const pitch=weight*(driver?.65:.37);
    accent(bones.Bip01Pelvis,1,0,0,pitch*.38);
    accent(bones.Bip01Spine,1,0,0,pitch*.38);
    accent(bones.Bip01Spine1,1,0,0,pitch*.24);
    accent(bones.Bip01Neck,1,0,0,-pitch*(driver?.74:.58));
    accent(bones.Bip01Spine1,0,0,1,bank*(driver?.13:.075));
    if(overShoulder){
      accent(bones.Bip01Spine,0,0,1,overShoulder*.13);
      accent(bones.Bip01Spine1,0,0,1,overShoulder*.085);
      accent(bones.Bip01Neck,0,0,1,-overShoulder*.12);
    }
    accent(bones.Bip01Spine2,0,1,0,look*(driver?.18:.32));
    accent(bones.Bip01Spine2,1,0,0,-brake*(driver?.12:.055));
    accent(bones.Bip01Head,0,0,1,-bank*(driver?.21:.17));
    accent(bones.Bip01Head,0,1,0,look*(driver?.68:.47));
    accent(bones.Bip01LClavicle,0,0,1,-brake*.047);
    accent(bones.Bip01RClavicle,0,0,1,brake*.047);
  }
  const barReach=new THREE.Vector3(),barLever=new THREE.Vector3(),barAxis=new THREE.Vector3(),bestAxis=new THREE.Vector3(),pivot=new THREE.Vector3();
  function fitBars(left,right,weight){
    if(weight<=0)return;
    const spine=bones.Bip01Spine;
    for(let pass=0;pass<2;pass++){
      spine.getWorldPosition(pivot);let biggest=0,angle=0;
      for(const [i,side] of ["L","R"].entries()){
        bones["Bip01"+side+"UpperArm"].getWorldPosition(shoulder);
        bones["Bip01"+side+"Forearm"].getWorldPosition(elbow);
        bones["Bip01"+side+"Hand"].getWorldPosition(wrist);
        barReach.subVectors(i?right:left,shoulder);
        const extra=barReach.length()-(shoulder.distanceTo(elbow)+elbow.distanceTo(wrist))*.945;
        if(extra<=biggest)continue;
        barLever.subVectors(shoulder,pivot);
        barAxis.crossVectors(barLever,barReach.normalize());
        const leverage=barAxis.length();if(leverage<.07)continue;
        biggest=extra;angle=Math.min(.26,extra/leverage);bestAxis.copy(barAxis).divideScalar(leverage);
      }
      if(biggest<.002)break;
      spine.parent.getWorldQuaternion(q).invert();bestAxis.applyQuaternion(q);
      rememberJoint(spine);spine.quaternion.premultiply(delta.setFromAxisAngle(bestAxis,angle*weight));
    }
  }
  function balanceLoad(weight){
    if(weight<=0)return;
    // The bag pulls down the right shoulder. Counterbalance at the waist
    // while the unloaded arm and shoulder continue their measured stride.
    const swing=Math.sin(lastStride*Math.PI*2);
    accent(bones.Bip01Spine,0,0,1,-.076*weight);
    accent(bones.Bip01Spine1,0,0,1,-.036*weight);
    accent(bones.Bip01Spine2,0,1,0,weight*(.053-.033*swing));
    accent(bones.Bip01RClavicle,0,0,1,weight*(.105+.025*swing));
    accent(bones.Bip01LUpperArm,0,0,1,.09*weight);
    accent(bones.Bip01Neck,0,0,1,.082*weight);
  }
  function leanToContact(landmark,target,weight){
    if(weight<=0)return;
    // Rotate the seated torso around the lumbar spine. The pelvis and both
    // feet keep their marks on the saddle and the passenger pegs.
    aimJoint(bones.Bip01Spine1,landmark,target,weight*.28);
    aimJoint(bones.Bip01Spine,landmark,target,weight);
  }
  function kissPosture(lean,tilt,eyes){
    accent(bones.Bip01Spine1,1,0,0,lean*.52);
    accent(bones.Bip01Spine2,1,0,0,lean*.48);
    accent(bones.Bip01Neck,0,0,1,tilt*.44);
    accent(bones.Bip01Head,0,0,1,tilt*.56);
    accent(bones.Bip01Head,0,1,0,-tilt*.32);
    if(expressiveFaces.length){
      performShape("blinkL",eyes);performShape("blinkR",eyes*.98);
      performShape("purse",eyes*.31);performShape("lips",eyes*.10);
    }else for(const side of ["L","R"])accent(bones["Bip01"+side+"EyeBlinkTop"],1,0,0,eyes*.37);
  }
  function cradlePosture(lift,bend,carrying){
    if(carrying){
      accent(bones.Bip01Spine,1,0,0,.19*bend-.075*lift);
      accent(bones.Bip01Spine1,0,0,1,.052*lift);
      accent(bones.Bip01Spine2,1,0,0,.14*bend-.043*lift);
      accent(bones.Bip01Spine2,0,1,0,.065*lift);
      accent(bones.Bip01LClavicle,0,0,1,.095*lift);
      accent(bones.Bip01Neck,1,0,0,-.17*bend);
    }else{
      accent(bones.Bip01Spine,1,0,0,.19*lift+.09*bend);
      accent(bones.Bip01Spine1,1,0,0,.20*lift);
      accent(bones.Bip01Spine2,0,1,0,-.13*lift);
      accent(bones.Bip01Neck,1,0,0,.21*lift);
      accent(bones.Bip01Head,0,0,1,.095*lift);
    }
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
  function curlFingers(side,strength,indexStraight=false){
    if(strength<=0)return;
    // Each entry is the knuckle's own curl in local space. The same grip
    // follows a moving handlebar or waist without traversing the full rig.
    for(const [joint,curl,forefinger] of restingHands[side]){
      if(indexStraight && forefinger)continue;
      rememberJoint(joint);joint.quaternion.multiply(delta.identity().slerp(curl,strength));
    }
  }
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
  const padPoints=Array.from({length:5},()=>new THREE.Vector3()),padNormals=padPoints.map(()=>new THREE.Vector3());
  const fingerPad=new THREE.Vector3(),padJoint=new THREE.Vector3(),padGoal=new THREE.Vector3();
  function settleFingers(side,sample,weight){
    if(!sample || weight<.015)return;
    sample(padPoints,padNormals);
    fitPads(side,weight,.004);
  }
  function fitPads(side,weight,clearance,wrap=false,closest=null){
    for(let finger=0;finger<5;finger++){
      const prefix="Bip01"+side+"Finger"+finger,base=bones[prefix],mid=bones[prefix+"1"],tip=bones[prefix+"2"];
      if(!base || !mid || !tip)continue;
      // The middle knuckle pins the hand. Leave it planted and straighten
      // just its outer joint. The other digits share the bend with their bases.
      for(let pass=finger===2 && !wrap?1:0;pass<2;pass++){
        tip.getWorldPosition(fingerPad);mid.getWorldPosition(padJoint);
        fingerPad.addScaledVector(from.subVectors(fingerPad,padJoint),.65);
        if(closest && pass===0)closest(fingerPad,padPoints[finger],padNormals[finger]);
        const normal=padNormals[finger],distance=from.subVectors(fingerPad,padPoints[finger]).dot(normal);
        // Four millimetres separates the bone-derived fingertip centre from
        // the fabric. The fleshy pad, rather than the skeleton, makes contact.
        const correction=THREE.MathUtils.clamp(clearance-distance,-.012,.048)*weight;
        if(Math.abs(correction)<.001)break;
        const joint=pass?mid:base;
        joint.getWorldPosition(padJoint);
        from.subVectors(fingerPad,padJoint).normalize();
        padGoal.copy(fingerPad).addScaledVector(normal,correction).sub(padJoint).normalize();
        joint.parent.getWorldQuaternion(q).invert();
        from.applyQuaternion(q);padGoal.applyQuaternion(q);
        delta.setFromUnitVectors(from,padGoal);
        const angle=identity.angleTo(delta),limit=pass?.59:.38;
        const influence=(pass?1:.71)*Math.min(1,limit/Math.max(angle,.0001));
        rememberJoint(joint);joint.quaternion.premultiply(delta.slerp(identity,1-influence));
      }
    }
  }
  const ridingHands={},handSpace=new THREE.Vector3(),handOrigin=new THREE.Vector3(),handBasis=new THREE.Quaternion();
  function gripJacket(side,sample,weight,curl){
    if(weight<.015)return;
    sample(padPoints,padNormals);
    if(weight<.995){fitPads(side,weight,.007,true);return;}
    const hand=bones["Bip01"+side+"Hand"];
    hand.getWorldPosition(handOrigin);hand.getWorldQuaternion(handBasis).invert();
    let previous=ridingHands[side];
    if(!previous){
      const joints=[];
      for(let digit=0;digit<5;digit++)for(const suffix of ["","1"]){
        const joint=bones["Bip01"+side+"Finger"+digit+suffix];
        if(joint)joints.push([joint,new THREE.Quaternion()]);
      }
      previous=ridingHands[side]={points:padPoints.map(()=>new THREE.Vector3()),normals:padNormals.map(()=>new THREE.Vector3()),joints,curl:-1};
    }
    // In steady riding the sleeve and the hand move together. Reuse the
    // finger pose until a contact mark actually moves in wrist space.
    let same=Math.abs(curl-previous.curl)<.06;
    for(let i=0;same && i<5;i++){
      handSpace.subVectors(padPoints[i],handOrigin).applyQuaternion(handBasis);
      same=handSpace.distanceToSquared(previous.points[i])<.000016 &&
        handSpace.copy(padNormals[i]).applyQuaternion(handBasis).distanceToSquared(previous.normals[i])<.0144;
    }
    if(same){
      for(const [joint,rotation] of previous.joints){rememberJoint(joint);joint.quaternion.copy(rotation);}
      return;
    }
    for(let i=0;i<5;i++){
      previous.points[i].subVectors(padPoints[i],handOrigin).applyQuaternion(handBasis);
      previous.normals[i].copy(padNormals[i]).applyQuaternion(handBasis);
    }
    fitPads(side,1,.007,true);fitPads(side,1,.006,true,sample.closest);
    for(const [joint,rotation] of previous.joints)rotation.copy(joint.quaternion);
    previous.curl=curl;
  }
  const pinchTip=new THREE.Vector3(),pinchPad=new THREE.Vector3();
  // Wrap the thumb around a rigid edge. Its intermediate joint stays on
  // the supplied side of the object as the wrist turns to show the screen.
  function braceThumb(side,contact,outer){
    const finger="Bip01"+side+"Finger0";
    solve(bones[finger],bones[finger+"1"],bones[finger+"2"],contact,1,outer);
  }
  function pinch(side,gap,weight){
    if(weight<.005)return;
    const prefix="Bip01"+side+"Finger",thumb=bones[prefix+"0"],middle=bones[prefix+"01"],tip=bones[prefix+"02"];
    if(!thumb || !middle || !tip)return;
    bones[prefix+"12"].getWorldPosition(pinchPad);tip.getWorldPosition(pinchTip);
    pinchTip.sub(pinchPad);const length=pinchTip.length();
    if(length<.001)return;
    pinchPad.addScaledVector(pinchTip,gap/length);
    // Opposition starts at the thumb base. Keep the small terminal bend
    // separate so the pen or the paper sits between two pads.
    aimJoint(thumb,tip,pinchPad,weight*.82);
    aimJoint(middle,tip,pinchPad,weight*.63);
  }
  function solve(upper,lower,hand,destination,sign,bendToward){
    upper.getWorldPosition(shoulder);lower.getWorldPosition(elbow);hand.getWorldPosition(wrist);
    const a=shoulder.distanceTo(elbow),b=elbow.distanceTo(wrist);
    along.subVectors(destination,shoulder);
    const d=THREE.MathUtils.clamp(along.length(),Math.abs(a-b)+.001,a+b-.001);
    along.normalize();pole.subVectors(bendToward??elbow,shoulder);pole.addScaledVector(along,-pole.dot(along));
    if(pole.lengthSq()<.00001)pole.set(sign,-.3,0);
    const k=(a*a-b*b+d*d)/(2*d);
    bend.copy(shoulder).addScaledVector(along,k).addScaledVector(pole.normalize(),Math.sqrt(Math.max(0,a*a-k*k)));
    aimJoint(upper,lower,bend);aimJoint(lower,hand,destination);
  }
  function dispose(){
    if(retired)return;retired=true;portrait?.release();portraitGeometry?.release();wardrobe?.release();mixer.stopAllAction();mixer.uncacheRoot(body);
    const skeletons=new Set();body.traverse(n=>{if(n.skeleton)skeletons.add(n.skeleton);});
    for(const skeleton of skeletons)skeleton.dispose();
    root.userData.roadHelmet?.removeFromParent();
    root.removeFromParent();
  }
  const contacts=[],footRotation=new THREE.Quaternion();
  function placeFoot(leg,target,roll,bendToward,soleOrientation){
    solve(leg.hip,leg.knee,leg.foot,root.localToWorld(target),1,bendToward);
    rememberJoint(leg.foot);
    leg.foot.parent.getWorldQuaternion(q).invert();root.getWorldQuaternion(footRotation);
    leg.foot.quaternion.copy(q).multiply(soleOrientation??footRotation).multiply(leg.rotation);
    accent(leg.foot,1,0,0,roll);
  }
  function idleBalance(seconds,weight){
    const period=6.4+blinkOffset*.51;
    const phase=THREE.MathUtils.euclideanModulo(seconds/period+blinkOffset*.37,1);
    const load=(smooth(phase,.06,.26)-smooth(phase,.53,.81))*2-1;
    const breath=Math.sin(seconds*(1.57+blinkOffset*.042)+blinkOffset);
    body.position.x+=load*.025*weight;body.position.y-=(.004+.006*(1-load*load))*weight;
    accent(bones.Bip01Pelvis,0,0,1,load*.026*weight);
    accent(bones.Bip01Spine2,0,0,1,-load*.042*weight);
    accent(bones.Bip01Spine1,1,0,0,breath*.012*weight);
    accent(bones.Bip01LClavicle,0,0,1,(breath*.009-load*.020)*weight);
    accent(bones.Bip01RClavicle,0,0,1,(-breath*.010-load*.016)*weight);
    for(const [i,leg] of contacts.entries()){
      // Leave the weight-bearing sole flat. The free knee relaxes and the
      // other toe can turn slightly in place while the character listens.
      const relaxed=(1+(i?load:-load))*.5;
      gesture.copy(leg.ankle);gesture.z+=(i?.032:-.020)*relaxed*weight;
      gesture.y+=.008*relaxed*weight;
      placeFoot(leg,gesture,.027*relaxed*weight);
    }
  }
  const runnerDirection=new THREE.Vector3(),runnerEnd=new THREE.Vector3(),runnerFrame=new THREE.Quaternion();
  const anchor=new THREE.Vector3(),previousSole=new THREE.Quaternion();
  const runPoint=new THREE.Vector3(),runOffset=new THREE.Vector3(),runKnee=new THREE.Vector3(),runFoot=new THREE.Vector3();
  function capturedRun(stridePhase,weight,reset){
    const phase=THREE.MathUtils.euclideanModulo(stridePhase,1)*runCapture.frames;
    const first=Math.floor(phase),next=(first+1)%runCapture.frames,f=phase-first;
    function sample(key,channel=0,width=1){
      const values=runCapture.tracks[key];
      return THREE.MathUtils.lerp(values[first*width+channel],values[next*width+channel],f)*.001;
    }
    root.getWorldQuaternion(runnerFrame);
    body.position.x+=sample("sway")*weight;
    accent(bones.Bip01Pelvis,0,1,0,sample("hipYaw")*weight);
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
      accent(foot,0,1,0,sample(leg.side+"toeAngle"));
      if(weight<1)foot.quaternion.slerp(previousSole,1-weight);
      foot.getWorldPosition(anchor);root.worldToLocal(anchor);
      const contactDepth=leg.ankle.y*Math.cos(pitch)+(pitch>0?.17:-.064)*Math.sin(pitch);
      sole=Math.min(sole,anchor.y-contactDepth);
    }
    body.position.y+=(sample("flight")-sole)*weight;
    // A running heel lands before the ball takes the load. Track them
    // independently so rolling the shoe forward never pins it flat.
    for(const leg of contacts){
      let strength=0;leg.runWeight=0;runOffset.set(0,0,0);
      for(const mark of leg.runSupport){
        const recorded=sample(mark.track);leg.runWeight=Math.max(leg.runWeight,recorded);
        const support=recorded*weight;
        if(reset || support<.12)mark.planted=false;
        if(support<.12)continue;
        leg.foot.localToWorld(runPoint.copy(mark.local));
        if(!mark.planted){
          if(support<.33)continue;
          mark.world.copy(runPoint);mark.planted=true;
        }
        runPoint.subVectors(mark.world,runPoint);runPoint.y=0;
        runOffset.addScaledVector(runPoint,support);strength+=support;
      }
      if(!strength)continue;
      runOffset.divideScalar(strength).clampLength(0,.16).multiplyScalar(smooth(strength,.12,.72));
      leg.foot.getWorldQuaternion(previousSole);leg.knee.getWorldPosition(runKnee);
      leg.foot.getWorldPosition(runFoot).add(runOffset);
      solve(leg.hip,leg.knee,leg.foot,runFoot,1,runKnee);
      rememberJoint(leg.foot);leg.foot.parent.getWorldQuaternion(q).invert();
      leg.foot.quaternion.copy(q).multiply(previousSole);
    }
  }

  const walkBasis=new THREE.Quaternion(),bodyUp=new THREE.Vector3(0,1,0);
  function bodyTake(frame,weight=1,yaw=0,armSwing=1){
    // Directions are expressed in the captured pelvis frame, so each partner keeps their own proportions.
    root.getWorldQuaternion(runnerFrame);
    walkBasis.setFromAxisAngle(bodyUp,yaw);runnerFrame.multiply(walkBasis);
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
        const arm=offset>=13+15*i;
        aimJoint(upper,lower,runnerEnd,weight*(arm?armSwing:1));offset+=3;
      }
      // World-space ankle marks keep the support shoe on the street during the weight transfer.
      gesture.set(frame[offset],leg.ankle.y+frame[offset+1],frame[offset+2]);
      if(yaw){gesture.applyQuaternion(walkBasis);gesture.x+=body.position.x;}
      if(weight<1)gesture.lerp(root.worldToLocal(leg.foot.getWorldPosition(anchor)),1-weight);
      const roll=frame.length>=42?-frame[40+i]:Math.min(.38,frame[offset+1]*2.2);
      placeFoot(leg,gesture,roll*weight);
      if(frame.length>=46)accent(leg.foot,0,1,0,frame[44+i]*weight*.72);
    }
  }

  const plantedMark=new THREE.Vector3(),currentMark=new THREE.Vector3(),adjustment=new THREE.Vector3();
  function releaseSteps(){for(const leg of contacts)leg.planted=false;}
  function applyWalk(step,blend,sloping){
    const frame=step.pose,weight=step.weight*blend;
    if(step.reset)releaseSteps();
    body.position.x+=frame[0]*weight;
    accent(bones.Bip01Pelvis,0,1,0,(frame[2]+step.turn)*weight);
    bodyTake(frame,weight,frame[2],1-step.pivot*.69);
    for(const [i,leg] of contacts.entries()){
      const support=frame[42+i]*weight,roll=-frame[40+i];
      if(support<.22){leg.planted=false;continue;}
      // Track a point on the sole. The ankle can rise around the ball of the
      // planted foot at toe-off without dragging the shoe along the street.
      currentMark.copy(leg.soleMark);leg.foot.localToWorld(currentMark);
      if(!leg.planted){
        if(support<.54)continue;
        leg.plant.copy(currentMark);leg.planted=true;
      }
      adjustment.subVectors(leg.plant,currentMark);
      if(sloping)adjustment.y=0;
      adjustment.clampLength(0,.13).multiplyScalar(smooth(support,.22,.75));
      leg.foot.getWorldPosition(plantedMark).add(adjustment);
      placeFoot(leg,root.worldToLocal(plantedMark),roll*weight);
      if(frame.length>=46)accent(leg.foot,0,1,0,frame[44+i]*weight*.72);
    }
  }
  const groundOrigin=new THREE.Vector3(),groundNormal=new THREE.Vector3(),groundTurn=new THREE.Quaternion();
  function followGround(sx,sz,contactStep){
    // Rotate each captured shoe around the ground beneath the body. The chest
    // stays upright while heel, ball and toe keep their pitch against the grade.
    root.getWorldPosition(groundOrigin);
    groundTurn.setFromUnitVectors(bodyUp,groundNormal.set(-sx,1,-sz).normalize());
    let lower=0;
    for(const leg of contacts){
      const target=leg.groundFoot,knee=leg.groundKnee;
      leg.foot.getWorldPosition(target);leg.knee.getWorldPosition(knee);leg.hip.getWorldPosition(anchor);
      const reach=anchor.distanceTo(knee)+knee.distanceTo(target);
      target.sub(groundOrigin).applyQuaternion(groundTurn).add(groundOrigin);
      if(contactStep){
        leg.foot.localToWorld(currentMark.copy(leg.runSupport[0].local));
        leg.foot.localToWorld(plantedMark.copy(leg.soleMark));
        const sole=Math.min(currentMark.y,plantedMark.y)-groundOrigin.y;
        const loading=sole<0?1:smooth(leg.support,.20,.76);
        target.addScaledVector(groundNormal,-THREE.MathUtils.clamp(sole,-.20,.11)*loading);
      }
      lower=Math.max(lower,anchor.distanceTo(target)-reach*.992);
      leg.foot.getWorldQuaternion(leg.groundRotation).premultiply(groundTurn);
    }
    if(lower>0)body.position.y-=Math.min(.075,lower)/root.getWorldScale(groundNormal).y;
    for(const leg of contacts){
      solve(leg.hip,leg.knee,leg.foot,leg.groundFoot,1,leg.groundKnee);
      rememberJoint(leg.foot);leg.foot.parent.getWorldQuaternion(q).invert();
      leg.foot.quaternion.copy(q).multiply(leg.groundRotation);
      // A nearly straight knee can exhaust its reach on the downhill side.
      // Check the solved sole against the actual plane before releasing it.
      leg.foot.localToWorld(currentMark.copy(leg.runSupport[0].local)).sub(groundOrigin);
      leg.foot.localToWorld(plantedMark.copy(leg.soleMark)).sub(groundOrigin);
      const clearance=Math.min(currentMark.y-currentMark.x*sx-currentMark.z*sz,
        plantedMark.y-plantedMark.x*sx-plantedMark.z*sz);
      if(clearance<-.002){
        leg.foot.getWorldPosition(leg.groundFoot);leg.groundFoot.y-=clearance;
        leg.knee.getWorldPosition(leg.groundKnee);
        solve(leg.hip,leg.knee,leg.foot,leg.groundFoot,1,leg.groundKnee);
        rememberJoint(leg.foot);leg.foot.parent.getWorldQuaternion(q).invert();
        leg.foot.quaternion.copy(q).multiply(leg.groundRotation);
      }
    }
  }
  function stepFoot(side,target,roll,weight,bendToward,soleOrientation){
    const leg=contacts.find(item=>item.side===side);
    if(!leg || weight<=0)return;
    const current=leg.foot.getWorldPosition(anchor).lerp(target,weight);
    placeFoot(leg,root.worldToLocal(current),roll*weight,bendToward,soleOrientation);
  }
  const restFaceFrame=new THREE.Quaternion();
  pose(0);bones.Bip01Head.getWorldQuaternion(restFaceFrame).invert();
  for(const side of ["L","R"]){
    const foot=bones["Bip01"+side+"Foot"];
    palmLength[side]=bones["Bip01"+side+"Finger2"].getWorldPosition(shoulder).distanceTo(bones["Bip01"+side+"Hand"].getWorldPosition(elbow))*.67;
    const limb=name=>bones["Bip01"+side+name];
    const runJoints=[["thigh","Thigh","Calf"],["shin","Calf","Foot"],["upper","UpperArm","Forearm"],["forearm","Forearm","Hand"]]
      .map(([key,a,b])=>[side+key,limb(a),limb(b)]);
    const restSole=root.worldToLocal(foot.getWorldPosition(new THREE.Vector3()));
    ankleHeight[side]=restSole.y;
    restSole.y=0;restSole.z+=.085;
    const heelMark=foot.worldToLocal(root.localToWorld(restSole.clone().add(gesture.set(0,0,-.143))));
    const soleMark=foot.worldToLocal(root.localToWorld(restSole));
    const runSupport=[[side+"heel",heelMark],[side+"ball",soleMark]].map(([track,local])=>({track,local,world:new THREE.Vector3(),planted:false}));
    contacts.push({soleMark,runSupport,groundFoot:new THREE.Vector3(),groundKnee:new THREE.Vector3(),groundRotation:new THREE.Quaternion(),plant:new THREE.Vector3(),planted:false,side,runJoints,hip:bones["Bip01"+side+"Thigh"],knee:bones["Bip01"+side+"Calf"],foot,
      ankle:root.worldToLocal(foot.getWorldPosition(new THREE.Vector3())),rotation:foot.getWorldQuaternion(new THREE.Quaternion())});
  }
  for(const side of ["L","R"]){
    const start=layerCount;grasp(side,1);
    for(let i=start;i<layerCount;i++){
      const {joint,rotation}=layers[i];
      restingHands[side].push([joint,rotation.clone().invert().multiply(joint.quaternion),i-start<3]);
      joint.quaternion.copy(rotation);
    }
    layerCount=start;
  }
  return {role,root,body,bones,pose,footfall,focusFace,settleHair,lipContact,bodyTake,attend,expression,speak,reachFor,holdHand,turnPalm,palmLength,ankleHeight,pointAt,grasp,curlFingers,pinch,braceThumb,settleFingers,gripJacket,enterSeat,leanOnBike,fitBars,balanceLoad,leanToContact,kissPosture,cradlePosture,stepFoot,dispose};
}
