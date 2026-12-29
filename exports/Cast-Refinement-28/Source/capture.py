"""Capture real Godot viewports using short, isolated runs. Skip up-to-date frames."""
import os,sys,json,subprocess,time
from pathlib import Path as P
src=P(__file__).resolve().parent
out=src.parent;work=P(os.environ.get('CAST_STAGE_CACHE',"tools/cache/cast-review28")).resolve()
gallery=out/'Gallery'
roles=json.loads((out/'Cast.json').read_text(encoding='utf8'))
names=sys.argv[2:]
if not names:names=[r['name'] for r in roles]
marks=os.getenv("VIEWS","123")
pending=[]
for n in names:
 f=out/'Models'/(n+'.glb')
 if not f.is_file():continue
 if not os.getenv('RETAKE') and all((gallery/(n+'-'+i+'.png')).is_file() and (gallery/(n+'-'+i+'.png')).stat().st_mtime>f.stat().st_mtime for i in marks):continue
 pending.append(n)
os.environ['OUTPUT']=str(gallery.resolve());os.environ.setdefault('WIDTH','1600')
logs=work/'render_logs'
logs.mkdir(exist_ok=True,parents=True)
t0=time.time()
for start in range(0,len(pending),8):
 group=pending[start:start+8]
 log=logs/(group[0]+'.log')
 rc=subprocess.run([sys.executable,'-B',str(src/'silent.py'),sys.argv[1]]+group,
                   env=dict(os.environ,CAST_CAPTURE_LOG=str(log)),stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
 if rc.returncode or not log.is_file():
  sys.exit(rc.stdout[-1718:])
 text=log.read_text(encoding='utf8',errors='replace')
 if 'ERROR:' in text or text.count('Frame ')!=len(group)*len(marks):
  print(text[-1175:],flush=True);sys.exit(rc.stdout[-1718:])
 print(start+len(group),'of',len(pending),group[0],round(time.time()-t0,1),'s',flush=True)
