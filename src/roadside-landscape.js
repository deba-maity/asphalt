import * as THREE from "three";
import {inLoadingBay} from "./freight.js";
import { districtTexture, surfaces, foliageAtlas, landCover, regionalPhoto } from "./district-images.js";

// Width / height and the position of the trunk at ground level in each photograph.
const silhouettes = [[.984,.482],[.838,.351],[.305,.509],[.947,.476],[1.401,.479],[1.065,.393]];
const groundColors = {coast:"#b8aa90",dock:"#797b77",mesa:"#ba7958",gravel:"#9b9384"};

export function districtGround(id) {
  const texture = districtTexture(surfaces[id], groundColors[id]);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = texture.wrapT = THREE.MirroredRepeatWrapping;
  texture.anisotropy = 2;
  return texture;
}

// One ground draw blends the close-up surface with a district-scale survey.
export function groundCover(world, material, repeats) {
  const [pattern, tile] = landCover[world.map.id];
  const mask=districtTexture(pattern,"#000000");
  const detail=districtTexture(regionalPhoto(tile,world.textureProfile),groundColors[world.map.id]);
  detail.colorSpace=THREE.SRGBColorSpace;
  detail.wrapS=detail.wrapT=THREE.MirroredRepeatWrapping;
  detail.anisotropy=4;
  world.textures.push(mask,detail);
  material.onBeforeCompile = shader => {
    shader.uniforms.groundCoverMask={value:mask};
    shader.uniforms.groundCoverTile={value:detail};
    shader.uniforms.groundRepeats={value:repeats};
    shader.fragmentShader = "uniform sampler2D groundCoverMask, groundCoverTile; uniform float groundRepeats;\n"+shader.fragmentShader;
    shader.fragmentShader = shader.fragmentShader.replace("#include <map_fragment>", `
      vec3 baseSoil = texture2D(map, vMapUv).rgb;
      float cover = texture2D(groundCoverMask, vMapUv / groundRepeats).r;
      vec2 soilUV = vec2(vMapUv.x*.94 + vMapUv.y*.34, vMapUv.y*.94 - vMapUv.x*.34) * 2.24;
      vec3 gravelOrGrass = texture2D(groundCoverTile, soilUV).rgb;
      diffuseColor.rgb *= mix(baseSoil, gravelOrGrass, smoothstep(.04, .96, cover));
    `);
  };
}

function makeFoliageMaterial(world) {
  const atlas = districtTexture(foliageAtlas(world.textureProfile), null);
  atlas.colorSpace = THREE.SRGBColorSpace;
  const material = world.basic({map:atlas, vertexColors:true, alphaTest:.31, side:THREE.DoubleSide, color:0xffffff});
  const wind = {value:0};
  material.onBeforeCompile = shader => {
    shader.uniforms.uFoliageWind = wind;
    shader.vertexShader = "attribute vec2 plantOffset; uniform float uFoliageWind;\n" + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace("#include <begin_vertex>", `
      vec3 transformed = position;
      vec2 viewDir = cameraPosition.xz - position.xz;
      vec2 right = vec2(viewDir.y, -viewDir.x) / max(length(viewDir), 0.001);
      transformed.xz += right * plantOffset.x;
      transformed.y += plantOffset.y;
      float breeze = sin(uFoliageWind + position.x * 0.13 + position.z * 0.07);
      transformed.x += breeze * plantOffset.y * 0.009;
    `);
  };
  world.foliageWind = wind;
  return material;
}

