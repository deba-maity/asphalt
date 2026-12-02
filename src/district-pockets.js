import * as THREE from "three";
import {mergeGeometries} from "three/addons/utils/BufferGeometryUtils.js";
import {districtSize} from "./data.js";
import {inLoadingBay} from "./freight.js";
import {districtShops, districtTexture, regionalPhoto} from "./district-images.js";

// Furnish one surveyed lot as one mesh. The prototypes share a material and
// the instances are culled in the same spatial cells as the rest of the city.
function coloredAssembly() {
  const parts=[];
  const shapes={
    box:new THREE.BoxGeometry(1,1,1), cylinder:new THREE.CylinderGeometry(.5,.5,1,12),
    fruit:new THREE.SphereGeometry(.5,8,6), canopy:new THREE.ConeGeometry(1,1,10,1,true,0,Math.PI/5), roof:new THREE.ConeGeometry(.72,1,4,1,false,Math.PI/4),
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
  const box=(color,x,y,z,w,h,d,rotation)=>part("box",color,[x,y,z],[w,h,d],rotation);
  function finish() {
    const merged=mergeGeometries(parts);
    for(const item of [...parts,...Object.values(shapes)]) item.dispose();
    return merged;
  }
  return {box,part,finish};
}

function parcelModel(district,variant) {
  const {box,part,finish}=coloredAssembly();
  const concrete=0xaaa396, steel=0x454e51, wood=0x96684b, cream=0xe8dcc1;
  if (district !== "neon" && variant > 0) {
    buildShop(district,variant,box,part);
  } else if(district==="neon") {
    const kiosk=[0x34595b,0x694644,0x334e58][variant];
    box(0x71726b,0,.10,0,9,.20,12);
    box(kiosk,1,1.46,1.2,3.9,2.7,4.6);
    for(const end of [-1,1]){
      const z=1.2+end*2.32;
      box(steel,2.92,1.45,z,.10,2.73,.10);
      box(wood,.86,.35,z,3.66,.15,.085);
      for(let rib=0;rib<4;rib++)box(0x434b47,2.49,1.46+rib*.10,z+end*.06,.58,.038,.10);
      box(steel,-.91,1.45,z,.10,2.73,.10);
    }
    box(0x353e3b,1,.21,1.2,4.04,.23,4.72);
    for(let seam=-4.8;seam<=5;seam+=1.6)box(0x646762,-2.9,.202,seam,3.2,.012,.025);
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
      box(0x473d35,-3,.74,z,1.45,.045,1.62);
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
    for(const z of [-4.8,-2.7,-.6,1.5]) box(0x85624a,-3.9,.72,z,.21,1.44,.21);
    for(const y of [.48,.99]) box(0xb48b64,-3.95,y,-1.65,.13,.13,6.5);
    for(const x of [.35,2.1]) for(const z of [-3.95,-2.25]) box(steel,x,1.04,z,.17,2.1,.17);
    box(wood,1.22,2.04,-3.1,2.5,.13,2.45);
    part("cylinder",0x9f9482,[1.22,2.97,-3.1],[2.22,1.78,2.22]);
    for(const y of [2.2,3.1,3.80]) part("cylinder",steel,[1.22,y,-3.1],[2.25,.07,2.25]);
  }
  return finish();
}

// A single vertex-coloured mesh per cart, including its wheels and wares.
export function marketCart(district) {
  const {box,part,finish}=coloredAssembly();
  const steel=0x364247, chrome=0xaeb5ae, paper=0xf5e6c5, timber=0xbd895c;
  const accent={neon:0xcc4233,coast:0x4eaaa0,dock:0x45728a,mesa:0xc07936}[district];
  const striped=district!=="dock";
  for(const x of [-.29,.29]) for(const z of [-.69,.69]){
    part("cylinder",steel,[x,.19,z],[.35,.06,.35],[0,0,Math.PI/2]);
    part("cylinder",chrome,[x+Math.sign(x)*.032,.19,z],[.14,.024,.14],[0,0,Math.PI/2]);
  }
  box(district==="mesa"?timber:accent,0,.59,0,.68,.62,1.62);
  box(steel,0,.29,0,.72,.06,1.66);
  box(paper,0,.93,0,.83,.08,1.82);
  if(district!=="coast")for(const z of [-.73,.73])box(chrome,.245,1.45,z,.032,1.05,.032);
  if(district==="coast"){
    part("cylinder",timber,[.19,1.61,0],[.047,1.3,.047]);
    for(let panel=0;panel<10;panel++){
      const angle=panel*Math.PI/5, tint=panel%2?accent:paper;
      part("canopy",tint,[.19,2.11,0],[.96,.43,.96],[0,angle,0]);
      const edge=angle+Math.PI/10;
      box(tint,.19+.91*Math.sin(edge),1.85,.91*Math.cos(edge),.592,.105,.029,[0,edge,0]);
    }
    part("fruit",timber,[.19,2.34,0],[.073,.09,.073]);
  } else if(striped) {
    // The shallow ridge, alternating canvas panels and hanging valance read at road speed.
    for(let i=0;i<8;i++)for(const sign of [-1,1]){
      const z=(i-3.5)*.254,color=i%2?accent:paper;
      box(color,sign*.28,2.03,z,.585,.038,.255,[0,0,-sign*.19]);
      box(color,sign*.55,1.92,z,.04,.13,.255);
    }
  } else {
    box(0x273f54,-.03,2.01,0,1.04,.075,1.96,[0,0,.09]);
    box(accent,-.54,1.91,0,.035,.16,1.96);
  }
  if(district==="neon"){
    for(const z of [-.51,.45]){
      part("cylinder",0xad3026,[-.42,1.77,z],[.21,.32,.21]);
      for(const h of [1.64,1.73,1.82,1.91]) part("cylinder",0xe17c47,[-.42,h,z],[.216,.018,.216]);
    }
    part("cylinder",chrome,[0,1.105,-.32],[.49,.27,.49]);
    part("cylinder",steel,[0,1.247,-.32],[.43,.022,.43]);
    for(let n=0;n<4;n++)part("cylinder",paper,[0,.99+n*.034,.43],[.30,.054,.30]);
  } else if(district==="coast"){
    box(chrome,0,1.04,-.14,.55,.13,1.03);
    for(const [i,color] of [0xbc8485,0xe2ba7b,0x92b493,0xf1d5a9].entries())
      box(color,(i%2-.5)*.23,1.112,Math.floor(i/2)*.37-.35,.20,.028,.29);
    for(const x of [-.15,.02,.18])part("cylinder",0xce9261,[x,1.09,.59],[.13,.23,.13]);
  } else if(district==="dock"){
    for(const z of [-.49,-.05]){
      part("cylinder",chrome,[0,1.23,z],[.29,.49,.29]);
      part("cylinder",steel,[0,1.50,z],[.29,.06,.29]);
      box(steel,-.16,1.10,z,.09,.06,.06);
    }
    for(let n=0;n<6;n++)part("cylinder",paper,[0,1.03+n*.023,.48],[.16,.12,.16]);
  } else {
    for(const x of [-.347,.347])for(const z of [-.74,-.49,-.24,.01,.26,.51,.76])
      box(0x815d42,x,.59,z,.012,.54,.017);
    for(const z of [-.48,.31]){
      box(timber,0,1.02,z,.53,.11,.62);
      for(const x of [-.25,.25])box(0x976243,x,1.12,z,.05,.13,.61);
      for(let i=0;i<6;i++)part("fruit",z<0?0xda8637:0x91a14d,[(i%2-.5)*.18,1.13,z+(Math.floor(i/2)-1)*.172],[.165,.16,.165]);
    }
  }
  return finish();
}

const liveryUrl=new URL("./landscape/market-panels.webp",import.meta.url).href;
export function dressMarketCarts(world,matrices) {
  const row=["neon","coast","dock","mesa"].indexOf(world.map.id);
  const panels=[], width=704, height=192;
  function print(w,h,x,z,angle,start,end){
    const panel=new THREE.PlaneGeometry(w,h);
    const uv=panel.attributes.uv;
    for(let i=0;i<uv.count;i++)
      uv.setXY(i,(start+1+uv.getX(i)*(end-start-2))/width,
        1-(row+(1+(1-uv.getY(i))*(height-2))/height)/4);
    panel.rotateY(angle).translate(x,.60,z);panels.push(panel);
  }
  print(1.42,.51,-.358,0,-Math.PI/2,0,512);
  for(const sign of [-1,1])print(.49,.47,0,sign*.814,sign>0?0:Math.PI,512,704);
  const map=districtTexture(liveryUrl,"#90765d");
  map.colorSpace=THREE.SRGBColorSpace;map.anisotropy=4;
  const geometry=world.trackGeometry(mergeGeometries(panels));
  for(const panel of panels)panel.dispose();
  world.installInstance("marketCartLivery",geometry,world.material({map,roughness:.76}),matrices);
}

// The broad elevation faces local -X, towards the street. The sides, canopy
// and fixtures have physical depth even when seen end-on from the racing line.
function buildShop(id, variant, box, part) {
  const coast=id==="coast", dock=id==="dock";
  const wall = coast ? 0xdad2b8 : dock ? 0x8b7161 : 0xb28766;
  const metal = dock ? 0x485b59 : 0x6b6253;
  const cap = coast ? 0xd4c8ac : 0x6b635e;
  box(0x8a8174,0,.11,0,8.8,.22,11.6);
  box(wall,.65,2.92,0,6.0,5.40,10.3);
  box(cap,.65,5.69,0,6.22,.18,10.58);
  for(const end of [-1,1]) {
    const z=end*5.18;
    box(metal,.9,.38,z,5.55,.31,.14);
    box(metal,3.40,2.86,z,.11,5.35,.16);
    if (dock) {
      for(let x=-1.9;x<3.5;x+=.56) box(0x766959,x,2.87,z,.045,5.20,.09);
    } else {
      for(const x of [-.7,1.6]) {
        box(0x615b50,x,3.8,z,.89,1.18,.08);
        box(0x96a9a5,x,3.86,z+end*.055,.68,.97,.07);
        box(cap,x,3.22,z+end*.12,1.12,.11,.25);
      }
    }
  }
  // Baked window recesses and signs stay legible below the physical awning.
  const y=variant===1 ? 3.30 : 3.52;
  const awning=coast ? (variant===1?0x668c92:0xd4c3a4) : dock ? 0x68635b : 0xa4684d;
  part("box",awning,[-2.86,y,0],[1.25,.12,10.40],[0,0,.11]);
  for(const z of [-4.74,4.74]) {
    box(metal,-3.32,y*.5,z,.105,y,.105);
    box(metal,-2.86,y-.12,z,1.12,.13,.12);
  }
  box(metal,1.35,5.96,1.4,1.25,.40,1.53);
  for(const z of [.94,1.22,1.5,1.78]) box(0x494640,1.35,6.17,z,1.03,.05,.10);
  if (coast) {
    for(const z of [-3,2.8]) {
      part("cylinder",0x986943,[-3.66,.53,z],[.60,.64,.60]);
      part("cylinder",0x564b3b,[-3.66,.86,z],[.52,.035,.52]);
    }
  } else if (!dock && variant===2) {
    for (const z of [-3.95,-2.95]) for(let n=0;n<3;n++)
      part("ring",0x393638,[-3.27,.34+n*.28,z],[.81,.81,.81],[Math.PI/2,0,0]);
  } else {
    for(const z of [-3.85,3.85]) {
      part("cylinder",dock?0xc3914c:0x8f5e48,[-3.72,.73,z],[.59,.99,.59]);
      for(const y of [.44,.95]) part("cylinder",metal,[-3.72,y,z],[.64,.055,.64]);
    }
  }
}

function kioskWindows(variant){
  const regions=[[.019,.392],[.565,.734],[.839,.929]];
  const panes=[];
  function pane(width,height,center,yaw,u0,u1,v0,v1){
    const geometry=new THREE.PlaneGeometry(width,height),uv=geometry.attributes.uv;
    for(let i=0;i<uv.count;i++)uv.setXY(i,u0+(u1-u0)*uv.getX(i),v0+(v1-v0)*uv.getY(i));
    geometry.rotateY(yaw).translate(...center);panes.push(geometry);
  }
  const [lo,hi]=regions[variant];
  pane(3.81,1.14,[-1.099,2.13,1.2],-Math.PI/2,lo,hi,.23,.81);
  for(const side of [-1,1]){
    pane(.89,2.36,[.18,1.39,1.2+side*2.356],side>0?0:Math.PI,.418,.545,.16,.80);
    pane(.84,1.06,[1.55,1.96,1.2+side*2.356],side>0?0:Math.PI,lo,hi,.27,.72);
  }
  const glass=mergeGeometries(panes);panes.forEach(p=>p.dispose());return glass;
}

function shopFront(variant) {
  const geometry=new THREE.PlaneGeometry(10.3,5.40);
  const uv=geometry.attributes.uv;
  const low=variant===1?.502:.002;
  for(let i=0;i<uv.count;i++) uv.setXY(i,.003+uv.getX(i)*.994,low+uv.getY(i)*.496);
  geometry.rotateY(-Math.PI/2);
  geometry.translate(-2.36,2.92,0);
  return geometry;
}

function addShopApproaches(world,lots) {
  const positions=[],colors=[],uv=[],indices=[],tint=new THREE.Color();
  const coast=world.map.id==="coast", desert=world.map.id==="mesa";
  for(const [x,z,degrees,variant,reach] of lots) {
    if(!reach || world.map.id==="dock" && inLoadingBay(x,z,9))continue;
    const yaw=degrees*Math.PI/180,c=Math.cos(yaw),s=Math.sin(yaw);
    function paving(start,end,left,right,color,height,flare=0) {
      const first=positions.length/3;
      tint.setHex(color);
      for(const [distance,along] of [[start,left],[start,right],[end,right+flare],[end,left-flare]]) {
        const px=x-distance*c+along*s,pz=z+distance*s+along*c;
        positions.push(px,-.35+height,pz);
        uv.push(px/districtSize+.5,.5-pz/districtSize);
        colors.push(Math.round(tint.r*255),Math.round(tint.g*255),Math.round(tint.b*255));
      }
      indices.push(first,first+2,first+1,first,first+3,first+2);
    }
    const floor=coast?0xc8c4af:desert?0xc5a080:0x858682;
    paving(3.83,8.6,-5.9,5.9,floor,.028);
    paving(8.4,reach,-2.45,2.45,floor,.029,1.12);
    if(desert) {
      for(const lane of [-1.12,1.12])paving(6.6,reach,lane-.19,lane+.19,0x90745f,.041,.12);
    } else if(coast) {
      // Joints and a small pedestrian crossing link the terrace to the entrance.
      for(const seam of [-4,-2,0,2,4])paving(3.85,8.55,seam,seam+.065,0x92938a,.041);
      for(let step=0;step<4;step++)paving(7.05,7.76,-2.2+step*1.2,-1.60+step*1.2,0xdce0ce,.044);
    } else {
      for(const side of [-1,1])paving(4.09,8.32,side*4.9,side*4.9+.18,0xe2bb58,.042);
      if(variant!==0)paving(7.75,7.93,-4.85,4.85,0xdaba6e,.043);
    }
  }
  if(!indices.length)return;
  const geo=world.trackGeometry(new THREE.BufferGeometry());
  geo.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  geo.setAttribute("color",new THREE.Uint8BufferAttribute(colors,3,true));
  geo.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));geo.setIndex(indices);geo.computeVertexNormals();
  const mat=world.material({map:world.groundMat.map,vertexColors:true,roughness:.96});
  const mesh=new THREE.Mesh(geo,mat);mesh.name="Shop approaches and forecourts";world.group.add(mesh);
}

