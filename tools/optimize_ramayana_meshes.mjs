// Offline skin-aware reduction for the first three chapters. Run after the actor/set authors.
import fs from "node:fs";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {MeshBuffer, openMesh} from "./gltf_geometry.mjs";
import {MeshoptSimplifier as simplify} from "./qa/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js";

const project = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../ramayana");
const files = [
    ...["rama", "rama-court", "rama-wedding", "sita", "sita-wedding", "lakshmana",
        "vishvamitra", "kaikeyi", "dasharatha", "bharata", "maricha", "jatayu"].map(n => "actors/" + n),
    "actors/panchavati-chariot", "sets/godavari", "sets/janaka-hall"
];
const widths = {SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16};

function reduce(file) {
    const {doc, read} = openMesh(file);
    if (doc.asset.extras?.chapterMeshRevision === 1) return;
    const copy = structuredClone(doc);
    const out = new MeshBuffer(copy);
    const remapped = new Map();
    function copyAccessor(id) {
        if (remapped.has(id)) return remapped.get(id);
        const source = doc.accessors[id];
        const next = out.append(read(id), source.type, source.componentType);
        Object.assign(copy.accessors[next], { ...source, bufferView: copy.accessors[next].bufferView, byteOffset: 0 });
        remapped.set(id, next);
        return next;
    }
    // Each skin and each animation sampler retains the exact source hierarchy and keys.
    for (const skin of copy.skins || []) skin.inverseBindMatrices = copyAccessor(skin.inverseBindMatrices);
    for (const anim of copy.animations || []) for (const sampler of anim.samplers) {
        sampler.input = copyAccessor(sampler.input);
        sampler.output = copyAccessor(sampler.output);
    }
    let before = 0, after = 0;
    for (const mesh of copy.meshes) for (const prim of mesh.primitives) {
        const a = prim.attributes;
        const xyz = read(a.POSITION), n = read(a.NORMAL);
        const tex = a.TEXCOORD_0 === undefined ? null : read(a.TEXCOORD_0);
        const joints = a.JOINTS_0 !== undefined ? read(a.JOINTS_0) : null;
        const weights = joints ? read(a.WEIGHTS_0) : null;
        const names = joints ? doc.skins[0].joints.map(j => doc.nodes[j].name) : [];
        const humanoid = names.includes("clavicle_l");
        const smallFeature = joints && !humanoid && /^(Eyes|Tearline|Iris|Lid|Ivory|Bill|Horn)$/.test(doc.materials[prim.material]?.name);
        const vertexCount = xyz.length / 3;
        const attributes = new Float32Array(vertexCount * 8);
        const locked = new Uint8Array(vertexCount);
        for (let i = 0; i < vertexCount; i++) {
            const offset = i * 8;
            attributes.set(n.subarray(i * 3, i * 3 + 3), offset);
            if (tex) attributes.set(tex.subarray(i * 2, i * 2 + 2), offset + 3);
            if (!joints) continue;
            // Preserve moving contours even where the neutral T-pose looks locally flat.
            const x = Math.abs(xyz[i*3]), y = xyz[i*3+1];
            if (humanoid && y > 1.24 && y < 1.61 && x > .045 && x < .74) locked[i] = 1;
            for (let j = 0; j < 4; j++) {
                const joint = joints[i * 4 + j], influence = weights[i * 4 + j];
                if (influence <= 0) continue;
                // Keep authored contact landmarks and prevent collapsing between unrelated bones.
                if (influence > .32 && /^(?:index|thumb|middle|pinky|ring|ball_|Toe|Hoof|LowerBeak)/i.test(names[joint])) locked[i] = 1;
                for (let axis = 0; axis < 3; axis++) {
                    attributes[offset + 5 + axis] += influence * Math.sin((joint + 1) * [3.123, 13.587, 7.897][axis]);
                }
            }
        }
        const sourceIndices = new Uint32Array(read(prim.indices));
        const ratio = humanoid ? .52 : (joints ? .42 : .30);
        const limit = smallFeature ? .00075 : humanoid ? .0035 : (joints ? .010 : .045);
        const [indices] = simplify.simplifyWithAttributes(sourceIndices, xyz, 3, attributes, 8,
            [.015,.015,.015,.016,.016,.13,.13,.13], locked,
            Math.max(3, Math.floor(sourceIndices.length / 3 * ratio) * 3), limit, ["Permissive","ErrorAbsolute"]);
        const [map, count] = simplify.compactMesh(indices);
        function compactAccessor(id) {
            const source = doc.accessors[id], full = read(id);
            const width = widths[source.type];
            const small = new full.constructor(count * width);
            for (let i = 0; i < map.length; i++) {
                if (map[i] < count) small.set(full.subarray(i * width, (i + 1) * width), map[i] * width);
            }
            return out.append(small, source.type, source.componentType);
        }
        for (const key of Object.keys(a)) a[key] = compactAccessor(a[key]);
        for (const target of prim.targets || []) for (const key of Object.keys(target)) target[key] = compactAccessor(target[key]);
        prim.indices = out.append(count < 65536 ? new Uint16Array(indices) : indices, "SCALAR", count < 65536 ? 5123 : 5125);
        before += sourceIndices.length / 3;
        after += indices.length / 3;
    }
    copy.asset.extras = {...copy.asset.extras, chapterMeshRevision: 1};
    out.save(file);
    console.log(path.basename(file), before, "->", after);
}

await simplify.ready;
const requested = process.argv.slice(2);
for (const name of files) if (!requested.length || requested.includes(name)) reduce(path.join(project, name + ".glb"));
