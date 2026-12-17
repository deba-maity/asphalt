"""Redistribute the two bead strands on the new shoulders and rib cage."""
from argparse import ArgumentParser
from pathlib import Path

from study import ART, WORK, CACHE, Source, body_name, np
from cord import Chain, Motion, farthest
from cord_fit import Fit


def moments(m,width):
    names=['Head','spine_03','neck_01','clavicle_l','clavicle_r','MalaInner','MalaOuter']
    all_rows=np.arange(len(m.samples))
    matrices=m.matrices(all_rows,names)
    rel=np.einsum('bji,bnjk->bnik',matrices[:,1,:,:3],matrices[:,:,:,:3])
    chosen=farthest(rel.reshape(len(m.samples),-1),width)
    starts={}
    for row,sample in enumerate(m.samples):
        starts.setdefault(sample[1],row)
    return np.unique(np.r_[chosen,list(starts.values())]).astype(int)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('label')
    parser.add_argument('--width',type=int,default=84)
    parser.add_argument('--passes',type=int,default=6)
    parser.add_argument('--source',type=Path)
    args=parser.parse_args()
    performance=Motion(args.motion)
    source=Source(args.source or ART/body_name(performance.name))
    chain=Chain(source)
    seq=moments(performance,args.width)
    print(performance.name, len(seq),'poses',len(chain.p),'carved beads')
    job=Fit(chain,performance,seq)
    job.solve(args.label,args.passes)