function sandstoneOutcrops(world,matrices) {
  const pivot=new THREE.Object3D();
  for(const [index,x,z,rise] of [[0,-1,3.6,2.1],[1,2.4,3.1,3.2],[2,4.1,.7,1.7],[3,-1.7,-3.1,1.1]]){
    pivot.position.set(x,rise*.36,z);pivot.rotation.set(.11*index,.87*index,-.06*index);
    pivot.scale.set(rise*2.3,rise,rise*1.75);pivot.updateMatrix();
    world.installInstance("mesaOutcrop"+index,world.rockForms[index],world.rockFace,
      matrices.map(base=>new THREE.Matrix4().multiplyMatrices(base,pivot.matrix)));
  }
}

export function furnishRoadside(world, lots) {
  const id=world.map.id;
  const material=world.material({vertexColors:true,roughness:.83,metalness:.07});
  const pivot=new THREE.Object3D(), floor=id==="neon"?-.095:-.35;
  const planterShrubs=[];
  let photo;
  if(id==="neon"){
    const map=world.cityMats.storefront.map;
    photo=world.material({map,emissiveMap:map,emissive:0xc8b4a0,emissiveIntensity:.35,roughness:.58});
  }
  if (districtShops[id]) {
    addShopApproaches(world,lots);
    const map=districtTexture(regionalPhoto(districtShops[id],world.textureProfile),"#9c8a76");
    map.colorSpace=THREE.SRGBColorSpace;
    map.anisotropy=4;
    photo=world.material({map,roughness:.83});
  }
  for (let variant=0;variant<3;variant++){
    const instances=lots.filter(([x,z,,kind])=>kind===variant && (id!=="dock" || !inLoadingBay(x,z,9)));
    if (!instances.length) continue;
    const geometry=world.trackGeometry(parcelModel(id,variant));
    const matrices=instances.map(([x,z,degrees])=>{
      const yaw=degrees*Math.PI/180;
      pivot.position.set(x,floor,z);pivot.rotation.y=yaw;pivot.updateMatrix();
      const city=id==="neon",coastalPots=id==="coast" && variant>0;
      if(city || coastalPots){
        const out=city?3:3.66;
        for(const along of city?[-4.7,4.7]:[-3,2.8]){
          const px=x-out*Math.cos(yaw)+along*Math.sin(yaw),pz=z+out*Math.sin(yaw)+along*Math.cos(yaw);
          planterShrubs.push([px,pz,4,city?10:7.3,Math.abs(Math.round(x+z+along))%70,floor+(city?.76:.87)]);
        }
      }
      return pivot.matrix.clone();
    });
    world.installInstance("roadsideLots"+variant,geometry,material,matrices);
    if(id==="mesa" && variant===0)sandstoneOutcrops(world,matrices);
    if(id==="neon")world.installInstance("roadsideLotsGlass"+variant,world.trackGeometry(kioskWindows(variant)),photo,matrices);
    else if(photo && variant>0) world.installInstance("roadsideLotsFront"+variant,world.trackGeometry(shopFront(variant)),photo,matrices);
  }
  for (const object of world.group.children) {
    if (object.name.startsWith("instances:roadsideLots")) object.userData.planting=true;
  }
  return planterShrubs;
}
