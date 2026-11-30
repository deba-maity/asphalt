// Offline geometric reduction of the six CC0 scans. The original files, UV
// islands and photographic materials remain available to the art pipeline.
import { openMesh, MeshBuffer } from "./gltf_geometry.mjs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { MeshoptSimplifier } from "./qa/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js";

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), "../game/assets/court/rock_moss_set_01");
const {doc:source,read} = openMesh(path.join(root,"rock_moss_set_01.gltf"));
const out = structuredClone(source);
out.asset.generator = "Ashen Vow shore LOD authoring";
const buffer = new MeshBuffer(out);
const widths = { SCALAR:1, VEC2:2, VEC3:3 };

await MeshoptSimplifier.ready;
for (const mesh of out.meshes) {
    for (const part of mesh.primitives) {
        const pos = read(part.attributes.POSITION);
        const normal = read(part.attributes.NORMAL);
        const uv = read(part.attributes.TEXCOORD_0);
        const indices = read(part.indices);
        const attributes = new Float32Array(pos.length / 3 * 5);
        for (let i = 0; i < pos.length / 3; i++) {
            attributes.set(normal.subarray(3 * i, 3 * i + 3), 5 * i);
            attributes.set(uv.subarray(2 * i, 2 * i + 2), 5 * i + 3);
        }
        const budget = Math.min(1600, Math.round(indices.length / 3 * .16)) * 3;
        const [simplified, error] = MeshoptSimplifier.simplifyWithAttributes(
            indices, pos, 3, attributes, 5, [.09, .09, .09, .19, .19], null, budget, .019
        );
        const [remap, count] = MeshoptSimplifier.compactMesh(simplified);
        for (const [semantic, index] of Object.entries(part.attributes)) {
            const a = source.accessors[index];
            const data = read(index);
            const width = widths[a.type];
            const result = new data.constructor(count * width);
            for (let i = 0; i < remap.length; i++) {
                if (remap[i] < count) result.set(data.subarray(i * width, i * width + width), remap[i] * width);
            }
            part.attributes[semantic] = buffer.append(result, a.type, a.componentType);
        }
        part.indices = buffer.append(new Uint16Array(simplified), "SCALAR", 5123);
        console.log(mesh.name, indices.length / 3, "to", simplified.length / 3, "triangles; relative error", error.toFixed(4));
    }
}
buffer.save(path.join(root,"shore_rocks.glb"));
