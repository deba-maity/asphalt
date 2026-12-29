"""Mesh fittings for the company's travelling clothes, ornaments and armour."""
from action import *
from jewels import guard, colours, signet
from functools import lru_cache
@lru_cache(None)
def pack(name):return gl(m/(name+'.glb'))
LOCK='kosala/kosala-locks'
LOOM='kosala/kosala-handloom'
PLATE='dandaka/dandaka-captains'
TAT='promise/promise-tataka-guard'
GUEST='dandaka/dandaka-visitor'
SHAFTS={'Staff','Spear','Lance','Mace','Colossus','Trident','Banner','Sword','Axe','Oarsman','Thunder','Smith','Archer','General','Sky','Fire','Sea','Mountain','Sling','Shield','Hunter'}
def fit_piece(M,packname,name,bone='Head',space='local',dye=None):
 j,buf=pack(packname)
 m1=next(me for me in j['meshes'] if me['name']==name)
 p=m1['primitives'][0];a1=p['attributes']
 q=get(j,buf,a1['POSITION']).copy()
 n=get(j,buf,a1['NORMAL'])
 idx=get(j,buf,p['indices'])
 color=get(j,buf,a1['COLOR_0']).copy()[:,:3]
 if dye is not None:color*=dye
 armour=packname==PLATE or packname==TAT
 mat=M.material('Embossed '+name if armour else 'Loom '+name,[1,1,1],.42 if armour else .11,.347 if armour else .563)
 if space=='joint':
  sk=M.j['skins'][0]
  rest=np.linalg.inv(M.arr(sk['inverseBindMatrices'])[sk['joints'].index(M.nameid(bone))].reshape(4,4).T)
  q-=rest[:3,3]
 part=M.primitive(q,n,idx,mat,color)
 if space=='dress':
  y=q[:,1]
  shoulders=np.clip((y-1.409)/.111,0,1)*np.clip((abs(q[:,0])-.069)/.094,0,1)
  top=np.clip((y-1.156)/.229,0,1)*(1.-shoulders)
  bottom=np.clip((1.147-y)/.146,0,1)
  center=np.clip(1.-top-shoulders-bottom,0,1)
  W=np.stack([top,bottom,center,shoulders],axis=1)
  nodes=M.j['skins'][0]['joints']
  joints=[nodes.index(M.nameid(k)) for k in ['spine_03','pelvis','spine_02','clavicle_l','clavicle_r']]
  J=np.tile(np.array(joints[:4],'<u2'),(len(y),1))
  J[q[:,0]<0,3]=joints[4]
  part['attributes'].update(WEIGHTS_0=M.put(W),JOINTS_0=add(M.j['accessors'],dict(bufferView=M.block(J.tobytes()),componentType=5123,count=len(J),type='VEC4')))
  M.j['meshes'][0]['primitives'].append(part)
 else:M.node(name,[part],M.attach(bone))
def fit_costume(M,r,frame):
 key=r['gear'];who=r['name']
 from raj import court
 if who not in court and key in ('Heir','Vow','Younger','Kekaya','Nurse','Potter','Daughter','Chieftain','Oarsman','Cowherd','Hunter','Novice','Father','Gandharva','Forager','Flood','Keeper','KoshalaSilk'):
  from safar import looks
  if r['sex']!='F' and who not in looks and who not in ('Father','Tumburu'):fit_piece(M,LOCK,key)
 if key in ('Ascetic','Reed','Potter','Rower','KoshalaSilk','Forager','Nurse','Oarsman','Flood'):
  accessory={'Potter':'Kiln','KoshalaSilk':'Lamp','Forager':'Reed','Nurse':'Reed','Oarsman':'Rower','Flood':'Rower'}.get(key,key)
  if r["body"]!='videha-v2':
   fit_piece(M,LOOM,accessory,space='dress',dye=.641+.65*tint(r['sash']))
 if key=='Visitor':
  fit_piece(M,GUEST,'Visitor')
  for piece in ['VisitorCape','Twist','Sheath']:fit_piece(M,GUEST,piece,space='dress')

 from armour import KIT
 if key in ['Khara','Dushana','Trishira'] and who not in KIT:
  fit_piece(M,PLATE,key+'Crown')
  for k,n in [('Left','clavicle_l'),('Right','clavicle_r'),('Breastplate','spine_03')]:fit_piece(M,PLATE,key+k,n,'joint')
  fit_piece(M,PLATE,key+'Mantle',space='dress')
 from archers import CHARACTERS
 from battle import FIGHTERS
 if r['crest'] in ('war','tiger','iron','storm','militia','boar','night','sun','flame') and key not in ['Thorns','Colossus'] and who not in CHARACTERS and who not in FIGHTERS and who not in ('Matali','SiegeDrummer','LankaDriver'):
  mats=colours(M,r['gem'],r['skirt'])
  for side in ['l','r']:guard(M,mats,side,key in ('Thunder','King'))
 if key in ('Heir','King','Sun','Queen','Pearl','Council','Dawn','Lotus','Flower','Prince') or r['crest'] in ('flower','lotus','queen'):
  if who not in court:finery(M,r,frame)
 if r['crest'] in ('war','tiger','iron','storm','militia','boar') and key not in ('Giant','Khara','Dushana','Trishira','Colossus'):
  if who not in KIT and who!='LankaDriver':soldier(M,r)
