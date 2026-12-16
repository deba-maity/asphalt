"""Position each pair on the same spoken cue and keep both performances at game speed."""
from argparse import ArgumentParser
from pathlib import Path
from cut_review import EXPORT, EVIDENCE, CACHE, run, validate
from cast_reel import TAKES, duration
import json
import subprocess

TITLES = {
    'road': 'RAM AND LAKSHMANA',
    'drummer': 'KETU AT THE FORD',
    'piper': 'MALINI ACROSS THE WATER',
    'audience': 'SITA AND JANAKA',
    'father': 'DASHARATHA AT DUSK',
    'wedding': 'RAM AND SITA'
}


def source(folder, name, count):
    path = EVIDENCE / folder
    assert not json.loads((path / 'errors.json').read_text())
    file = path / (name + '.webm')
    info = next(item for item in json.loads((path / 'takes.json').read_text()) if item['name'] == name)
    lines = [mark for mark in info['marks'] if mark['action'] in ('first line', 'line')]
    assert [line['line'] for line in lines] == list(range(count))
    times = [m['time']*.001 for m in lines]
    length = min(duration(file), info['duration_ms']*.001)
    if info['marks'][-1]['action'] == 'return':
        length = min(length, info['marks'][-1]['time']*.001-.09)
    head = .105 if name in ('road', 'audience') else 1.4
    return file, times, length, min(times[0], head)


def closing(which):
    entry = json.loads((EVIDENCE/'cast-movie.json').read_text())[which]
    path = EVIDENCE / entry['folder'] / 'wedding-after.webm'
    times = [n+entry.get('source_start_s', 0.) for n in entry['line_start_s'][6:]]
    return path, times, duration(path)-.07, .10


def pair(key, title, a, b):
    lead = min(a[3], b[3])
    seeks = [side[1][0]-lead for side in (a,b)]
    span = min(side[2]-start for side, start in zip((a,b),seeks))
    offsets = [round(y-seeks[1]-x+seeks[0], 3) for x,y in zip(a[1],b[1])]
    assert 7 < span < 32 and abs(offsets[0]) < .01, (key, span, offsets)
    frames = int(span * 30)
    print(key, frames, 'frames. Line offsets in seconds', offsets, flush=True)
    return dict(id=key, title=title, files=[a[0],b[0]], seeks=seeks, offsets=offsets, frames=frames)


def panel(index, label, caption, frames, dest):
    return (
        f'[{index}:v]setpts=PTS-STARTPTS,fps=30,scale=960:540:flags=lanczos,setsar=1,format=yuv420p,'
        f'tpad=stop_mode=clone:stop_duration=0.4,trim=end_frame={frames},setpts=PTS-STARTPTS,'
        'pad=960:600:0:60:color=0x09110f,drawbox=x=20:y=17:w=3:h=26:color=0xe6b775:t=fill,'
        f"drawtext=fontfile=georgia.ttf:text='{label}':x=37:y=(60-text_h)/2-2:fontsize=31:fontcolor=0xf6eacf,"
        f"drawtext=fontfile=segoeui.ttf:text='{caption}':x=w-text_w-24:y=(60-text_h)/2:fontsize=20:fontcolor=0xe6b775"
        f'[{dest}]'
    )

def compare(first, second, plan=False):
    takes = [pair(name, title, source(first,name,n), source(second,name,n)) for name,title,n in TAKES]
    takes.append(pair('wedding','Beside the sacred fire',closing('before'),closing('after')))
    inputs, filters, order = [], [], []
    chapters = [';FFMETADATA1']
    poster_times = [3.4, 5., 4.2, 12., 5., 6.2]
    pos = 0
    for i, item in enumerate(takes):
        for file, at in zip(item['files'],item['seeks']):
            inputs.extend(['-threads',1,'-ss',round(at,5),'-t',round(item['frames']/30+.12,5),'-i',file])
        frames = item['frames']
        span = frames/30
        item['files'] = [str(p.relative_to(EVIDENCE)) for p in item['files']]
        item['start_ms'] = round(pos*1000/30)
        pos += frames
        item['end_ms'] = round(pos*1000/30)
        chapters.append(f"[CHAPTER]\nTIMEBASE=1/1000\nSTART={item['start_ms']}\nEND={item['end_ms']}\ntitle={item['title']}")
        filters.append(panel(2*i, 'Before', TITLES[item['id']], frames, 'l'+str(i)))
        filters.append(panel(2*i+1, 'After', 'CHAPTER I    /    GAME AUDIO', frames, 'r'+str(i)))
        filters.append(f'[l{i}][r{i}]hstack=inputs=2:shortest=1[v{i}]')
        filters.append(f'[{2*i+1}:a]aresample=48000:first_pts=0,apad,atrim=duration={span:.6f},'
                       f'asetpts=PTS-STARTPTS,afade=t=in:d=0.025,afade=t=out:st={span-.068:.6f}:d=0.06[a{i}]')
        order.append(f'[v{i}][a{i}]')
    if plan:
        return
    filters.append(''.join(order)+f'concat=n={len(takes)}:v=1:a=1[film][voices]')
    marks = CACHE/'paired-chapters.txt'
    marks.write_text('\n'.join(chapters)+'\n', encoding='utf8')
    draft = CACHE/'paired-cast.mp4'
    run(*inputs, '-f', 'ffmetadata', '-i', marks, '-filter_complex_threads', 2,
        '-filter_complex',';'.join(filters), '-map','[film]', '-map','[voices]',
        '-map_chapters',len(takes)*2,'-metadata','title=Faces of Mithila | Before and after',
        '-threads',4,'-c:v','libx264','-preset','veryfast','-crf',18,'-pix_fmt','yuv420p',
        '-c:a','aac','-b:a','192k','-movflags','+faststart',draft)
    data = validate(draft, pos/30)
    for t, info in zip(poster_times, takes):
        run('-ss',round(info['start_ms']*.001+t,3),'-threads',2,'-i',draft,'-frames:v',1,
            '-vf','scale=1216:-2','-q:v',2,CACHE/('paired-'+info['id']+'.jpg'))
    out = EXPORT / 'Mithila-Cast-Comparison.mp4'
    draft.replace(out)
    (EVIDENCE/'cast-paired.json').write_text(json.dumps(dict(video=data,chapters=takes),indent=2)+'\n')
    print(out.name, data)


if __name__ == '__main__':
    p = ArgumentParser()
    p.add_argument('--first', default='cast-reel-before')
    p.add_argument('--second', default='cast-reel')
    p.add_argument('--plan',action='store_true')
    try:
        compare(**vars(p.parse_args()))
    except subprocess.CalledProcessError as e:
        print(e.stderr[-1200:])
        raise
