"""Compare the same recorded chapter sequence across release builds."""
from pathlib import Path
from argparse import ArgumentParser
from statistics import median
import json,math

BASE=Path(__file__).resolve().parents[3]/'exports'/'ramayana-evidence'


def read(label,prefix):
    root=BASE/label
    trace=json.loads((root/'trace.json').read_text())
    groups={}
    for key,values in trace['samples'].items():
        if not key.startswith(prefix+'|'):continue
        parts=key.split('|')
        if parts[1]!='story' or not parts[-1].isnumeric():continue
        if len(values)<8:continue
        n=int(parts[-1])
        groups.setdefault(n,[]).extend(values)
    groups['All']=[v for batch in groups.values() for v in batch]
    return groups


def measure(a):
    if not a:return '     -      '
    ordered=sorted(a)
    return f'{1000*len(a)/sum(a):5.1f}/{ordered[int(len(a)*.95)]:5.1f}'


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('names',nargs='+')
    cli.add_argument('--area',default='wedding')
    args=cli.parse_args()
    data=[read(n,args.area) for n in args.names]
    print(args.area,'mean fps / 95th percentile in ms')
    print('beat',*[label.removeprefix('cast-'+args.area+'-').center(11) for label in args.names])
    for key in sorted(set().union(*(row.keys() for row in data)),key=lambda k:999 if k=='All' else k):
        print(str(key).rjust(4),*[measure(d.get(key)) for d in data])
    for name,d in zip(args.names,data):
        all_times=d['All']
        print(name,len(all_times),'samples,',round(sum(all_times)/1000.,2),'seconds,',
              sum(t>50.01 for t in all_times),'frames over 50ms,',sum(t>100.01 for t in all_times),'over 100ms')
