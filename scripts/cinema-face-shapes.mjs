// Transfer the artist's named facial performances from the Rocketbox facial
// FBX onto the same character's welded close-up vertices. Staging preserves
// the UVs, joints and bind pose even when Assimp splits a face at a UV seam.
import {readFile} from "node:fs/promises";
import {join} from "node:path";
import {LoadingManager,Texture} from "three";
import {FBXLoader} from "three/addons/loaders/FBXLoader.js";

const sources={mira:"Female_Adult_07",vega:"Female_Adult_14",hana:"Female_Adult_04",sable:"Female_Adult_03",
  jules:"Female_Adult_09",noor:"Female_Adult_15",driver:"Male_Adult_08",courier:"Male_Adult_07"};
const expressions={
  blinkL:["AK_09_EyeBlinkLeft"],blinkR:["AK_10_EyeBlinkRight"],browUp:["AK_03_BrowInnerUp"],
  browDown:["AK_01_BrowDownLeft","AK_02_BrowDownRight"],cheeks:["AK_07_CheekSquintLeft","AK_08_CheekSquintRight"],
  smileL:["AK_44_MouthSmileLeft"],smileR:["AK_45_MouthSmileRight"],purse:["AK_38_MouthPucker"],
  lips:["AA_VI_01_PP"],teeth:["AA_VI_02_FF"],tongue:["AA_VI_04_DD"],open:["AA_VI_10_aa"],
  wide:["AA_VI_11_E"],round:["AA_VI_13_O"],narrow:["AA_VI_14_U"],
};

export async function faceShapes(folder,role){
  const manager=new LoadingManager();
  manager.addHandler(/\.tga$/i,{load:()=>new Texture(),setPath(){}});
  const bytes=await readFile(join(folder,sources[role]+"_facial.fbx"));
  const scene=new FBXLoader(manager).parse(bytes.buffer.slice(bytes.byteOffset,bytes.byteOffset+bytes.length),"");
  let face;scene.traverse(n=>{if(n.isMesh && n.geometry.morphAttributes.position)face=n;});
  if(!face)throw Error(role+" is missing the facial mesh");
  const geo=face.geometry,positions=geo.attributes.position,uv=geo.attributes.uv;
  const key=(x,y,z)=>[x,y,z].map(x=>Math.round(x*1000)).join("/");
  const alternatives=new Map(),material=[face.material].flat();
  for(const group of geo.groups){
    const surface=material[group.materialIndex].name;
    if(!surface.endsWith("_head") && !surface.endsWith("_opacity"))continue;
    if(!alternatives.has(surface))alternatives.set(surface,new Map());
    const vertices=alternatives.get(surface);
    for(let i=group.start;i<group.start+group.count;i++){
      const k=key(positions.getX(i),positions.getY(i),positions.getZ(i));
      if(!vertices.has(k))vertices.set(k,[]);
      vertices.get(k).push(i);
    }
  }
  const shapes=Object.entries(expressions).map(([name,inputs])=>{
    const attributes=inputs.map(input=>{
      const attr=geo.morphAttributes.position.find(a=>a.name.split(".").at(-1)===input);
      if(!attr)throw Error(role+" has no performance "+input);
      return attr.array;
    });
    return [name,attributes];
  });
  return (doc,mesh,primitive,buffer,surface)=>{
    const vertices=alternatives.get(surface);
    if(!vertices)return;
    const p=primitive.getAttribute("POSITION"),coords=primitive.getAttribute("TEXCOORD_0");
    const remap=[];
    for(let i=0;i<p.getCount();i++){
      const [x,y,z]=p.getElement(i,[]),candidates=vertices.get(key(x,y,z));
      if(!candidates)throw Error(role+" facial bind does not match vertex "+i+" at "+[x,y,z]);
      const [u,v]=coords.getElement(i,[]);
      const error=j=>Math.abs(u-uv.getX(j))+Math.abs(1-v-uv.getY(j));
      const j=candidates.reduce((best,n)=>error(n)<error(best)?n:best);
      if(error(j)>.003)throw Error(role+" facial UV mismatch at vertex "+i);
      remap.push(j);
    }
    for(const [name,attributes] of shapes){
      // Separate alpha geometry carries the eyelashes on the original rig.
      if(surface.endsWith("_opacity") && name!=="blinkL" && name!=="blinkR")continue;
      const delta=new Float32Array(remap.length*3);
      for(const [i,j] of remap.entries())for(let axis=0;axis<3;axis++){
        let value=0;for(const a of attributes)value+=a[j*3+axis];
        // FBX export adds micrometre noise across the neutral head. Millimetre
        // fractions suffice for a face and keep the untouched vertices sparse.
        delta[i*3+axis]=Math.round(value*1000)/1000;
      }
      if(surface.endsWith("_opacity") && !delta.some(amount=>Math.abs(amount)>.012))continue;
      const dst=doc.createAccessor(name).setBuffer(buffer).setType("VEC3").setArray(delta).setSparse(true);
      primitive.addTarget(doc.createPrimitiveTarget(name).setAttribute("POSITION",dst));
    }
    mesh.setWeights(primitive.listTargets().map(()=>0));
  };
}
