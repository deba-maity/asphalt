"""Fit the two archers' necklaces in the final acted poses."""
from study import ART, CACHE, Source, np, body_name
from cord import Chain
from cord_fit import Fit
from deformation import farthest
from scan import Motion
from argparse import ArgumentParser
from pathlib import Path


def sample(motion, width=192):
    names = ['Head','spine_03','neck_01','clavicle_l','clavicle_r',
             'upperarm_l','upperarm_r','MalaInner']
    if motion.name == 'rama':
        names.append('MalaOuter')
    ids = np.arange(len(motion.samples))
    pose = motion.matrices(ids, names)
    reference = pose[:, 1, :, :3]
    local = np.einsum('bji,bnjk->bnik', reference, pose[:, :, :, :3])
    # Walking direction is immaterial. Sample grip and the independent
    # secondary motion around the two collarbones, including interruptions.
    return farthest(local.reshape(len(ids), -1), width)


def fit(role, output, width, passes, take=None, source=None):
    motion = Motion(take or 'fig-'+role)
    chain = Chain(Source(source or ART/body_name(role)))
    selected = sample(motion, width)
    print(role,'seeds',len(chain.p),'test poses',len(selected),'lengths',chain.cum[:, -1])
    Fit(chain, motion, selected, close=True).solve(output, passes)


if __name__ == '__main__':
    parser = ArgumentParser()
    parser.add_argument('role', choices=['rama','lakshmana'])
    parser.add_argument('label')
    parser.add_argument('--motion')
    parser.add_argument('--source', type=Path)
    parser.add_argument('--samples', type=int, default=192)
    parser.add_argument('--passes', type=int, default=8)
    args = parser.parse_args()
    fit(args.role, args.label, args.samples, args.passes, args.motion, args.source)
