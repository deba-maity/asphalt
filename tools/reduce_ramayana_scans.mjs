// Preserve bark UV seams and the scanned silhouettes. Dense source leaves are
// sampled by volume in the following canopy authoring pass.
import fs from "node:fs";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {openMesh,MeshBuffer} from "./gltf_geometry.mjs";
import {MeshoptSimplifier as opt} from "./qa/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js";
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),"cache/ramayana-flora");
await opt.ready;
for (const [name,budget] of [["island_tree_01",1400],["tree_small_02",1050],["root_cluster_01",870],["dead_tree_trunk",620],["fern_02",240],["shrub_02",400]]) {
    const {doc,read}=openMesh(path.join(root,name,name+".gltf"));
    const out=structuredClone(doc);
    const dest=new MeshBuffer(out);
    for(const mesh of out.meshes) {
        mesh.primitives=mesh.primitives.filter(p=>!doc.materials[p.material].name.endsWith("_leaves"));
        for(const prim of mesh.primitives) {
            const xyz=read(prim.attributes.POSITION);
            const norm=read(prim.attributes.NORMAL);
            const texCoord=doc.materials[prim.material].pbrMetallicRoughness.baseColorTexture.texCoord || 0;
            const uv=read(prim.attributes["TEXCOORD_"+texCoord]);
            const source=new Uint32Array(read(prim.indices));
            const attrs=new Float32Array(xyz.length/3*5);
            for(let i=0;i<xyz.length/3;i++){
                attrs.set(norm.subarray(i*3,i*3+3),i*5);
                attrs.set(uv.subarray(i*2,i*2+2),i*5+3);
            }
            const target=doc.materials[prim.material].name.match(/_branch/) ? 750 : budget;
            const [tri]=opt.simplifyWithAttributes(source,xyz,3,attrs,5,[.04,.04,.04,.06,.06],null,Math.min(target*3,source.length),.5,["Permissive","Prune"]);
            const [map,count]=opt.compactMesh(tri);
            for(const [semantic,data,width] of [["POSITION",xyz,3],["NORMAL",norm,3],["TEXCOORD_0",uv,2]]) {
                const reduced=new Float32Array(count*width);
                for(let i=0;i<map.length;i++) if(map[i]<count) reduced.set(data.subarray(i*width,i*width+width),map[i]*width);
                prim.attributes[semantic]=dest.append(reduced,"VEC"+width,5126);
            }
            for(const k of Object.keys(prim.attributes)) if(!["POSITION","NORMAL","TEXCOORD_0"].includes(k)) delete prim.attributes[k];
            prim.indices=dest.append(new Uint16Array(tri),"SCALAR",5123);
            console.log(name,doc.materials[prim.material].name,source.length/3,"=>",tri.length/3);
        }
    }
    dest.save(path.join(root,name,"reduced.glb"));
}
