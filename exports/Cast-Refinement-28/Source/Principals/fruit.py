"""A leaf bowl for the forest. Ends of the ribs are tied with a grass binding."""
from atelier import *
from wares import ring,lathe,leaf
from mallika import petal
def gathered(M):
 node=M.node("Sal leaf bowl",None)
 M.flower=node
 g=Metalwork(M)
 green=M.material('Sal leaves',tint('586222'),.04,.483)
 lime=M.material('Leaf ribs',tint('98a143'),.081,.411)
 umber=M.material('Sal stem',tint('795425'),.0,.66)
 honey=M.material('Bound grass',tint('c29536'),.127,.537)
 bloom=M.material('Forest blossom',tint('eadccb'),.0,.57)
 fruit=[M.material('Fruit | '+str(i),tint(c),.003,.538)for i,c in enumerate(['b73921','e26822','ce8e26','76661a','70202d'])]
 lathe(g,green,[(-.004,.001),(-.003,.044),(.0,.066),(.003,.078),(.013,.087),(.015,.083),(.011,.072),(.004,.054),(.0001,.001)])
 ring(g,honey,.012,.0865,.0031,73)
 rng=np.random.default_rng(419)
 for i in range(17):
  t=2*pi*i/17
  v=np.array([sin(t),0,cos(t)])
  perp=np.array([cos(t),0,-sin(t)])
  start=[0.,.0021,0.]
  reach=.119+rng.uniform(-.021,.012)
  if abs(v[2])<.62:reach=.082
  tip=v*reach+perp*.021+[0.,.015+(reach-.08)*.561,0.]
  leaf(g,green if i%3 else lime,start,tip,.021,-.009)
  g.wire(lime,[np.array(start)*(1.-a)+tip*a-[0.,.0091*sin(a*pi),0.] for a in np.linspace(0,1,10)],.00069)
  g.wire(umber,[[0,.0005,0],v*.061,v*.079+[0,.003,0],v*.09+[0,.013,0],v*.08+[0,.016,0]],.00119)
 for j,(count,rad,y,size) in enumerate([(9,.054,.023,.0198),(1,0.,.029,.029),(4,.036,.053,.022),(1,0.,.078,.0225)]):
  for k in range(count):
   t=k*pi*2/count+j*.792
   p=np.array([rad*sin(t),y,rad*cos(t)])+rng.normal(0,.0017,3)
   g.oval(fruit[(k*2+j)%5],p,size*np.array([1.05,1.084,.96]),18,11)
   top=p+[.0,size*.997,0.]
   v=np.array([cos(t),1.,-sin(t)])
   g.wire(umber,[top-v*.002,top+v*.0038,top+v*.007],np.array([.0037,.00159,.00095]))
   if k%2==0:leaf(g,green,top,top+[.032*v[2],.012,-.033*v[0]],.008)
 for i in range(3):
  b=[-.056+i*.041,.044+i*.005,.049-.012*abs(i-1)]
  for k in range(6):petal(g,bloom,b,[.05,.59,.794],.0134,k*pi/3,.139,.207)
  g.oval(honey,np.array(b)+[0,.002,.004],.0042)
 g.finish(node,'Gifts of the forest')