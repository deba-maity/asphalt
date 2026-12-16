"""Read the exported movies at each chapter boundary, including the source audio tracks."""
import json
import re
import subprocess
from cut_review import EXPORT, CACHE, EVIDENCE, FFMPEG, run

def read(name):
    return json.loads((EVIDENCE/(name+'.json')).read_text())


def metadata(movie, expected, size, markers):
    result = subprocess.run([str(FFMPEG),'-nostdin','-hide_banner','-i',str(movie),
                             '-map','0:v:0','-map','0:a:0','-c','copy','-f','null','-'],
                            capture_output=True, check=True, text=True, errors='replace',
                            creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
    info = result.stderr.split('Stream mapping:')[0]
    assert re.search(r'Video: h264.*'+size,info) and re.search(r'Audio: aac',info), info[-1600:]
    tags = re.findall(r'Chapter #0:\d+: start ([0-9.]+), end ([0-9.]+)',info)
    assert len(tags)==len(markers), (tags,markers)
    for m,(start,end) in zip(markers,tags):
        assert abs(float(start)*1000-m['start_ms'])<2
        assert abs(float(end)*1000-m['end_ms'])<2
    assert movie.stat().st_size==expected['bytes']
    return dict(name=movie.name,dimensions=size,chapter_count=len(tags),seconds=expected['seconds'])


def check():
    pair = read('cast-paired')
    movie = read('cast-movie')
    full = read('cast-reel')
    data=[]
    for name,sz,key in [('Mithila-Cast-in-Motion','1280x720',full),('Mithila-Cast-Comparison','1920x600',pair),
                        ('Mithila-Wedding','1280x720',{'video':movie['wedding']}),
                        ('Mithila-Wedding-Comparison','2560x800',{'video':movie['comparison']})]:
        path=EXPORT/(name+'.mp4')
        chapters=key.get('chapters',[])
        info=metadata(path,key['video'],sz,chapters)
        print(info,flush=True)
        data.append(info)
        if name!='Mithila-Cast-in-Motion':
            continue
        for i,m in enumerate(chapters):
            for end,t in enumerate([m['start_ms']+150,m['end_ms']-150]):
                run('-ss',t*.001,'-threads',1,'-i',path,'-frames:v',1,'-vf','scale=448:-2','-q:v',2,
                    CACHE/('edge-%02d.jpg'%(2*i+end)))
    (EVIDENCE/'cast-playback.json').write_text(json.dumps(data,indent=2)+'\n')

if __name__=='__main__':
    check()
