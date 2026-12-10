import * as THREE from "three";

const {smoothstep:smooth,lerp}=THREE.MathUtils;

export function counterHandoff(bank,actor,box,bronze){
  const pen=new THREE.Group();bank.add(pen);
  const lacquer=new THREE.MeshStandardMaterial({color:0x171e25,roughness:.29,metalness:.47});
  for(const [r,h,y,mat] of [[.008,.12,0,lacquer],[.0086,.018,.067,bronze],[.005,.016,-.067,bronze]]){
    const part=new THREE.Mesh(new THREE.CylinderGeometry(r,r*.84,h,10),mat);part.position.y=y;pen.add(part);
  }
  // The pen rests across the top of the stack until the band pushes it to the edge.
  const card=new THREE.Group();bank.add(card);
  const label=document.createElement("canvas");label.width=192;label.height=104;
  const g=label.getContext("2d");g.fillStyle="#e1dfce";g.fillRect(0,0,192,104);
  g.fillStyle="#294a43";g.fillRect(0,0,192,26);g.fillStyle="#e9e2c8";g.font="bold 13px sans-serif";g.fillText("MERIDIAN RESERVE",9,18);
  g.fillStyle="#343f3e";g.font="bold 17px sans-serif";g.fillText("CASHIER",10,59);
  for(let i=0;i<28;i++)g.fillRect(11+i*4,75,(i%3)+1,14);
  const material=new THREE.MeshStandardMaterial({map:new THREE.CanvasTexture(label),roughness:.53,side:THREE.DoubleSide});
  material.map.colorSpace=THREE.SRGBColorSpace;
  const face=new THREE.Mesh(new THREE.PlaneGeometry(.086,.052),material);card.add(face);
  box(card,bronze,0,.032,-.002,.019,.015,.005);
  const point=new THREE.Vector3(),palm=new THREE.Vector3(),head=new THREE.Vector3();
  return (t,cash,courier,lookout)=>{
    const push=smooth(t,.17,1.20),retract=smooth(t,1.08,1.68);
    if(t<1.30){
      cash.position.x=lerp(-.99,-1.18,push);
      cash.position.z=lerp(-.96,-.49,push);
      cash.rotation.y=lerp(.08,-.12,push);
    }
    const roll=smooth(t,.60,1.54),drop=Math.max(0,t-1.54),age=Math.min(.70,drop);
    const first=Math.sqrt(2*1.12/9.81),bounce=Math.max(0,age-first);
    const fall=age<first?1.12-4.905*age*age:Math.max(0,1.07*bounce-4.905*bounce*bounce);
    pen.position.set(-.86-.16*roll-.11*age,.012+fall,lerp(-.81,-.31,roll)+age*.44);
    pen.rotation.set(.11*roll+14*age,.31+roll*.08,Math.PI*.50+.14*age);
    if(!actor){card.visible=false;return;}
    const flinch=smooth(t,2.89,3.20)*(1-smooth(t,3.28,3.95));
    const crouch=smooth(t,3.57,4.53)*(1-.47*smooth(t,7.80,9.62));
    const shift=smooth(t,2.56,3.65);
    actor.root.position.set(-1.04+.11*shift,-.60*crouch,-1.40-.12*shift+.09*Math.sin(push*Math.PI));
    actor.root.rotation.y=-.14-.14*push+.57*shift;
    actor.pose(t+.58,0,0,{crouch:.38*push*(1-retract)+.66*crouch,look:-.20*flinch,nod:.20*push*(1-retract)-.14*flinch});
    actor.enterSeat(crouch*.78,-1);
    for(const [hand,x] of [["R",-.14],["L",.14]]){
      point.set(-1.02+x,.095,-1.44);
      actor.stepFoot(hand,point,0,crouch);
    }
    point.set(lerp(-.99,-1.18,push),1.15,lerp(-1.02,-.57,push));
    actor.root.localToWorld(palm.set(-.24,1.24+.19*flinch,.23));
    point.lerp(palm,retract);actor.reachFor("R",point);actor.grasp("R",.16+.43*flinch);
    point.set(-.78+.08*shift,1.155,-1.13+.08*push);
    actor.bones.Bip01LHand.getWorldPosition(palm).lerp(point,1-smooth(t,3.52,4.38));
    actor.reachFor("L",palm);
    courier.bones.Bip01LEye.getWorldPosition(head);
    point.copy(cash.position).lerp(head,smooth(t,.79,1.67));
    lookout.bones.Bip01REye.getWorldPosition(head);point.lerp(head,smooth(t,2.83,3.30));
    actor.attend(point,.92);
    actor.bones.Bip01LClavicle.getWorldPosition(point);actor.bones.Bip01RClavicle.getWorldPosition(head);
    card.position.lerpVectors(point,head,.5);
    card.rotation.set(.05+flinch*.09,actor.root.rotation.y,.03+.08*flinch);
    card.translateX(.087);card.translateY(-.115);card.translateZ(.097);
    card.visible=true;
  };
}
