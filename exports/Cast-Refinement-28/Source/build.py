"""Assemble rehearsal GLBs in isolation. Usage: build.py [names ...] [--group person] [--resume]."""
from catalogue import *
from portrait import add_head,regalia,throat
from couture import signature
from props import perform
from fittings import fit_costume
import argparse,traceback,time,gc
def wardrobe(M,r):
 for g in M.j['meshes']:
  for prim in g['primitives']:
   mat=M.j['materials'][prim['material']];typ=mat['name'];pbr=mat.setdefault("pbrMetallicRoughness",{})
   if r.get('lead') and 'COLOR_0' in prim['attributes']:prim['extras']=dict(stage=dict(COLOR_0=prim['attributes']['COLOR_0']))
   if typ=='Skin':
    if r['kind']=='person' and r['sex']=='M' and 'COLOR_0' in prim['attributes']:
     # The portrait shader uses a hand mask in this chart. Keep it separate
     # from the portable, neutral colours consumed by other GLB viewers.
     M.hand_chart=prim['attributes']['COLOR_0']
    prim['attributes'].pop('COLOR_0',None)
    # The in-game skin sampler uses packed masks. Supply a portable skin material.
    if 'normalTexture' in mat:mat['normalTexture']['scale']=.18
    tone=([.407,.157,.074] if r['sex']=='M' else [.48,.209,.114])
    if r['face'] in ('dasharatha','janaka','malini','vishvamitra','ravana'):tone=[.375,.137,.067]
    pbr['baseColorFactor']=[min(1,c*r['shade']) for c in ([.91,.84,.82] if r['sex']=='M' else [1,.79,.70])]+[1.]
    x,y,z=M.arr(prim['attributes']['POSITION']).T
    shade=(1.-.24*np.exp(-((y-1.589)/.048)**2)-.12*np.exp(-((y-1.01)/.071)**2)-.24*np.exp(-((abs(x)-.191)/.075)**2-((y-1.332)/.064)**2))
    prim['attributes']['COLOR_0']=M.put(np.column_stack([shade,shade,shade]))
   if typ in ('RoadIndigo','Choli','Drape','HouseholdMantle','CourtSilk','RoadSaffron','CrimsonWrap','RoadJourneyBrocade'):
    # Diorama palette. The campaign normally supplies its drape colours in a shader.
    tone=r['sash'] if typ not in ('RoadSaffron','RoadJourneyBrocade','Choli') else r['skirt']
    patt=['leaf','bloom','star','seed','sun'][r['var']%5]
    tex=M.texture(fit/('silk-'+patt+'.webp'))
    pbr['baseColorTexture']={'index':tex}
    pbr['baseColorFactor']=[*np.clip(tint(tone)*.982,.008,1),1]
    pbr['roughnessFactor']=.59
    if typ in ('CourtSilk','Drape','RoadIndigo','RoadSaffron','Choli'):
     prim['attributes'].pop('COLOR_0',None)
   if typ in ('Jewellery','GoldFiligree','BraidedBindings','ChasedGold','WovenBorder','Goldwork','Diadem','KnotBinding'):
    pbr.update(metallicFactor=.56,roughnessFactor=.33,baseColorFactor=[1,.65,.215,1])
   if typ in ('Hair','SweptHair'):
    pbr.update(baseColorFactor=[min(1,x+r['grey']*.72) for x in [.27,.24,.23]]+[1],roughnessFactor=.64)
   if typ=='Diadem':
    d=prim["attributes"]
    label=M.arr(d['COLOR_0'])[:,0]
    colors=np.tile(tint('eaba78'),(len(label),1))
    colors[label>.34]=tint('fff1d6');colors[label>.54]=tint(r['gem']);colors[label>.79]=tint(r['sash'])
    pbr.update(baseColorFactor=[1,1,1,1])
    d['COLOR_0']=M.put(colors)
   if typ=='CarvedStone':pbr.update(baseColorFactor=[*tint(r['gem']),1],metallicFactor=.32,roughnessFactor=.23)
   if typ=='Garnet':pbr.update(baseColorFactor=[*tint(r['gem']),1])
