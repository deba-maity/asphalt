"""Inspect the encoded frame timestamps before the review movie is resampled."""
from pathlib import Path
import json
import re
import subprocess
import sys
from cut_review import EVIDENCE, FFMPEG
from measure_cut import timing


def inspect(clip):
    proc = subprocess.run([str(FFMPEG), '-nostdin', '-hide_banner', '-i', str(clip), '-map', '0:v:0',
                           '-c', 'copy', '-f', 'framecrc', '-'], capture_output=True, check=True,
                          text=True, errors='replace', creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
    unit = re.search(r'#tb 0: (\d+)/(\d+)', proc.stdout)
    tick = 1000 * int(unit[1]) / int(unit[2])
    pts = sorted(int(line.split(',')[2]) for line in proc.stdout.splitlines() if line.startswith('0,'))
    offset = 0.
    if (clip.parent/'prelude.json').exists():
        offset = json.loads((clip.parent/'prelude.json').read_text())['lead_ms']
    if (clip.parent/'takes.json').exists():
        meta = next(row for row in json.loads((clip.parent/'takes.json').read_text()) if row['name']==clip.stem)
        offset = meta.get('visible_ms',0.)
    pts = [t for t in pts if t*tick>=offset]
    gaps = [round((b-a)*tick, 2) for a, b in zip(pts, pts[1:])]
    result = timing(gaps)
    result['lead_ms'] = round(offset)
    result['first_frame_ms'] = round(pts[0]*tick-offset)
    result['over_150_at_s'] = [round((pts[n]*tick-offset)*.001,3) for n, span in enumerate(gaps) if span>150]
    return result


if __name__ == '__main__':
    for name in sys.argv[1:]:
        paths = list((EVIDENCE/name).glob('*.webm'))
        assert paths
        details = {c.name: inspect(c) for c in paths}
        for k, v in details.items():
            print(name, k, v)
        (EVIDENCE/name/'movie-intervals.json').write_text(json.dumps(details,indent=2)+'\n')
