"""Offline evening contact gallery. Review scores come from the human-visible three-view check."""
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
 return date,rows,selected
titles={'Rama':'Rama','Sita':'Sita','Lakshmana':'Lakshmana','RamaGroom':'Rama at the wedding','Ravana':'Ravana','Hanuman':'Hanuman','Kumbhakarna':'Kumbhakarna'}
captions={'Rama':'At full draw','Sita':'The bridal offering','Lakshmana':'On guard','RamaGroom':'The greeting','Ravana':'The court of Lanka','Hanuman':'A vow of service','Kumbhakarna':'The waking giant'}
def page(date,rows,selected,packed=False):
 lines=['''<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Ramayana · Character studies</title>
<style>
:root{color-scheme:dark;--ink:#fff2d7;--gold:#dfb575;--muted:#c6bbb2}
*{box-sizing:border-box}body{margin:0;background:#100f13;color:var(--ink);font:1rem/1.6 system-ui, sans-serif}
main{max-width:1260px;margin:auto;padding:4vw 3vw}header{max-width:840px}h1,h2{font:normal clamp(2.4rem,6vw,5.6rem)/1.09 Georgia,serif;letter-spacing:-.026em;margin:.25em 0}
h2{font-size:clamp(2rem,4vw,3rem)}small{font-size:.78rem;letter-spacing:.19em;text-transform:uppercase;color:var(--gold)}
a{color:var(--gold);text-underline-offset:.3rem}nav{display:flex;flex-wrap:wrap;gap:.45rem .75rem;padding-top:.5rem}nav a{padding:.24rem .7rem;border:1px solid #574335;border-radius:1.5rem;text-decoration:none}
a:hover,a:focus-visible{color:white;border-color:var(--gold)}article{margin-top:3em;padding-top:1.7em;border-top:1px solid #463832}
img{width:100%;height:auto;display:block;aspect-ratio:16/9;border-radius:.28em}
p,footer{color:var(--muted);max-width:56em}.row{display:flex;justify-content:space-between;align-items:baseline;gap:1em;flex-wrap:wrap;margin-bottom:.75em}
.row b{color:var(--gold);font-size:1.4em;font-weight:500}.nums{font-variant-numeric:tabular-nums;color:var(--muted);font-size:.94rem}footer{margin:4em 0}
</style></head><body><main id="top"><header>''']
 lines.append(f'<small>Ramayana &nbsp; / &nbsp; {date:%d %B %Y} &nbsp; / &nbsp; IST</small><h1>Character studies</h1>')
 lines.append(f'<p>{len(selected)} finished model previews from the Godot studio. Each view needs 9.5 for a lead or 9 for a supporting role. The lowest score sets the rating. These studies are separate from the playable campaign. Select a frame for the full resolution image.</p></header><nav aria-label="Models">')
 for item in selected:
  k=item['name']
  lines.append(f'<a href="#{k}">{escape(titles.get(k,k))}</a>')
 lines.append('</nav>')
 for i,item in enumerate(selected):
  k=item['name'];name=escape(titles.get(k,k));frame=escape(item['selected'])
  row=rows[k]
  lines.append(f'<article id="{k}"><small>{i+1:02d} &nbsp; / &nbsp; {escape(captions.get(k,"Model study"))}</small><div class="row"><h2>{name}</h2><b>{item["score"]:.1f} / 10</b></div>')
  lines.append(f'<a href="{frame}"><img loading="lazy" src="{frame}" alt="{name} in the Godot studio"></a>')
  numbers=' &nbsp; · &nbsp; '.join(key+' '+row[key] for key in ['Portrait','Three-quarter','Full body'])
  lines.append(f'<p class="nums">{numbers}</p><div class="row"><a href="#top">All studies</a>')
  if not packed:lines.append(f'<a href="Models/{k}.glb" download>Animated GLB</a>')
  lines.append('</div></article>')
 lines.append('<footer>Original game studies · The studio uses its own lighting and materials. Scale is adjusted for each composition. Ratings reflect visual judgement.</footer></main></body></html>')
 return '\n'.join(lines)
def main():
 date,rows,selected=edition()
 (out/'index.html').write_text(page(date,rows,selected),encoding='utf8')
 path=out/('Evening-'+date.strftime('%Y-%m-%d')+'.zip')
 temp=path.with_suffix('.building')
 with zipfile.ZipFile(temp,'w') as archive:
  archive.writestr('index.html',page(date,rows,selected,True))
  for entry in selected:archive.write(out/entry['selected'],entry['selected'])
 with zipfile.ZipFile(temp,'r') as archive:assert archive.testzip() is None
 temp.replace(path)
 print(path,len(selected),path.stat().st_size)
if __name__=='__main__':main()
