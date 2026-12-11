import * as THREE from "three";
import {consolidateRigidPieces} from "./rendering.js";

// The facade has a real opening. A single floor runs under both swinging
// leaves into the lobby, so a following camera can cross the same threshold.
export function buildMarlow(group,facade,interior,{mesh,std,basic,geometries}){
  const doorZ=-7.55,width=16.5,wallHeight=width*9/16,cut=.675;
  const boundary=1.27,doorHeight=3.13;
  const facadeMat=basic(0xffffff,{map:facade,toneMapped:false});
  const interiorMat=basic(0xffffff,{map:interior,toneMapped:false});
  function panel(parent,material,x,y,z,w,h,u0,v0,u1,v1){
    const geometry=new THREE.PlaneGeometry(w,h),uv=geometry.attributes.uv;
    for(let i=0;i<uv.count;i++)uv.setXY(i,THREE.MathUtils.lerp(u0,u1,uv.getX(i)),THREE.MathUtils.lerp(v0,v1,uv.getY(i)));
    return mesh(parent,geometry,material,x,y,z);
  }
  function facadePiece(left,bottom,right,top){
    panel(group,facadeMat,(left+right)/2,(bottom+top)/2,doorZ,right-left,top-bottom,
      .5+left/width,1-cut+bottom/wallHeight,.5+right/width,1-cut+top/wallHeight);
  }
  facadePiece(-width/2,0,-boundary,wallHeight*cut);facadePiece(boundary,0,width/2,wallHeight*cut);
  facadePiece(-boundary,doorHeight,boundary,wallHeight*cut);
  const paving=panel(group,facadeMat,0,-.008,doorZ+7.4,width,14.8,0,0,1,1-cut);
  paving.rotation.x=-Math.PI/2;
  const brass=std(0xa7834b,{metalness:.76,roughness:.29});
  const trim=std(0x463125,{roughness:.49}),plaster=std(0x88745a,{roughness:.91});
  const glass=std(0xb0cac2,{transparent:true,opacity:.12,metalness:.38,roughness:.18,depthWrite:false,side:THREE.DoubleSide});
  const lamp=basic(0xffda93,{toneMapped:false}),floorMat=std(0x776351,{roughness:.42});
  const cube=new THREE.BoxGeometry(1,1,1);
  function box(parent,material,x,y,z,w,h,d){
    const b=mesh(parent,cube,material,x,y,z);b.scale.set(w,h,d);return b;
  }
  const back=-17.55,half=4.1,high=3.88,midZ=(back+doorZ)/2,depth=doorZ-back;
  box(group,floorMat,0,-.055,midZ,half*2,.10,depth);
  const floor=panel(group,interiorMat,0,.006,midZ,half*2,depth,0,0,1,.286);floor.rotation.x=-Math.PI/2;
  panel(group,interiorMat,0,high/2,back,half*2,high,0,.286,1,1);
  box(group,plaster,0,high+.10,midZ-.05,half*2,.20,depth-.10);
  for(const side of [-1,1]){
    const wall=panel(group,interiorMat,side*half,high/2,midZ,depth,high,.084,.286,.325,1);
    wall.rotation.y=-side*Math.PI/2;
    box(group,trim,side*(half-.04),.075,midZ,.09,.15,depth);
    for(const z of [doorZ-1.30,doorZ-4.2,doorZ-7.1]){
      box(group,brass,side*(half-.12),1.83,z,.28,.47,.23);
      box(group,lamp,side*(half-.19),1.89,z,.24,.29,.21);
    }
    const returnX=side*(half+boundary)/2;
    box(group,trim,returnX,high/2,doorZ-.07,half-boundary,high,.12);
    const inner=panel(group,interiorMat,returnX,high/2,doorZ-.14,half-boundary,high,.17,.287,.33,1);
    inner.rotation.y=Math.PI;
    box(group,brass,returnX,.90,doorZ-.16,half-boundary,.025,.032);
    box(group,trim,returnX,.11,doorZ-.17,half-boundary,.22,.080);
    box(group,brass,side*boundary,doorHeight/2,doorZ,.11,doorHeight+.12,.17);
  }
  box(group,trim,0,(doorHeight+high)/2,doorZ-.12,2*boundary,high-doorHeight,.12);
  box(group,brass,0,high-.17,doorZ-.18,half*2,.048,.04);
  box(group,brass,0,doorHeight,doorZ,2*boundary+.10,.11,.17);
  const leaves=[];
  for(const side of [-1,1]){
    const hinge=new THREE.Group();group.add(hinge);hinge.position.set(side*boundary,0,doorZ);leaves.push(hinge);
    const inside=-side*boundary;
    box(hinge,glass,inside*.50,1.53,0,boundary-.09,2.99,.038);
    for(const x of [inside*.035,inside*.963])box(hinge,brass,x,1.55,0,.047,3.05,.065);
    for(const y of [.065,1.08,3.04])box(hinge,brass,inside*.50,y,0,boundary,.065,.070);
    box(hinge,brass,inside*.70,1.14,.105,.043,.46,.044);
    for(const y of [.96,1.32])box(hinge,brass,inside*.70,y,.066,.044,.035,.112);
  }
  const chandelier=mesh(group,new THREE.CylinderGeometry(.37,.30,.21,32),lamp,0,high-.36,doorZ-3.15);
  box(group,brass,0,high-.15,chandelier.position.z,.032,.35,.032);
  const amber=new THREE.PointLight(0xffcb84,11,7,2);amber.position.set(0,2.80,doorZ-2.10);group.add(amber);
  // The trim on each door can draw together while its hinge still swings.
  consolidateRigidPieces(group);
  group.traverse(node=>{if(node.geometry?.userData.disposeWithActor)geometries.push(node.geometry);});
  return {
    update(driver,guest){
      const person=guest||driver,z=person.root.position.z;
      const push=THREE.MathUtils.smoothstep(doorZ+1.14-z,0,1.48);
      const settle=THREE.MathUtils.smoothstep(doorZ-z,1.6,3.6);
      leaves[0].rotation.y=1.49*push*(1-.76*settle);
      leaves[1].rotation.y=-1.35*THREE.MathUtils.smoothstep(push,.08,1)*(1-.70*settle);
      const contact=THREE.MathUtils.smoothstep(push,.07,.28)*(1-THREE.MathUtils.smoothstep(push,.64,.98));
      if(contact){
        leaves[0].localToWorld(grip.set(.70*boundary,1.13,.10));
        person.bones.Bip01LHand.getWorldPosition(hand).lerp(grip,contact);
        person.reachFor("L",hand);
      }
    }
  };
}
const grip=new THREE.Vector3(),hand=new THREE.Vector3();
