import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";

const up=new THREE.Vector3(0,1,0);
const towerBars=new Map();

// Metre-spaced UVs follow the perimeter of each tower. Setbacks, window bands
// and crowns share a few local meshes and use the same baked city lighting.
const profiles=[
  [[1,.72,1,0,0],[.78,.21,.82,.03,-.02],[.58,.07,.65,.05,0]],
  [[1,.26,1,0,0],[.68,.64,.75,-.10,.06],[.49,.10,.54,-.10,.04]],
  [[1,.57,1,0,0],[.83,.27,.78,0,.04],[.57,.16,.57,0,.03]],
];
const skylineGeometry=profiles.map(profile=>{
  const tiers=[];let floor=0;
  for(const [w,h,d,x,z] of profile){
    const g=new THREE.BoxGeometry(w,h,d).translate(x,floor+h/2,z);floor+=h;
    const p=g.getAttribute("position"),n=g.getAttribute("normal"),uv=g.getAttribute("uv");
    for(let k=0;k<p.count;k++){
      const u=Math.abs(n.getX(k))>.5?p.getZ(k)*n.getX(k):-p.getX(k)*n.getZ(k);
      uv.setX(k,u+.5);
    }
    tiers.push(g);
  }
  const geo=mergeGeometries(tiers);tiers.forEach(g=>g.dispose());
  geo.userData.sharedScenery=true;return geo;
});
export function midtownRoof(index){return skylineGeometry[index%skylineGeometry.length];}

function towerKit(world,landmark) {
  const batches=new Map();
  const mid=new THREE.Vector3(),end=new THREE.Vector3(),direction=new THREE.Vector3();
  const rotation=new THREE.Quaternion(),scale=new THREE.Vector3(),place=new THREE.Matrix4();
  function add(material,geometry) {
    if(!batches.has(material)) batches.set(material,[]);
    batches.get(material).push(geometry);
  }
  function drum(material,profile,aspect=1,bays=24,period=[21.6,20.1]){
    const wall=new THREE.LatheGeometry(profile.map(([y,r])=>new THREE.Vector2(r,y)),bays);
    wall.scale(1,1,aspect);
    const uv=wall.getAttribute("uv"),pos=wall.getAttribute("position");
    const r=Math.max(...profile.map(k=>k[1]));
    const turns=Math.max(1,Math.round(2*Math.PI*r*(1+aspect)*.5/period[0]));
    for(let i=0;i<uv.count;i++) uv.setXY(i,uv.getX(i)*turns,pos.getY(i)/period[1]);
    add(material,wall);
  }
  function bar(material,a,b,radius,sides=7) {
    if(!towerBars.has(sides))towerBars.set(sides,new THREE.CylinderGeometry(1,1,1,sides));
    mid.fromArray(a);end.fromArray(b);direction.subVectors(end,mid);
    scale.set(radius,direction.length(),radius);
    rotation.setFromUnitVectors(up,direction.normalize());
    place.compose(mid.lerp(end,.5),rotation,scale);
    const tube=new THREE.BufferGeometry().copy(towerBars.get(sides)).applyMatrix4(place);
    add(material,tube);
  }
  function slab(material,x,y,z,width,height,depth) {
    add(material,new THREE.BoxGeometry(width,height,depth).translate(x,y,z));
  }
  function finish(){
    for(const [material,parts] of batches) {
      const geometry=parts.length===1?parts[0]:mergeGeometries(parts);
      if(parts.length>1) for(const piece of parts) piece.dispose();
      const block=new THREE.Mesh(geometry,material);
      block.name=landmark.name;block.userData.worldOwned=true;
      block.position.set(landmark.point.x,0,landmark.point.z);block.scale.setScalar(landmark.scale||1);
      world.group.add(block);
    }
  }
  return {drum,bar,slab,finish};
}

export function meridianSpire(world,site){
  const kit=towerKit(world,site),m=world.cityMats;
  // An occupied stone podium steps into a faceted glass shaft and a crown
  // with visible structural ribs. The beacon is the final point at 107 m.
  kit.drum(m.towerStone,[[0,13.4],[4.6,13.4],[5.0,12.5],[7.2,12.5]],.88,20,[23.2,19.2]);
  kit.drum(m.trim,[[4.35,13.6],[4.76,13.6],[4.85,12.4],[7.2,12.4],[7.35,9.8]],.88,20);
  kit.drum(m.towerGlass,[[7.2,9.8],[42,9.3],[43,8.5],[64.0,8.1],[65.1,6.8],[77,6.4]],.84,20);
  kit.drum(m.trim,[[41.8,9.42],[42.5,9.30],[42.9,8.52]],.84,20);
  kit.drum(m.trim,[[63.65,8.22],[64.3,8.18],[65.0,6.8]],.84,20);
  kit.drum(m.towerGlass,[[77.0,6.4],[79.5,5.45],[85.0,4.1],[91.3,1.6]],.84,20);
  for(let i=0;i<10;i++) {
    const angle=i*Math.PI/5,c=Math.cos(angle),s=Math.sin(angle)*.84;
    kit.bar(m.trim,[c*6.5,76.8,s*6.5],[c*1.48,92.0,s*1.48],.13);
    if(i%2===0) kit.bar(m.warm,[c*6.48,77.2,s*6.48],[c*3.98,85.25,s*3.98],.063,5);
  }
  kit.bar(m.trim,[0,88.5,0],[0,102,0],.25);
  kit.bar(m.trim,[0,101.5,0],[0,107.0,0],.09);
  kit.slab(world.basic({color:0xe28259}),0,106.8,0,.31,.30,.31);
  kit.finish();
}

export function arcTower(world,site){
  const kit=towerKit(world,site),m=world.cityMats;
  kit.drum(m.towerStone,[[0,15.4],[4.6,15.4],[5.2,13.9]],.74,24,[23.2,19.2]);
  kit.drum(m.towerGlass,[[5.1,13.9],[12,13.7],[50,11.6],[57,10.8],[59,9.7]],.74,24);
  kit.drum(m.trim,[[5,14.1],[5.52,14.1],[5.58,13.65]],.74);
  kit.drum(m.trim,[[49.8,11.73],[50.24,11.73],[50.35,11.40]],.74);
  kit.drum(m.roof,[[58.7,10],[59.3,10],[59.3,.01]],.74);
  // The paired steel arches are structural members above an occupied crown.
  kit.drum(m.towerGlass,[[59.1,7.7],[65.1,6.7],[65.7,5.3]],.62,20);
  for(const z of [-2.5,2.5]) {
    let previous;
    for(let i=0;i<=16;i++){
      const angle=Math.PI*i/16;
      const node=[10.5*Math.cos(angle),56.5+18.3*Math.sin(angle),z];
      if(previous) kit.bar(m.trim,previous,node,.22);
      if(previous && z<0 && i>2 && i<15) kit.bar(m.cold,
        [previous[0],previous[1]+.12,previous[2]-.16],[node[0],node[1]+.12,node[2]-.16],.055,5);
      if(i%4===0 && z>0) kit.bar(m.trim,[node[0],node[1],-2.5],node,.14);
      previous=node;
    }
  }
  kit.finish();
}
