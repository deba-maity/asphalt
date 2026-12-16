"""Reduce WebGL command samples by program, beat and raster size."""
from collections import Counter
from pathlib import Path
from argparse import ArgumentParser
from statistics import median
import json


def collect(label,scene,verbose):
    root=Path(__file__).resolve().parents[3]/'exports'/'ramayana-evidence'/label
    audit=json.loads((root/'draws.json').read_text())
    programs=audit['programs']
    frames=[k for k in audit['frames'] if k['place']==scene]
    depth=set()
    if (root/'trace.json').exists():
        links=json.loads((root/'trace.json').read_text()).get('links',[])
        depth={node[0] for _,_,shaders in links for node in shaders if node and 'MODE_RENDER_DEPTH' in node[-1]}
    for beat in sorted({f.get('line',-1) for f in frames}):
        clips=[k for k in frames if k.get('line',-1)==beat]
        if not clips:continue
        commands=sorted((k['commands'] for k in clips),key=len)[len(clips)//2]
        totals=Counter()
        runs=Counter()
        areas=Counter()
        z=0
        actors=0
        for program,w,h,mode,count,copies in commands:
            if mode==0:
                key='points'
                n=count*copies
            else:
                sources=programs.get(str(program),[])
                key=next((s[2] for s in sources if s and s[2]),'p'+str(program))
                n=count*copies//3 if mode==4 else (count-2)*copies
                pre=any(s[3] if len(s)>3 else s[1] in depth for s in sources if s)
                if pre:z+=n
                if not pre and copies and count//3 in (5533,5377,4380,6160):actors+=copies
            totals[key]+=n
            runs[key]+=1
            areas[(w,h)]+=n
        points=totals.pop('points',0)
        print(beat,len(clips),'frames',len(commands),'calls',sum(totals.values()),'triangles',z,'prepass',actors,'guests',points,
              'points',', '.join(f'{k} {v//1000}k' for k,v in totals.most_common(8)))
        if verbose:
            print('raster',areas.most_common(4))
            print('program calls',runs.most_common(10))
    if verbose:print(programs)


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('label')
    p.add_argument('--scene',default='wedding')
    p.add_argument('--verbose',action='store_true')
    a=p.parse_args()
    collect(a.label,a.scene,a.verbose)