"""Snapshot the content that corresponds to each visual and technical review."""
import csv,json,struct,zlib
from review import out,reports,files,roles,fingerprint,asof
def check_png(p):
 data=p.read_bytes()
 assert data[:8]==b'\x89PNG\r\n\x1a\n'
 off=8
 while off<len(data):
  size=int.from_bytes(data[off:off+4],'big')
  tag=data[off+4:off+8]
  end=off+8+size
  assert zlib.crc32(data[off+4:end])==int.from_bytes(data[end:end+4],'big'),p
  off=end+4
 assert tag==b'IEND' and off==len(data)
 return struct.unpack('>II',data[16:24])
def snapshot():
 result={}
 critique={i['name']:i for i in (json.loads(s) for s in (reports/'Critique.jsonl').read_text('utf8').splitlines())}
 checks={i['name']:i for i in json.loads((out/'Checks.json').read_text('utf8'))}
 with (reports/'Review.csv').open(encoding='utf-8-sig') as stream:
  decisions={i['Model']:i for i in csv.DictReader(stream)}
 assert len(checks)==len(decisions)==len(roles)
 for name in roles:
  model,*frames=files(name)
  log=critique[name]
  choice=decisions[name]
  technical=checks[model.name]
  assert technical['bytes']==model.stat().st_size and technical['errors']==0,model
  with model.open('rb') as f:assert struct.unpack('<4sII',f.read(12))==(b'glTF',2,technical['bytes'])
  assert log['sha256']==fingerprint(name) and float(choice['Lowest'])==min(log['views']),name
  assert all(p.stat().st_mtime_ns>=model.stat().st_mtime_ns for p in frames),name
  result[name]={'bytes':technical['bytes'],'sha256':log['sha256'],'resolution':[check_png(p) for p in frames],'decision':choice['Art review']}
 (reports/'Snapshot.json').write_text(json.dumps(dict(as_of_IST=asof(),models=result),indent=2),encoding='utf8')
 print('Checked',len(result),'models and',len(result)*3,'captures')
if __name__=='__main__':snapshot()