def human(r):
 base=r['body']
 M=Model(a/('promise-'+base+'.glb'))
 M.idle('Watch')
 frame=M.attach()
 for nd in M.j['nodes']:
  remove_flowers=nd.get('name')=='WeddingFlowers' and r['name']!='RamaGroom'
  remove_quiver=nd.get('name')=='RiverKit' and (r['gear'] not in ('Archer','Hunter','Thunder') or r['name']=='Indra')
  if remove_flowers or remove_quiver:
   nd.pop('mesh',None);nd.pop('skin',None)
 from rasika import use
 if use(r):
  from Principals.tailor import cloth
  from court_sari import FIT,sew
  if r['name'] in FIT:
   sew(M)
  mesh=M.j['meshes'][0];saved=mesh['primitives']
  mesh['primitives']=[saved[0]]
  cloth(M,'Sita')
  mesh['primitives']=saved
 wardrobe(M,r)
 if r.get('lead'):
  from Principals.face import expression
  from Principals.action import acting
  lead=r['lead']
  idx=expression(M,lead,frame)
  face=M.j['meshes'][M.j['nodes'][idx]['mesh']]
  xyz=M.arr(face['primitives'][0]['attributes']['POSITION'])
  steps=np.linspace(0,5.2,64)
  names=face['extras']['targetNames']
  faces=np.array([[acting(lead,9.6*t/5.2).get(n,0.) for n in names] for t in steps])
  faces[-1]=faces[0]
  face['weights']=faces[0].tolist()
  M.track(idx,'weights',steps,faces.ravel())
  for mat in M.j['materials']:
   if mat['name']=='Skin':
    for prim in M.j['meshes'][0]['primitives']:
     if M.j['materials'][prim['material']] is mat:prim['attributes'].pop('COLOR_0',None)
  regalia(M,frame,r,xyz)
  throat(M,r)
  for mat in M.j['materials']:
   if mat['name'] in ('RoadIndigo','Choli','Drape','HouseholdMantle','CourtSilk','RoadSaffron','CrimsonWrap','RoadJourneyBrocade'):mat['name']='Loom '+mat['name']
 else:
  from rasika import build_head
  xyz=build_head(M,frame,r) if use(r) else add_head(M,frame,r,base)
  regalia(M,frame,r,xyz)
  throat(M,r)
 from coronation import pair
 pair(M,frame,r)
 signature(M,frame,r)
 fit_costume(M,r,frame)
 from teachers import teacher
 teacher(M,frame,r,xyz)
 from coif import queen
 queen(M,frame,r)
 from tailor import ear,dye
 ear(M,frame,r)
 dye(M,r)
 from vesture import dress
 dress(M,frame,r)
 from stature import physique
 physique(M,r)
 from armour import layers
 layers(M,r,frame)
 from barber import groom
 groom(M,frame,r,xyz)
 from court_fit import court,PRINCES
 court(M,r)
 from battle import FIGHTERS,prepare as prepare_fighter
 if r['name'] in FIGHTERS:prepare_fighter(M,r)
 from archers import CHARACTERS
 if r['name'] in CHARACTERS:
  from archers import fit as fit_archer
  fit_archer(M,r)
 from ashrama import prepare as prepare_teacher,WRAPS
 prepare_teacher(M,r)
 from village import VILLAGE,prepare as prepare_villager
 prepare_villager(M,r)
 from raj import palace
 palace(M,frame,r)
 from devata import divine
 divine(M,r,frame)
 from night import night
 night(M,frame,r)
 from safar import coiffure,working_clothes
 coiffure(M,r,frame)
 working_clothes(M,r,frame)
 from pilgrimage import robes
 robes(M,r)
 if r['kind']=='person' and r['sex']=='M':
  from inseam import trousers,greaves
  greaves(M,r['name'])
  trousers(M)
 if r['name'] in PRINCES or r['name'] in CHARACTERS or r['name'] in WRAPS or r['name'] in FIGHTERS or r['name'] in VILLAGE:
  from Principals.contact_light import shade
  shade(M)
 role='RestSita' if r['sex']=='F' else ('RestVishvamitra' if base=='vishvamitra' else 'RestJanaka' if r['face'] in ('janaka','dasharatha','ravana') else 'RestLakshmana' if r['face']=='lakshmana' else 'RestRama')
 from Principals.fingers import release
 if r['name']=='Kumbhakarna':
  from colossus import giant
  giant(M,frame)
 if use(r) and r['name'] in FIT:
  from court_sari import prepare
  prepare(M,r)
  from court_sari import FLOWERS
  perform(M,r,role,53 if r['name'] in ('Malini','GroveGuard') or r['name'] in FLOWERS else 25)
  if r['name']=='Sumitra':
   from Principals.anjali import press
   press(M,(2.6,1.3,0.,3.9),heel=.651)
  release(M,[0.,1.4,2.6,3.6])
 elif r['name']=='Kumbhakarna' or hasattr(M,'bow_style') or r['name'] in WRAPS or r.get('crest')=='halo' or r['name']=='Matali' or r['name'] in FIGHTERS or r['name'] in VILLAGE:
  from village import DRUMS
  perform(M,r,role,105 if hasattr(M,'planted') or r['name'] in DRUMS else 53)
  release(M,[0.,1.4,2.6,3.6])
 else:
  perform(M,r,role)
  if r['name']=='Shatrughna':
   release(M,[0.,1.4,2.6,3.6])
 if hasattr(M,'bow_style'):
  from Principals.contact import cylinder
  cylinder(M)
  release(M,[0.,1.4,2.6,3.6],fitted=True)
 if getattr(M,'sword',False):
  from Principals.contact import cylinder
  cylinder(M)
  if hasattr(M,'shield_offset'):cylinder(M,shield=True)
  if hasattr(M,'shaft_offset') or r['name']=='Shatrughna':
   release(M,[0.,1.4,2.6,3.6],fitted=True)
 if r['name']=='BharataRegent':
  from Principals.anjali import press
  press(M,(2.6,1.3,0.,3.9))
 if use(r):
  # These portraits have their own hair. Keep the border only on the garment.
  from braid_clasp import unbraided
  border=next(p for p in M.j['meshes'][0]['primitives']
              if M.j['materials'][p['material']]['name']=='WovenBorder')
  unbraided(M,border)
 return M
