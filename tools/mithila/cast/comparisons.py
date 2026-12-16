"""Package original game captures in an offline, keyboard-usable comparison."""
from pathlib import Path
from html import escape
import argparse,json
from base64 import b64encode

ROOT=Path(__file__).resolve().parents[3]
SHOTS={
    'road-0':'The brothers on the road',
    'road-1':'Walking towards Mithila',
    'road-2':'Vishvamitra’s answer',
    'ford-0':'The river crossing',
    'ford-1-scene':'At the first arch',
    'city-3':'The procession',
    'court-0':'Palace courtyard',
    'janaka-0':'The king’s welcome',
    'vigil-3':'Evening lamps',
    'wedding-0':'Under the canopy',
    'wedding-1':'The wedding court',
    'wedding-2':'Sita speaks',
    'wedding-3':'Ram’s promise',
    'wedding-5':'Beside the fire',
    'wedding-8':'The joining of hands',
    'wedding-9':'The final vow'
}


def image(file,alt):
    s=b64encode(file.read_bytes()).decode('ascii')
    return f'<img alt="{escape(alt)}" src="data:image/jpeg;base64,{s}">'


def build(target,folder,heading,keys,reference='cast-base-16'):
    comparison=ROOT/'exports/ramayana-evidence'
    def sizes(folder):
        record=comparison/folder/'photos.json'
        if not record.exists():return {}
        return {row[0]:row[5] for row in json.loads(record.read_text()) if len(row)>5 and row[5]}
    def caption(table,key,label):
        if key not in table:return escape(label)
        w,h=table[key]
        return f'{escape(label)} · {w}×{h} render'
    before=sizes(reference)
    after=sizes(folder)
    rows=[]
    for key in keys:
        name=SHOTS[key]
        a=comparison/reference/(key+'.jpg')
        b=comparison/folder/(key+'.jpg')
        if not a.exists() or not b.exists():continue
        left=image(a,'Before this session. '+name)
        right=image(b,'Current build. '+name)
        rows.append(f'<section><h2>{name}</h2><div class="pair"><figure>{left}<figcaption>{caption(before,key,"Before")}</figcaption></figure><figure>{right}<figcaption>{caption(after,key,heading)}</figcaption></figure></div></section>')
    if not rows:raise ValueError('No matching release captures')
    html="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Ramayana · Chapter I · Cast comparisons</title>
<style>
*{box-sizing:border-box}body{margin:0 auto;max-width:1920px;background:#111815;color:#fff3d9;padding:clamp(16px,4vw,72px);font:17px/1.5 system-ui}
header{margin-bottom:2rem}h1,h2{font:normal clamp(25px,2.5vw,46px)/1.1 Georgia;margin:.4em 0}
h2{font-size:clamp(21px,2vw,32px)} p{max-width:69ch;color:#bac7bb}
section{padding:1.4rem 0;border-top:1px solid #675c47}
.pair{display:grid;gap:14px;grid-template-columns:repeat(2,minmax(0,1fr))}
figure{margin:0}img{display:block;width:100%;height:auto;cursor:zoom-in}
figcaption,small{display:block;margin:10px 0;color:#edc587;font-size:13px;text-transform:uppercase;letter-spacing:.16em}
button{color:#fff3d9;background:#2b4438;border:1px solid #ad9a70;border-radius:3px;padding:.65em 1em;font:inherit;cursor:pointer}
button:focus-visible,img:focus-visible{outline:2px solid white}
body.single .pair{grid-template-columns:1fr}
@media(max-width:800px){.pair{grid-template-columns:1fr}#stack{display:none}}
dialog{background:#101513;padding:0;border:0;max-width:98vw;max-height:99vh}dialog::backdrop{background:#000d}
dialog img{max-height:98vh;max-width:98vw;width:auto;cursor:zoom-out}
</style>
<header><small>Ramayana · Chapter I</small><h1>Mithila</h1>
<p>Each pair shows the same story beat in two playable builds. The camera and gestures can differ as the scene plays. Each caption gives the game's internal rendering size at capture. Select an image to enlarge it.</p>
<button id="stack">Stack full-width frames</button></header>
"""+''.join(rows)+"""
<dialog aria-label="Enlarged game capture"></dialog>
<script>
const dlg=document.querySelector('dialog')
for(const pic of document.querySelectorAll('figure img')){
 pic.tabIndex=0
 pic.setAttribute('role','button')
 pic.onclick=()=>{dlg.replaceChildren(pic.cloneNode());dlg.showModal()}
 pic.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();pic.click()}}
}
dlg.onclick=()=>dlg.close()
const stack=document.getElementById('stack')
stack.onclick=()=>stack.textContent=document.body.classList.toggle('single')?'Compare side by side':'Stack full-width frames'
</script></html>"""
    path=ROOT/'exports'/target
    path.write_text(html,encoding='utf8')
    print(path.name,len(rows),'pairs',path.stat().st_size)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('target')
    cli.add_argument('folder')
    cli.add_argument('heading')
    cli.add_argument('--shots',default=','.join(SHOTS))
    cli.add_argument('--reference',default='cast-base-16')
    a=cli.parse_args()
    build(a.target,a.folder,a.heading,a.shots.split(','),a.reference)
