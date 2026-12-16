"""Summarise the full post-trial exchange, outside the loading screens."""
from pathlib import Path
import argparse
import json
from math import ceil

EVIDENCE = Path(__file__).resolve().parents[3] / 'exports/ramayana-evidence'


def timing(deltas):
    times = sorted(deltas)
    assert len(times) > 0 and times[0] > 0
    return {'frames': len(times), 'fps': round(len(times) * 1000 / sum(times), 2),
            'p95_ms': times[ceil(len(times)*.95)-1], 'worst_ms': times[-1],
            'above_100_ms': sum(t>100 for t in times)}


def inspect(label):
    folder = EVIDENCE / label
    assert not json.loads((folder/'errors.json').read_text())
    results = []
    for cycle in json.loads((folder/'handoff.json').read_text()):
        lines = {k.rsplit('|',1)[1]: v for k,v in cycle['lines'].items()}
        assert sorted(lines) == ['0','1','2']
        data = [t for values in lines.values() for t in values]
        assert 12000 < cycle['film_ms'] < 25000
        results.append({'first_line':timing(lines['0']), 'all_lines':timing(data),
                        'handoff_ms':round(cycle['first_ms'],2), 'speech_ms':round(cycle['film_ms'],2),
                        'dusk_ready_ms':round(cycle['walk_ms'],2)})
    assert (folder/'returned.jpg').is_file()
    for index, group in enumerate(results):
        print(label,index+1,'open',group['first_line'],'full',group['all_lines'])
    return results


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('labels', nargs='*', default=['cast-cut-prior', 'cast-cut-update'])
    args = cli.parse_args()
    report = {name:inspect(name) for name in args.labels}
    (EVIDENCE/'cast-cut-summary.json').write_text(json.dumps(report, indent=2)+'\n')
