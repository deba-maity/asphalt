import * as THREE from "three";
import {consolidateVehicle} from "./rendering.js";

export const pubWall=new URL("./cinematic/mercer-public-house.webp",import.meta.url).href;
export const pubObstacles=[[1.32,7.10,-6.95,-5.81],[2.5,3.36,-5.47,-4.67],[5.40,6.26,-5.47,-4.67],[-1.35,.88,-6.40,-5.14]];

export function dressPub(party,wall,{mesh,std,basic,textures,geometries}){
  const set=new THREE.Group();party.add(set);
  const oak=std(0x65432e,{roughness:.54}),green=std(0x244438,{roughness:.52}),brass=std(0xc69d63,{metalness:.69,roughness:.30});
  const cloth=std(0x823f32,{roughness:.79}),pewter=std(0x697775,{metalness:.66,roughness:.30});
  const glow=basic(0xffdaa1,{toneMapped:false}),cube=new THREE.BoxGeometry(1,1,1);
  const box=(m,x,y,z,w,h,d)=>{const p=mesh(set,cube,m,x,y,z);p.scale.set(w,h,d);return p;};
  const cylinder=(m,x,y,z,r,R,h)=>mesh(set,new THREE.CylinderGeometry(r,R,h,18),m,x,y,z);
  mesh(set,new THREE.PlaneGeometry(7.56,4.25),basic(0xffffff,{map:wall,toneMapped:false}),4.05,2.12,-8.00);
  box(oak,4.05,.009,-5.70,7.50,.023,4.45);
  for(let i=0;i<13;i++)box(green,.43+i*.583,.028,-5.69,.012,.012,4.43);
  box(green,4.20,.50,-6.46,5.84,.98,.97);
  for(let i=0;i<7;i++){
    const x=1.76+i*.815;
    box(oak,x,.49,-5.962,.744,.77,.026);box(green,x,.49,-5.94,.675,.694,.026);
  }
  box(oak,4.20,1.052,-6.44,5.96,.095,1.13);box(brass,4.20,1.074,-5.868,5.97,.021,.017);
  box(brass,4.2,.177,-5.80,5.62,.035,.035);
  for(const x of [1.52,3.33,5.08,6.89])box(brass,x,.17,-5.91,.025,.024,.24);
  for(const x of [2.93,5.83]){
    cylinder(pewter,x,.075,-5.07,.24,.27,.09);cylinder(brass,x,.45,-5.07,.04,.055,.72);
    cylinder(cloth,x,.84,-5.07,.247,.23,.09);
    mesh(set,new THREE.TorusGeometry(.152,.010,7,28),brass,x,.35,-5.07).rotation.x=Math.PI/2;
  }
  for(const x of [4.10,4.37,4.65]){
    cylinder(brass,x,1.29,-6.29,.022,.025,.37);box(pewter,x,1.46,-6.18,.046,.05,.20);cylinder(green,x,1.53,-6.15,.026,.016,.15);
  }
  const coaster=std(0xccb28a),glass=std(0xcdb17b,{roughness:.21,metalness:.27});
  for(const [x,z] of [[2.08,-6.02],[3.12,-6.17],[5.72,-5.99],[6.26,-6.12]]){
    cylinder(coaster,x,1.103,z,.061,.061,.006);cylinder(glass,x,1.177,z,.038,.027,.14);
  }
  box(green,4.03,3.40,-5.62,7.70,.14,4.84);
  box(oak,4.03,3.26,-3.22,7.75,.24,.20);
  for(const x of [.36,7.72])box(oak,x,1.62,-3.26,.15,3.24,.16);
  const enamel=std(0x25443e,{metalness:.26,roughness:.37});
  for(const x of [1.48,4.12,6.69]){
    cylinder(oak,x,3.04,-5.92,.014,.014,.58);
    cylinder(enamel,x,2.70,-5.92,.053,.243,.16);cylinder(glow,x,2.614,-5.92,.218,.218,.009);
  }
  const sign=document.createElement("canvas");sign.width=768;sign.height=128;
  const g=sign.getContext("2d");g.fillStyle="#192f2a";g.fillRect(0,0,768,128);g.strokeStyle="#b69a6c";g.lineWidth=3;g.strokeRect(5,5,758,118);
  g.font="52px Georgia";g.fillStyle="#eed4a3";g.textAlign="center";g.fillText("MERCER PUBLIC HOUSE",384,83);
  const map=new THREE.CanvasTexture(sign);map.colorSpace=THREE.SRGBColorSpace;textures.push(map);
  mesh(set,new THREE.PlaneGeometry(3.08,.51),basic(0xffffff,{map}),4.03,3.35,-3.101);
  const lamp=new THREE.PointLight(0xffc083,8.4,7,2);lamp.position.set(4.06,2.65,-5.05);set.add(lamp);
  consolidateVehicle(set);set.traverse(n=>{if(n.geometry?.userData.disposeWithActor)geometries.push(n.geometry);});
}
