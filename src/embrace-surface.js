import {Triangle,Vector3} from "three";
import marks from "./cinematic/embrace-marks.json" with {type:"json"};
import riding from "./cinematic/pillion-grips.json" with {type:"json"};

const bindVertices=new WeakMap();
// A cell is slightly wider than the position tolerance of the packed model.
// Three signed 16-bit cell coordinates fit exactly in a JavaScript number.
const cell=n=>Math.floor(n*24);
const cellKey=(x,y,z)=>(x+32768)*4294967296+(y+32768)*65536+z+32768;

// Turn the pad against the fabric. The two hands have opposite thumb sides.
export function surfacePalm(left,across,long,normal){
  long.addScaledVector(normal,-long.dot(normal)).normalize();
  across.crossVectors(long,normal).multiplyScalar(left?1:-1);
}

// The production packer can reorder the vertices. Address the wardrobe pins
// by bind position and resolve each geometry just once across both hands.
function indexAt(geometry,coords){
  const p=geometry.attributes.position;
  let lookup=bindVertices.get(geometry);
  if(!lookup){
    const buckets=new Map(),next=new Int32Array(p.count);
    for(let i=0;i<p.count;i++){
      const key=cellKey(cell(p.getX(i)),cell(p.getY(i)),cell(p.getZ(i)));
      next[i]=buckets.get(key)??-1;buckets.set(key,i);
    }
    lookup={buckets,next};
    bindVertices.set(geometry,lookup);
  }
  const [x,y,z]=coords,cx=cell(x),cy=cell(y),cz=cell(z);
  let index=-1,closest=.001,exact=-1;
  for(let dx=-1;dx<=1;dx++)for(let dy=-1;dy<=1;dy++)for(let dz=-1;dz<=1;dz++){
    const bucket=lookup.buckets.get(cellKey(cx+dx,cy+dy,cz+dz));
    for(let i=bucket??-1;i>=0;i=lookup.next[i]){
      const px=p.getX(i),py=p.getY(i),pz=p.getZ(i);
      const d=(x-px)**2+(y-py)**2+(z-pz)**2;
      if(d<closest || d===closest && i<index){closest=d;index=i;}
      if(Math.round(x*1000)===Math.round(px*1000) && Math.round(y*1000)===Math.round(py*1000) &&
          Math.round(z*1000)===Math.round(pz*1000))exact=Math.max(exact,i);
    }
  }
  return exact>=0?exact:index;
}

function wardrobePins(actor,patches,garment,fitSleeves=false){
  if(!patches?.length)return null;
  let mesh=garment;if(!mesh)actor.root.traverse(n=>{if(n.isSkinnedMesh && n.material.name===patches[0].surface)mesh=n;});
  if(!mesh)return null;
  const vertices=new Map(),bones=new Set(),tri=new Triangle();
  const {skinIndex,skinWeight}=mesh.geometry.attributes;
  const triangles=patches.map(patch=>patch.points.map(coords=>{
    const id=indexAt(mesh.geometry,coords);if(id<0)return null;
    if(!vertices.has(id)){
      vertices.set(id,new Vector3());
      for(let slot=0;slot<4;slot++)if(skinWeight.getComponent(id,slot)>0)bones.add(mesh.skeleton.bones[skinIndex.getComponent(id,slot)]);
    }
    return vertices.get(id);
  }));
  if(triangles.some(points=>points.includes(null)))return null;
  let revision=0;
  const sample=(destinations,normals)=>{
    revision++;
    mesh.updateWorldMatrix(true,false);mesh.updateMatrixWorld();
    for(const bone of bones)bone.updateWorldMatrix(true,false);
    for(const [id,point] of vertices)mesh.getVertexPosition(id,point).applyMatrix4(mesh.matrixWorld);
    for(let i=0;i<triangles.length;i++){
      const [a,b,c]=triangles[i],w=patches[i].weights;
      destinations[i].copy(a).multiplyScalar(w[0]).addScaledVector(b,w[1]).addScaledVector(c,w[2]);
      tri.set(a,b,c).getNormal(normals[i]);
    }
  };
  if(fitSleeves){
    // Use the neighbouring jacket panels for pad contact between authored
    // holds. Skin them on demand, once per side and only after a wrist moves.
    const index=mesh.geometry.index;
    const sides=[new Set(),new Set()],panels=[[],[]],extra=new Map();
    const panelVertices=[new Set(),new Set()],panelBones=[new Set(),new Set()],posed=[-1,-1];
    for(let i=0;i<triangles.length;i++)for(const point of triangles[i])sides[Math.floor(i/6)%2].add(point);
    const vertex=id=>{
      let entry=extra.get(id);
      if(!entry){entry={id,world:vertices.get(id)??new Vector3(),at:-1,authored:vertices.has(id)};extra.set(id,entry);}
      return entry;
    };
    const count=index?.count??mesh.geometry.attributes.position.count;
    for(let i=0;i<count;i+=3){
      const ids=index?[index.getX(i),index.getX(i+1),index.getX(i+2)]:[i,i+1,i+2];
      for(let side=0;side<2;side++)if(ids.some(id=>sides[side].has(vertices.get(id)))){
        const panel=ids.map(vertex);panels[side].push(panel);
        for(const v of panel)if(!v.authored){
          panelVertices[side].add(v);
          for(let j=0;j<4;j++)if(skinWeight.getComponent(v.id,j)>0)panelBones[side].add(mesh.skeleton.bones[skinIndex.getComponent(v.id,j)]);
        }
      }
    }
    const closest=new Vector3();
    sample.closest=(side,probe,point,normal)=>{
      if(posed[side]!==revision){
        for(const bone of panelBones[side])bone.updateWorldMatrix(true,false);
        for(const v of panelVertices[side])if(v.at!==revision){
          mesh.getVertexPosition(v.id,v.world).applyMatrix4(mesh.matrixWorld);v.at=revision;
        }
        posed[side]=revision;
      }
      let best=Infinity;
      for(const panel of panels[side]){
        tri.set(panel[0].world,panel[1].world,panel[2].world).closestPointToPoint(probe,closest);
        const distance=probe.distanceToSquared(closest);
        if(distance<best){best=distance;point.copy(closest);tri.getNormal(normal);}
      }
    };
  }
  return sample;
}
export function embraceSurface(actor,name){
  const mark=marks[actor.role]?.[name],sample=wardrobePins(actor,mark?[mark]:null);
  if(!sample)return null;
  const points=[null],normals=[null];
  return (out,normal)=>{
    points[0]=out;normals[0]=normal;sample(points,normals);return out;
  };
}
export function garmentFingers(actor,guest,name){
  return wardrobePins(actor,marks[guest]?.fingerFits?.[name]);
}
// Each hold contains the centre of the palm followed by its five pads.
const jacketMarks=["relaxedL","relaxedR","braceL","braceR","supportL","supportR"].flatMap(key=>
  riding[key].map(([a,b,c,x,y,z])=>({surface:riding.surface,points:[riding.vertices[a],riding.vertices[b],riding.vertices[c]],weights:[x,y,z]})));
export function jacketHandholds(actor){
  let mesh;actor.body.traverse(n=>{if(n.isSkinnedMesh && n.material.name===jacketMarks[0].surface)mesh=n;});
  if(!mesh)return null;
  let geometry,read;
  const sample=(points,normals)=>{
    if(geometry!==mesh.geometry){geometry=mesh.geometry;read=wardrobePins(actor,jacketMarks,mesh,true);}
    if(!read)return false;
    read(points,normals);return true;
  };
  sample.closest=(side,pad,point,normal)=>read?.closest(side,pad,point,normal);
  return sample;
}
