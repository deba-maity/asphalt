import * as THREE from "three";
import {clone} from "three/addons/utils/SkeletonUtils.js";
import {loadModel} from "./model-loader.js";
import {scheduleModelLoad} from "./vehicle-model.js";
import {dressMarketCarts,marketCart} from "./district-pockets.js";
import {lotPoint,promenade,streetLifeSites} from "./street-life-layout.js";
import {districtBirds} from "./street-birds.js";
import gaits from "./cinematic/street-gaits.json" with {type:"json"};

const urls=import.meta.glob("./models/street-life/*.glb",{eager:true,query:"?url&race-model",import:"default"});
const templates=new Map(), up=new THREE.Vector3(0,1,0);
const jointUp=new THREE.Vector3(),jointFrame=new THREE.Quaternion(),glance=new THREE.Quaternion();
function loadCast(kind) {
  if(!templates.has(kind)){
    const url=urls["./models/street-life/"+kind+".glb"];
    templates.set(kind,scheduleModelLoad(()=>loadModel(url)).catch(error=>{templates.delete(kind);throw error;}));
  }
  return templates.get(kind);
}

// The bake keeps the heel, toe and sole-edge vertices that can carry weight.
function shoeContact(body) {
  const samples=body.userData.shoeContacts;
  if(!samples?.length)return null;
  const bones=new Map();
  body.traverse(node=>{if(node.isBone)bones.set(node.userData.name||node.name,node);});
  const used=new Set();
  const vertices=samples.map(parts=>parts.map(([name,weight,x,y,z])=>{
    const bone=bones.get(name);used.add(bone);
    return {matrix:bone.matrixWorld.elements,weight,x,y,z};
  }));
  return ground=>{
    for(const bone of used)bone.updateWorldMatrix(true,false);
    let lowest=Infinity;
    for(const parts of vertices){
      let y=0;
      for(const p of parts){const m=p.matrix;y+=p.weight*(m[1]*p.x+m[5]*p.y+m[9]*p.z+m[13]);}
      lowest=Math.min(lowest,y);
    }
    return THREE.MathUtils.clamp(ground-lowest,-.095,.095);
  };
}

function performer(gltf,kind) {
  const body=clone(gltf.scene), dog=kind==="beagle", mixer=new THREE.AnimationMixer(body),actions={};
  let anchor,head;
  body.updateMatrixWorld(true);
  body.traverse(node=>{
    if(node.isSkinnedMesh){
      // Imported bind-space boxes have a different up axis. Bound the whole
      // performance in the mesh's own frame, including the dog's moving tail.
      node.boundingSphere=new THREE.Sphere(new THREE.Vector3(0,dog?28:90,0),dog?63:113)
        .applyMatrix4(new THREE.Matrix4().copy(node.matrixWorld).invert());
    }
    if(node.isBone){
      const joint=(node.userData.name || node.name).replace(/[^a-z0-9]/gi,"");
      if(joint===(dog?"beagleNeck2":"Bip01LHand"))anchor=node;
      if(joint===(dog?"beagleHead":"Bip01Head"))head=node;
    }
  });
  body.scale.setScalar(.01);body.name="Street "+kind;
  for(const clip of gltf.animations)actions[clip.name]=mixer.clipAction(clip).play();
  return {body,mixer,actions,anchor,head,headPose:head?.quaternion.clone(),grounding:shoeContact(body)};
}

