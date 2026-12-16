"""Build a portable index for the four recordings with local chapter selection."""
from base64 import b64encode
from pathlib import Path
import json
import re
from cut_review import CACHE, EVIDENCE, EXPORT, run

STORY = [
 ('Brothers on the road','Ram, Lakshmana and Vishvamitra','Lakshmana asks about the journey. Look for the change in the brothers’ expressions as the camera returns to the road.',3.45),
 ('Ketu at the ford','Ketu at the river crossing','Follow Ram up to the drummer. Ketu turns to explain what happened to the procession.',10.15),
 ('Malini listens','A call across the water','Watch how Malini lifts her hand and listens before she replies.',4.1),
 ('Sita in court','Sita speaks to Janaka','Sita watches Ram while the court listens. Compare her hand movements, expression and sari with the wedding scene.',12.1),
 ('Dasharatha arrives','The evening procession','Watch the light on Dasharatha’s face and crown as he turns towards the couple.',5.4),
 ('The wedding','Ram and Sita beside the fire','The families fall quiet. Watch their eyes, hands and wedding garlands. Choose Full wedding for the whole ceremony.',6.2),
]
CEREMONY = [
 ('Both families','Two families gather','The opening view takes in the family groups, the flowers and the lamps around the canopy.',0,2.),
 ('Janaka’s blessing','A father’s blessing','Watch Janaka’s gesture as he asks the couple to listen to one another.',1,2.),
 ('A shared promise','Sita and Ram exchange promises','Sita speaks first. The reverse angle gives Ram time to listen and answer.',2,2.5),
 ('Around the fire','The first steps together','Sita reaches out and they move around the fire. Look for the different movement of the veil, hair and garlands.',4,5.8),
 ('A quiet exchange','What would you have me remember?','Both faces come into view as they speak more quietly.',6,1.6),
 ('Joined hands','The final vow','Watch where their hands meet and how they lower their heads towards the fire.',8,3.),
]


def read(name):
    return json.loads((EVIDENCE/(name+'.json')).read_text())


def dialogue():
    project=EXPORT.parent/'ramayana'
    filmed=read('cast-movie')['after']
    lines=(project/'scripts/story.gd').read_text(encoding='utf8')
    def conversation(k):
        body=lines.split('"'+k+'":["mithila"',1)[1].split(']]]',1)[0]+']'
        return [json.loads(s) for s in re.findall(r'\["[^"]*","[^"]*",[\d.]+\]',body)]
    process=json.loads((project/'voices/procession.json').read_text(encoding='utf8'))
    words={'road':conversation('road'),'audience':conversation('janaka'),'drummer':process['drummer'],
           'father':process['father'],'piper':process['sister'],'wedding':conversation('wedding')}
    assert [len(words[k]) for k in ['road','drummer','piper','audience','father','wedding']]==[4,4,4,4,3,10]
    takes={i['name']:i for i in read('cast-reel/takes')}
    def table(group,source):
        sheet=[]
        def insert(at, text, finish):
            assert len(text)==len(at)
            for start,end,row in zip(at,at[1:]+[finish],text):
                if not row[1]:
                    continue
                assert end>start
                sheet.append([round(start,3),round(end,3),row[0],row[1]])
        if group.startswith('wedding'):
            insert(filmed['line_start_s'],words['wedding'],filmed['seconds'])
            assert len(sheet)==8
        else:
            for scene in source['chapters']:
                name=scene['id']
                seek=scene['seeks'][1] if group.endswith('Pair') else scene['source_start_s']
                base=scene['start_ms']*.001
                if name=='wedding':
                    at=[v+filmed['source_start_s'] for v in filmed['line_start_s'][6:]]
                    text=words[name][6:]
                else:
                    at=[m['time']*.001 for m in takes[name]['marks'] if m['action'] in ('first line','line')]
                    text=words[name]
                insert([base+max(v-seek,0) for v in at],text,scene['end_ms']*.001)
            assert len(sheet)==22
        assert all(a[1]<=b[0] for a,b in zip(sheet,sheet[1:]))
        return sheet
    return table


def make():
    cues=dialogue()
    data={'images':{}}
    ceremony=read('cast-movie')
    for group,source,table,file in [
            ('cast',read('cast-reel'),STORY,'Mithila-Cast-in-Motion.mp4'),
            ('castPair',read('cast-paired'),STORY,'Mithila-Cast-Comparison.mp4'),
            ('wedding',ceremony,CEREMONY,'Mithila-Wedding.mp4'),
            ('weddingPair',ceremony,CEREMONY,'Mithila-Wedding-Comparison.mp4')]:
        scenes=[]
        for i, row in enumerate(table):
            key=group.replace('Pair','')+str(i)
            start=source['chapters'][i]['start_ms']*.001 if table==STORY else source['after']['line_start_s'][row[3]]
            if key not in data['images']:
                photo=CACHE/('watch-'+key+'.jpg')
                run('-threads','2','-ss',start+row[-1],'-i',EXPORT/file,'-frames:v','1','-q:v','3',
                    '-vf','scale=768:432',photo)
                data['images'][key]='data:image/jpeg;base64,'+b64encode(photo.read_bytes()).decode('ascii')
            scenes.append(dict(short=row[0],title=row[1],note=row[2],start=round(start,3),picture=key))
        data[group]=dict(file=file,scenes=scenes,cues=cues(group,source))
    body=Path(__file__).with_suffix('.html').read_text(encoding='utf8')
    assert body.count('[[MOTION]]')==1
    out=EXPORT/'Mithila-Review.html'
    out.write_text(body.replace('[[MOTION]]',json.dumps(data,separators=(',',':'),ensure_ascii=False)),encoding='utf8')
    print(out.name,out.stat().st_size)


if __name__=='__main__':
    make()
