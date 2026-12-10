import * as THREE from "three";

const {smoothstep:smooth,lerp}=THREE.MathUtils;

export function counterSnatch(bank,actor,box,bronze){
  const pen=new THREE.Group();bank.add(pen);
  const lacquer=new THREE.MeshStandardMaterial({color:0x171e25,roughness:.29,metalness:.47});
  for(const [r,h,y,mat] of [[.008,.12,0,lacquer],[.0086,.018,.067,bronze],[.005,.016,-.067,bronze]]){
    const part=new THREE.Mesh(new THREE.CylinderGeometry(r,r*.84,h,10),mat);part.position.y=y;pen.add(part);
  }
  // The clerk is working on the ledger when the courier reaches across the tray.
  const ledger=document.createElement("canvas");ledger.width=320;ledger.height=212;
  const paper=ledger.getContext("2d");paper.fillStyle="#d9d6c1";paper.fillRect(0,0,320,212);
  paper.fillStyle="#404d43";paper.font="bold 17px Georgia";paper.fillText("NIGHT DEPOSITS",20,28);
  for(let row=0;row<8;row++){const y=47+row*18;paper.fillRect(16,y,286,1);paper.font="11px monospace";paper.fillText("MRC "+(8027-row*13)+"     "+(247+row*21)+".00",21,y+12);}
  const ledgerMap=new THREE.CanvasTexture(ledger);ledgerMap.colorSpace=THREE.SRGBColorSpace;
  const page=new THREE.Mesh(new THREE.PlaneGeometry(.39,.28),new THREE.MeshBasicMaterial({map:ledgerMap}));
  page.rotation.set(-Math.PI/2,0,-.19);page.position.set(-.52,1.132,-1.00);bank.add(page);
  const lamp=new THREE.MeshBasicMaterial({color:0x4b302d});
  box(bank,lacquer,-.40,1.149,-1.14,.15,.039,.10);box(bank,lamp,-.40,1.174,-1.14,.059,.014,.048);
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
  return (t,courier,lookout,reduced)=>{
    if(actor)actor.root.visible=t<4.7;
    card.visible=!!actor && t<4.7;pen.visible=t<4.7;
    if(t>=4.7)return;
    const shock=smooth(t,.79,1.03);
    const retract=smooth(t,1.69,2.07);
    lamp.color.setHex(t<1.66?0x4b302d:reduced || Math.sin((t-1.66)*7.1)>.23?0xff6143:0x882c27);
    const roll=smooth(t,.79,1.54),drop=Math.max(0,t-1.54),age=Math.min(.70,drop);
    const first=Math.sqrt(2*1.12/9.81),bounce=Math.max(0,age-first);
    const fall=age<first?1.12-4.905*age*age:Math.max(0,1.07*bounce-4.905*bounce*bounce);
    pen.position.set(-.86-.16*roll-.11*age,.012+fall,lerp(-.81,-.31,roll)+age*.44);
    pen.rotation.set(.11*roll+14*age,.31+roll*.08,Math.PI*.50+.14*age);
    if(!actor){card.visible=false;return;}
    const flinch=shock*(1-smooth(t,1.17,1.66));
    const crouch=smooth(t,3.57,4.53)*(1-.47*smooth(t,7.80,9.62));
    const shift=smooth(t,2.56,3.65);
    actor.root.position.set(-.83-.13*shock+.11*shift,-.45*crouch,-1.42-.12*shift-.14*flinch);
    actor.root.rotation.y=.99-1.18*smooth(t,.82,1.21)+.59*shift;
    actor.pose(t+.58,0,0,{crouch:.28*(1-shock)+.66*crouch,look:-.24*flinch,nod:.24*(1-shock)-.21*flinch});
    actor.enterSeat(crouch*.78,-1);
    for(const [hand,x] of [["R",-.14],["L",.14]]){
      point.set(-1.02+x,.095,-1.44);
      actor.stepFoot(hand,point,0,crouch);
    }
    const intercept=smooth(t,1.04,1.47);
    point.set(lerp(-.65+.023*Math.sin(t*15),-1.10,intercept),1.17+.12*Math.sin(intercept*Math.PI),lerp(-.98,-.69,intercept));
    actor.root.localToWorld(palm.set(-.24,1.24+.19*flinch,.23));
    point.lerp(palm,retract);actor.reachFor("R",point);actor.grasp("R",.16+.43*flinch);
    const press=smooth(t,1.37,1.68)*(1-smooth(t,1.82,2.35));
    point.set(lerp(-.39,-.40,press),1.192-.021*press,lerp(-1.19,-1.14,press));
    actor.bones.Bip01LHand.getWorldPosition(palm).lerp(point,1-smooth(t,3.52,4.38));
    actor.reachFor("L",palm);
    courier.bones.Bip01LEye.getWorldPosition(head);
    point.set(-.54,1.13,-1.12).lerp(head,smooth(t,.76,1.17));
    lookout.bones.Bip01REye.getWorldPosition(head);point.lerp(head,smooth(t,2.83,3.30));
    actor.attend(point,.92);actor.speak("clerk-alarm",t-1.48,0);
    actor.bones.Bip01LClavicle.getWorldPosition(point);actor.bones.Bip01RClavicle.getWorldPosition(head);
    card.position.lerpVectors(point,head,.5);
    card.rotation.set(.05+flinch*.09,actor.root.rotation.y,.03+.08*flinch);
    card.translateX(.087);card.translateY(-.115);card.translateZ(.097);
    card.visible=true;
  };
}
