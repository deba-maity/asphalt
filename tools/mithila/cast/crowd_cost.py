"""Count instanced artwork by exact index counts of the exported guest meshes."""
from surface import CACHE,ROOT
import struct,json
from pathlib import Path
from statistics import median
from argparse import ArgumentParser


def signatures():
    sizes={}
    for i in range(7):
        buf=(CACHE/f'guest-{i}.bin').read_bytes()
        pos=0
        for tier in range(2):
            n,index_count=struct.unpack_from('<II',buf,pos)
            sizes[index_count]=tier
            pos+=8+n*80+index_count*4
        assert pos==len(buf)
    return sizes


def read(label,stage):
    source=ROOT/'exports/ramayana-evidence'/label/'draws.json'
    record=json.loads(source.read_text())
    targets=signatures()
    rows=[]
    for frame in record['frames']:
        if frame['place']!=stage:continue
        weights=[0,0]
        guest_count=0
        total=0
        for pg,w,h,mode,t,num in frame['commands']:
            if mode!=4:continue
            total+=t*num//3
            if t in targets:
                guest_count+=t*num//3
                weights[targets[t]]+=num
        if total:rows.append((guest_count/total,total,guest_count,*weights))
    if not rows:return
    counts=list(zip(*rows))
    print(label,stage,len(rows),'frames. Median triangles / guests / near / distant',*[int(median(x)) for x in counts[1:]],
          'peak',max(counts[2]),'peak fraction',str(round(100*max(counts[0]),1))+'%')


if __name__=='__main__':
    options=ArgumentParser()
    options.add_argument('labels',nargs='+')
    options.add_argument('--stage',default='wedding')
    args=options.parse_args()
    for label in args.labels:read(label,args.stage)
