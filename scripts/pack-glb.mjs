import {gzipSync} from "node:zlib";
import {MeshoptEncoder, MeshoptDecoder} from "meshoptimizer";

const extension = "EXT_meshopt_compression";
const widths = {5120:1,5121:1,5122:2,5123:2,5125:4,5126:4};
const components = {SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT2:4,MAT3:9,MAT4:16};
const aligned = length => Math.ceil(length / 4) * 4;

function coding(view, accessors) {
  if (!accessors.length) return null; // Embedded photos and external blobs stay intact.
  const first = accessors[0];
  const element = widths[first.componentType];
  if (view.target === 34963) {
    if (![2,4].includes(element) || accessors.some(a => a.componentType !== first.componentType || a.type !== "SCALAR")) return null;
    // Sequence mode preserves the exact index order, including the first corner.
    return {stride:element, mode:"INDICES"};
  }
  const stride = view.byteStride || element * components[first.type];
  if (!stride || stride % 4 || stride > 256 || view.byteLength % stride) return null;
  return {stride, mode:"ATTRIBUTES"};
}

// Compress transport buffers only. Vertex positions, normals, skin weights,
// material data, images, topology and animation keys retain their authored bytes.
export async function packGLB(source) {
  if (source.readUInt32LE(0) !== 0x46546c67 || source.readUInt32LE(4) !== 2) throw Error("Expected a GLB 2.0 file");
  const jsonEnd = 20 + source.readUInt32LE(12);
  const doc = JSON.parse(source.subarray(20,jsonEnd).toString("utf8"));
  if (doc.buffers.length !== 1 || doc.buffers[0].uri || doc.extensionsUsed?.includes(extension)) return source;
  const binary = source.subarray(jsonEnd + 8);
  const parts = [];
  let offset = 0, used = false;
  await Promise.all([MeshoptEncoder.ready,MeshoptDecoder.ready]);
  for (const [i,view] of doc.bufferViews.entries()) {
    const start = view.byteOffset || 0;
    const raw = binary.subarray(start,start+view.byteLength);
    const format = coding(view,doc.accessors.filter(a => a.bufferView === i));
    let payload = raw;
    if (format) {
      const {mode,stride} = format, count = raw.length / stride;
      const encoded = MeshoptEncoder.encodeGltfBuffer(raw,count,stride,mode);
      if (encoded.length + 64 < raw.length && gzipSync(encoded).length + 32 < gzipSync(raw).length) {
        const decoded = Buffer.alloc(raw.length);
        MeshoptDecoder.decodeGltfBuffer(decoded,count,stride,encoded,mode);
        if (!raw.equals(decoded)) throw Error("A model buffer failed its lossless round trip");
        payload = encoded;
        view.extensions ??= {};
        view.extensions[extension] = {buffer:0,byteOffset:offset,byteLength:payload.length,byteStride:stride,count,mode};
        view.buffer = 1;
        used = true;
      }
    }
    if (view.buffer === 0) view.byteOffset = offset;
    parts.push(payload, Buffer.alloc(aligned(payload.length)-payload.length));
    offset += aligned(payload.length);
  }
  if (!used) return source;
  doc.extensionsUsed = [...(doc.extensionsUsed || []), extension];
  doc.extensionsRequired = [...(doc.extensionsRequired || []), extension];
  doc.buffers = [{byteLength:offset},{byteLength:doc.buffers[0].byteLength,extensions:{[extension]:{fallback:true}}}];
  const json = Buffer.from(JSON.stringify(doc));
  const header = Buffer.alloc(20);
  const jsonLength = aligned(json.length), binHeader = Buffer.alloc(8);
  const length = 20+jsonLength+8+offset;
  header.writeUInt32LE(0x46546c67,0); header.writeUInt32LE(2,4);
  header.writeUInt32LE(length,8); header.writeUInt32LE(jsonLength,12); header.writeUInt32LE(0x4e4f534a,16);
  binHeader.writeUInt32LE(offset,0);binHeader.writeUInt32LE(0x004e4942,4);
  return Buffer.concat([header,json,Buffer.alloc(jsonLength-json.length,32),binHeader,...parts],length);
}
