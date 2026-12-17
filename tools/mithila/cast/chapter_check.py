"""Validate complete Chapter I paths from recorded inputs and release logs."""
import argparse
from collections import Counter
from contextlib import redirect_stdout
from io import StringIO
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[3]
EVIDENCE = ROOT / 'exports/ramayana-evidence'
sys.path.insert(0, str(ROOT/'tools/mithila/promise'))
import timeline

WALKS = [('ford', 4), ('city', 2), ('court', 3), ('vigil', 6)]
STORY = ['road', 'ford', 'city', 'court', 'janaka', 'lift', 'thunder', 'vigil', 'wedding']


def content(file):
    return json.loads(file.read_text(encoding='utf-8-sig'))


def native(label):
    body = content(EVIDENCE / (label + '.json'))
    log = ROOT / 'tools/logs' / (label + '.log')
    lines = log.read_text(encoding='utf-8-sig').splitlines()
    summary, = [json.loads(line[len('PROMISE_FINISH '):]) for line in lines if line.startswith('PROMISE_FINISH ')]
    result, = [json.loads(line[len('RAMAYANA_RESULT '):]) for line in lines if line.startswith('RAMAYANA_RESULT ')]
    assert result['ok'] and not result['issues']
    assert body['passed'] and not body['failures'] and body['path'] == STORY
    assert summary['objectives'] == 15 and summary['scenes'] == 12
    assert summary['shots'] == 4 and summary['choices']['score'] == 30
    return dict(mode='accelerated headless', path=body['path'], checks=body['checks'], summary=summary)


def browser(label):
    folder = EVIDENCE / label
    assert not content(folder / 'errors.json')
    data = content(folder / 'play.json')
    events = [json.loads(line) for line in (folder/'input.jsonl').read_text(encoding='utf-8').splitlines()]
    expected = [(scene, i) for scene, size in WALKS for i in range(size)]
    observed = [(e['scene'], e['leg']) for e in events if e['type'] == 'objective']
    assert expected == observed, observed
    assert data['objectives'] == len(observed)
    count = Counter(e['type'] for e in events)
    assert count['scene'] == data['encounters'] == 12
    assert count['puzzle'] == 0 and count['range'] == 2 and data['shots'] == 4
    assert [e['scene'] for e in events if e['type'] == 'film'] == ['road', 'janaka', 'thunder', 'wedding']
    assert events[-1]['type'] == 'ending' and events[-1]['mode'] == 'chapter_end'
    assert events[-1]['scene'] == 'wedding' and abs(data['elapsed'] - events[-1]['t']) < 2.
    assert abs(data['film'] - events[-1]['film']) < .1 and abs(data['play'] - events[-1]['play']) < .1
    assert all(a['t'] <= b['t'] for a, b in zip(events, events[1:]))
    required = ['trial', 'trial-rise', 'trial-storm', 'film-wedding-0', 'replay-vows',
                'replay-end', 'finished-menu', 'replay-chapter']
    assert all((folder / (name + '.jpg')).stat().st_size > 2000 for name in required)
    times = {}
    for i, e in enumerate(events):
        if e['type'] not in ('objective', 'film') or e.get('leg', 0) != 0:
            continue
        times[e['scene']] = e['t']
    with redirect_stdout(StringIO()):
        performance = timeline.read(folder)
    spacing = content(folder / 'spacing.json')
    worst = min(spacing, key=lambda k: spacing[k]['min'])
    separation = dict(pair=worst, minimum_m=spacing[worst]['min'], closest_at=spacing[worst]['at'],
                      pair_observations=sum(v['frames'] for v in spacing.values()),
                      below_threshold=sum(v['below'] for v in spacing.values()),
                      longest_below_s=max(v['worst'] for v in spacing.values()),
                      brothers_m=spacing['lakshmana-rama']['min'])
    return dict(mode='browser', summary=data, times=times, inputs=count, replay_captures=required,
                spacing=separation, active_frames=performance['all'], levels=performance['levels'])


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('labels', nargs='+')
    options = cli.parse_args()
    for label in options.labels:
        report = browser(label) if (EVIDENCE / label).is_dir() else native(label)
        (EVIDENCE / (label + '-result.json')).write_text(json.dumps(report, indent=2) + '\n')
        print(label, report['summary'])
        if 'spacing' in report:
            print(report['spacing'])
            print(report['active_frames'])
