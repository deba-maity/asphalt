// Merge the woodland body's materials into one independently skinned surface, with its original skeleton.
import fs from "node:fs";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {openMesh, MeshBuffer} from "./gltf_geometry.mjs";
import {MeshoptSimplifier as simplify} from "./qa/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js";

const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),"..");
const cache=path.join(root,"tools/cache/chapter-field");
fs.mkdirSync(cache,{recursive:true});
const width={POSITION:3,NORMAL:3,TEXCOORD_0:2,TEXCOORD_1:2,COLOR_0:4,WEIGHTS_0:4,JOINTS_0:4};
function bake(id) {
    const {doc,read}=openMesh(path.join(root,"ramayana/actors",id+".glb"));
    const src=doc.meshes[0], skin=doc.skins?.[0];
    const result={asset:{version:"2.0"},scene:0,scenes:structuredClone(doc.scenes),nodes:structuredClone(doc.nodes),meshes:[]};
    for (const n of result.nodes) delete n.weights;
    const saver=new MeshBuffer(result);
    if (skin) {
        result.skins=[structuredClone(skin)];
        result.skins[0].inverseBindMatrices=saver.append(read(skin.inverseBindMatrices),"MAT4",5126);
    }
    const rows=(doc.materials?.length||1)>8?4:2;
    const data={},elements=[];
    let start=0,before=0;
    for (const primitive of src.primitives) {
        const a=primitive.attributes;
        const pos=read(a.POSITION), n=read(a.NORMAL), uv=read(a.TEXCOORD_0);
        const joints=skin?read(a.JOINTS_0):null, weights=skin?read(a.WEIGHTS_0):null;
        const colors=a.COLOR_0!==undefined?read(a.COLOR_0):null;
        const colorWidth=colors?colors.length/(pos.length/3):3;
        const slot=primitive.material||0;
        const mat=doc.materials?.[slot]?.name||"Face";
        const metal=["WovenGold","Fletching","Eyes","Iris"].includes(mat);
        const flesh=mat==="Skin";
        const cloth=["Saffron","Indigo","JourneyBrocade"].includes(mat);
        const traits=flesh?.25:cloth?.50:metal?.75:0.;
        const properties=new Float32Array(pos.length/3*8);
        const locked=new Uint8Array(pos.length/3);
        for (let i=0;i<locked.length;i++) {
            const k=i*8;
            properties.set(n.subarray(3*i,3*i+3),k);
            properties.set(uv.subarray(2*i,2*i+2),k+3);
            if(joints) for(let j=0;j<4;j++) for(let v=0;v<3;v++) {
                properties[k+5+v]+=weights[i*4+j]*Math.sin((joints[i*4+j]+1)*[3.123,13.587,7.897][v]);
            }
            if(mat==="Eyes"||mat==="Tearline") locked[i]=1;
        }
        const sourceIndices=new Uint32Array(read(primitive.indices));
        const ratio=id==="rama"?.39:(id==="maricha"?.62:.29);
        const tolerance=id==="portrait"?.0015:(id==="rama"?.0078:.008);
        const [indices]=simplify.simplifyWithAttributes(sourceIndices,pos,3,properties,8,[.009,.009,.009,.011,.011,.048,.048,.048],locked,
            Math.max(3,Math.floor(sourceIndices.length/3*ratio)*3),tolerance,["Permissive","ErrorAbsolute"]);
        const [mapping,count]=simplify.compactMesh(indices);
        const raw={POSITION:pos,NORMAL:n,TEXCOORD_0:uv};
        if(skin) Object.assign(raw,{JOINTS_0:joints,WEIGHTS_0:weights});
        for (const [key,source] of Object.entries(raw)) {
            const dim=width[key],out=new source.constructor(count*dim);
            for(let i=0;i<mapping.length;i++) if(mapping[i]<count)
                out.set(source.subarray(i*dim,(i+1)*dim),mapping[i]*dim);
            (data[key]||=[]).push(out);
        }
        if(skin) {
            const tiles=new Float32Array(count*2),pigment=new Float32Array(count*4);
            for(let i=0;i<mapping.length;i++) {
                const k=mapping[i];if(k>=count)continue;
                tiles.set([(slot%4+.5)/4,(Math.floor(slot/4)+.5)/rows],k*2);
                for(let c=0;c<3;c++){
                    const ao=colors?colors[i*colorWidth+c]:1.;
                    pigment[k*4+c]=ao+(1.-ao)*(flesh?.65:cloth?.23:0.);
                }
                pigment[k*4+3]=traits;
            }
            (data.TEXCOORD_1||=[]).push(tiles);(data.COLOR_0||=[]).push(pigment);
        }
        for (const idx of indices) elements.push(start+idx);
        start+=count;before+=sourceIndices.length/3;
    }
    const attrs={};
    for(const [key,chunks] of Object.entries(data)){
        const Type=key==="JOINTS_0"?Uint16Array:Float32Array;
        const all=new Type(start*width[key]);let offset=0;
        for(const part of chunks){all.set(part,offset);offset+=part.length;}
        attrs[key]=saver.append(all,"VEC"+width[key],key==="JOINTS_0"?5123:5126);
    }
    const tris=saver.append(start<65536?new Uint16Array(elements):new Uint32Array(elements),"SCALAR",start<65536?5123:5125);
    result.meshes.push({name:src.name,primitives:[{attributes:attrs,indices:tris,mode:4}]});
    saver.save(path.join(cache,id+".glb"));
    console.log(id,before,"->",elements.length/3,"triangles, one surface");
}
await simplify.ready;
for(const id of ["rama","maricha","portrait"])bake(id);
