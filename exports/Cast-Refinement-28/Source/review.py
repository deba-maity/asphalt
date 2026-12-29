"""Record human judgements against specific model and capture bytes. Never award automatic scores."""
from pathlib import Path as P
import argparse,datetime,hashlib,csv,json,sys
src=P(__file__).resolve().parent
out=src.parent
reports=out/'Reports'
original=out.parent/'All-Cast-28'
departments=json.loads((src/'Departments.json').read_text(encoding='utf8'))
departments={name:group for group,names in departments.items() for name in names.split()}
major=set("""Rama Sita Lakshmana Ravana RamaGroom SitaCourtyard SitaForest RamaForest LakshmanaForest FalseSita RamaKing SitaQueen
Janaka Dasharatha Bharata Shatrughna BharataRegent Guha Sumantra HanumanAscetic Vibhishana Suparshva
Vishvamitra Gautama Parashurama Vasishtha Bharadvaja Valmiki Atri Sharabhanga Sutikshna Agastya Visitor
Malini Ketu Ahalya Kaikeyi Kausalya Sumitra Manthara Anasuya Shurpanakha Shabari Ruma Swayamprabha Mandodari TrijataLanka
Jatayu Maricha Kabandha Sampati Surasa Simhika Garuda Hanuman Vali Sugriva Tara Angada Jambavan Sushena Nala Nila Mainda Dvivida""".split())
major.update(n for n,g in departments.items()if g in ('champions','gods'))
roles=[x['name']for x in json.loads((out/'Cast.json').read_text(encoding='utf8'))]
assert set(roles)==set(departments)
def digest(f):
 with f.open('rb')as h:
  return hashlib.file_digest(h,'sha256').hexdigest()
def files(name):
 return [out/'Models'/(name+'.glb')]+[out/'Gallery'/(name+'-'+str(i)+'.png') for i in (1,2,3)]
def fingerprint(name):
 return [digest(p)for p in files(name)]
def asof():
 return datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=5,minutes=30))).isoformat(timespec='seconds')
def required(name):
 return 9.5 if name in major else 9

def meets_target(name,views):
 return len(views)==3 and all(required(name)<=float(value)<=10 for value in views)

def log(name,views,select,note,signoff):
 assert name in roles
 assert len(views)==3 and all(0<=float(s)<=10 for s in views)
 assert select in (1,2,3)
 paths=files(name)
 stamps=[p.stat().st_mtime_ns for p in paths]
 assert min(stamps[1:])>=stamps[0],name+' needs new captures'
 check=fingerprint(name)
 assert check[0]!=digest(original/'Models'/paths[0].name),name+' still has the original GLB'
 ok=meets_target(name,views)
 if signoff and not ok:raise ValueError(name+' has an outstanding view')
 entry={'name':name,'date':asof(),'sha256':check,'views':views,'choice':select,'notes':note,'finished':signoff}
 with (reports/'Critique.jsonl').open('a',encoding='utf8')as f:f.write(json.dumps(entry,ensure_ascii=False)+'\n')
def report():
 verdict=reports/'Critique.jsonl'
 checked={p['name']:p for p in map(json.loads,verdict.read_text(encoding='utf8').splitlines())}if verdict.exists() else {}
 ready=[]
 data=[];pending=0;full=0
 for n in roles:
  fileset=files(n)
  current=all(f.exists() and f.stat().st_mtime_ns>=fileset[0].stat().st_mtime_ns for f in fileset[1:])
  entry=checked.get(n)
  note='';scores=['','',''];best='';minimum=required(n)
  status='Needs review' if current else 'Awaiting current three views'
  if current:full+=1
  if entry and current and entry['sha256']==fingerprint(n):
   scores=[float(value) for value in entry['views']];note=entry['notes'];best=min(scores)
   status='Passed' if entry['finished'] and meets_target(n,scores) else 'Refining'
   if status=='Passed':
    ready.append({'name':n,'score':best,'selected':str(fileset[entry['choice']].relative_to(out).as_posix()),'notes':note})
  if status!='Passed':pending+=1
  data.append([n,departments[n],minimum,status,*scores,best,note])
 with (reports/'Review.csv').open('w',encoding='utf-8-sig',newline='')as f:
  w=csv.writer(f)
  columns=['Model','Group','Required','Art review','Portrait','Three-quarter','Full body','Lowest','Note']
  w.writerow(columns)
  w.writerows(data)
 first=['Lakshmana','Rama','Hanuman','Sita']
 def priority(row):
  if row[0] in first:return (0,first.index(row[0]))
  return (1 if row[0] in major else 2,row[-2] if row[-2]!='' else -1)
 with (reports/'Next-review.csv').open('w',encoding='utf-8-sig',newline='')as f:
  w=csv.writer(f)
  w.writerow(columns)
  w.writerows(sorted((row for row in data if row[3]!='Passed'),key=priority))
 stats={'as_of_IST':asof(),'models':len(roles),'current_three_views':full,'pending':pending,'passed':len(roles)-pending,'selected_for_chat':ready}
 (reports/'Evening.json').write_text(json.dumps(stats,ensure_ascii=False,indent=2),encoding='utf8')
 print({k:v for k,v in stats.items() if k!='selected_for_chat'},len(ready),'selected for chat')
if __name__=='__main__':
 p=argparse.ArgumentParser()
 p.add_argument('--entries')
 args=p.parse_args()
 if args.entries:
  for row in json.loads(P(args.entries).read_text(encoding='utf8')):log(*row)
 report()