def scale(M,r):
 for idx in M.j['scenes'][0]['nodes'][:]:
  nd=M.j['nodes'][idx]
  if 'skin' in nd:continue
  for child in nd.get('children',[])[:]:
   if 'skin' in M.j['nodes'][child]:
    nd['children'].remove(child);M.j['scenes'][0]['nodes'].append(child)
  k=r['h'];w=r['w']
  factors=np.array([k*w,k,k*np.sqrt(w)])
  nd['scale']=(np.array(nd.get('scale',[1.]*3))*factors).tolist()
  nd['translation']=(np.array(nd.get('translation',[0.]*3))*factors-[0,.078*k if r['kind'] in ('person','ape') else 0,0]).tolist()
def assemble(r):
 if r.get('lead'):
  # Principal casts share their true rig, material masks and facial animation.
  # Run the other rig builder separately to keep its atelier imports isolated.
  import subprocess
  subprocess.run([sys.executable,'-B',str(src/'Principals'/'make.py'),r['name']],check=True,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
  return (models/(r['name']+'.glb')).stat().st_size
 if r['name']=='Hanuman':
  from vayu import wind
  M=wind(r)
 elif r['name'] in ('Angada','Vali','Sugriva','Tara'):
  from dynasty import dynasty
  M=dynasty(r)
 elif r['name']=='Jambavan':
  from riksaraja import bear
  M=bear(r)
 elif r['kind']=='ape':
  from searchers import formation
  M=formation(r)
 elif r['kind']=='person':M=human(r)
 elif r['kind'] in ('bird','ape','deer'):
  from fauna import companion
  M=companion(r)
 else:
  from wild import craft
  M=craft(r)
 scale(M,r)
 M.j['asset']['generator']='Ramayana | Cast workshop'
 M.j['scenes'][0].update(name=r['name'],extras={'brief':r['note'],'identity':r['name'],'chapter':int(r['book'])})
 f=models/(r['name']+'.glb')
 temp=f.with_suffix('.pending')
 size=M.save(temp)
 # A short-lived reader in the review process can hold the Windows file
 # handle. Retain the complete pending export until replacement succeeds.
 import time
 for retry in range(7):
  try:
   temp.replace(f)
   break
  except PermissionError:
   if retry==6:raise
   time.sleep(.06*2**retry)
 return size
if __name__=='__main__':
 p=argparse.ArgumentParser()
 p.add_argument('roles',nargs='*')
 p.add_argument('--resume',action='store_true')
 p.add_argument('--group',nargs='*')
 args=p.parse_args()
 fails=[];roles=catalogue()
 (out/'Cast.json').write_text(json.dumps(roles,indent=1,ensure_ascii=False),encoding='utf8')
 for r in roles:
  if r['kind']=='principal':continue
  if args.roles and r['name'] not in args.roles or args.group and r['kind'] not in args.group:continue
  if args.resume and (models/(r['name']+'.glb')).exists():continue
  try:
   mark=time.time();size=assemble(r)
   print(r['name'],round(size/1048576,1),'MB',round(time.time()-mark,2),'s',flush=True)
  except Exception:
   traceback.print_exc()
   fails.append(r['name'])
  gc.collect()
 if fails:sys.exit('Unfinished: '+', '.join(fails))
