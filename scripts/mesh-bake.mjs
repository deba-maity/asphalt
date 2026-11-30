import { MeshoptSimplifier } from "meshoptimizer";

// The originals group independent solids by paint. Recover connected solids
// across normal seams before assigning their axle, fork or frame attachment.
export function components(positions,indices) {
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

function weldNormals(part,grid=0.00001) {
  const vertices=new Map(), remap=[], positions=[], normals=[], colors=[], uvs=[];
  for(let i=0;i<part.positions.length/3;i++) {
    const p=part.positions.slice(i*3,i*3+3);
    const rgb=part.colors?.slice(i*3,i*3+3) || [];
    const uv=part.uvs?.slice(i*2,i*2+2) || [];
    const key=p.map(v=>Math.round(v/grid)).concat([...rgb,...uv].map(v=>Math.round(v*1e5))).join(",");
    let v=vertices.get(key);
    if(v===undefined){
      v=positions.length/3;vertices.set(key,v);
      positions.push(...p);normals.push(0,0,0);colors.push(...rgb);uvs.push(...uv);
    }
    remap.push(v);
    for(let k=0;k<3;k++) normals[v*3+k]+=part.normals[i*3+k];
  }
  for(let i=0;i<normals.length;i+=3){
    const length=Math.hypot(normals[i],normals[i+1],normals[i+2]) || 1;
    for(let k=0;k<3;k++) normals[i+k]/=length;
  }
  const indices=[];
  for(let i=0;i<part.indices.length;i+=3){
    const a=remap[part.indices[i]],b=remap[part.indices[i+1]],c=remap[part.indices[i+2]];
    if(a!==b&&b!==c&&c!==a) indices.push(a,b,c);
  }
  return {positions,normals,colors:colors.length?colors:null,uvs:uvs.length?uvs:null,indices};
}

function compact(values,size,count,remap,asColor=false) {
  const output=asColor?new Uint8Array(count*size):new Float32Array(count*size);
  for(let i=0;i<remap.length;i++){
    const to=remap[i];if(to>=count) continue;
    for(let k=0;k<size;k++) output[to*size+k]=asColor?Math.round(Math.min(1,Math.max(0,values[i*size+k]))*255):values[i*size+k];
  }
  return output;
}

export function bakePrimitive(document,buffer,part,material,ratio,error,smooth=false,grid=0.00001) {
  if(smooth) part=weldNormals(part,grid);
  if(!part.indices.length) return null;
  const positions=Float32Array.from(part.positions), indices=Uint32Array.from(part.indices);
  // A shallow normal crease or a small livery panel can disappear with nearly
  // zero silhouette error. Include their attributes in the collapse metric.
  const weights=[.2,.2,.2];
  if(part.colors) weights.push(.11,.11,.11);
  if(part.uvs) weights.push(.08,.08);
  const attributes=new Float32Array(positions.length/3*weights.length);
  for(let i=0;i<positions.length/3;i++) {
    let at=i*weights.length;
    for(let k=0;k<3;k++) attributes[at++]=part.normals[i*3+k];
    if(part.colors) for(let k=0;k<3;k++) attributes[at++]=part.colors[i*3+k];
    if(part.uvs) for(let k=0;k<2;k++) attributes[at++]=part.uvs[i*2+k];
  }
  const target=Math.min(indices.length,Math.max(24,Math.floor(indices.length*ratio/3)*3));
  const [simplified]=MeshoptSimplifier.simplifyWithAttributes(indices,positions,3,attributes,weights.length,weights,null,target,error,["Prune"]);
  if(!simplified.length) return null;
  const [remap,count]=MeshoptSimplifier.compactMesh(simplified);
  const index=count<65536 ? Uint16Array.from(simplified) : simplified;
  const attr=(type,array)=>document.createAccessor().setType(type).setArray(array).setBuffer(buffer);
  const primitive=document.createPrimitive().setMaterial(material)
    .setAttribute("POSITION",attr("VEC3",compact(positions,3,count,remap)))
    .setAttribute("NORMAL",attr("VEC3",compact(part.normals,3,count,remap)))
    .setIndices(attr("SCALAR",index));
  if(part.colors) primitive.setAttribute("COLOR_0",attr("VEC3",compact(part.colors,3,count,remap,true)).setNormalized(true));
  if(part.uvs) primitive.setAttribute("TEXCOORD_0",attr("VEC2",compact(part.uvs,2,count,remap)));
  return primitive;
}
