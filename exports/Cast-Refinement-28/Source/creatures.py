from ornament import eagle,vanara,mantle,breast
from portrait import throat
from atelier import *
def beast(r):
 if r['face']=='bird':
  M=Model(m/'dandaka/dandaka-jatayu.glb')
  M.j['scenes'][0]['nodes']=[0]
  M.j['materials'][0].update(pbrMetallicRoughness=dict(roughnessFactor=.76,metallicFactor=0.0))
  eagle(M,r)
  breast(M)
  M.idle('Vigil')
  t=np.linspace(0,5.2,21)
  for name,axis,angle,variation in [('Ruff',[1,0,0],.13,.08),('Gaze',[0,1,0],-.17,.26),('Mandible',[1,0,0],.078,.042)]:
   idx=M.nameid(name)
   values=[quat(axis,angle+variation*sin(2*pi*x/5.2)) for x in t]
   M.j['nodes'][idx]['rotation']=values[0].tolist()
   M.track(idx,'rotation',t,values)
  from sky import guardians
  guardians(M,r)
  return M
 if r['face']=='deer':
  M=Model(actor/'maricha.glb')
  for mat in M.j['materials']:
   enum=mat.get('name')
   if enum=='Antler':mat['pbrMetallicRoughness'].update(metallicFactor=.28,baseColorFactor=[1,.738,.29,1])
   if enum in ('Face','Coat'):mat['pbrMetallicRoughness'].update(baseColorFactor=[1,.887,.66,1])
  return M
 M=Model(actor/'hanuman.glb')
 M.idle('Vigil')
 vanara(M,r)
 mantle(M,r)
 M.pose('RestRama',-2)
 return M
