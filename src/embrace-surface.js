import {Triangle,Vector3} from "three";
import marks from "./cinematic/embrace-marks.json" with {type:"json"};

const bindVertices=new WeakMap();

// Turn the pad against the fabric. The two hands have opposite thumb sides.
export function surfacePalm(left,across,long,normal){
  long.addScaledVector(normal,-long.dot(normal)).normalize();
  across.crossVectors(long,normal).multiplyScalar(left?1:-1);
}

// The production packer can reorder the vertices. Address the wardrobe pins
// by bind position and resolve each geometry just once across both hands.
function indexAt(geometry,coords){
  const p=geometry.attributes.position;
  const key=(x,y,z)=>Math.round(x*1000)+"/"+Math.round(y*1000)+"/"+Math.round(z*1000);
  let lookup=bindVertices.get(geometry);
  if(!lookup){
    lookup=new Map();
    for(let i=0;i<p.count;i++)lookup.set(key(p.getX(i),p.getY(i),p.getZ(i)),i);
    bindVertices.set(geometry,lookup);
  }
  const id=lookup.get(key(...coords));if(id!==undefined)return id;
  let index=-1,closest=.001;
  for(let i=0;i<p.count;i++){
    const d=(coords[0]-p.getX(i))**2+(coords[1]-p.getY(i))**2+(coords[2]-p.getZ(i))**2;
    if(d<closest){closest=d;index=i;}
  }
  return index;
}

function wardrobePins(actor,patches){
  if(!patches?.length)return null;
  let mesh;actor.root.traverse(n=>{if(n.isSkinnedMesh && n.material.name===patches[0].surface)mesh=n;});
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
  return (destinations,normals)=>{
    mesh.updateWorldMatrix(true,false);mesh.updateMatrixWorld();
    for(const bone of bones)bone.updateWorldMatrix(true,false);
    for(const [id,point] of vertices)mesh.getVertexPosition(id,point).applyMatrix4(mesh.matrixWorld);
    for(let i=0;i<triangles.length;i++){
      const [a,b,c]=triangles[i],w=patches[i].weights;
      destinations[i].copy(a).multiplyScalar(w[0]).addScaledVector(b,w[1]).addScaledVector(c,w[2]);
      tri.set(a,b,c).getNormal(normals[i]);
    }
  };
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
