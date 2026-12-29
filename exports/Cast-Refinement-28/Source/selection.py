"""Offline gallery of character studies that passed all three visual checks."""
from pathlib import Path
from html import escape
import csv,json,datetime,zipfile,hashlib
out=Path(__file__).resolve().parent.parent
reports=out/'Reports'
def edition():
 result=json.loads((reports/'Evening.json').read_text(encoding='utf8'))
 date=datetime.datetime.fromisoformat(result['as_of_IST'])
 with (reports/'Review.csv').open(encoding='utf-8-sig') as f:rows={v['Model']:v for v in csv.DictReader(f)}
 selected=result['selected_for_chat']
 history={c['name']:c for c in (json.loads(line) for line in (reports/'Critique.jsonl').read_text(encoding='utf8').splitlines())}
 from review import fingerprint,meets_target
 for key in selected:
  name=key['name']
  assert history[name]['sha256']==fingerprint(name),name
  assert history[name]['finished'] and meets_target(name,history[name]['views']),name
  assert rows[name]['Art review']=='Passed' and key['score']==min(history[name]['views']),name
  assert key['selected']==f"Gallery/{name}-{history[name]['choice']}.png",name
  assert key['selected'].startswith('Gallery/'+name+'-')
  assert [float(rows[name][key]) for key in ('Portrait','Three-quarter','Full body')]==history[name]['views'],name
 expected = {k for k,v in rows.items() if v['Art review']=='Passed'}
 assert len(selected)==len(expected) and {v['name']for v in selected}==expected
 return date,rows,selected
titles={
    'RamaGroom':'Rama at the wedding','RamaKing':'Rama at the coronation',
    'SitaQueen':'Sita at the coronation','VanaraScout':'Vanara scout',
    'VanaraWorker':'Vanara builder','VanaraWarrior':'Vanara warrior',
    'PramathiVanara':'Pramathi of the vanaras','RakshasaCaptain':'Rakshasa captain',
    'HermitageShield':'Hermitage guard','HanumanAscetic':'Hanuman in disguise',
    'HermitageLancer':'Hermitage lancer','SpearGuard':'Spear guard'
}


def page(date,rows,selected,packed=False):
    # The portable gallery only includes the selected image. Local users
    # can inspect all three qualifying views or open the corresponding GLB.
    template = (out/'Source/studies.html').read_text(encoding='utf8')
    cards = []
    ordered = sorted(selected,key=lambda item:(-item['score'],-float(rows[item['name']]['Required'])))
    initial = {'START':'data:,','FIRST':'','GROUP':'','GLB':''}
    for item in ordered:
        name = item['name']
        row = rows[name]
        title = escape(titles.get(name,name))
        group = 'Lead' if float(row['Required'])==9.5 else 'Supporting'
        frame = escape(item['selected'])
        views = [row[k] for k in ('Portrait','Three-quarter','Full body')]
        score = str(item['score'])
        choice = int(Path(frame).stem.rsplit('-',1)[1])
        if not cards:
            initial.update(START=frame,FIRST=title,GROUP=group)
            if not packed:
                initial['GLB'] = f'<a id="model" href="Models/{escape(name)}.glb" download>Animated GLB &darr;</a>'
        cards.append(f'<a href="{frame}" data-name="{escape(name)}" data-choice="{choice}" '
                     f'data-group="{group}" data-scores="{escape(",".join(views))}">'
                     f'<img loading="lazy" alt="" src="{frame}"><div><b>{title}</b>'
                     f'<small>{group} &middot; {score} / 10</small></div></a>')
    values = dict(initial,MODE='packed' if packed else 'local',
                  COUNT=str(len(cards)),DATE=date.strftime('%d %B %Y'),
                  HIDDEN='' if cards else 'hidden',
                  EMPTY='' if cards else '<p>No model has cleared all three views yet.</p>',
                  CARDS='\n        '.join(cards))
    for k,value in values.items():
        template = template.replace('@@'+k+'@@',value)
    return template


def main():
 from review import digest
 date,rows,selected=edition()
 (out/'index.html').write_text(page(date,rows,selected),encoding='utf8')
 path=out/('Evening-'+date.strftime('%Y-%m-%d')+'.zip')
 temp=path.with_suffix('.building')
 with zipfile.ZipFile(temp,'w') as archive:
  archive.writestr('index.html',page(date,rows,selected,True))
  for entry in selected:archive.write(out/entry['selected'],entry['selected'])
 with zipfile.ZipFile(temp,'r') as archive:
  assert archive.testzip() is None
  for entry in selected:
   with archive.open(entry['selected']) as source:
    actual=hashlib.file_digest(source,'sha256').hexdigest()
   assert actual==digest(out/entry['selected']),entry['name']
 temp.replace(path)
 print(path,len(selected),path.stat().st_size)
if __name__=='__main__':main()
