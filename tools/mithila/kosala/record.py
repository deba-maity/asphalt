"""Bake the dialogue and timed mouth cues for The Empty Throne locally."""
import json
from pathlib import Path
import re
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1]))
import author_ramayana_dialogue as audio


def run():
    scenes = {}
    for line in (HERE/'verses.txt').read_text(encoding='utf8').splitlines():
        if not line or line.startswith('#'):
            continue
        if line.startswith('['):
            scene = line[1:-1]
            assert scene not in scenes
            scenes[scene] = []
        else:
            actor, text, gesture = line.split('|')
            scenes[scene].append([actor, text, f'kosala-{scene}-{len(scenes[scene])}', 0., gesture])
    audio.CAST.update({
        'Prince':('bm_george','am_michael',.574,1.051),
        'Ascetic':('bm_lewis','hm_psi',.423,1.012),
        'Father':('am_santa','hm_omega',.385,.929),
        'Mother':('bf_lily','hf_beta',.559,.912),
        'Valmiki':('bm_george','am_onyx',.33,.904),
        'Shatrughna':('am_michael','hm_psi',.21,1.053),
        'Vasishtha':('bm_george','hm_omega',.71,.88),
        'Guha':('am_onyx','hm_omega',.62,.99),
        'Sumantra':('bm_george','am_michael',.49,.94),
        'Kausalya':('bf_lily','hf_alpha',.46,.92),
        'Manthara':('bf_isabella','af_kore',.67,.96),
        'Dipika':('bf_alice','hf_beta',.42,1.02),
        'Warden':('am_michael','hm_psi',.51,1.03),
        'Trijata':('bm_fable','hm_omega',.43,.92),
        'Bharadvaja':('bm_george','hm_psi',.17,.89)
    })
    audio.NAMES.update({
        'Ganga':'ˈɡʌŋɡɑː','Guha':'ˈɡuːhə','Prayaga':'prəˈjɑːɡə',
        'Sumantra':'sʊˈmʌntrə','Mandakini':'mʌndɑːˈkɪniː',
        'Chitrakuta':'tʃɪtrəˈkuːtə','Yamuna':'ˈjʌmʊnə','Tamasa':'ˈtʌməsɑː',
        'Trijata':'trɪˈdʒɑːtə','Sarayu':'səˈrɑːjuː',
        'Nandigrama':'nʌndiˈɡrɑːmə'
    })
    audio.NAME_CASE = {k.casefold():v for k,v in audio.NAMES.items()}
    audio.PATTERN = re.compile(r'\b('+'|'.join(sorted(audio.NAMES,key=len,reverse=True))+r')\b',re.I)
    audio.parse=lambda: (('kosala-'+scene,i,row[0],row[1])
                          for scene,lines in scenes.items() for i,row in enumerate(lines))
    audio.main()
    sounds=json.loads((audio.OUT/'performances.json').read_text())
    for rows in scenes.values():
        for row in rows:
            row[3]=sounds[row[2]]['seconds']
    out=audio.OUT/'kosala.json'
    out.write_text(json.dumps(scenes,indent=1)+'\n',encoding='utf8')
    print(len(scenes),'scenes,',sum(map(len,scenes.values())),'lines,',
          sum(row[3] for rows in scenes.values() for row in rows),'seconds including branches')

if __name__=='__main__':
    run()
