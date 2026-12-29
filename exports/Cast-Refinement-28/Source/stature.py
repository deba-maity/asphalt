"""Alter the underlying skinned body together with its garments, between the same joints."""
from action import *
# upper arm radius, waist change, shoulder draw in m, weight on rear foot, trunk inclination
SIZES={
 'Vishvamitra':(.886,-.034,.017,.04,2.4),'Gautama':(.76,-.046,.037,.054,6.1),
 'Parashurama':(1.12,-.019,-.013,.12,.6),'Guest06':(.725,.041,.035,.031,4.8),
 'WeddingPriest':(.811,.057,.021,.02,1.8),'Father':(.671,-.024,.045,.019,10.1),
 'Vasishtha':(.82,.078,.026,-.03,4.75),'Bharadvaja':(.955,.081,.022,.012,2.85),
 'Valmiki':(.777,-.041,.029,.045,5.11),'Atri':(.845,.049,.029,-.047,3.55),
 'Sharabhanga':(.716,-.075,.034,.065,7.1),'Sutikshna':(.863,.011,.018,.05,2.6),
 'Agastya':(.893,.11,.018,.025,4.2),'Visitor':(.857,-.044,.009,-.09,4.83),
 'WaterPriest':(.789,-.022,.021,.033,2.77),'Ketu':(.84,-.035,.027,.04,1.1),
 'Dasharatha':(.925,.064,.005,.062,2.0),'Janaka':(.933,.031,.011,.091,1.1),
 'Sumantra':(.783,.085,.026,.028,5.4),'Guha':(1.068,.041,-.013,-.074,.61),
 'Elder':(.711,-.01,.041,-.015,6.8),'IslandElder':(.781,.03,.038,.04,5.73),
 'Trijata':(.765,-.041,.026,.036,7.12),'Guest03':(.84,.05,.022,.015,3.31),
 'Miller':(.939,.098,.018,.091,1.47),'Pilot':(.928,-.055,.019,-.087,1.5),
 'WaterBearer':(.88,-.069,.025,.031,2.4),'Mahout':(.92,.023,.013,.047,2.33),
 'Coppersmith':(1.043,.035,.006,.015,2.47),'Shatrughna':(.934,-.066,.014,.115,-.6),
 'Bharata':(.996,-.038,.009,.063,-.7),'BharataRegent':(.95,-.063,.012,.024,2.74),
 'Indrajit':(1.043,-.021,-.012,.105,-1.7),'Viradha':(1.133,.016,-.028,.113,5.24),
 'Kumbhakarna':(1.198,.128,-.039,.105,3.1),'Mahodara':(1.111,.167,-.019,.079,1.39),
 'Tumburu':(.897,-.066,.014,.071,-1.34),'Carrier':(.948,.042,.012,.036,3.49),
 'Vibhishana':(.936,-.005,.017,.058,1.23),'Suparshva':(.866,.083,.014,.055,3.26)}
def factors(r):
 if r['name']in SIZES:return SIZES[r['name']]
 if r['sex']=='F':
  old=r['grey']
  from court_sari import FIT
  waist = .093*old+.013*cos(r['var']*3.23)
  if r['name'] in FIT:
   waist += {'Kaikeyi':.067,'Kausalya':.084,'Sumitra':.068,'Shurpanakha':.056,
             'Mandodari':.06,'Manthara':.055}.get(r['name'],.048)
  return (1.,waist,.0,.019,4.64*old-.44+.4*sin(r['var']))
 guard=r.get('crest') in ('iron','storm','militia','war','tiger','flame')
 n=r['var']
 return ((1.018 if guard else .945)+.062*sin(n),.041*cos(n*2.71),.001 if guard else .017,.089*sin(n),1.44*cos(.97*n))
def physique(M,r):
 if r.get('lead'):return
 radius,waist,offset,balance,lean=factors(r)
 for me in M.j['meshes']:
  for pr in me['primitives']:
   attrs=pr['attributes']
   if 'JOINTS_0' not in attrs:continue
   pos=M.arr(attrs['POSITION'])
   x,y,z=pos.copy().T;u=abs(x)
   if r['sex']=='M':
    arm=ease((u-.16)/.123)*(1.-ease((u-.55)/.133))*ease((y-1.287)/.078)
    bulge=(radius-1.)*arm
    pos[:,1]+=(y-1.445)*bulge
    pos[:,2]+=(z+.011)*bulge
   mid=np.exp(-np.square((y-1.107)/.231))*(1.-ease((u-.199)/.124))
   pos[:,0]*=1.+waist*mid*.91
   pos[:,2]*=1.+waist*mid*np.where(z>.0,1.42,.43)
   M.set(attrs['POSITION'],pos)
def posture(rig,r,t):
 if r.get('lead'):return
 radius,waist,offset,balance,lean=factors(r)
 if r['sex']=='M':
  for side,sign in [('l',1.),('r',-1.)]:
   rig.shift('clavicle_'+side,[-sign*offset,-offset*.147,0.])
   if r['name'] in ('Kumbhakarna','Viradha','Mahodara'):
    rig.shift('neck_01',[0,-.006,.002])
 a=2*pi*t/5.2
 amount=(lean+.493*sin(a))
 yaw=(balance*47.+.952*cos(a))
 rig.worldturn('spine_02',euler(amount*.65,yaw*.63,balance*5))
 rig.worldturn('spine_03',euler(amount*.35,yaw*.37,balance*9.))
 rig.worldturn('Head',euler(-amount*.67,-yaw*.66,-balance*14))
