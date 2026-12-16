"""Generate frame schedules for, and compare two runs of, cadence.gd."""
import argparse
import json
from pathlib import Path
from statistics import fmean

ROOT = Path(__file__).resolve().parents[3]
EVIDENCE = ROOT / 'exports/ramayana-evidence'
CACHE = ROOT / 'tools/cache/cast16'


def read(path):
    return json.loads(path.read_text(encoding='utf8'))


def prepare():
    schedules = {}
    for label, name in [('cast-rehearsal', 'desktop'), ('promise-touch02', 'touch')]:
        root = EVIDENCE / label
        full = root / 'chapter-trace.json'
        trace = read(full if full.exists() else root / 'trace.json')
        values = [float(f'{v:.3f}') for key, frames in trace['samples'].items()
                  if '|roam|' in key or '|scene|' in key for v in frames if 5 < v <= 99]
        assert len(values) > 9000
        schedules[name] = values[:9000]
    schedules['mixed'] = (7*[16.67] + [33.34, 17.27, 60, 41.63] + 12*[33.33] +
                          [64.95, 85.8] + 5*[41.67] + 6*[20.83] + [16.66, 18.45, 41.33, 22.1])
    schedules.update({f'hz{rate}': [1000./rate] for rate in (24, 30, 60)})
    (CACHE / 'cadence-fixed.json').write_text(json.dumps(schedules))


def inspect(start, finish):
    pair = [read(EVIDENCE / (key+'.json')) for key in (start, finish)]
    before, after = [d['actors'] for d in pair]
    assert set(before) == set(after) and len(after) == 8
    assert not any(row['issues'] for row in pair)
    rows = [(a, k) for a in after for k in after[a]]
    assert len(rows) == 96
    for a, k in rows:
        for key in ('frames', 'lines', 'interrupted'):
            assert before[a][k][key] == after[a][k][key]
    assert all(sum(a[k]['lines'] for a in after.values()) == 106 for k in after['rama'])
    fixed = [(a, k) for a, k in rows if k.startswith('hz')]
    differences = [(a, k) for a, k in fixed if before[a][k]['track_sha256'] != after[a][k]['track_sha256']]
    print('Different fixed-rate tracks', differences)
    variable = {}
    for profile in ['desktop', 'touch', 'mixed']:
        checks = [(a, k) for a, k in rows if k.startswith(profile)]
        output = {}
        for measure in ('velocity', 'acceleration', 'spin', 'eyes_velocity'):
            groups = [[dataset[a][k][measure] for a, k in checks] for dataset in (before, after)]
            peaks = [max(s[-1] for s in g) for g in groups]
            means = [fmean(s[2] for s in g) for g in groups]
            output[measure] = dict(maximum=peaks, mean_of_p999=means)
            print(profile, measure, 'maxima', *(round(v, 3) for v in peaks))
        variable[profile] = output
    total = sum(after[a][k]['frames'] for a, k in rows)
    metrics = dict(source=[start, finish], measured_frames_per_build=total,
                   fixed_tracks=len(fixed), different=differences,
                   fixed_frames=sum(after[a][k]['frames'] for a, k in fixed),
                   interrupted_lines=sum(after[a][k]['interrupted'] for a, k in rows),
                   uneven_intervals=variable, units=dict(velocity='m/s', acceleration='m/s2',
                        spin='deg/s', eyes_velocity='m/s'))
    print(total, 'frames in each version,', metrics['fixed_frames'], 'at fixed rates')
    (EVIDENCE/'cast-transition-report.json').write_text(json.dumps(metrics, indent=2)+'\n')
    if differences:
        raise SystemExit('Some fixed-rate samples changed')


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--prepare', action='store_true')
    cli.add_argument('--before', default='cast-cadence-base')
    cli.add_argument('--after', default='cast-cadence-revised')
    args = cli.parse_args()
    if args.prepare:
        prepare()
    else:
        inspect(args.before, args.after)
