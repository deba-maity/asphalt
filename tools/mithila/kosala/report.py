"""Check the results of a complete Chapter II browser route, including its ending."""
from collections import Counter
from hashlib import file_digest, sha256
import re
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
EVIDENCE = ROOT / 'exports/ramayana-evidence'


def data(file):
    return json.loads(file.read_bytes())


def check(name, audit):
    folder = EVIDENCE / name
    steps = data(ROOT / 'ramayana/voices/kosala-ways.json')['areas']
    expected = [f'{area}-{n}' for area, chapter in steps.items() for n in range(len(chapter['legs']))]
    events = [json.loads(row) for row in (folder / 'events.jsonl').read_text(encoding='utf8').splitlines()]
    times = data(folder / 'timestamps.json')
    assert list(times) == expected, set(expected).symmetric_difference(times)
    assert [e['name'][5:] for e in events if e['name'].startswith('mark-')] == expected
    assert events[0]['name'] == 'first-frame' and events[-1]['name'] == 'ending'
    summary = data(folder / 'play.json')
    assert summary['objectives'] == len(expected)
    assert not data(folder / 'errors.json')
    assert (folder / 'after.jpg').is_file()
    pauses = data(folder / 'pauses.json')
    tests = Counter(p['name'] for p in pauses)
    if audit:
        assert tests == {'map': 10, 'reload': 8, 'retry': 3}, tests
    # A retry may repeat the approach and dialogue. The wall time below
    # includes that repetition and any loading between locations.
    travel = events[-1]['wall'] - summary['first'] - sum(p['seconds'] for p in pauses)
    print(name, 'touch' if summary['touch'] else 'keyboard', 'run' if summary['run'] else 'walk')
    print(f"  {summary['objectives']} objectives, {summary['scenes']} scenes seen, {tests}")
    print(f"  {summary['seconds']:.1f}s from ready title, {travel:.1f}s without setup or QA pauses, "
          f"{summary['played']:.1f}s control, {summary['films']:.1f}s directed")
    selected = next(e['actions'] for e in reversed(events) if e.get('actions') and 'supply' in e['actions'])
    east = selected['road'] == 'flowers'
    route = [selected[k] for k in ['road', 'meal', 'ascent', 'hearth', 'supply']]
    assert route == (['flowers', 'figs', 'The high pass', 'water', 'wagon'] if east else
                     ['quay', 'venison', 'Bamboo path', 'antelope', 'barge']), route
    assert selected['archery'] >= 3 and selected['herd'] and selected['parents']
    print('  ' + ' / '.join(route))
    groups = data(folder / 'metrics.json')
    performance = {}
    for part in ['roam', 'range', 'scene', 'activity']:
        sets = [row for key, row in groups.items() if key.endswith('-' + part)]
        frames = sum(row['n'] for row in sets)
        if not frames:
            continue
        rate = frames / sum(row['n'] / row['fps'] for row in sets)
        tail = max(row['p95'] for row in sets)
        worst = max(row['worst'] for row in sets)
        stutters = sum(row['over100'] for row in sets)
        performance[part] = dict(samples=frames, estimated_fps=round(rate, 1),
                                 highest_area_p95_ms=tail, worst_ms=worst, over_100_ms=stutters)
        print(f'  {part:9} {frames:6} frames at ~{rate:.1f} fps · highest area p95 {tail:.1f} ms · '
              f'max {worst:.1f} ms · {stutters} over 100 ms')
    launch = (folder / 'sample.log').read_text(encoding='utf8', errors='replace')
    screen = re.search(r'Controls (touch|keyboard) (\d+) x (\d+)', launch)
    return dict(controls=screen[1], viewport=[int(screen[2]),int(screen[3])],
                pace='sprint' if summary['run'] else 'walk', skipped=summary['quick'],
                route=route, objectives=summary['objectives'], scenes=summary['scenes'],
                checks=dict(tests), testing_s=round(sum(p['seconds'] for p in pauses),2),
                ready_title_to_end_s=round(summary['seconds'],2),
                journey_s=round(travel,2), control_s=round(summary['played'],2),
                directed_s=round(summary['films'],2), timing=performance)


def native(direction):
    path = ROOT / 'tools/logs' / f'kosala-verify-{direction}.log'
    body = path.read_text(encoding='utf-8-sig')
    assert not re.search(r'^(?:ERROR|SCRIPT ERROR|FAIL|WARNING)',body,re.M)
    reloads = re.findall(r'^  REOPEN verified (\S+)', body, re.M)
    replays = re.search(r'^OK revisits=(\d+) final checks=(\d+)', body, re.M)
    complete = re.search(r'^OK time=([\d.]+) control=([\d.]+) cinema=([\d.]+) distance=([\d.]+).*scenes=(\d+) shots=(\d+)', body, re.M)
    assert len(set(reloads)) == 18 and replays and int(replays[1]) == 16 and complete
    assert 'ROAD totals 17 conversations, 36 lines' in body
    return dict(checks=int(replays[2]), checkpoint_reloads=len(reloads),
                revisits=int(replays[1]), simulated_s=round(float(complete[1]),2),
                control_s=round(float(complete[2]),2), directed_s=round(float(complete[3]),2),
                scenes=int(complete[5]), arrows=int(complete[6]))


