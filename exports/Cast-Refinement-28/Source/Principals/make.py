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
 if M.edition:
  from appearances import prepare,adorn
  prepare(M,name,frame=None)
 cloth(M,name)
 if M.edition and name=='Sita':
  from facing import facing,clasp
  facing(M)
  if title in ('SitaCourtyard','SitaQueen'):clasp(M)
 frame=M.attach()
 face=expression(M,name,frame)
 if name in ('Rama','Lakshmana'):
  sys.path.append(str(src.parent))
  from myology import olecranon
  olecranon(M,M.j['meshes'][0]['primitives'][0])
  if name=="Lakshmana" and not M.edition:
   from sentinel import mantle
   mantle(M,M.j["meshes"][0]["primitives"][0])
   from mudra import hands
   hands(M,M.j['meshes'][0]['primitives'][0],.108)
  from clavicle import contour,cloak
  from pinaka import quiver
  if M.edition not in ('RamaGroom','RamaKing'):quiver(M,name)
  contour(M,M.j['meshes'][M.j['nodes'][face]['mesh']])
  cloak(M)
 if M.edition:adorn(M,name,frame)
 else:decorate(M,name,frame)
 M.offset=np.array([0,-.079,0])
 record(M,name,face)
 if title=="RamaGroom":
  from anjali import press
  press(M)
 M.j['nodes'][M.nameid('root')]['translation']=M.offset.tolist()
 M.j['scenes'][0].update(name=title,extras={'review':'Independent character study for Ramayana'})
 dest=models/(title+'.glb')
 tmp=dest.with_suffix('.part')
 count=M.save(tmp)
 tmp.replace(dest)
 print(title,count,flush=True)
if __name__=="__main__":
 for name in sys.argv[1:] or list(ROLES):build(name)
