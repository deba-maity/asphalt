from atelier import *
import zlib
zones=['','Mithila','Ayodhya','Dandaka','Panchavati','Kishkindha','South','Lanka','Crossing','Siege','Dawn']
def seed(key):return zlib.crc32(key.encode())
styles={'K':'ketu','F':'malini','L':'lakshmana','J':'janaka','D':'dasharatha','R':'rama-v2','V':'vishvamitra'}
features={
 'HanumanAscetic':[3.677,-1.267,1.373,-1.66,-.326,2.83,1.72,1.996],
 'Kaikeyi':[1.16,2.2,-.46,1.84,.96,1.652,-.408,.674],
 'Kausalya':[3.06,1.6,1.68,.36,.052,1.14,.79,.883],
 'Shurpanakha':[3.49,3.76,1.32,2.77,.819,-.99,.17,1.61],
 'Bharata':[1,2,2,-.7,-1,1,.25,-1],
 'Kumbhakarna':[8,4,-2,-1,1.6,5,-1,4],
 'Dasharatha':[4,-1,2,-2,-1,2,-1,2],
 'Vishvamitra':[-4,-2,3,-1,-.5,4,-2,-2],
 'Janaka':[1,3,2,1,.5,1,.7,-1],
 'Tataka':[5.41,4.3,3.4,-1.8,.81,2.9,-1.55,2.85],
 'Guha':[5.3,2.6,1.43,-1.55,.8,2.4,.86,2.28],
 'Indrajit':[-1.62,3.1,.74,-.84,-.79,1.624,-.87,.73],
 'Vibhishana':[-2.22,1.7,2.63,2.82,.354,2.87,.731,1.614],
 'Rama':[.76,1.71,-3.8,1.6,.1,.74,1.13,.5],
 'Lakshmana':[-2.3,.9,-1.49,1.08,.35,-1.07,.59,.26],
 'Sita':[-1.3,.91,-.73,1.24,.05,-.28,1.067,0.]
}
def identity(name):
 return {'RamaKing':'Rama','SitaQueen':'Sita','SitaForest':'Sita','SitaCourtyard':'Sita','FalseSita':'Sita','RamaForest':'Rama','RamaGroom':'Rama','LakshmanaForest':'Lakshmana','BharataRegent':'Bharata'}.get(name,name)
def role(row):
 book,name,code,crest,shawl,robe,gem,h,w,tone,grey,mood,extra,note=row.split(maxsplit=13)
 book=int(book)
 body=styles[code];face=body if code!='R' else 'rama'
 if identity(name)=='Sita' or name in ['Ahalya','Guest04','Guest07','GarlandMaker','Dipika','Mala','Ruma','Shurpanakha','Mandodari','Swayamprabha','GroveGuard','Resident','Mourner']:
  body='videha-v2';face='sita'
 if face=='malini':face='kaikeyi';body='videha-v2'
 from traits import faces
 face=faces.get(name,face)
 from teachers import plans
 if name in plans:face=plans[name][0]
 key=identity(name)
 rng=np.random.default_rng(seed(key))
 shape=features.get(key,(rng.uniform(-1,1,8)*[4.73,3.76,3.53,3.23,1.53,3.55,1.79,2.76]).round(3).tolist())
 return dict(name=name,book=book,group=zones[book],body=body,face=face,lead=key if key in ["Rama","Lakshmana","Sita"] else "",sex='F' if code=='F' else 'M',kind='person',shape=shape,shade=float(tone),grey=float(grey),h=float(h),w=float(w),crest=crest,sash=shawl,skirt=robe,gem=gem,mood=float(mood),var=seed(name)%9973,gear=extra,note=note)
def lines(f):
 return [line for line in read(src/f).splitlines() if line and not line.startswith('#')]
def catalogue():
 data=[]
 for name,book,label,face in [('Rama',1,'Kodanda and kingfisher arrow','rama'),('Sita',1,'Lotus and vermilion veil','sita'),('Lakshmana',1,'Guard with a curved sword','lakshmana'),('Ravana',4,'Lanka under ten flame crests','ravana')]:
  data.append(dict(name=name,book=book,group=zones[book],note=label,kind='principal',face=face,h=1.,w=1.,sex='F' if name=='Sita' else 'M',var=0))
 data += [role(line) for line in lines('humans.txt')]
 # Khara's named standard bearers and the distinct Pramathi among the vanaras.
 for i,name in enumerate('Shyenagami Prithugriva Yajnashatru Vihangama Durjaya Karaviraksha Parusha Kalakarmuka Hemamali Mahamali Sarpasya Rudhiraksha'.split()):
  coat=['813820','194940','614079','8c2035'][i%4]
  silk=['a9732c','222d4a','59311e'][i//4]
  code=['K','L','D','K','D','K','L'][i%7]
  gear=['Spear','Sword','Banner','Axe','Archer','Shield'][i%6]
  data.append(role(f'3 {name} {code} militia {coat} {silk} e4a75b {1.085+.017*(i%4)} {1.07+.025*(i%3)} {.68+.028*(i%5)} {i*.032} -.3 {gear} Janasthana standard {i+1}'))
 if (src/'companions.txt').exists():
  for row in lines('companions.txt'):
   book,name,kind,fur,cloth,gem,h,w,gear,note=row.split(maxsplit=9)
   book=int(book)
   data.append(dict(name=name,kind=kind,body=kind,face=kind,book=book,group=zones[book],sex='F' if name in ['Surasa','Simhika','Tara','Doe'] else 'M',shade=1.,grey=0,h=float(h),w=float(w),sash=fur,skirt=cloth,gem=gem,gear=gear,note=note,crest='wind',var=seed(name)%9781))
 for x in data:
  if x['name']=='Tara':x.update(sash='157975',skirt='a32119',crest='queen')
  if x['kind']=='ape':
   from searchers import ROLES
   if x['name'] in ROLES:
    base,power,style,dye,skin,crest,cloth,pose,mood,shape=ROLES[x['name']]
    x.update(coat=dye,complexion=skin,action=pose,base=base,shade=.864+.166*(int(skin[:2],16)-130.)/52.)
   elif x['name'] in ('Vali','Sugriva','Angada','Tara'):
    x['coat']={'Vali':'943802','Sugriva':'56211c','Angada':'883a1c','Tara':'34181d'}[x['name']]
   x['grey']=dict(Dadhimukha=.88,Jambavan=.52,Sushena=.58,Shatabali=.25,Sugriva=.076,Vali=.061).get(x['name'],.0)
 assert len(set(x['name'].lower() for x in data))==len(data)
 return sorted(data,key=lambda x:x['book'])
if __name__=='__main__':
 from collections import Counter
 data=catalogue()
 (out/'Cast.json').write_text(json.dumps(data,indent=1,ensure_ascii=False),encoding='utf8')
 print(len(data),Counter(r['kind'] for r in data))
