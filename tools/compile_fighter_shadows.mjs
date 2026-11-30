// Bake both fighters' animated shadow silhouettes from their real bind meshes.
// The visible armor keeps its full detail. UV seams and decorative rivets cost
// no extra vertices in a directional shadow atlas.
import path from "node:path";
import {fileURLToPath} from "node:url";
import {MeshoptSimplifier} from "./qa/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js";
import {openMesh, MeshBuffer} from "./gltf_geometry.mjs";

const dir = path.join(path.dirname(fileURLToPath(import.meta.url)), "../game/assets/performance");
const knight = openMesh(path.join(dir,"warden.glb"));
const out = {
    asset:{version:"2.0",generator:"Ashen Vow animated shadow caster baker"},
    scene:knight.doc.scene, scenes:structuredClone(knight.doc.scenes),
    nodes:structuredClone(knight.doc.nodes), skins:structuredClone(knight.doc.skins), meshes:[]
};
const storage = new MeshBuffer(out);
for (const s of out.skins) s.inverseBindMatrices = storage.append(knight.read(s.inverseBindMatrices),"MAT4",5126);
const socket = out.nodes.findIndex(n => n.skin === 0 && n.mesh === 0);
const parent = out.nodes.find(n => n.children?.includes(socket));
const siblings = parent ? parent.children : out.scenes[out.scene].nodes;
delete out.nodes[socket].mesh;
delete out.nodes[socket].skin;

const boneGroups = out.skins[0].joints.map(id => {
    const name = out.nodes[id].name;
    if (name === "Head" || name.startsWith("neck")) return 0;
    if (!name.endsWith("_l") && !name.endsWith("_r")) return 1;
    const leg = /^(thigh|calf|foot|ball)/.test(name);
    return (leg ? 2 : 4) + (name.endsWith("_r") ? 1 : 0);
});

await MeshoptSimplifier.ready;
for (const [role,name] of [["rayan","WayfarerCast"],["warden","WardenCast"]]) {
    const source = openMesh(path.join(dir,role+".glb"));
    const pos = [], joint = [], weight = [], groups = [], faces = [], welded = new Map();
    for (const part of source.doc.meshes.flatMap(m => m.primitives)) {
        const xyz = source.read(part.attributes.POSITION);
        const j = source.read(part.attributes.JOINTS_0), w = source.read(part.attributes.WEIGHTS_0);
        const remap = [];
        for (let i=0; i<xyz.length/3; i++) {
            const point = Array.from(xyz.subarray(i*3,i*3+3));
            const joints = j.subarray(i*4,i*4+4), weights = w.subarray(i*4,i*4+4);
            const key = point.map(x=>Math.round(x*100000)).concat(
                ...Array.from(joints,(id,k)=>weights[k]>.0001 ? id+":"+Math.round(weights[k]*1000) : "").sort()
            ).join("/");
            if (!welded.has(key)) {
                welded.set(key,pos.length/3);
                pos.push(...point); joint.push(...joints); weight.push(...weights);
                const influence = new Float32Array(6);
                for (let k=0; k<4; k++) influence[boneGroups[joints[k]]] += weights[k];
                groups.push(...influence);
            }
            remap.push(welded.get(key));
        }
        for (const index of source.read(part.indices)) faces.push(remap[index]);
    }
    const [reduced,error] = MeshoptSimplifier.simplifyWithAttributes(
        Uint32Array.from(faces),Float32Array.from(pos),3,Float32Array.from(groups),6,
        [.13,.13,.13,.13,.13,.13],null,2600*3,.010
    );
    const [remap,count] = MeshoptSimplifier.compactMesh(reduced);
    function compact(input,width,Type) {
        const result=new Type(count*width);
        for (let i=0; i<remap.length; i++) {
            if (remap[i]>=count) continue;
            for (let k=0; k<width; k++) result[remap[i]*width+k]=input[i*width+k];
        }
        return result;
    }
    const attributes = {
        POSITION:storage.append(compact(pos,3,Float32Array),"VEC3",5126),
        JOINTS_0:storage.append(compact(joint,4,Uint16Array),"VEC4",5123),
        WEIGHTS_0:storage.append(compact(weight,4,Float32Array),"VEC4",5126)
    };
    const mesh = out.meshes.push({name,primitives:[{attributes,indices:storage.append(Uint16Array.from(reduced),"SCALAR",5123)}]})-1;
    siblings.push(out.nodes.length);
    out.nodes.push({...out.nodes[socket],name,mesh,skin:0});
    console.log(role,faces.length/3,"to",reduced.length/3,"triangles, relative error",error.toFixed(6));
}
storage.save(path.join(dir,"trial_shadows.glb"));
