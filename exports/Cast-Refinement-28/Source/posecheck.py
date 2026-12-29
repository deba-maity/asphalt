"""Inspect deformed GLB landmarks independent of the modelling rig.

All reported dimensions are in millimetres in the spine's coordinate system.
Widths describe the body mesh, excluding garments, weapons and ornaments.
"""
import argparse
from pathlib import Path

import numpy as np
from deformation import Model, models, pose, skin


def section(points, height, half_thickness=.008):
    subset = points[np.abs(points[:, 1] - height) < half_thickness]
    return np.ptp(subset[:, (0, 2)], axis=0) if len(subset) else np.zeros(2)


def angle(u, v):
    cosine = np.dot(u, v) / (np.linalg.norm(u) * np.linalg.norm(v))
    return np.degrees(np.arccos(np.clip(cosine, -1, 1)))


class Body:
    def __init__(self, path):
        self.model = m = Model(path)
        sk = m.j['skins'][0]
        self.names = [m.j['nodes'][i]['name'] for i in sk['joints']]
        self.bind = np.linalg.inv(m.arr(sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1))
        self.prim = m.j['meshes'][0]['primitives'][0]
        self.points = m.arr(self.prim['attributes']['POSITION'])

    def sample(self, t):
        self.matrix = pose(self.model, t, 'spine_03')
        self.joints = dict(zip(self.names, (self.matrix @ self.bind)[:, :, 3]))
        self.surface = skin(self.model, self.prim, self.matrix)
        return self

    def measure(self):
        joint = self.joints
        x, y, z = self.points.T
        p = self.surface
        low = p[np.abs(x) < .245]
        shoulder = p[(np.abs(x) < .337) & (y > 1.295) & (y < 1.56)]
        waist, depth = section(low, 1.133)
        chest, _ = section(low, 1.336)
        span = np.linalg.norm(joint['upperarm_l'] - joint['upperarm_r'])
        cap = np.ptp(shoulder[:, 0])
        values = dict(pivots=span, caps=cap, chest=chest, waist=waist, depth=depth)
        data = {key: round(float(1000 * v), 1) for key, v in values.items()}
        data['ratio'] = round(float(cap / waist), 2) if waist else None
        for side in 'rl':
            elbow, wrist, finger = [joint[key+'_'+side] for key in ('lowerarm','hand','middle_01')]
            data[side+'Wrist'] = round(float(angle(wrist-elbow, finger-wrist)), 1)
            data[side+'Elbow'] = round(1000 * elbow[0])
        return data


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('name')
    parser.add_argument('times', type=float, nargs='+')
    parser.add_argument('--library', type=Path, default=models)
    args = parser.parse_args()
    body = Body(args.library / (args.name + '.glb'))
    for time in args.times:
        print(args.name, time, body.sample(time).measure())
