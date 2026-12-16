"""Join gameplay takes in chapter order with their original voices and timing."""
import argparse
import json
import os
import re
import subprocess
from cut_review import CACHE, EVIDENCE, EXPORT, FFMPEG, run, validate

TAKES = [('road', 'On the road with Ram, Lakshmana and Vishvamitra', 4),
         ('drummer', 'Ketu at the river crossing', 4),
         ('piper', 'The reply from Malini', 4),
         ('audience', 'Sita and Janaka in the court', 4),
         ('father', 'Dasharatha arrives at dusk', 3)]
FLAGS = getattr(subprocess, 'CREATE_NO_WINDOW', 0)


def duration(path):
    job = subprocess.run([str(FFMPEG), '-hide_banner', '-nostdin', '-i', str(path),
                          '-map', '0', '-c', 'copy', '-f', 'null', '-'],
                         creationflags=FLAGS, capture_output=True,
                         text=True, errors='replace', check=True)
    time = re.findall(r'time=(\d+):(\d+):([\d.]+)', job.stderr)
    assert time and 'Audio: opus' in job.stderr and 'Video:' in job.stderr, path
    h, m, s = time[-1]
    return int(h)*3600 + int(m)*60 + float(s)


def assemble(preview, names):
    recordings = {}
    if not preview:
        for name in names:
            root = EVIDENCE / name
            for row in json.loads((root/'takes.json').read_text()):
                recordings[row['name']] = (root / (row['name']+'.webm'), row)
    clips = []
    for i, (key, title, n) in enumerate(TAKES):
        if preview:
            if i >= 2:
                break
            source = EVIDENCE / 'promise-newfilm02' / 'wedding-after.webm'
            clips.append((key, title, source, i * 8., 3.5))
        else:
            source, take = recordings[key]
            lines = [mark['line'] for mark in take['marks'] if mark['action'] in ('first line', 'line')]
            assert lines == list(range(n)), (key, lines)
            size = duration(source)
            assert abs(size - take['duration_ms']*.001) < .85, (size, take['duration_ms'])
            start = max(0., take.get('visible_ms', 0)*.001 - .075)
            # Keep the entire spoken exchange and cut before the next board.
            stop = min(size, take['duration_ms']*.001)
            if key in ('drummer', 'piper', 'father'):
                stop = min(stop, take['marks'][-1]['time']*.001 - .12)
            assert stop > start+8, key
            clips.append((key, title, source, start, stop-start))
    if not preview:
        filmed = json.loads((EVIDENCE / 'cast-movie.json').read_text())['after']
        source = EVIDENCE / filmed['folder'] / 'wedding-after.webm'
        first = filmed['line_start_s'][6] + filmed.get('source_start_s', 0)
        start = max(first-.13, 0.)
        clips.append(('wedding', 'Ram and Sita beside the fire', source, start, duration(source)-start-.05))
    inputs, graph, marks, manifest = [], [], [';FFMETADATA1'], []
    cursor = 0
    refs = []
    for i, (key, title, source, start, length) in enumerate(clips):
        # Round the cut to a video frame. Do not stretch the speech.
        frames = int(30*length)
        span = frames / 30
        begin = round(cursor*1000/30)
        end = round((cursor+frames)*1000/30)
        marks.append(f'[CHAPTER]\nTIMEBASE=1/1000\nSTART={begin}\nEND={end}\ntitle={title}')
        manifest.append(dict(id=key, title=title, start_ms=begin, end_ms=end,
                             source=source.parent.name, source_start_s=start))
        inputs.extend(['-threads', '1', '-ss', str(start), '-t', str(span + .15), '-i', str(source)])
        graph.append(f'[{i}:v]setpts=PTS-STARTPTS,fps=30,scale=1280:720:flags=lanczos,setsar=1,'
                     f'format=yuv420p,tpad=stop_mode=clone:stop_duration=0.5,trim=end_frame={frames},'
                     f'setpts=PTS-STARTPTS[v{i}]')
        graph.append(f'[{i}:a]aresample=48000:first_pts=0,apad,atrim=duration={span:.6f},'
                     f'asetpts=PTS-STARTPTS,afade=t=in:d=0.025,afade=t=out:st={span-.068:.6f}:d=0.06[a{i}]')
        refs.append(f'[v{i}][a{i}]')
        cursor += frames
    graph.append(''.join(refs)+f'concat=n={len(clips)}:v=1:a=1[film][voices]')
    table = CACHE / 'chapters.txt'
    table.write_text('\n'.join(marks)+'\n', encoding='utf8')
    out = CACHE / 'reel-preview.mp4' if preview else EXPORT / 'Mithila-Cast-in-Motion.mp4'
    run(*inputs, '-f', 'ffmetadata', '-i', table, '-filter_complex_threads', '2',
        '-filter_complex', ';'.join(graph), '-map', '[film]', '-map', '[voices]',
        '-map_chapters', len(clips), '-metadata', 'title=Faces of Mithila | Ramayana | Chapter I',
        '-c:v', 'libx264', '-threads', '3', '-preset', 'veryfast', '-crf', '18',
        '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', out)
    report = validate(out, cursor/30.)
    print(out.name, report, flush=True)
    for clip in manifest:
        t = clip['start_ms'] / 1000 + min((clip['end_ms'] - clip['start_ms']) * .00048, 9.)
        run('-ss', t, '-threads', '2', '-i', out, '-frames:v', '1', '-vf', 'scale=768:-2',
            '-q:v', '2', CACHE / ('reel-'+clip['id']+'.jpg'))
    if not preview:
        (EVIDENCE / 'cast-reel.json').write_text(json.dumps(dict(
            video=report, chapters=manifest), indent=2)+'\n')


if __name__ == '__main__':
    cli = argparse.ArgumentParser()
    cli.add_argument('--preview', action='store_true')
    cli.add_argument('folders', nargs='*', default=['cast-reel'])
    args = cli.parse_args()
    try:
        assemble(args.preview, args.folders)
    except subprocess.CalledProcessError as exc:
        print(exc.stderr[-1300:])
        raise
