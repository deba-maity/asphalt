"""Summarise a browser run from in-engine view frame intervals and external controls."""
import argparse
import json
import math
import statistics
from collections import defaultdict
from pathlib import Path

ROOT=Path(__file__).resolve().parents[3]
def measure(frames):
    x=sorted(v for v in frames if v>0)
    if not x:return {}
    pc=lambda n:x[math.ceil(len(x)*n)-1]
    return dict(frames=len(x),duration_s=round(sum(x)*.001,3),fps=round(1000./statistics.fmean(x),2),
                p50=pc(.50),p95=pc(.95),p99=pc(.99),worst=x[-1],over100=sum(v>100 for v in x))

def read(path,explain=False):
    data=path/'chapter-trace.json'
    trace=json.loads((data if data.is_file() else path/'trace.json').read_text())
    sectors=defaultdict(list)
    states=defaultdict(list)
    chunks=defaultdict(list)
    for k,values in trace['samples'].items():
        stage,mode,leg,task,line=k.split('|')
        if stage in ['download','loading','menu','boot'] or mode in ['settings','pause','menu','download','preview','loading','load']:
            continue
        sectors[stage].extend(values)
        states['/'.join([stage,mode])].extend(values)
        chunks[k]=values
    timings={k:measure(v) for k,v in sectors.items()}
    phase={k:measure(v) for k,v in states.items()}
    hitches=[[a,k,f,v] for a,k,f,v,*x in trace['hitches'] if v>=75]
    report={'levels':timings,'phases':phase,'all':measure(sum(sectors.values(),[])),'browser_over_75ms':hitches}
    events=path/'input.jsonl'
    if events.exists():
        inputs=[json.loads(x) for x in events.read_text(encoding='utf8').splitlines()]
        if inputs:
            report['wall_s']=inputs[-1]['t']
            for ev in ('objective','film','goal','scene','puzzle','reveal'):
                report[ev]=len([x for x in inputs if x['type']==ev])
    for stage,t in (phase if explain else timings).items():
        if t:print('%s %.2f fps p95 %.1f p99 %.1f ms  %.1f max, %s above 100'%
                   (stage,t['fps'],t['p95'],t['p99'],t['worst'],t['over100']))
    if explain:
        print('Worst long frames')
        for k,v in sorted(chunks.items(),key=lambda pair:-max(pair[1] or [0]))[:9]:
            print(k,measure(v))
    (path/'timing.json').write_text(json.dumps(report,indent=2))
    return report

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('label')
    p.add_argument('--detail',action='store_true')
    args=p.parse_args()
    read(ROOT/'exports'/'ramayana-evidence'/args.label,args.detail)