function contactSheet(world,capacity){
  const edge=32,rgba=new Uint8Array(edge*edge*4);
  for(let y=0;y<edge;y++)for(let x=0;x<edge;x++){
    const r=Math.hypot((x+.5)/edge*2-1,(y+.5)/edge*2-1);
    const at=(y*edge+x)*4;rgba[at]=rgba[at+1]=rgba[at+2]=255;
    rgba[at+3]=Math.round(170*(1-THREE.MathUtils.smoothstep(r,.08,1)));
  }
  const texture=new THREE.DataTexture(rgba,edge,edge);
  texture.magFilter=texture.minFilter=THREE.LinearFilter;texture.needsUpdate=true;
  const mat=world.basic({map:texture,color:0x343138,transparent:true,opacity:.64,depthWrite:false});
  const mesh=new THREE.InstancedMesh(world.trackGeometry(new THREE.PlaneGeometry(1,1).rotateX(-Math.PI/2)),mat,capacity);
  mesh.name="Street contact shadows";mesh.renderOrder=2;
  return mesh;
}
function castList(site){
  switch(site.kind){
    case "market": return [["vendor","serve"],[site.walker,"customer"]];
    case "dog": return [[site.walker,"owner"],["beagle","dog"]];
    case "pair": return [[site.walker,"walk"],[site.walker==="commuter"?"pedestrian":"commuter","companion"]];
    default: return [[site.walker,"walk"]];
  }
}
function animate(slot,time,focus,driverSpeed,compact,view){
  const {role,site,figure}=slot, {body,mixer,actions}=figure;
  let weight=0,metres=0,turn=0,distance=site.cartAt,along=0;
  if(role==="serve" || role==="customer"){
    const serving=role==="serve";
    distance+=serving?-.68:1.00;along=serving?.11:-.10;
    turn=serving?-Math.PI/2:Math.PI/2;
  } else {
    const path=promenade(site,time,role);
    distance=path.distance;along=path.along;turn=path.heading;metres=path.metres;weight=path.weight;
    if(role==="dog")turn+=(1-weight)*.12*Math.sin(time*2.2);
  }
  lotPoint(site,distance,along,body.position);body.rotation.y=site.yaw+turn;
  const dx=focus.x-body.position.x,dz=focus.z-body.position.z,rangeSquared=dx*dx+dz*dz;
  // Body travel and leads stay on their real paths every update. A distant
  // silhouette only needs a few samples of the 80-bone performance per stride.
  const behind=view && (body.position.x-view[12])*view[8]+(body.position.z-view[14])*view[10]>7;
  const period=compact && rangeSquared>32*32 ? (behind || rangeSquared>58*58 ? .125 : .075) : 0;
  if(period && time>0 && slot.lastSite===site && slot.lastRole===role && slot.period===period &&
      time>=slot.lastPose && time+.0001<slot.nextPose){body.position.y+=slot.settle||0;return;}
  const previousDue=slot.period===period ? slot.nextPose : time;
  slot.period=period;slot.nextPose=Math.max(time-period,Math.min(time,previousDue??time))+period;slot.lastRole=role;
  const timeOffset=site.index*.431+(role==="customer"?1.7:0);
  const base=slot.kind==="pedestrian"?gaits.companion:gaits.walk;
  const second=site.speed<base.speed?"stroll":"brisk";
  const take=second==="stroll"?gaits.slow:gaits.brisk;
  const blend=THREE.MathUtils.smoothstep(Math.abs(site.speed-base.speed),0,Math.abs(take.speed-base.speed));
  const human=role!=="dog",lead=role==="owner" && !!actions.lead;
  const length=human?THREE.MathUtils.lerp(base.stride,take.stride,lead?0:blend):.37;
  const phase=THREE.MathUtils.euclideanModulo(metres/length+site.phase*.17+(role==="companion"?.36:0),1);
  for(const [name,action] of Object.entries(actions)){
    const walk=["walk","lead","stroll","brisk"].includes(name);
    let contribution=1-weight;
    if(walk){
      if(lead)contribution=name==="lead"?weight:0;
      else if(!human)contribution=name==="walk"?weight:0;
      else contribution=name==="walk"?weight*(1-blend):name===second?weight*blend:0;
    }
    action.setEffectiveWeight(contribution);
    const duration=action.getClip().duration;
    action.time=walk?phase*duration:THREE.MathUtils.euclideanModulo(time+timeOffset,duration);
  }
  const {head,headPose}=figure;
  // Mixer can skip a write when two frames have the same pose. Restore the
  // recorded animation before layering a glance, including on a paused frame.
  if(head)head.quaternion.copy(headPose);
  mixer.update(0);
  // Blending an idle and a mid-stride pose bows the knees differently from
  // either original clip. Let the pelvis settle over the actual support shoe.
  slot.settle=figure.grounding?.(site.y)??0;body.position.y+=slot.settle;
  if(!head)return;
  headPose.copy(head.quaternion);
  let target=0;
  if(driverSpeed>4 && rangeSquared<32*32){
    const range=Math.sqrt(rangeSquared);
    const delta=Math.atan2(dx,dz)-body.rotation.y,angle=Math.atan2(Math.sin(delta),Math.cos(delta));
    const attention=(1-THREE.MathUtils.smoothstep(range,12,32))*
      THREE.MathUtils.smoothstep(driverSpeed,4,19)*(1-THREE.MathUtils.smoothstep(Math.abs(angle),1.65,2.3));
    const limit=role==="dog"?.82:role==="serve"?.43:.65;
    target=THREE.MathUtils.clamp(angle,-limit,limit)*attention;
  }
  const dt=THREE.MathUtils.clamp(time-(slot.lastPose??time),0,.18);
  slot.gaze=slot.lastSite===site && time>0 && time-slot.lastPose<1 ? THREE.MathUtils.damp(slot.gaze||0,target,target?8:4.5,dt) : 0;
  slot.lastPose=time;slot.lastSite=site;
  if(Math.abs(slot.gaze)>.002){
    jointUp.copy(up).applyQuaternion(head.parent.getWorldQuaternion(jointFrame).invert());
    head.quaternion.premultiply(glance.setFromAxisAngle(jointUp,slot.gaze));
  }
}