function rootShadows(world, plots, ground) {
  const canvas=document.createElement("canvas");canvas.width=canvas.height=64;
  const ctx=canvas.getContext("2d"), shade=ctx.createRadialGradient(32,32,0,32,32,31);
  shade.addColorStop(0,"rgba(255,255,255,.93)");shade.addColorStop(.46,"rgba(255,255,255,.65)");shade.addColorStop(1,"rgba(255,255,255,0)");
  ctx.fillStyle=shade;ctx.fillRect(0,0,64,64);
  const material=world.basic({map:new THREE.CanvasTexture(canvas),color:0x2b3030,opacity:world.map.id==="neon"?.38:.43,transparent:true,depthWrite:false});
  const positions=[],uv=[],indices=[];
  for(const [x,z,kind,size,,elevation] of plots){
    const y=elevation===undefined?ground:elevation+.013;
    const height=size*.1, width=height*silhouettes[kind][0];
    const radius=Math.max(.65,width*.54), drift=height*(kind<4?.25:.08);
    const cx=x+drift, cz=z-drift*.48, i=positions.length/3;
    positions.push(cx-radius-drift,y,cz-radius,cx-radius-drift,y,cz+radius,cx+radius+drift,y,cz+radius,cx+radius+drift,y,cz-radius);
    uv.push(0,0,0,1,1,1,1,0);indices.push(i,i+1,i+2,i,i+2,i+3);
  }
  const geo=world.trackGeometry(new THREE.BufferGeometry());
  geo.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));geo.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));geo.setIndex(indices);
  const shadeMesh=new THREE.Mesh(geo,material);shadeMesh.name="Roadside root shadows";shadeMesh.userData.planting=true;world.group.add(shadeMesh);
}

export function plantDistrict(world, planned) {
  const plots=world.map.id==="dock"?planned.filter(([x,z])=>!inLoadingBay(x,z,3)):planned;
  const material=makeFoliageMaterial(world);
  const ground=world.map.id==="neon"?-.095:-.35;
  const tiles=new Map(), margin=4/384;
  for (const [x,z,kind,size,variation,y=ground] of plots) {
    const key=Math.floor(x/152)+","+Math.floor(z/152);
    if (!tiles.has(key)) tiles.set(key,{pos:[],offsets:[],uv:[],colors:[],indices:[],bounds:new THREE.Box3()});
    const tile=tiles.get(key), index=tile.pos.length/3;
    const h=size*.1, [aspect,foot]=silhouettes[kind], w=h*aspect, flip=variation%2===0;
    const pivot=flip?1-foot:foot, left=-w*pivot, right=w*(1-pivot);
    const col=kind%3, row=Math.floor(kind/3), u0=(col+margin)/3,u1=(col+1-margin)/3,v0=1-(row+1-margin)/2,v1=1-(row+margin)/2;
    const value=(world.map.id==="neon"?.28:.73)*(1+variation/800);
    for (let i=0;i<4;i++) {
      tile.pos.push(x,y,z);
      const light=Math.round(255*value*(i<2?.80:1));
      tile.colors.push(light,light,light);
    }
    tile.offsets.push(left,0,right,0,right,h,left,h);
    tile.uv.push(flip?u1:u0,v0,flip?u0:u1,v0,flip?u0:u1,v1,flip?u1:u0,v1);
    tile.indices.push(index,index+1,index+2,index,index+2,index+3);
    const r=Math.max(-left,right)+h*.01;
    tile.bounds.expandByPoint(new THREE.Vector3(x-r,y,z-r));tile.bounds.expandByPoint(new THREE.Vector3(x+r,y+h,z+r));
  }
  for (const [key,tile] of tiles) {
    const geo=world.trackGeometry(new THREE.BufferGeometry());
    geo.setAttribute("position",new THREE.Float32BufferAttribute(tile.pos,3));geo.setAttribute("plantOffset",new THREE.Float32BufferAttribute(tile.offsets,2));
    geo.setAttribute("uv",new THREE.Float32BufferAttribute(tile.uv,2));geo.setAttribute("color",new THREE.Uint8BufferAttribute(tile.colors,3,true));
    geo.setIndex(tile.indices);geo.boundingBox=tile.bounds;geo.boundingSphere=tile.bounds.getBoundingSphere(new THREE.Sphere());
    const mesh=new THREE.Mesh(geo,material);mesh.name="Roadside planting "+key;mesh.userData.planting=true;
    world.group.add(mesh);
  }
  rootShadows(world,plots,ground+.023);
}
