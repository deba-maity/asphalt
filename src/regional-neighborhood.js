import * as THREE from "three";

const floor=-.35;
const makeBatch=()=>({position:[],color:[],uv:[],indices:[]});
const tint=new THREE.Color();
const pale=[0xc6bba0,0xd4cbb6,0xaabbae,0xceab85];
const metal=[0x696763,0x798583,0x956b56,0x777675];

function streetscape(tile,lot,port) {
  const [cx,cz,degrees,variant,width,depth,storeys]=lot;
  const angle=degrees*Math.PI/180, c=Math.cos(angle), s=Math.sin(angle);
  const front=-depth/2, back=depth/2, left=-width/2, right=width/2;
  const roof=port ? 6.6+storeys*1.6 : 2.8+storeys*3.05;
  const ivory=pale[variant], steel=metal[variant];
  function face(batch,points,color,uv=[0,0,1,1]) {
    const i=batch.position.length/3;
    for(const [x,y,z] of points)batch.position.push(cx+x*c+z*s,floor+y,cz-x*s+z*c);
    tint.setHex(color);
    const rgb=[tint.r,tint.g,tint.b].map(v=>Math.round(v*255));
    for(let j=0;j<points.length;j++)batch.color.push(...rgb);
    batch.uv.push(uv[0],uv[1],uv[2],uv[1],uv[2],uv[3]);
    batch.indices.push(i,i+1,i+2);
    if(points.length===4){batch.uv.push(uv[0],uv[3]);batch.indices.push(i,i+2,i+3);}
  }
  function shell(x0,x1,z0,z1,y0,y1,wall,cap,photo=false,crop=[0,0,1,1]) {
    const body=photo?tile.photo:tile.trim;
    face(body,[[x0,y0,z0],[x0,y0,z1],[x0,y1,z1],[x0,y1,z0]],wall,crop);
    face(body,[[x1,y0,z1],[x1,y0,z0],[x1,y1,z0],[x1,y1,z1]],wall,crop);
    face(body,[[x1,y0,z0],[x0,y0,z0],[x0,y1,z0],[x1,y1,z0]],wall,crop);
    face(body,[[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]],wall,crop);
    face(tile.trim,[[x0,y1,z0],[x0,y1,z1],[x1,y1,z1],[x1,y1,z0]],cap);
  }
  shell(front-2.1,back+.5,left-1.3,right+1.3,0,.19,0x68655e,port?0x9d998b:0xb9b4a3);
  if(port) {
    const panels=width>27?3:2;
    for(let j=0;j<panels;j++) {
      const a=left+j*width/panels,b=a+width/panels;
      shell(front,back,a,b,.19,roof,0xe3d8c9,steel,true);
      // Daylight enters the real vertical face of each sawtooth roof.
      const ridge=a+(b-a)*.73,h=roof+2.75;
      face(tile.trim,[[front,roof,a],[front,h,ridge],[back,h,ridge],[back,roof,a]],steel);
      face(tile.trim,[[front,h,ridge],[front,roof,b],[back,roof,b],[back,h,ridge]],0x56686c);
      face(tile.trim,[[front,roof,a],[front,roof,b],[front,h,ridge]],0x85765e);
      face(tile.trim,[[back,roof,b],[back,roof,a],[back,h,ridge]],0x776e59);
      shell(front-.21,front-.07,a+.08,a+.38,.2,roof+.12,0x50575b,steel);
    }
    shell(front-2.3,front-.10,left+.5,left+width*.53,3.45,3.67,0x505856,0x82827a);
    for (const z of [left+.7,left+width*.53-.15])
      shell(front-2.15,front-1.98,z,z+.19,.19,3.46,0x876c43,0x817d6e);
    for (const z of [left+2,right-2]) {
      shell(front-1.42,front-1.12,z,z+.40,.19,.95,0xc7a456,0xe4be64);
      shell(front-1.44,front-1.1,z-.02,z+.42,.50,.65,0x333a39,0x333a39);
    }
    if(variant%2===0) {
      shell(back-2,back-1.05,right-2.4,right-1.4,roof,roof+5.5,0x6f6863,0x3c4140);
      shell(back-2.07,back-.98,right-2.47,right-1.33,roof+4.75,roof+5.05,0xb99176,0xb99176);
    }
  } else {
    const edge=variant===2 ? .29*width : .50*width;
    shell(front,back,left,edge,.19,roof,0xf4eee3,0xaa9b84,true,[0,storeys===1?.18:0,1,1]);
    if(variant===2) shell(front+1.7,back,edge,right,.19,roof-2.50,0xc9d7d6,0x90938a,true);
    shell(front-.24,back+.24,left-.30,edge+.30,roof-.10,roof+.28,ivory,0xab9b85);
    shell(back-depth*.52,back-depth*.14,left+width*.22,left+width*.49,roof+.26,roof+2.15,ivory,0xa69781);
    // A terrace projects from the wall. Gaps between the rails reveal the windows.
    for(let j=1;j<=storeys;j++){
      const y=2.94*j, a=left+width*.08, b=edge-width*.08;
      shell(front-1.28,front+.05,a,b,y,y+.16,ivory,0xb9ab92);
      shell(front-1.26,front-1.18,a,b,y+.84,y+.93,0x6d7673,0x99a79e);
      for(let z=a;z<=b+.01;z+=Math.max(1,(b-a)/7))
        shell(front-1.24,front-1.16,z,z+.075,y+.15,y+.84,0x879189,0x879189);
    }
    const awning=[0x397c83,0x925746,0x779072,0x57768a][variant];
    shell(front-1.80,front+.06,left+1,edge-1,2.55,2.73,awning,awning);
    if(variant===1) shell(back-2.2,back-.55,right-2.4,right-1.8,roof+.2,roof+2.65,0xb7a08c,0xa7856f);
  }
}

