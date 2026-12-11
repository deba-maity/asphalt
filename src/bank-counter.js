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
  const point=new THREE.Vector3(),palm=new THREE.Vector3(),head=new THREE.Vector3(),pole=new THREE.Vector3();
  const across=new THREE.Vector3(),fingers=new THREE.Vector3();
  const up=new THREE.Vector3(0,1,0),nib=new THREE.Vector3(-.34,.77,-.49).normalize();
  const upright=new THREE.Quaternion().setFromUnitVectors(up,nib),flat=new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0,0,1),Math.PI*.5);
  return (t,courier,lookout,reduced)=>{
    if(actor)actor.root.visible=t<4.7;
    card.visible=!!actor && t<4.7;pen.visible=t<4.7;
    if(t>=4.7)return;
    const notice=smooth(t,.29,.54),flinch=smooth(t,.43,.77)*(1-smooth(t,1.13,1.79));
    const guard=smooth(t,.55,1.23)*(1-smooth(t,2.94,3.69));
    const crouch=smooth(t,3.03,4.51),watch=smooth(t,2.40,3.37);
    const tremor=reduced?0:.007*Math.sin((t-.61)*21)*Math.exp(-Math.max(0,t-.61)*2.1)*guard;
    lamp.color.setHex(t<1.66?0x4b302d:reduced || Math.sin((t-1.66)*7.1)>.23?0xff6143:0x882c27);
    const write=Math.min(.49,t),release=smooth(t,.49,.73);
    const roll=smooth(t,.67,1.54),age=Math.min(.74,Math.max(0,t-1.54));
    const impact=Math.sqrt(2*1.125/9.81),bounce=Math.max(0,age-impact);
    const fall=age<impact?1.125-4.905*age**2:Math.max(0,.99*bounce-4.905*bounce**2);
    point.set(-.605+.052*write+.010*Math.sin(23*write),1.133,-.98+.009*Math.sin(27*write));
    pen.position.copy(point).addScaledVector(nib,.065);
    pen.position.x-=.19*roll+.15*age;
    pen.position.z+=.70*roll+.52*age;
    pen.position.y=lerp(pen.position.y,.009+fall,release)+.008*Math.sin(Math.PI*release);
    pen.quaternion.copy(upright).slerp(flat,release);
    pen.rotateY(.24*roll+3.68*age);pen.rotateX(.18*roll+5.47*age);
    if(!actor)return;
    actor.root.position.set(-.83-.10*flinch+.06*watch,-.36*crouch,-1.43-.115*flinch-.12*watch);
    actor.root.rotation.y=.51-.47*notice-.25*watch;
    actor.pose(t+.58,0,0,{crouch:.25*(1-notice)+.63*crouch,nod:.20*(1-notice)-.12*flinch});
    actor.expression({brow:.84*flinch+.31*guard,asymmetry:-.37*guard,squint:.52*crouch,inhaling:.94*flinch+.19*Math.sin(t*5.1)*guard});
    for(const [side,sign] of [["R",-1],["L",1]]){
      point.set(-.83+sign*.14,actor.ankleHeight[side],-1.44-sign*.02);
      actor.stepFoot(side,point,0,crouch);
    }
    // The pen remains between thumb and index until his fingers open.
    // His writing arm recoils first. The other palm follows at chest level.
    point.set(-.605+.052*write+.010*Math.sin(23*write),1.133,-.98+.009*Math.sin(27*write)).addScaledVector(nib,.047);
    actor.root.localToWorld(head.set(-.28,1.43+.088*flinch+tremor,.25-.08*flinch));
    point.lerp(head,smooth(t,.46,1.03));
    actor.root.localToWorld(pole.set(-.44,1.09,.08));
    across.set(.99,.08,.04).applyQuaternion(actor.root.quaternion);
    fingers.set(-.08,.96,.16).applyQuaternion(actor.root.quaternion);
    actor.turnPalm("R",across,fingers,guard*.93);
    actor.holdHand("R",point,pole,.29);actor.grasp("R",.47*(1-release)+.19*crouch);actor.pinch("R",.011,(1-release)*.78);
    actor.root.localToWorld(point.set(.27,1.34+.11*flinch+tremor,.25));
    actor.bones.Bip01LHand.getWorldPosition(palm);
    palm.lerp(point,smooth(t,.73,1.36)*(1-.79*crouch));
    actor.root.localToWorld(pole.set(.40,1.08,.07));
    actor.reachFor("L",palm,pole,.22);
    across.set(-1,.06,0).applyQuaternion(actor.root.quaternion);
    actor.turnPalm("L",across,fingers,guard*.80);
    lookout.bones.Bip01LEye.getWorldPosition(head);
    point.set(-.57,1.13,-1.01).lerp(head,notice);
    courier.bones.Bip01REye.getWorldPosition(head);point.lerp(head,watch);
    actor.attend(point,.80,1);actor.speak("clerk-alarm",t-.86);
    actor.bones.Bip01LClavicle.getWorldPosition(point);actor.bones.Bip01RClavicle.getWorldPosition(head);
    card.position.lerpVectors(point,head,.5);
    card.rotation.set(.055+flinch*.10,actor.root.rotation.y,.035+.07*flinch);
    card.translateX(.087);card.translateY(-.115);card.translateZ(.097);
  };
}
