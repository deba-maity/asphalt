"""Carved veena. Neck, bridges, gourds, frets, strings and scroll in the same hand space."""
from action import *
from wares import box
from armour import arc
from jewels import signet,colours
from couture import open_sheet
def instrument(g,r):
 M=g.model
 mats=colours(M,r['gem'],r['sash'])
 old,gold,glow,gem,strap,thread=mats
 dark=M.material('Forge | strap',tint('441813'),.092,.534)
 body=M.material('Forge | soundbox',tint('883120'),.192,.371)
 wood=M.material('Forge | polished',tint('75351a'),.149,.363)
 light=M.material('Forge | bone',tint('ffda92'),.142,.561)
 black=M.material('Pitch',tint('201319'),.142,.341)
 for cx,cy,radius,height in [(-.223,.028,.171,.211),(.289,.014,.073,.129)]:
  def bowl(t,h,extra=.0):
   x=radius*(.898+.83*h-1.72*h*h)**.59+extra
   return np.array([cx+x*cos(t),cy-height*h,x*sin(t)])
  p=np.array([[bowl(t,h)for t in np.arange(80)*pi/40]for h in np.linspace(0,.999,37)])
  g.grid(body,p,norm(np.cross(np.roll(p,-1,axis=1)-p,np.gradient(p,axis=0))))
  g.oval(wood,[cx,cy-.001,.0],[.954*radius,.012,.954*radius],54,11)
  for h in [.0,.047,.122,.302,.859,.887,.946]:
   g.wire(old if h not in [.047,.302] else light,[bowl(t,h,.001) for t in np.linspace(0,2*pi,73)],.0021 if h!=.0 else .0042,7)
  for j in range(26):
   t=j*pi/13
   g.oval(gold if j%2 else light,bowl(t,.214,.001),.0046,8,6)
   for side in [-1.,1.]:
    g.wire(old if j%2 else gold,[bowl(t+side*.106*sin(pi*u),.332+u*.521,.0012)for u in np.linspace(0,1,14)],.0013,6)
  for t in np.linspace(.0,2*pi,12):
   g.oval(old,bowl(t,.093,.001),.00267,7,5)
  g.oval(old,[cx,cy-height+.002,0],[.024,.011,.023])
 signet(g,mats,[-.223,-.083,.153],.038,12)
 box(g,dark,[.16,.024,0],[.662,.05,.087],.016)
 box(g,black,[.157,.047,0],[.654,.021,.078],.009)
 box(g,light,[-.217,.053,0],[.037,.039,.114],.009)
 for s in (-1.,1.):
  for y in [.012,.038,.049]:
   g.wire(old if y!=.038 else light,[[-.135,y,.041*s],[.486,y,s*.041]],.0026)
  for j in range(33):
   x=-.116+j*.018
   g.oval(gold,[x,.024,.043*s],.00384,8,5)
 for x in np.linspace(-.135,.413,24):
  g.wire(gold,[[x,.039,-.044],[x,.064,-.036],[x,.064,.036],[x,.043,.044]],.0037,8)
 for j,z in enumerate(np.linspace(-.034,.034,7)):
  g.wire(light if j%3 else gold,[[-.381,.037,z],[-.213,.074,z],[.433,.071,z],[.486,.031,z]],.00079,6)
 for i in range(7):
  side=2*(i%2)-1;x=.267+.031*i
  g.wire(gold,[[x,.027,0],[x,.027,side*.068]],.0037)
  g.oval(dark,[x,.027,side*.074],[.018,.016,.021],15,8)
  g.oval(gold,[x,.027,side*.094],.005)
 arc(g,wood,[[.479,.022,0],[.506,.019,0],[.539,-.018,0],[.541,-.061,0],[.509,-.084,0],[.483,-.073,0],[.491,-.051,0]],[.031,.034,.029,.024,.019,.012,.002],17,45)
 for s in [-1,1]:
  signet(g,mats,[.516,-.02,.026*s],.019)
  arc(g,gold,[[.484,.033,.03*s],[.529,.012,.028*s],[.546,-.024,.026*s],[.54,-.066,.021*s],[.491,-.073,.016*s]],[.0031,.0034,.0031,.001],7,23)