function addOutcrops(world,lots) {
  const transforms=world.rockForms.map(()=>[]);
  const dummy=new THREE.Object3D();
  for(const [x,z,degrees,variant,w,d,level] of lots){
    const angle=degrees*Math.PI/180,c=Math.cos(angle),s=Math.sin(angle);
    const height=4.7+level*(variant===2?4.8:3.45);
    function rock(lx,lz,sx,sy,sz,turn,shape){
      dummy.position.set(x+lx*c+lz*s,floor+sy*.44,z-lx*s+lz*c);
      dummy.rotation.set(0,angle+turn,0);
      dummy.scale.set(sx,sy,sz);dummy.updateMatrix();
      transforms[shape%transforms.length].push(dummy.matrix.clone());
    }
    // The tall spine and its eroded foot share a bedding direction. Rubble
    // stays within the reserved outcrop footprint along both roads and cuts.
    rock(0,-w*.09,d*.88,height,w*.63,.07,variant);
    rock(d*.03,w*.27,d*.69,height*(.47+.09*variant),w*.41,-.20,variant+1);
    rock(-d*.21,-w*.21,d*.37,height*.29,w*.42,.35,variant+2);
    for(let i=0;i<4;i++){
      const rockSize=1.25+((i*13+variant*11)%8)*.41;
      rock(-d*.39,-w*.37+w*.22*i,rockSize,rockSize*(.48+.09*i),rockSize*1.21,i*.73,variant+i);
    }
  }
  for(const [index,matrices] of transforms.entries())
    world.installInstance("regionalOutcrop"+index,world.rockForms[index],world.rockFace,matrices);
}

export function addRegionalBlocks(world,lots) {
  if (!lots?.length) return;
  if(world.map.id==="mesa") { addOutcrops(world,lots); return; }
  const tiles=new Map(), port=world.map.id==="dock";
  for(const lot of lots){
    const key=Math.floor(lot[0]/145)+"/"+Math.floor(lot[1]/145);
    if(!tiles.has(key))tiles.set(key,{photo:makeBatch(),trim:makeBatch()});
    streetscape(tiles.get(key),lot,port);
  }
  const photo=world.material({map:world.regionalFacade.map,vertexColors:true,roughness:.87});
  const trim=world.material({vertexColors:true,roughness:.84});
  for(const tile of tiles.values()) for(const [batch,material] of [[tile.photo,photo],[tile.trim,trim]]) {
    const geometry=world.trackGeometry(new THREE.BufferGeometry());
    geometry.setAttribute("position",new THREE.Float32BufferAttribute(batch.position,3));
    geometry.setAttribute("uv",new THREE.Float32BufferAttribute(batch.uv,2));
    geometry.setAttribute("color",new THREE.Uint8BufferAttribute(batch.color,3,true));
    geometry.setIndex(batch.indices);geometry.computeVertexNormals();geometry.computeBoundingSphere();
    const mesh=new THREE.Mesh(geometry,material);
    mesh.name=port?"Freight works":"Coastal neighborhood";mesh.userData.planting=true;
    world.group.add(mesh);
  }
}
