// Bake metre-scale street performances onto the original Rocketbox rigs. Convert
// the four source FBXs with Assimp glb2 and compile-grid-people.py --street first.
import {mkdir} from "node:fs/promises";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {NodeIO} from "@gltf-transform/core";
import {MeshoptSimplifier} from "meshoptimizer";
import {Object3D, Quaternion, Vector3} from "three";
import gaits from "../src/cinematic/street-gaits.json" with {type:"json"};

if (!process.argv[2]) throw Error("Pass the directory holding the staged Rocketbox models.");
const updateWalks=process.argv.includes("--update-walks");
const staging=resolve(process.argv[2],"staging");
const crew = process.argv.includes("--crew");
const getaway = process.argv.includes("--getaway");
const out=fileURLToPath(new URL(getaway ? "../src/models/getaway/" : crew ? "../src/models/crew/" : "../src/models/street-life/",import.meta.url));
await mkdir(out,{recursive:true});
await MeshoptSimplifier.ready;
const io=new NodeIO(), circle=Math.PI*2;
const up=new Vector3(0,1,0), across=new Vector3(1,0,0), forward=new Vector3(0,0,1);
const worldPoint=o=>o.getWorldPosition(new Vector3());
const worldRotation=o=>o.getWorldQuaternion(new Quaternion());

function reduceMesh(doc) {
  for(const mesh of doc.getRoot().listMeshes()) for(const primitive of mesh.listPrimitives()) {
    const position=primitive.getAttribute("POSITION").getArray();
    const uv=primitive.getAttribute("TEXCOORD_0").getArray();
    const source=Uint32Array.from(primitive.getIndices().getArray());
    const target=Math.max(96,3*Math.floor(source.length*.32/3));
    const [indices]=MeshoptSimplifier.simplifyWithAttributes(source,position,3,uv,2,[.08,.08],null,target,.014,["Prune"]);
    const [remap,count]=MeshoptSimplifier.compactMesh(indices);
    for(const attr of primitive.listAttributes()) {
      const array=attr.getArray(), stride=attr.getElementSize(), compact=new array.constructor(count*stride);
      for(let i=0;i<remap.length;i++) if(remap[i]!==0xffffffff) {
        compact.set(array.subarray(i*stride,(i+1)*stride),remap[i]*stride);
      }
      attr.setArray(compact);
    }
    primitive.getIndices().setArray(Uint16Array.from(indices));
  }
}

function rig(doc,name) {
  const nodes=doc.getRoot().listNodes(), joint=new Map(), rest=new Map();
  for(const node of nodes) {
    const o=new Object3D();
    o.name=node.getName(); o.position.fromArray(node.getTranslation());
    o.scale.fromArray(node.getScale());o.quaternion.fromArray(node.getRotation());
    joint.set(node,o);rest.set(o,{q:o.quaternion.clone(),p:o.position.clone()});
  }
  const root=new Object3D();
  for(const node of nodes) for(const child of node.listChildren()) joint.get(node).add(joint.get(child));
  for(const o of joint.values()) if(!o.parent) root.add(o);
  root.updateMatrixWorld(true);
  const prefix=name==="beagle"?"beagle ":"Bip01 ";
  const bone=key=>{const node=root.getObjectByName(prefix+key);if(!node)throw Error("Missing "+name+" "+key);return node;};
  function chain(a,b,c){
    const upper=bone(a),lower=bone(b),end=bone(c),home=worldPoint(end);
    return {upper,lower,end,home,sole:worldRotation(end),a:worldPoint(upper).distanceTo(worldPoint(lower)),b:worldPoint(lower).distanceTo(home)};
  }
  const legs=[],arms=[];
  for(const side of ["L","R"]) {
    legs.push(chain(side+" Thigh",side+" Calf",side+" Foot"));
    arms.push(chain(side+" UpperArm",side+" Forearm",side+" Hand"));
  }
  return {nodes,joint,rest,root,bone,legs,arms,hips:bone("Pelvis"),hipHome:worldPoint(bone("Pelvis"))};
}

