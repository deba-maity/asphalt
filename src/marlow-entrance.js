import * as THREE from "three";
import {consolidateRigidPieces} from "./rendering.js";

// The facade has a real opening. A single floor runs under both swinging
// leaves into the lobby, so a following camera can cross the same threshold.
export function buildMarlow(group,facade,interior,{brassMap,pavingMap,tileMap,mesh,std,basic,geometries},porter){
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
  // Keep the camera's perspective on the pavers and lobby inlay as the
  // couple crosses the entrance. Each texture covers a patch measured in metres.
  function stoneFloor(map,x,z,w,d,level,span,tint,roughness,exterior){
    map.wrapS=map.wrapT=THREE.MirroredRepeatWrapping;map.repeat.set(w/span[0],d/span[1]);map.anisotropy=4;
    const geometry=new THREE.PlaneGeometry(w,d,32,22),position=geometry.attributes.position,colours=[];
    for(let i=0;i<position.count;i++){
      const px=x+position.getX(i),fromDoor=z-position.getY(i)-doorZ;
      let lamps=0;
      if(exterior)for(const sx of [-6.7,-2.6,2.6,6.7]){
        lamps+=1/(1+1.40*(px-sx)**2+.82*(fromDoor-.60)**2);
      }
      const canopy=exterior?.25*Math.exp(-Math.abs(fromDoor)*.77):0;
      colours.push(.83+.83*lamps+canopy,.81+.31*lamps+canopy*.52,.83+.075*lamps);
    }
    geometry.setAttribute("color",new THREE.Float32BufferAttribute(colours,3));
    const mat=std(tint,{map,roughness,metalness:exterior?.11:.08,vertexColors:true,
      bumpMap:map,bumpScale:exterior?.009:.0016,envMapIntensity:exterior?.76:.49});
    mesh(group,geometry,mat,x,level,z).rotation.x=-Math.PI/2;
  }
  stoneFloor(pavingMap,0,doorZ+7.4,width,14.8,-.007,[1.77,2.37],0xd7c9bd,.46,true);
  const brass=std(0xffe7c6,{map:brassMap,metalness:.65,roughness:.32});
  const trim=std(0x463125,{roughness:.49}),plaster=std(0x88745a,{roughness:.91});
  const glass=std(0xb0cac2,{transparent:true,opacity:.12,metalness:.38,roughness:.18,depthWrite:false,side:THREE.DoubleSide});
  const lamp=basic(0xffda93,{toneMapped:false}),floorMat=std(0x776351,{roughness:.42});
  const cube=new THREE.BoxGeometry(1,1,1);
  function box(parent,material,x,y,z,w,h,d){
    const b=mesh(parent,cube,material,x,y,z);b.scale.set(w,h,d);return b;
  }
  const back=-17.55,half=4.1,high=3.88,midZ=(back+doorZ)/2,depth=doorZ-back;
  box(group,floorMat,0,-.055,midZ,half*2,.10,depth);
  stoneFloor(tileMap,0,midZ,half*2,depth,.002,[1.87,1.95],0xd6cbbb,.48,false);
  box(group,brass,0,.003,doorZ,2*boundary,.008,.095);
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
    for(const sign of [-1,1]){
      if(sign<0)box(hinge,brass,inside*.70,1.14,-.105,.043,.46,.044);
      for(const y of [.96,1.32])box(hinge,brass,inside*.70,y,sign*.066,.044,.035,.112);
    }
  }
  // A ribbed opal pendant has a cool edge and a warmer centre visible from
  // below. The brass collar, suspension and cage share the door trim material.
  const fixtureZ=doorZ-3.15,fixtureY=high-.48;
  const profile=[[.015,-.21],[.11,-.198],[.21,-.156],[.28,-.109],[.32,-.052],[.34,.022],[.33,.066],[.25,.104],[.17,.139],[.075,.16]];
  const bowl=new THREE.LatheGeometry(profile.map(([r,y])=>new THREE.Vector2(r,y)),64);
  const points=bowl.attributes.position,colour=[];
  for(let i=0;i<points.count;i++){
    const x=points.getX(i),y=points.getY(i),z=points.getZ(i);
    const flute=.5+.5*Math.cos(Math.atan2(x,z)*16),scale=.975+.025*flute;
    points.setXYZ(i,x*scale,y,z*scale);
    colour.push(.84+.16*flute,.64+.25*flute,.40+.25*flute);
  }
  bowl.setAttribute("color",new THREE.Float32BufferAttribute(colour,3));bowl.computeVertexNormals();
  const opal=std(0xfff3dd,{vertexColors:true,emissive:0xffd6a2,emissiveIntensity:.32,roughness:.37,side:THREE.DoubleSide});
  mesh(group,bowl,opal,0,fixtureY,fixtureZ);
  for(const [r,y] of [[.334,.047],[.257,.102],[.11,-.197]]){
    mesh(group,new THREE.TorusGeometry(r,.008,6,48),brass,0,fixtureY+y,fixtureZ).rotation.x=Math.PI/2;
  }
  mesh(group,new THREE.CylinderGeometry(.096,.085,.034,24),brass,0,fixtureY+.162,fixtureZ);
  mesh(group,new THREE.CylinderGeometry(.16,.11,.034,24),brass,0,high-.020,fixtureZ);
  box(group,brass,0,fixtureY+.285,fixtureZ,.023,.29,.023);
  for(const x of [-half+.15,half-.15]){
    box(group,trim,x,high-.105,midZ,.28,.21,depth);
    box(group,brass,x,high-.207,midZ,.30,.009,depth);
  }
  for(const z of [doorZ-1.05,doorZ-5.15,doorZ-8.7]){
    box(group,trim,0,high-.044,z,half*2,.090,.21);
    box(group,brass,0,high-.091,z,half*2,.008,.025);
  }
  const amber=new THREE.PointLight(0xffcb84,11,7,2);amber.position.set(0,2.80,doorZ-2.10);group.add(amber);
  // The trim on each door can draw together while its hinge still swings.
  consolidateRigidPieces(group);
  group.traverse(node=>{if(node.geometry?.userData.disposeWithActor)geometries.push(node.geometry);});
  if(porter)group.add(porter.root);
  const handle=new THREE.Vector3(),mark=new THREE.Vector3(),elbow=new THREE.Vector3(),fingers=new THREE.Vector3();
  const widthwise=new THREE.Vector3(),along=new THREE.Vector3();
  const smooth=THREE.MathUtils.smoothstep,lerp=THREE.MathUtils.lerp;
  return {
    update(driver,guest,time){
      const distance=driver.root.position.z-doorZ;
      const approach=smooth(4.08-distance,0,1.07),grip=smooth(3.83-distance,0,1.04)*(1-smooth(-distance,1.48,2.17));
      const pull=smooth(2.70-distance,0,1.87),settle=smooth(-distance,1.79,3.37);
      // The far leaf is on its hold-open stop. The porter draws the near
      // leaf toward him, steps clear and lets the closer take it on release.
      leaves[0].rotation.y=1.17;
      leaves[1].rotation.y=-1.43*pull*(1-.81*settle);
      if(!porter)return;
      leaves[1].localToWorld(handle.set(-boundary*.70,1.13,-.108));
      const body=porter.root,back=1-smooth(-distance,1.25,2.61);
      body.position.set(lerp(1.54,handle.x+.35,approach*back)+.17*(1-back),0,
        lerp(doorZ-1.27,handle.z-.45,approach*back));
      const face=-.43-.52*Math.sin(Math.PI*approach)-.31*pull+.47*settle;
      body.rotation.y=face;
      const pace=.88*Math.sin(Math.PI*approach)+.81*Math.sin(Math.PI*pull)+.33*Math.sin(Math.PI*settle);
      const welcome=smooth(1.82-distance,0,.90)*(1-smooth(-distance,.52,1.83));
      porter.pose(time,.93*approach+1.07*pull+.57*settle,pace,{nod:.155*Math.sin(Math.PI*welcome)});
      widthwise.set(.07,.993,-.06);along.set(-.84,.02,.55);
      porter.turnPalm("R",widthwise,along,grip*.85);
      porter.bones.Bip01RFinger21.getWorldPosition(fingers).lerp(handle,grip);
      body.localToWorld(elbow.set(-.39,1.01,.18));
      porter.holdHand("R",fingers,elbow,.25);porter.grasp("R",grip*.71);
      guest.bones.Bip01LEye.getWorldPosition(mark);
      mark.lerp(handle,.83*Math.sin(Math.PI*approach));porter.attend(mark,.70,.86,.73);
      if(welcome>.002){
        body.localToWorld(mark.set(.36,1.14,.29));
        porter.bones.Bip01LHand.getWorldPosition(fingers).lerp(mark,welcome);
        porter.reachFor("L",fingers);porter.grasp("L",welcome*.13);
      }
      porter.speak(null,0,.23*welcome);
    }
  };
}
