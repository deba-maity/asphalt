"""Save the four local evening records only after a matching studio run."""
import argparse
import csv
import json
import shutil
import zipfile
from pathlib import Path

from audit import check_png
from review import digest, files, out, reports, roles
from selection import edition


def check_stage(proof):
    log = proof.with_suffix('.log').read_text(encoding='utf8').splitlines()
    loaded = [line.split()[1] for line in log if line.startswith('Loaded ')]
    if (sorted(loaded) != sorted(roles) or f'Verified {len(roles)} actors' not in log
            or any('ERROR:' in line for line in log)):
        raise ValueError('Incomplete or failed Godot studio run')
    for name in roles:
        frame = proof / (name + '-ui.png')
        if frame.stat().st_mtime_ns < files(name)[0].stat().st_mtime_ns:
            raise ValueError(f'The check predates the latest {name} model')
        if min(check_png(frame)) <= 0:
            raise ValueError(f'Empty proof for {name}')


def save(proof):
    if not __debug__:
        raise RuntimeError('Run with assertions enabled for the PNG and gallery checks')
    date, rows, selected = edition()
    stamp = date.date().isoformat()
    check_stage(proof)
    records = [out / 'Checks.json', reports / 'Snapshot.json',
               reports / 'Review.csv', reports / 'Evening.json']
    checks = json.loads(records[0].read_text(encoding='utf8'))
    snap = json.loads(records[1].read_text(encoding='utf8'))['models']
    current = json.loads(records[3].read_text(encoding='utf8'))
    with (reports / 'Next-review.csv').open(encoding='utf-8-sig') as stream:
        queue = [row['Model'] for row in csv.DictReader(stream)]
    pending = [name for name, row in rows.items() if row['Art review'] == 'Refining']
    if (set(rows) != set(roles) or set(snap) != set(rows)
            or sorted(queue) != sorted(pending) or len(queue) != current['pending']
            or len(selected) != current['passed'] or len(queue) + len(selected) != len(rows)
            or current['current_three_views'] != len(rows)):
        raise ValueError('Review queue, accepted images and roster do not agree')
    if (sorted(x['name'] for x in checks) != sorted(n + '.glb' for n in roles)
            or any(x['errors'] or x['warnings'] for x in checks)):
        raise ValueError('Check every GLB for errors and warnings before saving')
    for record in checks:
        name = Path(record['name']).stem
        model, *shots = files(name)
        if (record['bytes'] != model.stat().st_size
                or snap[name]['decision'] != rows[name]['Art review']
                or snap[name]['sha256'] != [digest(p) for p in [model, *shots]]):
            raise ValueError(f'The snapshot is stale for {name}')
    with zipfile.ZipFile(out / f'Evening-{stamp}.zip') as archive:
        expected = ['index.html'] + [entry['selected'] for entry in selected]
        if sorted(archive.namelist()) != sorted(expected) or archive.testzip() is not None:
            raise ValueError('The evening gallery is incomplete')
        for entry in selected:
            path = entry['selected']
            if archive.read(path) != (out / path).read_bytes():
                raise ValueError(f'Stale image in gallery at {path}')
    destination = reports / stamp
    if destination.exists():
        if any((destination / p.name).read_bytes() != p.read_bytes() for p in records):
            raise FileExistsError(f'Keeping the existing dated review in {destination}')
    else:
        destination.mkdir()
        for p in records:
            shutil.copy2(p, destination / p.name)
    print(destination, len(rows), 'models,', len(selected), 'selected,', len(queue), 'open')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('proof', type=Path, help='Godot --proof folder with a sibling .log')
    save(parser.parse_args().proof)
