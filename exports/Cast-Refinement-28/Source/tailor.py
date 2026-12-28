"""Re-fit ornaments to the new skull. Keep the existing bangles on their skin weights."""
from atelier import *
from couture import cloth
def ear(M,F,r):
 if r.get('lead') or r['sex']!='F':return
 name=r['name']
 for me in M.j['meshes']:
  for p in me['primitives']:
   mat=M.j['materials'][p['material']]['name']
   if mat!='Jewellery':continue
   q=M.arr(p['attributes']['POSITION']);idx=M.arr(p['indices']).reshape(-1,3)
   # Neck, face and head pieces are fitted to the actual head in this edition.
   show=((q[:,1]<1.551)&((abs(q[:,0])>.112)|(q[:,1]<1.432)))[idx].all(axis=1)
   if show.any():p['indices']=M.put(idx[show].ravel(),True)
 g=Metalwork(M)
 silk,gold,hot,pearl,gem=cloth(M,r)
 plain=r['crest'] in ['ascetic','elder','sage','field']
 ring=r['var']%3
 royal=r['crest'] in ['queen','river','moon','dawn','lotus','serpent']
 for s in [-1,1]:
  pos=np.array([s*(.068 if r['face']=='kaikeyi' else .069),.038 if r['face']=='kaikeyi' else .041,.036])
  g.wire(gold,[pos-[s*.004,0,.013],pos],.0039)
  g.oval(gold,pos,[.0086,.009,.0058],16,9)
  g.oval(gem if not plain else hot,pos+[0,0,.004],[.005,.006,.003],15,9)
  if plain:
   g.wire(gold,[pos+[.007*sin(t),-.009+.008*cos(t),0]for t in np.linspace(0,2*pi,32)],.00131)
   g.oval(pearl,pos+[0,-.018,.001],.0029)
   continue
  for j in range(8):
   k=j*pi/4
   g.oval(hot,pos+[.0063*sin(k),.0066*cos(k),.0028],.00191,8,5)
  for i in range(3 if royal else 1):
   g.oval([pearl,hot,gem][i],pos+[.0005*i,-.011-.005*i,0],.0032)
  c=pos+np.array([.001,-.029 if royal else -.019,.0007])
  if ring==2 or r['crest']=='moon':
   for size in (.012,.009):
    g.wire(gold,[c+[size*sin(t),size*cos(t),0]for t in np.linspace(0,2*pi,28)],.00153)
   for j in range(7):
    t=j*pi/7
    g.oval(pearl,c+[.012*cos(t),-.012*sin(t),.002],.00215)
   g.oval(gem,c,[.004,.007,.003])
   g.oval(pearl,c+[0,-.018,0],[.0033,.005,.0033])
  else:
   g.oval(gold,c,[.009,.008,.008])
   for j in range(12):
    k=j*pi/6
    g.wire(hot,[c+[.009*sin(k)*sin(t),.008*cos(t),.009*cos(k)*sin(t)]for t in np.linspace(.004,1.68,12)],.001)
    g.oval(pearl if j%2==0 else gem,c+[.009*sin(k),-.007,.009*cos(k)],.00268,10,6)
   g.oval(gem if royal else pearl,c+[0,-.011,0],[.0039,.006,.0039])
   if royal:g.oval(pearl,c+[0,-.017,0],.00275)
 g.finish(F,'Ear pendants')
def dye(M,r):
 for me in M.j['meshes']:
  for p in me['primitives']:
   mat=M.j['materials'][p['material']]
   if mat['name'] in ['HouseholdMantle','CourtSilk','RoadJourneyBrocade']:
    pbr=mat['pbrMetallicRoughness']
    p['attributes'].pop('COLOR_0',None)
    if mat['name']!='RoadJourneyBrocade':pbr['baseColorFactor']=[*tint(r['skirt']),1.]
    pbr['roughnessFactor']=.612
