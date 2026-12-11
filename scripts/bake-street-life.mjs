// Bake metre-scale street performances onto the original Rocketbox rigs. Convert
// the four source FBXs with Assimp glb2 and compile-grid-people.py --street first.
import {mkdir} from "node:fs/promises";
import {join, resolve} from "node:path";
import {fileURLToPath} from "node:url";
import {NodeIO} from "@gltf-transform/core";
import {MeshoptSimplifier} from "meshoptimizer";
import {Matrix4, Object3D, Quaternion, Vector3} from "three";
import gaits from "../src/cinematic/street-gaits.json" with {type:"json"};

if (!process.argv[2]) throw Error("Pass the directory holding the staged Rocketbox models.");
const updateWalks=process.argv.includes("--update-walks");
const staging=resolve(process.argv[2],"staging");
const crew = process.argv.includes("--crew");
const getaway = process.argv.includes("--getaway");
const hotel = process.argv.includes("--hotel");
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
// The two street models have different heel heights and toe shapes. Sample
// their actual skinned shoes when baking so the runtime only plays the clip.
function shoeGeometry(doc,r) {
  const shoes=[[],[]],position=[],ids=[],weights=[],inverse=[];
  for(const node of doc.getRoot().listNodes()){
    const skin=node.getSkin(),mesh=node.getMesh();
    if(!skin || !mesh)continue;
    const bones=skin.listJoints().map((n,i)=>({
      object:r.joint.get(n),name:n.getName(),
      inverse:new Matrix4().fromArray(skin.getInverseBindMatrices().getElement(i,inverse))
    }));
    for(const primitive of mesh.listPrimitives()){
      const points=primitive.getAttribute("POSITION"),joints=primitive.getAttribute("JOINTS_0"),influence=primitive.getAttribute("WEIGHTS_0");
      if(!joints || !influence)continue;
      for(let i=0;i<points.getCount();i++){
        joints.getElement(i,ids);influence.getElement(i,weights);
        let side=-1;
        for(const [j,letter] of ["L","R"].entries()){
          const weight=weights.reduce((sum,w,k)=>sum+(bones[ids[k]].name.startsWith("Bip01 "+letter+" Foot") || bones[ids[k]].name.startsWith("Bip01 "+letter+" Toe")?w:0),0);
          if(weight>.66)side=j;
        }
        if(side===-1)continue;
        points.getElement(i,position);
        shoes[side].push(weights.flatMap((weight,j)=>weight?[{weight,bone:bones[ids[j]].object,local:new Vector3().fromArray(position).applyMatrix4(bones[ids[j]].inverse)}]:[]));
      }
    }
  }
  if(shoes.some(side=>!side.length))throw Error("Missing street shoe geometry");
  return shoes;
}
function writeShoeContacts(doc,r){
  const point=new Vector3(),contacts=[];
  for(const shoe of r.shoes){
    const samples=shoe.map(parts=>{
      const position=new Vector3();
      for(const part of parts)position.addScaledVector(point.copy(part.local).applyMatrix4(part.bone.matrixWorld),part.weight);
      return {parts,position};
    });
    const selected=new Set();
    for(const x of [-.45,0,.45])for(const z of [-1.3,-.52,0,.52,1.3]){
      const normal=new Vector3(x,1,z);
      const best=samples.reduce((a,b)=>a.position.dot(normal)<b.position.dot(normal)?a:b);
      selected.add(best);
    }
    for(const sample of selected){
      contacts.push(sample.parts.map(p=>[p.bone.name,p.weight,...p.local.toArray()].map(v=>typeof v==="number"?+v.toFixed(5):v)));
    }
  }
  const scene=doc.getRoot().listScenes()[0];
  scene.setExtras({...scene.getExtras(),shoeContacts:contacts});
}
function groundShoe(r,leg,vertices,support) {
  const knee=worldPoint(leg.lower).sub(worldPoint(leg.upper));
  const rotation=worldRotation(leg.end),point=new Vector3();
  for(let pass=0;pass<2;pass++){
    r.root.updateMatrixWorld(true);
    let floor=Infinity;
    for(const influences of vertices){
      let y=0;
      for(const v of influences)y+=point.copy(v.local).applyMatrix4(v.bone.matrixWorld).y*v.weight;
      floor=Math.min(floor,y);
    }
    // A swinging toe clears the ground. In support the sole rolls onto its
    // lowest point while the original heel and ankle rotation stay intact.
    const clearance=.12+1.8*(1-support)**2;
    const lift=clearance-floor,correction=lift>0?lift:lift*support;
    if(Math.abs(correction)<.025)break;
    const ankle=worldPoint(leg.end);ankle.y+=correction;
    reach(leg,ankle,knee.clone());
    leg.end.quaternion.copy(worldRotation(leg.end.parent).invert()).multiply(rotation);
  }
}
function recordedWalk(r,t,take,lead,plants=null){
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
    if(plants){
      const rotation=worldRotation(leg.end),ankle=worldPoint(leg.end).add(plants[j]);
      reach(leg,ankle,knee.clone());leg.end.quaternion.copy(worldRotation(leg.end.parent).invert()).multiply(rotation);
    }
    groundShoe(r,leg,r.shoes[j],Math.max(0,Math.min(1,at(42+j))));
    if(lead && j===0){
      const elbow=worldPoint(arm.lower).sub(worldPoint(arm.upper));
      reach(arm,new Vector3(25+at(0)*30,97+at(3)*30,21+2*Math.cos(t*circle)),elbow);
    }
  }
}
function resetRig(r){
  for(const [o,rest] of r.rest){o.quaternion.copy(rest.q);o.position.copy(rest.p);}
}
// Cancel the movement of the part of the sole that bears weight at each
// sample. The contact rolls from heel to toe as the figure moves past it.
function plantStride(r,take,lead,count){
  const posed=[],support=[],point=new Vector3();
  for(let i=0;i<count;i++){
    resetRig(r);recordedWalk(r,i/count,take,lead);r.root.updateMatrixWorld(true);
    posed.push(r.shoes.map(shoe=>shoe.map(parts=>{
      const vertex=new Vector3();
      for(const p of parts)vertex.addScaledVector(point.copy(p.local).applyMatrix4(p.bone.matrixWorld),p.weight);
      return vertex;
    })));
    const f=i/count*(take.frames.length-1),idx=Math.floor(f),a=take.frames[idx],b=take.frames[idx+1];
    support.push([42,43].map(k=>(a[k]+(b[k]-a[k])*(f-idx))*.001));
  }
  const plants=Array.from({length:count},()=>[new Vector3(),new Vector3()]);
  for(let side=0;side<2;side++){
    const pivot=support.findIndex(w=>w[side]<.02);
    const drift=new Vector3(),mean=new Vector3();let total=0;
    for(let j=1;j<=count;j++){
      const i=(pivot+j)%count,previous=(i+count-1)%count;
      const w=support[i][side];if(w<.02){drift.set(0,0,0);continue;}
      const a=posed[previous][side],b=posed[i][side];
      let best=0;
      for(let k=1;k<b.length;k++)if(Math.max(a[k].y,b[k].y)<Math.max(a[best].y,b[best].y))best=k;
      drift.x-=b[best].x-a[best].x;drift.z-=b[best].z-a[best].z+100*take.stride/count;
      plants[i][side].copy(drift);mean.addScaledVector(drift,w);total+=w;
    }
    mean.multiplyScalar(1/Math.max(total,.001));
    for(let i=0;i<count;i++){
      const w=support[i][side];plants[i][side].sub(mean).multiplyScalar(w*w*(3-2*w));
    }
  }
  return plants;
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
  const tracks=new Map(),plants=take?plantStride(r,take,clip==="lead",count):null;
  for(let i=0;i<=count;i++){
    resetRig(r);
    const phase=(i%count)/count;
    if(take)recordedWalk(r,phase,take,clip==="lead",plants[i%count]);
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
for(const name of (hotel ? ["marlow-porter"] : getaway ? ["courier","lookout"] : crew ? ["mira","vega","hana","sable","jules","noor"] : ["vendor","pedestrian","commuter","beagle"])) {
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
  if(pedestrian){r.shoes=shoeGeometry(doc,r);writeShoeContacts(doc,r);}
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
