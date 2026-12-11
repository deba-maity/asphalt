import * as THREE from "three";
import {clone} from "three/addons/utils/SkeletonUtils.js";
import {loadModel} from "./model-loader.js";
import {consolidateVehicle} from "./rendering.js";
import chefURL from "./models/street-life/vendor.glb?url&race-model";

let kitchen;
export function loadPubService(){
  return kitchen??=loadModel(chefURL,false).catch(error=>{kitchen=null;throw error;});
}

// The kitchen pass faces the party. A cook brings one plate to the bar,
// sets it down, and goes back to work while the player talks to the guests.
export function pubService(parent,template,{mesh,std,geometries}){
  const body=clone(template.scene),mixer=new THREE.AnimationMixer(body),joints={};
  body.scale.setScalar(.01);body.position.set(3.42,.094,-7.08);body.name="Mercer kitchen";
  body.traverse(n=>{
    if(n.isBone)joints[(n.userData.name||n.name).replace(/[^a-z0-9]/gi,"")]=n;
    if(n.isSkinnedMesh){n.frustumCulled=false;n.castShadow=true;n.receiveShadow=true;}
  });
  parent.add(body);
  body.rotation.y=.16;
  const gaze=new THREE.Quaternion(),parentTurn=new THREE.Quaternion(),inverse=new THREE.Quaternion(),angles=new THREE.Euler();
  const action=mixer.clipAction(template.animations.find(a=>a.name==="serve")).play();
  const period=action.getClip().duration;
  const tray=new THREE.Group();tray.name="Kitchen order";parent.add(tray);
  const china=std(0xf3d9a9,{roughness:.36}),iron=std(0x4d5856,{metalness:.64,roughness:.40});
  const baked=std(0xdfa14a,{roughness:.89}),toasted=std(0xb67937,{roughness:.86}),sauce=std(0x942e22,{roughness:.48});
  mesh(tray,new THREE.CylinderGeometry(.134,.098,.014,30),china,0,.008,0).scale.z=.76;
  const rim=mesh(tray,new THREE.TorusGeometry(.130,.005,5,30),china,0,.017,0);
  rim.rotation.x=Math.PI/2;rim.scale.y=.76;
  for(let i=0;i<14;i++){
    const angle=i*2.399,rad=.068*Math.sqrt(i/14),y=.023+.003*(i%4);
    const chip=mesh(tray,new THREE.BoxGeometry(.010+.002*(i%3),.009,.048+.007*(i%5)),i%4?baked:toasted,Math.cos(angle)*rad-.018,y,Math.sin(angle)*rad*.62);
    chip.rotation.set(.06*Math.sin(angle),angle+.15,.10*Math.cos(angle));
  }
  mesh(tray,new THREE.CylinderGeometry(.024,.020,.019,14),iron,.076,.027,-.015);
  mesh(tray,new THREE.CircleGeometry(.020,14),sauce,.076,.037,-.015).rotation.x=-Math.PI/2;
  consolidateVehicle(tray);tray.traverse(n=>{if(n.geometry?.userData.disposeWithActor)geometries.push(n.geometry);});
  const right=joints.Bip01RHand,contact=joints.Bip01RFinger21??right,hand=new THREE.Vector3(),setDown=new THREE.Vector3();
  function handMark(out){
    contact.getWorldPosition(out);right.getWorldPosition(hand);
    out.lerp(hand,.34);out.x-=.026;out.y+=.021;out.z+=.058;
  }
  const crest=period*.5;
  mixer.setTime(crest);body.updateMatrixWorld(true);handMark(setDown);setDown.y=1.102;
  let previous=-Infinity;
  function update(time,reduced=false){
    if(previous===time)return;previous=time;
    const t=reduced?3.62:time+.63,working=Math.max(0,t-period);
    const phase=working?(.22+.17*Math.sin(working*.91))*(1-Math.exp(-working*1.8)):Math.min(period-.0001,t);
    mixer.setTime(phase);
    const head=joints.Bip01Head;
    const watchPlate=1-THREE.MathUtils.smoothstep(t,crest+.10,period);
    gaze.setFromEuler(angles.set(.24*watchPlate+.04*Math.cos(working*.91),.16+.09*Math.sin(working*.64),0,"YXZ"));
    head.parent.getWorldQuaternion(parentTurn);gaze.premultiply(inverse.copy(parentTurn).invert()).multiply(parentTurn);
    head.quaternion.premultiply(gaze);
    if(t<crest){
      handMark(tray.position);
      tray.position.lerp(setDown,THREE.MathUtils.smoothstep(t,crest-.50,crest));
    }else tray.position.copy(setDown);
  }
  update(0);return {update,dispose(){
    mixer.stopAllAction();mixer.uncacheRoot(body);
    const skins=new Set();body.traverse(n=>{if(n.skeleton)skins.add(n.skeleton);});for(const s of skins)s.dispose();
    body.removeFromParent();tray.removeFromParent();
  }};
}
