"""glTF mesh reader and builder for the Ramayana art tools."""
from pathlib import Path
import copy
import json
import struct
import hashlib
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / 'tools/cache/art-pipeline'
OUT = ROOT / 'art_reference/assets/performance'
DTYPES = {5120: 'i1', 5121: 'u1', 5122: '<i2', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
WIDTHS = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Source:
    def __init__(self, path):
        self.path = path
        raw = path.read_bytes()
        if path.suffix == '.glb':
            length = struct.unpack_from('<I', raw, 12)[0]
            self.doc = json.loads(raw[20:20+length])
            self.buffers = [raw[28+length:]]
        else:
            self.doc = json.loads(raw)
            self.buffers = [(path.parent/b['uri']).read_bytes() for b in self.doc['buffers']]

    def array(self, index):
        a = self.doc['accessors'][index]
        v = self.doc['bufferViews'][a['bufferView']]
        dtype = np.dtype(DTYPES[a['componentType']]); width = WIDTHS[a['type']]
        offset = v.get('byteOffset', 0)+a.get('byteOffset', 0)
        stride = v.get('byteStride', width*dtype.itemsize)
        result = np.ndarray((a['count'], width), dtype, buffer=self.buffers[v.get('buffer', 0)], offset=offset, strides=(stride, dtype.itemsize)).copy()
        if a.get('normalized'):
            result = result.astype(np.float32)/np.iinfo(dtype).max
        return result

    def image(self, index):
        entry = self.doc['images'][index]
        if 'uri' in entry:
            path = self.path.parent/entry['uri']
            return path.read_bytes(), 'image/jpeg' if path.suffix.lower() in ('.jpg', '.jpeg') else 'image/png'
        view = self.doc['bufferViews'][entry['bufferView']]
        start = view.get('byteOffset', 0)
        return self.buffers[view.get('buffer', 0)][start:start+view['byteLength']], entry['mimeType']


class Builder:
    def __init__(self):
        self.binary = bytearray()
        self.doc = dict(asset={'version': '2.0', 'generator': 'CC0 asset compiler'}, buffers=[], bufferViews=[], accessors=[], materials=[], textures=[], images=[], samplers=[])

    def blob(self, data):
        while len(self.binary) % 4: self.binary.append(0)
        index = len(self.doc['bufferViews'])
        self.doc['bufferViews'].append(dict(buffer=0, byteOffset=len(self.binary), byteLength=len(data)))
        self.binary.extend(data)
        return index

    def array(self, array, kind=None, component=5126):
        array = np.asarray(array, dtype=DTYPES[component])
        width = array.shape[1] if array.ndim > 1 else 1
        kind = kind or {1: 'SCALAR', 2: 'VEC2', 3: 'VEC3', 4: 'VEC4', 16: 'MAT4'}[width]
        entry = dict(bufferView=self.blob(array.tobytes()), componentType=component, count=len(array), type=kind)
        if kind in ('SCALAR', 'VEC3') and len(array):
            entry.update(min=array.reshape(len(array), -1).min(axis=0).tolist(), max=array.reshape(len(array), -1).max(axis=0).tolist())
        self.doc['accessors'].append(entry)
        return len(self.doc['accessors'])-1

    def materials(self, source):
        image_offset = len(self.doc['images']); texture_offset = len(self.doc['textures']); material_offset = len(self.doc['materials'])
        for i in range(len(source.doc.get('images', []))):
            data, mime = source.image(i)
            name=hashlib.sha256(data).hexdigest()[:20]+('.jpg' if mime=='image/jpeg' else '.png')
            (OUT/'textures').mkdir(exist_ok=True)
            (OUT/'textures'/name).write_bytes(data)
            self.doc['images'].append(dict(uri='textures/'+name, name=source.doc['images'][i].get('name', source.path.stem+str(i))))
        for texture in source.doc.get('textures', []):
            self.doc['textures'].append(dict(source=texture['source']+image_offset))
        for material in source.doc.get('materials', []):
            m = copy.deepcopy(material)
            for key in ('normalTexture', 'occlusionTexture', 'emissiveTexture'):
                if key in m: m[key]['index'] += texture_offset
            for key in ('baseColorTexture', 'metallicRoughnessTexture'):
                if key in m.get('pbrMetallicRoughness', {}): m['pbrMetallicRoughness'][key]['index'] += texture_offset
            self.doc['materials'].append(m)
        return material_offset

    def write(self, path):
        while len(self.binary) % 4: self.binary.append(0)
        self.doc['buffers'] = [dict(byteLength=len(self.binary))]
        data = json.dumps(self.doc, separators=(',', ':')).encode()
        data += b' '*((-len(data)) % 4)
        total = 12+8+len(data)+8+len(self.binary)
        path.write_bytes(struct.pack('<III', 0x46546c67, 2, total)+struct.pack('<II', len(data), 0x4e4f534a)+data+struct.pack('<II', len(self.binary), 0x004e4942)+self.binary)
        print(path.name, total, 'bytes')
