// node scripts/compile-motorcycles.mjs <Innerscene fully-faired.glb> <naked.glb>
import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { Document, NodeIO } from "@gltf-transform/core";
import { MeshoptSimplifier } from "meshoptimizer";
import { bakePrimitive } from "./mesh-bake.mjs";

const io=new NodeIO();
await MeshoptSimplifier.ready;
const scale=1.52;
const palette={
  paint:[[.5,.07,.035],.24,.54], ceramic:[[.75,.79,.79],.28,.46],
  rubber:[[.018,.021,.024],.86,.02], alloy:[[.36,.39,.42],.34,.76],
  rim:[[.19,.23,.27],.32,.68], carbon:[[.039,.046,.051],.43,.30],
  gold:[[.64,.32,.072],.30,.68], glass:[[.055,.105,.125],.16,.48],
  headlamp:[[.66,.87,1],.20,.28], taillamp:[[.7,.018,.022],.25,.26],
  amber:[[.57,.20,.035],.30,.23], trellis:[[.51,.045,.017],.35,.53]
};

function color(name) {
  if(/paint, red|metallic blue/.test(name)) return "paint";
  if(/paint, white|number plate/.test(name)) return "ceramic";
  if(/Tyre|Seat|rubber/.test(name)) return "rubber";
  if(/Wheel paint/.test(name)) return "rim";
  if(/Gold/.test(name)) return "gold";
  if(/Windscreen|Display glass/.test(name)) return "glass";
  if(/Clear lamp lens/.test(name)) return "headlamp";
  if(/Red tail/.test(name)) return "taillamp";
  if(/Amber/.test(name)) return "amber";
  if(/Trellis/.test(name)) return "trellis";
  if(/Brake disc|Cast aluminium|Aluminium frame|Brushed steel|Lamp reflector/.test(name)) return "alloy";
  return "carbon";
}

// The originals group independent solids by paint. Recover connected solids
// across normal seams before assigning their axle, fork or frame attachment.
function components(positions,indices) {
  const n=positions.length/3, parents=Uint32Array.from({length:n},(_,i)=>i);
  const root=i=>{while(parents[i]!==i){parents[i]=parents[parents[i]];i=parents[i];}return i;};
  const weld=new Map();
  for(let i=0;i<n;i++){
    const k=[0,1,2].map(a=>Math.round(positions[i*3+a]*1e5)).join(",");
    if(weld.has(k)) parents[i]=weld.get(k); else weld.set(k,i);
  }
  for(let i=0;i<indices.length;i+=3){
    const a=root(indices[i]);parents[root(indices[i+1])]=a;parents[root(indices[i+2])]=a;
  }
  const solids=new Map();
  for(let i=0;i<indices.length;i+=3){
    const key=root(indices[i]);
    if(!solids.has(key)) solids.set(key,{indices:[],lo:[Infinity,Infinity,Infinity],hi:[-Infinity,-Infinity,-Infinity]});
    const solid=solids.get(key);
    for(let j=i;j<i+3;j++) {
      const idx=indices[j];solid.indices.push(idx);
      for(let a=0;a<3;a++){const v=positions[idx*3+a];solid.lo[a]=Math.min(solid.lo[a],v);solid.hi[a]=Math.max(solid.hi[a],v);}
    }
  }
  return solids.values();
}

function mount(material,[x,y,z],naked) {
  if(/Tyre|Wheel paint|Brake disc/.test(material)) return z>0?"Front":"Rear";
  if(z<.18) return "Body";
  if(/Gold|Black rubber|Display glass/.test(material)) return "Fork";
  if((/Cast aluminium|Brushed steel|Satin black/.test(material)) &&
     ((z>.56 && y<.82) || (y>.87 && (naked || Math.abs(x)<.31)))) return "Fork";
  if(z>.60 && y<.73 && /paint/.test(material)) return "Fork";
  if(naked && /Lamp|lamp|Amber/.test(material)) return "Fork";
  return "Body";
}

async function compile(path,naked) {
  const source=await io.readBinary(await readFile(path));
  const name=naked?"naked":"superbike", wheelZ=naked?.72:.705, rearY=naked?.315:.326;
  const pivot={Front:[0,.30,wheelZ],Fork:[0,.30,wheelZ],Rear:[0,rearY,-wheelZ],Body:[0,0,0]};
  const parts=new Map();
  for(const mesh of source.getRoot().listMeshes()) for(const p of mesh.listPrimitives()){
    const material=p.getMaterial().getName(), paint=color(material);
    const positions=p.getAttribute("POSITION").getArray(), normals=p.getAttribute("NORMAL").getArray();
    for(const piece of components(positions,p.getIndices().getArray())) {
      const centre=piece.lo.map((v,i)=>(v+piece.hi[i])*.5);
      const size=Math.max(...piece.lo.map((v,i)=>piece.hi[i]-v));
      if(size<.016 || (material.startsWith("Dark steel") && size<.035)) continue;
      const group=mount(material,centre,naked), key=group+paint;
      if(!parts.has(key)) parts.set(key,{group,paint,positions:[],normals:[],indices:[],vertices:new Map()});
      const part=parts.get(key), offset=pivot[group], cache=new Map();
      for(const idx of piece.indices) {
        if(!cache.has(idx)) {
          const v=[0,1,2].map(a=>(positions[3*idx+a]-offset[a])*scale*(a===1?1:-1));
          const normal=[-normals[3*idx],normals[3*idx+1],-normals[3*idx+2]];
          const k=[...v,...normal].map(c=>Math.round(c*1e5)).join(",");
          if(!part.vertices.has(k)) {
            part.vertices.set(k,part.positions.length/3);part.positions.push(...v);part.normals.push(...normal);
          }
          cache.set(idx,part.vertices.get(k));
        }
        part.indices.push(cache.get(idx));
      }
    }
  }
  const doc=new Document(), buffer=doc.createBuffer(), scene=doc.createScene(name), materials=new Map();
  for(const [id,[rgb,r,m]] of Object.entries(palette)) {
    const mat=doc.createMaterial("NS_"+id).setBaseColorFactor([...rgb,1]).setRoughnessFactor(r).setMetallicFactor(m);
    if(/lamp$/.test(id)) mat.setEmissiveFactor(rgb);
    materials.set(id,mat);
  }
  for(const [level,ratio,error] of [["Showroom",.105,.024],["Street",.012,.10]]) {
    const root=doc.createNode(level);scene.addChild(root);let triangles=0;
    for(const [id,pos] of Object.entries(pivot)){
      const node=doc.createNode(level+"_"+id).setTranslation([-pos[0]*scale,pos[1]*scale,-pos[2]*scale]);
      const mesh=doc.createMesh(id);root.addChild(node);node.setMesh(mesh);
      for(const part of parts.values()) if(part.group===id){
        const primitive=bakePrimitive(doc,buffer,part,materials.get(part.paint),ratio,error,level==="Street");
        if(primitive){mesh.addPrimitive(primitive);triangles+=primitive.getIndices().getCount()/3;}
      }
    }
    console.log(name,level,triangles,"triangles");
  }
  doc.getRoot().getAsset().copyright="Innerscene, CC0. Adapted for Nightshift.";
  await io.write(fileURLToPath(new URL("../src/models/"+name+".glb",import.meta.url)),doc);
}

if(process.argv.length!==4) throw Error("Pass fully faired and naked Innerscene source GLBs.");
await compile(process.argv[2],false);
await compile(process.argv[3],true);
