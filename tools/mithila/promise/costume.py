"""Fit the court and wedding kit onto the latest moving portrait.

Keep a single mesh for the performer. Accessories are skinned to the same
skeleton and may be removed from a shot without hiding the underlying clothes.
"""
from copy import deepcopy
import sys
from pathlib import Path
import numpy as np

TOOLS = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(TOOLS), str(TOOLS / 'mithila')]
from dress_rama import Source, Builder, ART, compact_body


def costume():
    road = Source(ART / 'road-rama-body.glb')
    wedding = Source(ART / 'rama-marriage.glb')
    b = Builder()
    b.binary = bytearray(road.buffers[0])
    doc = b.doc = deepcopy(road.doc)
    nodes = doc['nodes']
    rig = doc['skins'][0]
    union = {nodes[n]['name']: i for i,n in enumerate(rig['joints'])}
    older = wedding.doc['skins'][0]
    names = [wedding.doc['nodes'][j]['name'] for j in older['joints']]
    tip = names.index('GarlandEnd')
    branch = wedding.doc['nodes'][older['joints'][tip]]
    nodes[rig['joints'][union['spine_03']]]['children'].append(len(nodes))
    union['GarlandEnd'] = len(rig['joints'])
    rig['joints'].append(len(nodes))
    nodes.append(deepcopy(branch))
    rest = road.array(rig['inverseBindMatrices'])
    other = wedding.array(older['inverseBindMatrices'])
    rig['inverseBindMatrices'] = b.array(np.vstack((rest,other[tip])))
    remap = [union[name] for name in names]
    assert np.allclose(np.vstack((rest,other[tip]))[remap],other,atol=0.0001)
    garland = next(p for p in wedding.doc['meshes'][0]['primitives']
                   if wedding.doc['materials'][p['material']]['name'] == 'TiedFlowers')
    flowers = {'material':len(doc['materials']), 'attributes':{}}
    doc['materials'].append(deepcopy(wedding.doc['materials'][garland['material']]))
    for name,idx in garland['attributes'].items():
        data = wedding.array(idx)
        if name == 'JOINTS_0':
            data = np.array(remap)[data.astype(int)]
        elif name == 'POSITION':
            # Allow room for both of the hand knotted necklaces and the pleats.
            x,y,z = data.T.copy()
            front = np.clip((z-.03)*15.,0.,1.)
            data[:,2] += front*(.014+np.exp(-((y-1.36)/.112)**2)*.011)
            data[:,1] += .007*(1.-front)
        flowers['attributes'][name] = b.array(data,component=5123 if name=='JOINTS_0' else 5126)
    flowers['indices'] = b.array(wedding.array(garland['indices']).ravel(), 'SCALAR', 5123)
    parent = next(i for i,node in enumerate(nodes) if 'mesh' in node)
    frame = next(node for node in nodes if parent in node.get('children',[]))
    def attach(name,parts):
        frame['children'].append(len(nodes))
        nodes.append(dict(name=name,mesh=len(doc['meshes']),skin=0))
        doc['meshes'].append(dict(name=name,primitives=parts))
    base = doc['meshes'][0]
    carried = [p for p in base['primitives'] if doc['materials'][p['material']]['name'] in ('Leather','Fletching')]
    for p in carried:
        base['primitives'].remove(p)
    attach("RiverKit",carried)
    attach("WeddingFlowers",[flowers])
    compact_body(b)
    b.write(ART / 'promise-rama.glb')


if __name__ == '__main__':
    costume()
