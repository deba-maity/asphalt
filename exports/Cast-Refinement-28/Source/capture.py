"""Capture real Godot viewports using short, isolated runs. Skip up-to-date frames."""
import pathlib,os,sys,json,subprocess,time,shutil
from pathlib import Path as P
src=P(__file__).resolve().parent
out=src.parent;work=P("tools/cache/cast-review28").resolve()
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
logs.mkdir(exist_ok=True)
t0=time.time()
for start in range(0,len(pending),8):
 group=pending[start:start+8]
 rc=subprocess.run([sys.executable,'-B',str(src/'silent.py'),sys.argv[1]]+group,stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
 log=work/'native.log'
 text=log.read_text(encoding='utf8',errors='replace')
 shutil.copy2(log,logs/(group[0]+'.log'))
 if rc.returncode or 'ERROR:' in text or text.count('Frame ')!=len(group)*len(marks):
  print(text[-1175:],flush=True);sys.exit(rc.stdout[-1718:])
 print(start+len(group),'of',len(pending),group[0],round(time.time()-t0,1),'s',flush=True)
