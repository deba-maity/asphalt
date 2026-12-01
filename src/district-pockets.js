import * as THREE from "three";
import {mergeGeometries} from "three/addons/utils/BufferGeometryUtils.js";
import {inLoadingBay} from "./freight.js";
import plots from "./landscape/parcels.json";

// Furnish one surveyed lot as one mesh. The prototypes share a material and
// the instances are culled in the same spatial cells as the rest of the city.
function parcelModel(district, variant) {
  const parts=[];
  const shapes={
    box:new THREE.BoxGeometry(1,1,1), cylinder:new THREE.CylinderGeometry(.5,.5,1,12),
    rock:new THREE.DodecahedronGeometry(.5), roof:new THREE.ConeGeometry(.72,1,4,1,false,Math.PI/4),
    ring:new THREE.TorusGeometry(.5,.10,5,16),
  };
  const transform=new THREE.Object3D(), tint=new THREE.Color();
  function part(shape,color,at,size,rotation=[0,0,0]) {
    const source=shapes[shape], geometry=source.index?source.toNonIndexed():source.clone();
    geometry.deleteAttribute("uv");
    transform.position.fromArray(at);transform.scale.fromArray(size);transform.rotation.set(...rotation);transform.updateMatrix();
    geometry.applyMatrix4(transform.matrix);
    tint.set(color);
    const colors=new Float32Array(geometry.attributes.position.count*3);
    for(let i=0;i<colors.length;i+=3) tint.toArray(colors,i);
    geometry.setAttribute("color",new THREE.BufferAttribute(colors,3));
    parts.push(geometry);
  }
  const box=(color,x,y,z,w,h,d)=>part("box",color,[x,y,z],[w,h,d]);
  const concrete=0xaaa396, steel=0x454e51, wood=0x96684b, cream=0xe8dcc1;
  if(district==="neon") {
    const kiosk=[0x34595b,0x694644,0x334e58][variant];
    box(0x71726b,0,.10,0,9,.20,12);
    box(kiosk,1,1.46,1.2,3.9,2.7,4.6);
    box(0x383d3d,1,2.98,1.2,5.1,.26,5.4);
    box(cream,-1.04,2.13,1.2,.10,1.14,3.8);
    for(const z of [-.45,.55,1.55,2.85]) box(steel,-1.11,2.13,z,.11,1.14,.06);
    box(wood,-1.28,1.51,1.2,.65,.12,4);
    box(0xffab69,-1.48,2.77,1.2,.15,.16,5);
    for(const z of [-3.3,-1.9]) {
      box(steel,-1.2,.38,z,.55,.66,.14);box(steel,1.2,.38,z,.55,.66,.14);
    }
    for(const z of [-3.48,-3.19,-2.90]) box(wood,0,.76,z,3,.13,.24);
    for(const z of [-3.46,-3.15]) box(wood,0,1.15,z,3,.17,.12);
    for(const z of [-4.7,4.7]){
      box(concrete,-3,.38,z,1.6,.7,1.8);
      part("rock",0x395643,[-3,.94,z],[1.75,1.05,1.8]);
    }
  } else if(district==="coast") {
    box(wood,0,.3,0,7,.6,11.6);
    for(let z=-5.6;z<5.7;z+=.42) box(0xc3986c,-2.55,.63,z,1.55,.08,.38);
    const paint=[0x548e98,0xc5795e,0x759b88];
    for(const [i,z] of [-3.35,.05,3.45].entries()) {
      const color=paint[(variant+i)%3];
      box(color,.50,1.78,z,3.35,2.32,2.88);
      part("roof",cream,[.5,3.41,z],[3.78,.95,3.28]);
      box(0x3c585b,-1.19,1.62,z,.08,1.92,.92);
      for(const side of [-1,1]) box(cream,-1.27,1.69,z+side*.53,.1,2.05,.12);
      box(cream,-1.27,2.73,z,.10,.13,1.2);
      box(0x3d575c,.48,1.99,z-1.46,1.32,.72,.06);
      for(const side of [-1,1]) box(cream,.48,1.99+side*.41,z-1.49,1.54,.12,.10);
    }
    part("cylinder",cream,[-2.9,1.7,4.4],[.15,2.4,.15]);
    part("ring",0xd65d3e,[-2.96,1.96,4.4],[.9,.9,.9],[0,Math.PI/2,0]);
  } else if(district==="dock") {
    box(0x787a73,0,.09,0,12,.18,16);
    const paint=[0x9a5541,0x4b7280,0xa39863];
    for(const [i,x,y,z] of [[0,2.7,1.35,-2.4],[1,2.7,3.93,-2.25],[2,-.14,1.35,-2.4]]) {
      const color=paint[(i+variant)%3];
      box(color,x,y,z,2.53,2.55,8.5);
      for(const side of [-1,1]) {
        for(let rib=-3.95;rib<4.1;rib+=.43) box(color,x+1.29*side,y,z+rib,.09,2.28,.10);
        for(const end of [-1,1]) box(steel,x+1.24*side,y,z+end*4.25,.14,2.56,.13);
      }
      for(const offset of [-.80,-.25,.25,.80]) box(0xb1aba0,x+offset,y,z+4.27,.047,2.39,.08);
      for(const side of [-1,1]) box(steel,x,y+1.22*side,z+4.27,2.53,.10,.11);
    }
    for(const [i,x] of [-2.8,.05,3.0].entries()) {
      const y=1.26, z=4.35+(i%2)*.7, horizontal=[Math.PI/2,0,0];
      part("cylinder",steel,[x,y,z],[1.6,1.58,1.6],horizontal);
      for(const offset of [-.82,.82]) {
        part("cylinder",wood,[x,y,z+offset],[2.12,.16,2.12],horizontal);
        part("cylinder",0x534a3e,[x,y,z+offset*1.11],[.38,.09,.38],horizontal);
      }
      box(wood,x,.22,z,2.1,.22,2.16);
    }
  } else {
    const rock=[0xac775d,0xbd8b66,0x9c715c,0xb98261];
    for(const [i,x,z,rise] of [[0,-1,3.6,2.1],[1,2.4,3.1,3.2],[2,4.1,.7,1.7],[3,-1.7,-3.1,1.1]]) {
      part("rock",rock[(variant+i)%4],[x,rise*.27,z],[rise*2.3,rise,rise*1.75],[.12*i,.9*i,-.08*i]);
    }
    for(const z of [-4.8,-2.7,-.6,1.5]) box(0x85624a,-3.9,.72,z,.21,1.44,.21);
    for(const y of [.48,.99]) box(0xb48b64,-3.95,y,-1.65,.13,.13,6.5);
    for(const x of [.35,2.1]) for(const z of [-3.95,-2.25]) box(steel,x,1.04,z,.17,2.1,.17);
    box(wood,1.22,2.04,-3.1,2.5,.13,2.45);
    part("cylinder",0x9f9482,[1.22,2.97,-3.1],[2.22,1.78,2.22]);
    for(const y of [2.2,3.1,3.80]) part("cylinder",steel,[1.22,y,-3.1],[2.25,.07,2.25]);
  }
  const merged=mergeGeometries(parts);
  parts.forEach(g=>g.dispose());Object.values(shapes).forEach(g=>g.dispose());
  return merged;
}

export function furnishRoadside(world) {
  const id=world.map.id, lots=plots[id][world.lowPower?"compact":"full"];
  const material=world.material({vertexColors:true,roughness:.83,metalness:.07});
  const pivot=new THREE.Object3D(), floor=id==="neon"?-.095:-.35;
  for (let variant=0;variant<3;variant++){
    const instances=lots.filter(([x,z,,kind])=>kind===variant && (id!=="dock" || !inLoadingBay(x,z,9)));
    if (!instances.length) continue;
    const geometry=world.trackGeometry(parcelModel(id,variant));
    const matrices=instances.map(([x,z,degrees])=>{
      pivot.position.set(x,floor,z);pivot.rotation.y=degrees*Math.PI/180;pivot.updateMatrix();
      return pivot.matrix.clone();
    });
    world.installInstance("roadsideLots"+variant,geometry,material,matrices);
  }
  for (const object of world.group.children) {
    if (object.name.startsWith("instances:roadsideLots")) object.userData.planting=true;
  }
}
