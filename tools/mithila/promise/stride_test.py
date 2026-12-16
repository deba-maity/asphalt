"""Choose a stable circle entry from the measured skeleton poses."""
import json
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean

def score(v):
    # Linear slip in cm/s matters most. Penalise a sudden head jerk and
    # any lost support or clipping. Test each choice at four update rates.
    avg,p95,maximum,err,velocity,vertical,jerk,peak,air,sink=v
    return 100*avg+39*p95+2*maximum+110*err+velocity+1.5*vertical+.25*jerk+.035*peak+9*(air+sink)

def ranking(filename):
    by=defaultdict(dict)
    for r in Path(filename).read_text().splitlines():
        name,rate,phase,grip,*v=json.loads(r)
        by[name,phase,grip][rate]=v
    for name in ('rama','sita'):
        rows=[]
        for (person,phase,grip),all_rates in by.items():
            if person!=name or len(all_rates)<4:continue
            scores=[score(values) for values in all_rates.values()]
            metrics=[round(mean(measures),4) for measures in zip(*all_rates.values())]
            rows.append((round(.72*mean(scores)+.28*max(scores),3),phase,grip,metrics))
        if rows:
            print(name, 'score, phase, grip, contact mean/p95/peak, height error, head speed, vertical speed, acceleration p99/peak, air, sink')
            for row in sorted(rows)[:4]:print(row)

if __name__=='__main__':ranking(sys.argv[1])