// Swing in the joint's parent space so differing bind-axis rolls survive.
function aim(bone,child,point) {
  const parent=bone.parent, start=parent.worldToLocal(worldPoint(bone));
  const from=parent.worldToLocal(worldPoint(child)).sub(start).normalize();
  const to=parent.worldToLocal(point.clone()).sub(start).normalize();
  bone.quaternion.premultiply(new Quaternion().setFromUnitVectors(from,to)).normalize();
}
function reach(limb,goal,pole) {
  const shoulder=worldPoint(limb.upper), axis=goal.clone().sub(shoulder);
  const distance=Math.max(Math.abs(limb.a-limb.b)+.001,Math.min(limb.a+limb.b-.001,axis.length()));
  axis.normalize();pole.addScaledVector(axis,-pole.dot(axis)).normalize();
  const along=(limb.a**2-limb.b**2+distance**2)/(2*distance);
  const bend=shoulder.clone().addScaledVector(axis,along).addScaledVector(pole,Math.sqrt(Math.max(0,limb.a**2-along**2)));
  aim(limb.upper,limb.lower,bend);aim(limb.lower,limb.end,shoulder.addScaledVector(axis,distance));
}
function rotate(bone,axis,angle) {
  const local=axis.clone().applyQuaternion(worldRotation(bone.parent).invert());
  bone.quaternion.premultiply(new Quaternion().setFromAxisAngle(local,angle)).normalize();
}
function sole(limb,roll) {
  limb.end.quaternion.copy(worldRotation(limb.end.parent).invert()).multiply(limb.sole);
  rotate(limb.end,across,roll);
}
function stride(phase,span,lift,stance) {
  if(phase<stance)return {z:span*(.5-phase/stance),y:0,roll:0};
  const s=(phase-stance)/(1-stance), step=Math.sin(Math.PI*s);
  // Match the backward velocity of a planted foot at both ends of swing.
  const ease=s*s*(3-2*s)-(1-stance)/stance*s*(1-s)*(1-2*s);
  return {z:span*(ease-.5),y:lift*step*step,roll:.19*Math.sin(circle*s)};
}
function human(r,clip,t) {
  const walk=clip==="walk" || clip==="lead", trade=clip==="serve", phase=circle*t;
  const sway=walk?1.55*Math.sin(phase):.34*Math.sin(phase);
  const bounce=walk?-2.6+1.4*Math.cos(2*phase):-.4+.35*Math.sin(phase);
  r.hips.position.copy(r.hips.parent.worldToLocal(r.hipHome.clone().add(new Vector3(sway,bounce,0))));
  rotate(r.bone("Spine2"),up,(walk?.080:.045)*Math.sin(phase));
  rotate(r.bone("Head"),up,trade?-.21+.17*Math.cos(phase):.077*Math.cos(phase));
  rotate(r.bone("Head"),across,trade?.075+.055*Math.sin(phase):.015*Math.cos(2*phase));
  for(let i=0;i<2;i++) {
    const sign=i===0?1:-1,leg=r.legs[i],arm=r.arms[i],p=(t+i*.5)%1;
    const foot=walk?stride(p,46,9,.58):{z:0,y:0,roll:0};
    reach(leg,leg.home.clone().add(new Vector3(0,foot.y,foot.z)),new Vector3(sign*.05,0,1));
    sole(leg,foot.roll);
    const shoulder=worldPoint(arm.upper), cycle=Math.cos(circle*p);
    const extension=.5-.5*Math.cos(phase);
    let hand;
    if(clip==="lead" && i===0){
      hand=new Vector3(25+sway*.4,97+bounce*.4,21+3*Math.cos(phase));
    } else if(trade) {
      hand=sign<0 ? new Vector3(-18+13*extension,99+14*extension,18+22*extension)
        : new Vector3(17,98+2*Math.sin(phase),21);
    } else {
      hand=new Vector3(shoulder.x+sign*(walk?3:1),shoulder.y-(walk?47:48)+3*Math.abs(walk?cycle:0),
        walk?9-20*cycle:9+2*Math.sin(phase));
    }
    reach(arm,hand,new Vector3(sign*.70,-.45,-1));
  }
}
function recordedWalk(r,t,take,lead){
  const samples=take.frames,f=t*(samples.length-1),i=Math.floor(f),a=samples[i],b=samples[i+1]||a;
  const at=k=>(a[k]+(b[k]-a[k])*(f-i))*.001;
  r.hips.position.copy(r.hips.parent.worldToLocal(r.hipHome.clone().add(new Vector3(at(0)*100,at(3)*100,0))));
  const pelvisTurn=new Quaternion().setFromAxisAngle(up,at(2));
  rotate(r.hips,up,at(2));
  rotate(r.bone("Spine1"),across,at(4)*.75);rotate(r.bone("Spine2"),up,at(5)*.85);
  rotate(r.bone("Spine1"),forward,at(6)*.85);rotate(r.bone("Head"),up,at(37));
  rotate(r.bone("Head"),across,at(38));rotate(r.bone("Head"),forward,at(39)*.78);
  for(let j=0;j<2;j++){
    const leg=r.legs[j],arm=r.arms[j];
    let k=7+15*j;
    for(const limb of [leg,arm]){
      for(const [parent,child] of [[limb.upper,limb.lower],[limb.lower,limb.end]]){
        aim(parent,child,worldPoint(parent).add(new Vector3(at(k),at(k+1),at(k+2)).applyQuaternion(pelvisTurn)));k+=3;
      }
    }
    const knee=worldPoint(leg.lower).sub(worldPoint(leg.upper));
    const boot=new Vector3(at(k)*100,leg.home.y+at(k+1)*100,at(k+2)*100).applyQuaternion(pelvisTurn);
    boot.x+=at(0)*100;reach(leg,boot,knee);
    sole(leg,-at(40+j));rotate(leg.end,up,at(44+j)*.72);
    if(lead && j===0){
      const elbow=worldPoint(arm.lower).sub(worldPoint(arm.upper));
      reach(arm,new Vector3(25+at(0)*30,97+at(3)*30,21+2*Math.cos(t*circle)),elbow);
    }
  }
}
function dog(r,clip,t) {
  const walk=clip==="walk",phase=circle*t;
  r.hips.position.copy(r.hips.parent.worldToLocal(r.hipHome.clone().add(new Vector3(0,walk?-.5+.72*Math.sin(2*phase):-.2,0))));
  rotate(r.bone("Neck1"),across,walk?.08+.055*Math.cos(2*phase):.26+.25*Math.sin(phase));
  rotate(r.bone("Head"),up,(walk?.055:.27)*Math.sin(phase));
  for(const [i,key] of ["Tail","Tail1","Tail2","Tail3"].entries())rotate(r.bone(key),up,.16*Math.sin(phase-i*.43));
  for(const [i,key] of ["Ear L","EarR"].entries())rotate(r.bone(key),forward,(i?-1:1)*.11*Math.sin(2*phase-.5));
  for(let i=0;i<2;i++)for(let front=0;front<2;front++) {
    const limb=(front?r.arms:r.legs)[i],p=(t+(i+front)*.5)%1;
    const foot=walk?stride(p,front?20:21,3.8,.57):{z:0,y:0,roll:0};
    reach(limb,limb.home.clone().add(new Vector3(0,foot.y,foot.z)),new Vector3(0,0,front?-1:1));
    sole(limb,foot.roll*.7);
  }
}
function bake(doc,r,name,clip,duration,take=null) {
  const count=take?48:clip==="walk" || clip==="lead"?24:28, animation=doc.createAnimation(clip), buffer=doc.getRoot().listBuffers()[0];
  const inputs=doc.createAccessor().setType("SCALAR").setArray(Float32Array.from({length:count+1},(_,i)=>duration*i/count)).setBuffer(buffer);
  const tracks=new Map();
  for(let i=0;i<=count;i++){
    for(const [o,rest] of r.rest){o.quaternion.copy(rest.q);o.position.copy(rest.p);}
    const phase=(i%count)/count;
    if(take)recordedWalk(r,phase,take,clip==="lead");
    else (name==="beagle"?dog:human)(r,clip,phase);
    for(const node of r.nodes) {
      const o=r.joint.get(node);
      if(!tracks.has(node))tracks.set(node,{rotation:[],translation:[]});
      const data=tracks.get(node).rotation, q=o.quaternion.clone();
      if(data.length && q.dot(new Quaternion().fromArray(data,data.length-4))<0)q.set(-q.x,-q.y,-q.z,-q.w);
      data.push(...q.toArray());tracks.get(node).translation.push(...o.position.toArray());
    }
  }
  for(const [node,paths] of tracks)for(const [path,values] of Object.entries(paths)){
    const rest=path==="rotation"?node.getRotation():node.getTranslation(),size=rest.length;
    if(values.every((n,i)=>Math.abs(n-rest[i%size])<.00003))continue;
    const output=doc.createAccessor().setType(path==="rotation"?"VEC4":"VEC3").setArray(Float32Array.from(values)).setBuffer(buffer);
    const sampler=doc.createAnimationSampler().setInput(inputs).setOutput(output).setInterpolation("LINEAR");
    animation.addSampler(sampler).addChannel(doc.createAnimationChannel().setTargetNode(node).setTargetPath(path).setSampler(sampler));
  }
}
for(const name of (getaway ? ["courier","lookout"] : crew ? ["mira","vega","hana","sable","jules","noor"] : ["vendor","pedestrian","commuter","beagle"])) {
  const pedestrian=name==="pedestrian" || name==="commuter";
  if(updateWalks && !pedestrian)continue;
  const doc=await io.read(join(updateWalks?out:staging,name+".glb"));
  if(!getaway && !updateWalks)reduceMesh(doc);
  if(updateWalks){
    for(const clip of doc.getRoot().listAnimations()){
      if(!["walk","lead","stroll","brisk"].includes(clip.getName()))continue;
      for(const channel of clip.listChannels())channel.dispose();
      for(const sampler of clip.listSamplers())sampler.dispose();
      clip.dispose();
    }
    for(const a of doc.getRoot().listAccessors())if(a.listParents().every(p=>p===doc.getRoot()))a.dispose();
  }
  const r=rig(doc,name);
  const performances=name==="vendor"?[["serve",4.2]]:[["wait",3.1],["walk",name==="beagle"?.53:.96]];
  if(pedestrian){
    const base=name==="pedestrian"?gaits.companion:gaits.walk;
    performances.splice(performances.findIndex(([id])=>id==="walk"),1);
    for(const [id,take] of [["walk",base],["lead",base],["brisk",gaits.brisk],["stroll",gaits.slow]]){
      performances.push([id,take.stride/take.speed,take]);
    }
  }
  for(const [clip,duration,take] of performances)if(!updateWalks || take)bake(doc,r,name,clip,duration,take);
  doc.getRoot().getAsset().copyright="Microsoft Rocketbox, MIT. Street performances adapted for Let’s Race Baby.";
  await io.write(join(out,name+".glb"),doc);
}
