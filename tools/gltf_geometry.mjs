// Small, uncompressed glTF reader/writer for the two offline mesh reductions.
import fs from "node:fs";
import path from "node:path";

const widths = { SCALAR:1, VEC2:2, VEC3:3, VEC4:4, MAT4:16 };
const types = {5120:Int8Array, 5121:Uint8Array, 5122:Int16Array, 5123:Uint16Array, 5125:Uint32Array, 5126:Float32Array};

export function openMesh(file) {
    const raw = fs.readFileSync(file);
    let doc, bin;
    if (path.extname(file) === ".glb") {
        const jsonLength = raw.readUInt32LE(12);
        doc = JSON.parse(raw.subarray(20, 20 + jsonLength));
        bin = raw.subarray(28 + jsonLength);
    } else {
        doc = JSON.parse(raw);
        bin = fs.readFileSync(path.join(path.dirname(file), doc.buffers[0].uri));
    }
    function read(index) {
        const a = doc.accessors[index], v = doc.bufferViews[a.bufferView];
        const Type = types[a.componentType], width = widths[a.type];
        if (a.sparse || !Type || !width || (v.byteStride && v.byteStride !== width * Type.BYTES_PER_ELEMENT))
            throw new Error("Mesh authoring requires dense, tightly packed accessors");
        return new Type(bin.buffer, bin.byteOffset + (v.byteOffset || 0) + (a.byteOffset || 0), a.count * width);
    }
    return { doc, read };
}

export class MeshBuffer {
    constructor(doc) {
        this.doc = doc;
        doc.accessors = [];
        doc.bufferViews = [];
        this.chunks = [];
        this.bytes = 0;
    }

    append(array, type, componentType) {
        const view = this.doc.bufferViews.length;
        const block = Buffer.from(array.buffer, array.byteOffset, array.byteLength);
        this.doc.bufferViews.push({buffer:0, byteOffset:this.bytes, byteLength:block.length});
        this.chunks.push(block);
        this.bytes += block.length;
        const pad = (4 - this.bytes % 4) % 4;
        this.chunks.push(Buffer.alloc(pad));
        this.bytes += pad;
        const width = widths[type];
        const entry = {bufferView:view, componentType, type, count:array.length / width};
        if (type === "VEC3") {
            entry.min = [Infinity,Infinity,Infinity]; entry.max = [-Infinity,-Infinity,-Infinity];
            for (let i = 0; i < array.length; i++) {
                const axis = i % width;
                entry.min[axis] = Math.min(entry.min[axis],array[i]);
                entry.max[axis] = Math.max(entry.max[axis],array[i]);
            }
        }
        return this.doc.accessors.push(entry) - 1;
    }

    save(file) {
        this.doc.buffers = [{byteLength:this.bytes}];
        const json = Buffer.from(JSON.stringify(this.doc));
        const padded = Buffer.alloc((json.length + 3) & ~3, 32);
        json.copy(padded);
        const header = Buffer.alloc(20);
        header.writeUInt32LE(0x46546c67,0); header.writeUInt32LE(2,4);
        header.writeUInt32LE(28 + padded.length + this.bytes,8);
        header.writeUInt32LE(padded.length,12); header.writeUInt32LE(0x4e4f534a,16);
        const bin = Buffer.alloc(8);
        bin.writeUInt32LE(this.bytes,0); bin.writeUInt32LE(0x004e4942,4);
        fs.writeFileSync(file,Buffer.concat([header,padded,bin,...this.chunks]));
    }
}
