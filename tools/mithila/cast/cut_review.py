"""Pair recordings from the frozen starting build and the published Chapter I build."""
import argparse
import json
import os
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[3]
EXPORT = ROOT / 'exports'
EVIDENCE = EXPORT / 'ramayana-evidence'
CACHE = ROOT / 'tools/cache/cast16'
FFMPEG = next((ROOT / 'tools/cache/video-review-libs/imageio_ffmpeg/binaries').glob('ffmpeg-*.exe'))
FONTS = Path(os.environ['WINDIR']) / 'Fonts'


def run(*cmd):
    result = subprocess.run(
        [str(FFMPEG), '-nostdin', '-hide_banner', '-loglevel', 'error', '-y', *map(str, cmd)],
        cwd=FONTS, creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0),
        check=True, capture_output=True, text=True, errors='replace')
    return result.stderr


def panel(index, head, caption):
    # Use a separate bar outside the image. Both game canvases remain fully visible.
    return (
        f'[{index}:v]fps=30,scale=1280:720:flags=lanczos,setsar=1,'
        'pad=1280:800:0:80:color=0x09110f,'
        'drawbox=x=28:y=23:w=3:h=34:color=0xe6b775:t=fill,'
        f"drawtext=fontfile=georgia.ttf:text='{head}':x=50:y=(80-text_h)/2-2:fontsize=40:fontcolor=0xf6eacf,"
        f"drawtext=fontfile=segoeui.ttf:text='{caption}':x=w-text_w-30:y=(80-text_h)/2:fontsize=24:fontcolor=0xe6b775"
        f'[v{index}]'
    )


def chapter_recording(label):
    directory = EVIDENCE / label
    source = directory / 'wedding-after.webm'
    report = json.loads((directory / 'performance.json').read_text())
    assert source.stat().st_size > 1_000_000
    assert set(x[1] for x in report) == {'wedding'}
    assert {x[2] for x in report} == set(range(10))
    cuts = [round(next(x[0] for x in report if x[2] == i) - report[0][0], 3) for i in range(10)]
    closest = min(x[3] for x in report if x[2] == 8)
    span = round(report[-1][0] - report[0][0], 3)
    assert 54.0 < span < 61.0 and closest < .085
    lead = directory/'prelude.json'
    offset = max(0., json.loads(lead.read_text())['lead_ms']/1000-.055) if lead.exists() else 0.
    return source, dict(folder=label, seconds=span, line_start_s=cuts, hand_marker_min_m=closest,
                        source_start_s=round(offset, 4))


def validate(file, duration):
    # Decode the complete file and check for stream corruption, silence and dropout.
    proc = subprocess.run(
        [str(FFMPEG), '-nostdin', '-hide_banner', '-loglevel', 'info', '-xerror',
         '-threads', '3', '-i', str(file), '-af', 'volumedetect', '-vf',
         'blackdetect=d=0.75:pix_th=0.07', '-f', 'null', '-'],
        creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0),
        capture_output=True, check=True, text=True, errors='replace')
    log = proc.stderr
    m = re.search(r'Duration: (\d+):(\d+):([\d.]+)', log)
    assert m and 'Audio: aac' in log and 'Video: h264' in log
    seconds = int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3])
    assert abs(seconds - duration) < .8, (seconds, duration)
    peak = float(re.search(r'max_volume: (-?[\d.]+) dB', log)[1])
    assert peak > -30
    assert 'black_start:' not in log
    return dict(bytes=file.stat().st_size, seconds=seconds, audio_peak_db=peak)


def make(preview=False, first='cast-clip-before', second='cast-clip-after'):
    before, early = chapter_recording('promise-newfilm02' if preview else first)
    after, late = chapter_recording('promise-newfilm02' if preview else second)
    old_seek = ['-ss', early['source_start_s']]
    new_seek = ['-ss', late['source_start_s']]
    drift = max(abs(a-b) for a, b in zip(early['line_start_s'], late['line_start_s']))
    print('Longest cut offset', round(drift, 3), 's', flush=True)
    out = CACHE / ('draft-review.mp4' if preview else 'Mithila-Wedding-Comparison.mp4')
    graph = ';'.join([panel(0, 'Before', 'MITHILA    /    THE WEDDING'),
                      panel(1, 'After', 'CHAPTER I    /    GAME AUDIO'),
                      '[v0][v1]hstack=inputs=2:shortest=1[v]'])
    settings = ['-threads', '4', '-c:v', 'libx264', '-preset', 'veryfast',
                '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '192k',
                '-movflags', '+faststart', '-shortest']
    limit = ['-t', '4.5'] if preview else []
    run('-threads', '2', *old_seek, '-i', before, '-threads', '2', *new_seek, '-i', after, '-filter_complex_threads',
        '2', '-filter_complex', graph, '-map', '[v]', '-map', '1:a:0', *settings, *limit, out)
    review = validate(out, 4.5 if preview else min(early['seconds'], late['seconds']))
    print(out.name, review, flush=True)
    if not preview:
        single = CACHE / 'Mithila-Wedding.mp4'
        run('-threads', '3', *new_seek, '-i', after, '-map', '0:v:0', '-map', '0:a:0', '-vf', 'fps=30',
            *settings, single)
        full = validate(single, late['seconds'])
        print(single.name, full, flush=True)
        single.replace(EXPORT/single.name)
        out=out.replace(EXPORT/out.name)
        (EVIDENCE / 'cast-movie.json').write_text(json.dumps(dict(
            before=early, after=late, max_line_offset_s=round(drift, 3),
            comparison=review, wedding=full), indent=2) + '\n')
    for t in ([2] if preview else [2, 7, 15, 21, 24, 30, 39, 43, 48, 53]):
        run('-ss', t, '-threads', '2', '-i', out, '-frames:v', '1', '-vf', 'scale=1216:-2',
            '-q:v', '2', CACHE / ('cut-check-%02d.jpg' % t))


if __name__ == '__main__':
    args = argparse.ArgumentParser()
    args.add_argument('--preview', action='store_true')
    try:
        args.add_argument('--first', default='cast-clip-before')
        args.add_argument('--second', default='cast-clip-after')
        make(**vars(args.parse_args()))
    except subprocess.CalledProcessError as exc:
        print(exc.stderr[-1500:])
        raise