FORKS = {
    'road': ('quay', 'flowers'),
    'meal': ('venison', 'figs'),
    'ascent': ('Bamboo path', 'The high pass'),
    'hearth': ('antelope', 'water'),
    'supply': ('barge', 'wagon')
}


def sweep_case(bits, steps):
    path = ROOT / 'tools/logs' / f'kosala-routes-{bits}.log'
    body = path.read_text(encoding='utf-8-sig')
    assert f'"--branches={bits}"' in body and '"--skip"' in body and '"--warp"' in body
    assert not re.search(r'^(?:ERROR|SCRIPT ERROR|FAIL|WARNING)', body, re.M)
    arrivals = list(re.finditer(r'^ARRIVAL (\w+) ', body, re.M))
    assert [match[1] for match in arrivals] == list(steps)
    for index, arrival in enumerate(arrivals):
        area = arrival[1]
        start = arrival.end()
        end = arrivals[index + 1].start() if index + 1 < len(arrivals) else len(body)
        marks = [int(s) for s in re.findall(r'^  MARK (\d+) ', body[start:end], re.M)]
        # The last mark is the transition out of the location.
        assert marks == list(range(len(steps[area]['legs']) + 1)), (area, marks)
    matches = re.search(r'^FINISH choices (.*)$', body, re.M)
    selected = json.loads(matches[1].replace('&"', '"'))
    for key, bit in zip(FORKS, bits, strict=True):
        assert selected[key] == FORKS[key][int(bit)], (bits, key, selected.get(key))
    assert selected['archery'] >= 3 and all(selected[key] for key in [
        'herd', 'drive', 'quiet', 'ford', 'decoy', 'boat', 'raft', 'roof', 'parents', 'fruit', selected['supply']
    ])
    assert 'ROAD totals 17 conversations, 36 lines' in body
    assert 'LOG saved 105 scenes including walking' in body
    total = re.search(r'^OK time=.* marks=(\d+) scenes=88 shots=3$', body, re.M)
    return int(total[1])


def sweep():
    steps = data(ROOT / 'ramayana/voices/kosala-ways.json')['areas']
    checks = {}
    for number in range(32):
        bits = f'{number:05b}'
        checks[bits] = sweep_case(bits, steps)
    print('Verified', len(checks), 'routes with', sum(checks.values()), 'checks')
    return dict(mode='accelerated, skip scenes', alternatives=FORKS,
                objectives_per_route=sum(len(area['legs']) for area in steps.values()),
                checks_by_route=checks)


def save_report(tours, combinations, touch_page=None, keyboard_page=None):
    files = data(EVIDENCE / 'cast-public-manifest.json')
    contents = (EVIDENCE / 'cast-windows.sha256').read_text().splitlines()
    hashes = {row.split('  ', 1)[1]:row.split('  ', 1)[0] for row in contents}
    for name, digest in hashes.items():
        with (ROOT / 'exports' / name).open('rb') as stream:
            assert digest == file_digest(stream,'sha256').hexdigest()
    assert sha256((ROOT/'exports/ramayana-pages-compact/index.html').read_bytes()).hexdigest() == files['index.html']['sha256']
    assert len(tours)==2 and {t['controls'] for t in tours}=={'keyboard','touch'}
    touch = next(t for t in tours if t['controls']=='touch')
    assert touch['checks']=={'map':10,'reload':8,'retry':3}
    assert not any(t['skipped'] for t in tours)
    for tour in tours:
        tour['page_sha256'] = files['index.html']['sha256']
    for controls, digest in [('touch', touch_page), ('keyboard', keyboard_page)]:
        if digest:
            assert re.fullmatch('[0-9a-f]{64}',digest)
            next(t for t in tours if t['controls']==controls)['page_sha256'] = digest
    payload = dict(chapter='The empty throne', engine='Godot 4.7.2', source='Automated verification',
                   page=files['index.html']['sha256'], public_files=len(files),
                   transfer_bytes=sum(v['bytes'] for v in files.values()),
                   windows=hashes, browser=tours,
                   windows_pack={s:native(s) for s in ('west','east')})
    if combinations:
        payload['route_sweep'] = combinations
    target = ROOT / 'docs/evidence/ramayana/ayodhya.json'
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(json.dumps(payload,indent=2)+'\n',encoding='utf8',newline='\n')
    print('Release evidence saved',target.name)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('labels', nargs='*')
    parser.add_argument('--sweep', action='store_true', help='Check all 32 sets of choices from verify.ps1 -Sweep')
    parser.add_argument('--audit', action='store_true', help='Require map, retry and reload tests on each run')
    parser.add_argument('--keyboard-page', help='Page digest when the keyboard timing used an earlier loading page')
    parser.add_argument('--touch-page', help='Page digest when the touch timing was measured before the last fix')
    parser.add_argument('--release',action='store_true',help='Write the two complete browser runs and Windows pack checks')
    args = parser.parse_args()
    if not args.labels and not args.sweep:
        parser.error('Provide browser labels or --sweep')
    combinations = sweep() if args.sweep else None
    results = [check(label,args.audit) for label in args.labels]
    if args.release:
        save_report(results,combinations,args.touch_page,args.keyboard_page)