export function makeStreetLife(world,lots) {
  const sites=streetLifeSites(world,lots), root=new THREE.Group();
  root.name="District street life";world.group.add(root);
  const pivot=new THREE.Object3D(),matrices=[];
  for(const site of sites)if(site.kind==="market"){
    lotPoint(site,site.cartAt,0,pivot.position);pivot.rotation.y=site.yaw;pivot.updateMatrix();matrices.push(pivot.matrix.clone());
  }
  if(matrices.length){
    dressMarketCarts(world,matrices);
    world.installInstance("marketCarts",world.trackGeometry(marketCart(world.map.id)),
    world.material({vertexColors:true,roughness:.73,metalness:.11}),matrices);
  }
  const capacity=world.lowPower?4:7;
  const shadows=contactSheet(world,capacity*2),leashes=new THREE.InstancedMesh(
    world.trackGeometry(new THREE.CylinderGeometry(.014,.014,1,5)),world.material({color:0xc88049,roughness:.86}),capacity*6);
  leashes.name="Woven dog leads";
  for(const mesh of [shadows,leashes]){
    mesh.count=0;mesh.visible=false;mesh.frustumCulled=false;
    mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);root.add(mesh);
  }
  const birds=districtBirds(world,root,sites);
  const slots=[],near=[],p1=new THREE.Vector3(),p2=new THREE.Vector3(),a=new THREE.Vector3(),b=new THREE.Vector3(),delta=new THREE.Vector3();
  let surveyIn=0,poseIn=0,lastMoving=true,retired=false,lastFocus=new THREE.Vector3(Infinity,0,Infinity);
  function take(kind){
    let slot=slots.find(s=>!s.site && s.kind===kind);
    if(!slot){slot={kind};slots.push(slot);}
    if(!slot.figure && !slot.pending && performance.now()>=(slot.retry||0)){
      slot.pending=true;
      loadCast(kind).then(gltf=>{
        if(retired)return;
        slot.figure=performer(gltf,kind);slot.figure.body.visible=false;
        if(slot.site)root.add(slot.figure.body);
        poseIn=0;
      }).catch(()=>{slot.retry=performance.now()+15000;}).finally(()=>{slot.pending=false;});
    }
    return slot;
  }
  function select(focus,reach){
    near.length=0;
    for(const site of sites){
      const d=focus.distanceToSquared(site.focus);
      if(d<reach*reach)near.push({site,d});
    }
    near.sort((u,v)=>u.d-v.d);
    for(const slot of slots)slot.site=null;
    let remaining=capacity;
    for(const {site} of near){
      const cast=castList(site);
      if(cast.length>remaining)continue;
      for(const [kind,role] of cast)Object.assign(take(kind),{site,role});
      remaining-=cast.length;if(!remaining)break;
    }
    // Three walks even invisible bone hierarchies to update world matrices.
    // Keep the pool, but attach only the characters the camera can encounter.
    for(const slot of slots)if(slot.figure){
      const body=slot.figure.body;body.visible=!!slot.site;
      if(slot.site && body.parent!==root)root.add(body);
      if(!slot.site && body.parent)body.removeFromParent();
    }
  }
  function renderCast(time,focus,driverSpeed,view) {
    let n=0,l=0;
    for(const slot of slots)if(slot.site && slot.figure){
      animate(slot,time,focus,driverSpeed,world.lowPower,view);const body=slot.figure.body;body.visible=true;
      if(slot.role==="serve"){
        lotPoint(slot.site,slot.site.cartAt,0,pivot.position);pivot.position.y+=.012;
        pivot.rotation.set(0,slot.site.yaw,0);pivot.scale.set(1.16,1,2.06);
        pivot.updateMatrix();shadows.setMatrixAt(n++,pivot.matrix);
      }
      const dog=slot.role==="dog";
      pivot.position.copy(body.position);pivot.position.y=slot.site.y+.019;
      pivot.rotation.set(0,body.rotation.y,0);pivot.scale.set(dog?.56:.85,1,dog?.94:.76);
      pivot.updateMatrix();shadows.setMatrixAt(n++,pivot.matrix);
    }
    for(const dog of slots)if(dog.site && dog.role==="dog" && dog.figure?.anchor) {
      const owner=slots.find(s=>s.site===dog.site && s.role==="owner");
      if(!owner?.figure?.anchor)continue;
      owner.figure.anchor.getWorldPosition(p1);dog.figure.anchor.getWorldPosition(p2);
      const slack=THREE.MathUtils.clamp(1.36-p1.distanceTo(p2),.045,.25);
      a.copy(p1);
      for(let j=1;j<=6;j++){
        const t=j/6;b.lerpVectors(p1,p2,t);b.y-=slack*4*t*(1-t);
        delta.subVectors(b,a);const length=delta.length();
        pivot.position.lerpVectors(a,b,.5);pivot.quaternion.setFromUnitVectors(up,delta.normalize());pivot.scale.set(1,length,1);
        pivot.updateMatrix();leashes.setMatrixAt(l++,pivot.matrix);a.copy(b);
      }
    }
    shadows.count=n;leashes.count=l;
    for(const mesh of [shadows,leashes]){mesh.visible=mesh.count>0;if(mesh.visible)mesh.instanceMatrix.needsUpdate=true;}
  }
  return {sites,root,slots,birds,
    update(dt,time,focus,distance,moving,driverSpeed=0,camera){
      if(!focus)return;
      const jumped=focus.distanceToSquared(lastFocus)>32*32;
      surveyIn-=dt;poseIn-=dt;
      if(surveyIn<=0 || jumped){
        select(focus,Math.min(distance,world.lowPower?80:108));
        lastFocus.copy(focus);surveyIn=world.lowPower?.31:.22;poseIn=0;
      }
      if(poseIn<=0 || moving!==lastMoving){
        renderCast(moving?time:0,focus,moving?Math.abs(driverSpeed):0,camera?.matrixWorld.elements);poseIn=world.lowPower?1/20:1/30;lastMoving=moving;
      }
      birds.update(dt,time,focus,moving,driverSpeed);
    },
    dispose(){
      retired=true;
      for(const {figure} of slots)if(figure){
        figure.mixer.stopAllAction();figure.mixer.uncacheRoot(figure.body);
        const skeletons=new Set();figure.body.traverse(n=>{if(n.skeleton)skeletons.add(n.skeleton);});
        for(const sk of skeletons)sk.dispose();
        figure.body.removeFromParent();
      }
    },
  };
}
