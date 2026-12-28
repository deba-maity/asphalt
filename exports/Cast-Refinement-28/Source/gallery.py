"""Rebuild the portable cast browser and check the exported collection."""
from catalogue import *
import csv
from collections import Counter
def summary(r):
 name=r['name']
 path=models/(name+'.glb')
 with path.open("rb") as f:
  magic,version,length,n,kind=struct.unpack('<4s4I',f.read(20))
  assert magic==b'glTF' and version==2 and length==path.stat().st_size and kind==0x4e4f534a
  j=json.loads(f.read(n))
 tris=controls=skin=0
 for node in j['nodes']:
  if 'mesh' not in node:continue
  mesh=j['meshes'][node['mesh']]
  if 'skin' in node:skin+=1
  for pr in mesh['primitives']:
   if pr.get('mode',4)!=4:continue
   tris+=j['accessors'][pr.get('indices',pr['attributes']['POSITION'])]['count']//3
   controls=max(controls,len(pr.get('targets',[])))
 for i in range(1,4):
  with (out/'Gallery'/f'{name}-{i}.png').open('rb') as png:
   head=png.read(24)
   assert head[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack('>II',head[16:])[0]>=1280,name
 n=len(j.get('animations',[]))
 motion=(str(n)+' animation'+('s' if n!=1 else '')) if n else 'Static'
 family={'ape':'Vanaras and allies','bird':'Birds','smallbird':'Birds','person':'People and rakshasas','principal':'Principals','longarms':'Creatures','sea':'Creatures'}.get(r['kind'],'Animals')
 import re
 label=re.sub(r'(?<=[a-z])(?=[A-Z0-9])',' ',name)
 alias={'Lakshmana':'laxman lakshman','Rama':'shri ram','Ravana':'raavan ravan','Sita':'janaki maithili','Kaikeyi':'keikeyi','Kumbhakarna':'kunbhakaran kumbhakaran kumbhkaran','Shurpanakha':'surpanakha shurpanaka','Hanuman':'bajrangbali anjaneya','Jatayu':'jatayu jataayu','Vibhishana':'vibhishan','Vali':'bali','Indrajit':'meghnad meghanada'}.get(name,'')
 return dict(name=name,label=label,area=f"{r['book']:02d}  {r['group']}",family=family,note=r['note'],alias=alias,mb=round(length/1e6,2),motion=motion,tris=tris,controls=controls,skinnedMeshes=skin)
rows=[summary(r) for r in catalogue()]
profiles=out/"Reports"/"Profiles.json"
if profiles.exists():
 grouped=json.loads(read(profiles))
 for r in rows:r.update(grouped[r["name"]])
with (out/'Cast.csv').open('w',newline='',encoding='utf-8-sig') as f:
 writer=csv.writer(f)
 writer.writerow(['Name','Section','Group','Design','MB','Triangles','Animation','Max morph targets per mesh','Skinned meshes','Model','Portrait','Gesture','Full length'])
 for r in rows:
  name=r['name']
  writer.writerow([r[k] for k in ('label','area','family','note','mb','tris','motion','controls','skinnedMeshes')]+['Models/'+name+'.glb']+['Gallery/'+name+'-'+str(i)+'.png' for i in range(1,4)])
(out/'index.html').write_text(read(src/'catalogue.html').replace('__LIST__',json.dumps(rows,ensure_ascii=False).replace('</','<\\/')),encoding='utf8')
checks=json.loads(read(out/'Checks.json'))
assert {r['name']+'.glb' for r in rows}=={a['name'] for a in checks}
assert all((models/a['name']).stat().st_size==a['bytes'] for a in checks)
parts=[f"Cast collection  ·  {len(rows)} standalone GLBs",f"{len(rows)*3} studio PNGs read at 1280 pixels wide or above.",f"Khronos glTF Validator found {sum(a['errors'] for a in checks)} errors and {sum(a['warnings'] for a in checks)} warnings. See Checks.json for asset details.",'','Counts include costumes and reusable roles. Triangle counts include instanced meshes. The largest morph set is reported per model.','The studio views use Godot. The scene lighting, poses and costumes in the story can differ.','']
parts+=[f'{k}  ·  {v}' for k,v in Counter(r["family"] for r in rows).items()]
(out/'Reports'/'verification.txt').write_text('\n'.join(parts),encoding='utf8')
print(*parts[:3],Counter(r['motion'] for r in rows))
