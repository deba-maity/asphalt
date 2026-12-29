"""Wind-swept manes, switch, bridle details and moist eyes of the three teams."""
from joints import *
from locks import Comb,sample
from jewels import signet
def tack(M,r,mats,head,tail):
 seed=r['var']
 rng=np.random.default_rng(seed)
 deep,gold,shine,ruby,hide,lining=mats
 palette=['645548','817464','82776c','9b9083','403832'] if r['gear']=='Ivory' else ['160f14','21181a','312227','44312a','0c0a0f']
 hairs=[M.material('Signature locks | '+str(j),tint(c),.061,.437)for j,c in enumerate(palette)]
 def wisps(g,points,width,n=3):
  t=np.linspace(0.,1.,21)
  path=sample(np.asarray(points),t)
  w=width*np.interp(t,[0.,.3,.56,.86,1.],[.718,1.,.8,.46,.017])
  g.wire(hairs[rng.choice([0,1,1,2])],path,w,7)
  for j in range(n):
   a=2*pi*j/n+seed+.91*t
   f=path+w[:,None]*np.column_stack([np.sin(a),.621*np.cos(a),np.cos(a)])
   f+=rng.normal(0,width*.646,(1,3))*t[:,None]**2
   g.wire(hairs[rng.choice([0,1,2,3,4])],f,w*.163,4)
 g=Comb(M)
 for s in [-1,1]:
  for z in np.linspace(.36,1.29,46):
   z+=rng.uniform(-.018,.018)
   f=np.clip((z-.32)/.85,0,1)
   y=np.interp(z,[.31,.46,.57,.75,.84,.99,1.08,1.2,1.31],[1.63,1.68,1.724,1.873,1.947,2.048,2.096,2.13,2.139])
   drop=rng.uniform(.226,.386)*(.84 if s>0 else 1.)*(.834+.26*sin(f*3.012))
   side=.239-.092*f
   if r['gear']=='Bronze':
    wisps(g,[[0.,y-.071,z],[s*.022,y+.037,z-.021],[s*.036,y+.102,z-.081],[s*.047,y+.131+.027*sin(8.*z),z-.173],[s*.059,y+.15+.033*sin(6.*z),z-.207]],rng.uniform(.021,.029))
    continue
   if r['gear']=='Ivory':
    drop*=1.31
    side+=.017*sin(28.*z)
   else:
    drop*=.602
    side*=.856
   wisps(g,[[0.,y-.037,z],[s*.045,y+.056,z-.041],[s*side*.738,y+.03,z-.084],[s*side,y-.05,z-.091],[s*(side+.043),y-drop*.528,z-.108],[s*(side+.064),y-drop*.762,z-.108+.034*sin(z*19.)],[s*(side+.09),y-drop,z-.18+.048*cos(z*24.)]],rng.uniform(.014,.023))
 g.finish(M.base,'Flowing mane')
 g=Comb(M)
 for i in range(47):
  a=2*pi*i/47
  radius=rng.uniform(.031,.083)
  x=cos(a)*radius;z=sin(a)*radius
  wisps(g,[[0,0,0],[x,-.08,z-.151],[1.25*x,-.244,z-.286],[x+.016,-.559,z-.342],[x*1.3-.027,-.89,z-.401],[x*1.56+.037,-1.08,z*1.42-.512],[x*1.86+.054,-rng.uniform(1.12,1.376),z*1.73-.58]],.0216)
 g.finish(tail,'Tail fringe')
 g=Comb(M)
 for j in range(14):
  t=j/13
  x=t*.094-.047
  if r['gear']=='Bronze':
   wisps(g,[[x,.865,.731],[x,.923,.761],[x+.023,.956,.711],[x+.041,.969,.652],[x+.061,.92+.043*sin(3.*t),.566]],.017,3)
  else:
   wisps(g,[[x,.866,.731],[x,.919+.012*sin(t*5.),.819],[x+.015,.879,.889],[x+.055,.846,.937],[x+.107,.711+.071*t+.029*cos(t*6.)+rng.uniform(-.021,.021),.977-.049*t]],.0147,3)
 g.finish(head,'Forelock')
 g=Metalwork(M)
 from equine_eye import eyes
 eyes(M,head,r['gear'])
 cl=M.material("Embossed leather",tint({'Royal':'0d3940','Ivory':'551c19','Bronze':'2a101a'}[r['gear']]),.038,.391)
 # Complete the crownpiece over the poll, behind the moving ears.
 crown=sample(np.asarray([[-.151,.779,.668],[-.112,.833,.584],[-.063,.883,.555],
                          [0.,.895,.55],[.063,.883,.555],[.112,.833,.584],[.151,.779,.668]]),np.linspace(0.,1.,37))
 g.wire(cl,crown,.0146,10)
 g.wire(gold,crown+[0.,.002,-.013],.0028,7)
 for s in [-1,1]:
  g.oval(gold,[.117*s,.833,.584],.0194)
  g.oval(ruby,[.126*s,.841,.578],.0132)
  p=[.211*s,.674,.78]
  for radius,thickness in [(.048,.0048),(.032,.0026)]:
   g.wire(gold,[p+np.array([0,radius*cos(t),radius*sin(t)])for t in np.linspace(0,pi*2,41)],thickness,8)
  for j in range(10):
   a=j*2*pi/10
   g.oval(shine,np.array(p)+[.004*s,.041*cos(a),.041*sin(a)],.005,9,6)
  g.oval(ruby,[.217*s,.674,.78],[.007,.022,.022],21,12)
  path=sample(np.asarray([[.208*s,.659,.799],[.181*s,.596,.917],[.157*s,.532,1.027],[.155*s,.469,1.141]]),np.linspace(0,1,43))
  g.wire(cl,path,.0137,9)
  g.wire(gold,path+np.array([.011*s,.002,0]),.0041,6)
  for v in path[3:-3:3]:g.oval(shine,v+[.012*s,.003,0],.0061,9,6)
  g.oval(gold,[.153*s,.466,1.144],[.018,.036,.036],18,10)
  g.oval(ruby,[.167*s,.466,1.144],[.008,.022,.022])
  for j in range(8):
   a=j*pi/4.
   g.oval(shine,[.166*s,.466+.027*cos(a),1.144+.027*sin(a)],.004,8,5)
  base=craftwork()['crest'][0][4870:4942].reshape(9,8,3)
  points=base.mean(1)
  facing=norm(points-[0,.696,.771])
  pts=sample(points+.021*facing,np.linspace(.024,1.,29))*[s,1.,1.]
  g.wire(gold,pts,.0056,7)
  for point in pts[2::3]:
   g.oval(shine,point,.0087,9,6)
 g.finish(head,'Cheek pieces')
 g=Metalwork(M)
 signet(g,mats,[0,1.125,1.084],.082,12)
 for d in (-1,1):
  g.oval(deep,[.397*d,1.14,.827],[.024,.035,.038])
  g.oval(gold,[.413*d,1.14,.827],[.017,.026,.028])
  g.oval(ruby,[.425*d,1.14,.827],.0145)
 g.finish(M.base,'Chest roundel')
 from saddlecloth import saddle,guard
 saddle(M,r,mats)
 if r['gear']=='Bronze':
  guard(M,head,mats,craftwork()['crest'][0])
