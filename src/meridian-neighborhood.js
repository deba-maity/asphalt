import * as THREE from "three";
import plans from "./models/neighborhood.json";

const textureURL=new URL("./architecture/neighborhood.webp",import.meta.url).href;
const cityTiles=new Map();

// Four photographed elevations share a sheet with the tar and stone details.
// Inset UVs keep adjacent buildings out of the edges of the lower mip levels.
function rectangle(tile) {
  if(tile===6)return [772/1024,4/768,1020/1024,92/768];
  const x=(tile%2)*512,y=Math.min(2,Math.floor(tile/2))*336;
  const height=tile<4?336:96,width=tile===5?256:512;
  return [(x+4)/1024,1-(y+height-4)/768,(x+width-4)/1024,1-(y+4)/768];
}
const uvs=Array.from({length:7},(_,index)=>rectangle(index));

function addBuilding(tile,lot) {
  const [x,z,width,height,depth,turn,style]=lot;
  const angle=turn*Math.PI/2,c=Math.cos(angle),s=Math.sin(angle);
  function quad(a,b,d,e,rect,shade,shadeBottom=shade,from=0,to=1) {
    const first=tile.positions.length/3;
    for(const [i,[px,py,pz]] of [a,b,d,e].entries()){
      tile.positions.push(x+c*px+s*pz,py-.09,z-s*px+c*pz);
      const brightness=i===0 || i===3?shadeBottom:shade;
      const tone=Math.round(255*brightness);tile.colors.push(tone,tone,tone);
    }
    const [u0,v0,u1,v1]=uvs[rect],left=u0+(u1-u0)*from,right=u0+(u1-u0)*to;
    tile.uv.push(left,v0,left,v1,right,v1,right,v0);
    tile.indices.push(first,first+1,first+2,first,first+2,first+3);
  }
  function wall(x0,z0,x1,z1,bottom,top,atlas,shade,from=0,to=1) {
    quad([x0,bottom,z0],[x0,top,z0],[x1,top,z1],[x1,bottom,z1],atlas,shade,shade*.78,from,to);
  }
  function mass(cx,cz,w,d,base,top,wallTile,roofTile,shade) {
    const l=cx-w/2,r=cx+w/2,f=cz-d/2,b=cz+d/2;
    wall(l,f,r,f,base,top,wallTile,shade);
    wall(r,f,r,b,base,top,wallTile,shade*.76);
    wall(r,b,l,b,base,top,wallTile,shade*.82);
    wall(l,b,l,f,base,top,wallTile,shade*.69);
    quad([l,top,f],[l,top,b],[r,top,b],[r,top,f],roofTile,shade);
  }
  mass(0,0,width+1.80,depth+1.80,0,.19,5,6,.63);
  const front=-depth/2,back=depth/2,left=-width/2,right=width/2;
  // Bay windows and brick piers project from the front wall. The photo
  // continues across the bends without a seam in the window spacing.
  const face=style===1 ? [[0,0],[.13,0],[.20,-.48],[.33,-.48],[.40,0],[.62,0],[.69,-.48],[.82,-.48],[.89,0],[1,0]]
    : style===3 ? [[0,0],[.19,0],[.19,-.42],[.81,-.42],[.81,0],[1,0]]
    : [[0,0],[1,0]];
  for(let i=1;i<face.length;i++){
    const [a,da]=face[i-1],[b,db]=face[i];
    wall(left+a*width,front+da,left+b*width,front+db,0,height,style,.93,a,b);
  }
  wall(right,front,right,back,0,height,style,.72);
  wall(right,back,left,back,0,height,style,.82);
  wall(left,back,left,front,0,height,style,.67);
  // A projecting cornice, an actual roof and individual rooftop structures
  // are visible from the elevated driving routes.
  mass(0,0,width+.55,depth+.72,height-.16,height+.21,5,4,.74);
  mass(width*.17,depth*.13,width*.26,depth*.30,height+.21,height+2.25,4,4,.79);
  if(style===0 || style===2) {
    for(const p of [-.34,.31])mass(width*p,depth*.31,.80,1.10,height+.21,height+2.7,5,4,.76);
  } else {
    mass(-width*.22,depth*.11,width*.21,depth*.24,height+.21,height+1.43,5,4,.70);
  }
}

function neighborhoodTiles(compact) {
  if(cityTiles.has(compact))return cityTiles.get(compact);
  const areas=new Map();
  for(const lot of plans[compact?"compact":"full"]){
    const key=Math.floor(lot[0]/155)+"/"+Math.floor(lot[1]/155);
    if(!areas.has(key))areas.set(key,{positions:[],uv:[],colors:[],indices:[]});
    addBuilding(areas.get(key),lot);
  }
  const geometries=[];
  for(const tile of areas.values()){
    const g=new THREE.BufferGeometry();
    g.setAttribute("position",new THREE.Float32BufferAttribute(tile.positions,3));
    g.setAttribute("uv",new THREE.Float32BufferAttribute(tile.uv,2));
    g.setAttribute("color",new THREE.Uint8BufferAttribute(tile.colors,3,true));
    g.setIndex(tile.indices);g.computeBoundingSphere();g.userData.sharedScenery=true;
    geometries.push(g);
  }
  cityTiles.set(compact,geometries);return geometries;
}

export function addNeighborhood(world) {
  const atlas=new THREE.TextureLoader().load(textureURL);
  atlas.colorSpace=THREE.SRGBColorSpace;atlas.anisotropy=2;
  const material=world.basic({map:atlas,vertexColors:true,color:0xc4bfc4});
  for(const lot of plans[world.lowPower?"compact":"full"]){
    const [x,z]=lot,yaw=lot[5]*Math.PI/2,door=lot[4]*.5+1.3;
    world.streetEmitters.push({x:x-Math.sin(yaw)*door,z:z-Math.cos(yaw)*door,yaw,kind:"lobby"});
  }
  for(const geometry of neighborhoodTiles(world.lowPower)){
    const block=new THREE.Mesh(geometry,material);
    block.name="Meridian neighborhood";world.group.add(block);
  }
}