def finery(M,r,frame):
 mats=colours(M,r['gem'],r['sash'])
 bronze,gold,shine,ruby,black,lining=mats
 g=Metalwork(M)
 petal=M.material('Jasmine',tint('fff4ca'),.064,.48)
 drop=M.material('Fresh buds',tint(r['gem']),.239,.321)
 for s in [-1.,1.]:
  pos=np.array([s*.081,.062,-.039])
  if r['sex']=='F':
   for i in range(7):
    t=i*.285
    c=pos+np.array([s*(.006*sin(t)-.021*i/6.),-.031*sin(t)+.028*cos(t),-.039*sin(t)])
    if i==0:g.oval(gold,c+[.004*s,.006,.0],.008)
    if i>0:g.wire(bronze,[last,c],.00271,6)
    last=c
    petals=7
    for j in range(petals):
     a=2*pi*j/petals+i*.351
     g.oval(petal if i%3!=1 else drop,c+[s*.005,.008*sin(a),.008*cos(a)],[.005,.0055,.005],8,5)
    g.oval(gold,c+[s*.009,0,0],.0039,8,5)
  else:
   c=np.array([s*.081,.029,.028])
   g.oval(gold,c,[.009,.016,.005])
   g.oval(ruby,c+[0,0,.005],[.0065,.012,.005],10,7)
   g.oval(shine,c+[0,-.016,.006],.0047)
 g.finish(frame,'Lobe and hair ornaments')
def soldier(M,r):
 g=Metalwork(M)
 mats=colours(M,r['gem'],r['sash'])
 bronze,gold,shine,ruby,hide,lining=mats
 plate=M.material('Scorched iron',tint('45485b' if r['var']%2 else '523435'),.517,.365)
 for side in (-1,1):
  x=side*.237
  def tube(u,k,v=0):
   return np.array([x+side*(u-.384)*.172,.106+(.097+v+.026*sin(pi*u))*cos(k)-u*u*.05,.006+(.136+.035*sin(pi*u)+v)*sin(k)])
  vs=np.linspace(0,1,15);ts=np.linspace(-1.793,1.811,32)
  data=np.array([[tube(u,k) for k in np.r_[ts,ts[::-1]]]for u in vs])
  data[:,32:,1]-=.007
  g.grid(plate,data,norm(side*np.cross(np.gradient(data,axis=0),np.gradient(data,axis=1))))
  for u in [0.,.067,.833,.916,1.]:
   g.wire(gold if u in (.067,.916) else bronze,[tube(u,k,.004) for k in ts],.0035 if u in (.067,.916) else .0061)
  for u in [.23,.41,.635]:
   for k in ts[::4]:g.oval(gold,tube(u,k,.002),.0056,8,5)
  signet(g,mats,tube(.436,pi*.5,.002),.038,9)
 g.finish(M.attach("spine_03"),"Shoulder plates")
def tool_for(r):
 from wares import GOODS,IGNORE
 if r['name'] in GOODS:return GOODS[r['name']] if GOODS[r['name']] in IGNORE else ''
 g=r['gear']
 if r['name'] in ['Indra','Agni','Ocean','Mainaka','Brahma']:return ''
 if r['name']=='Indrajit':return 'Archer'
 if g in SHAFTS:return g
 if r['crest'] in ('sage','ash','pilgrim'):return 'Staff'
 return {'Giant':'Mace','Khara':'Sword','Dushana':'Mace','Trishira':'Trident','Keeper':'Lance','Chieftain':'Oarsman','Cowherd':'Staff','Driver':'Reins','Sky':'Spear'}.get(g,'')
