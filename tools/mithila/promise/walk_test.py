"""Estimate a good transition to walking for each costume on the active rig."""
import json
from pathlib import Path
from statistics import mean
from collections import defaultdict
import sys
def survey(file):
    values=defaultdict(dict)
    for row in Path(file).read_text().splitlines():
        who,gait,hz,p,b,d,s,drift,low,high,air,peak,first,worst,steady,now,finish,last,q,raw,knee,snap=json.loads(row)
        cost=drift/max(d,.01)*100+35*low+first*3+steady*3+worst*.92+now*.6+finish*.9+last*.3+q*.065+peak*.023+knee*.029+snap*.036
        if gait!='run':cost+=air*3+high*12
        values[who,p,b][gait,hz]=cost
    for identity in ['rama','lakshmana','sita','bharata']:
        items=[]
        for (name,p,b),scores in values.items():
            if identity!=name:continue
            overall=mean(scores.values())*.78+max(scores.values())*.22
            items.append((round(overall,3),p,b))
        print(identity,sorted(items)[:4])
if __name__=='__main__':survey(sys.argv[1])
