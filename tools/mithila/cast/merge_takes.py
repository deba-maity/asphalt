"""Unify posed meshes from different motion tests for shared skin fitting."""
from scan import *
from argparse import ArgumentParser


def join(output,takes,stride):
    skeleton={}
    samples=[]
    name=None
    with (CACHE/(output+'.bin')).open('wb') as dest:
        for src in takes:
            motion=Motion(src)
            if name is None:name=motion.name
            assert name==motion.name
            for area,joints in motion.header['skeleton'].items():
                if area in skeleton:assert skeleton[area]==joints
                skeleton[area]=joints
            for sample in motion.samples[::stride]:
                first=sample[4]//4
                sample[4]=dest.tell()
                samples.append(sample)
                dest.write(motion.mem[first:first+len(skeleton[sample[0]])*12].tobytes())
    data=dict(identity=name,skeleton=skeleton,samples=samples)
    (CACHE/(output+'.json')).write_text(json.dumps(data,separators=(',',':')))
    print(output,len(samples),'poses')


if __name__=='__main__':
    args=ArgumentParser()
    args.add_argument('output')
    args.add_argument('take',nargs='+')
    args.add_argument('--stride',type=int,default=1)
    a=args.parse_args()
    join(a.output,a.take,a.stride)