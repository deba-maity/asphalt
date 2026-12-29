from atelier import *
from action import record
from face import expression
from tailor import cloth,decorate
ROLES={'Rama':'rama-v2','Sita':'videha-v2','Lakshmana':'lakshmana','Ravana':'dasharatha'}
STUDIES={'SitaCourtyard':'Sita','SitaForest':'Sita','SitaQueen':'Sita','FalseSita':'Sita','RamaGroom':'Rama','RamaKing':'Rama','RamaForest':'Rama','LakshmanaForest':'Lakshmana'}
def build(title):
 name=STUDIES.get(title,title)
 M=Model(a/('promise-'+ROLES[name]+'.glb'))
 M.edition=title if name!=title else ''
 M.study=title
 if name=='Sita':
  from neckline import close_darts
  close_darts(M,next(p for p in M.j['meshes'][0]['primitives'] if M.j['materials'][p['material']]['name']=='Choli'))
 if M.edition:
  from appearances import prepare,adorn
  prepare(M,name,frame=None)
 cloth(M,name)
 if name=='Sita':
  from neckline import neckline
  neckline(M)
  if title in ('SitaCourtyard','SitaQueen'):
   from facing import clasp
   clasp(M)
 frame=M.attach()
 face=expression(M,name,frame)
 if name in ('Rama','Lakshmana'):
  sys.path.append(str(src.parent))
  from myology import olecranon
  olecranon(M,M.j['meshes'][0]['primitives'][0])
  if name=="Lakshmana":
   from sentinel import mantle
   mantle(M,M.j["meshes"][0]["primitives"][0])
  if title=="Lakshmana":
   from mudra import hands
   hands(M,M.j['meshes'][0]['primitives'][0],.108)
  elif title in ('Rama','RamaForest','LakshmanaForest'):
   from mudra import hands
   hands(M,M.j['meshes'][0]['primitives'][0],.069)
  from clavicle import contour,cloak
  from pinaka import quiver
  if M.edition not in ('RamaGroom','RamaKing'):quiver(M,name)
  contour(M,M.j['meshes'][M.j['nodes'][face]['mesh']])
  cloak(M)
  from proportions import apply
  apply(M,name)
 if name=='Sita':
  sys.path.append(str(src.parent))
  from karatala import hands,bangles
  hands(M)
  from neckline import sleeves
  sleeves(M)
 if name=='Ravana':
  sys.path.append(str(src.parent))
  from maharaja import dress
  dress(M)
 if name in ('Rama','Lakshmana','Sita','Ravana'):
  from radius import setup
  setup(M,soften_web=True)
 if title=='Sita':bangles(M)
 if M.edition:adorn(M,name,frame)
 else:decorate(M,name,frame)
 if name=='Ravana':
  from maharaja import panels
  panels(M)
 if name in ('Rama','Lakshmana','Ravana'):
  from inseam import trousers
  trousers(M)
 if name in ('Rama','Lakshmana'):
  from contact_light import shade
  shade(M)
 M.offset=np.array([0,-.079,0])
 record(M,name,face)
 shape_hands=name in ('Rama','Lakshmana','Sita','Ravana') and title!='RamaGroom'
 if shape_hands:
  from fingers import release
  if title in ('Sita','SitaQueen','SitaForest'):
   samples=(7.1,)
  elif title=='Lakshmana':
   samples=(0.,3.6,8.8)
  elif title=='Ravana':
   samples=(0.,2.6,4.3,5.5,7.1,8.94)
  else:
   samples=(0.,4.3,7.5)
  release(M,samples)
 if getattr(M,'sword',False) or hasattr(M,'archery'):
  from contact import cylinder
  cylinder(M)
 if title=="RamaGroom":
  from anjali import press
  press(M)
 M.j['nodes'][M.nameid('root')]['translation']=M.offset.tolist()
 if title=='Sita':
  from bridal_sleeves import bridal_sleeves
  from bridal_pearls import bridal_pearls
  bridal_sleeves(M)
  bridal_pearls(M)
 if title in ('Sita','SitaForest','SitaQueen'):
  from karatala import support
  support(M)
 if shape_hands:
  release(M,samples,fitted=True)
  if title=='Sita':
   # Recompute the palm tangent in the fitted pose. The shallow angle
   # against the rim can leave a crease in the web of the thumb.
   release(M,(0.,7.1),fitted=True)
   from karatala import offering_shadow
   offering_shadow(M)
 M.j['scenes'][0].update(name=title,extras={'review':'Independent character study for Ramayana'})
 dest=models/(title+'.glb')
 tmp=dest.with_suffix('.part')
 count=M.save(tmp)
 tmp.replace(dest)
 print(title,count,flush=True)
if __name__=="__main__":
 for name in sys.argv[1:] or list(ROLES):build(name)
