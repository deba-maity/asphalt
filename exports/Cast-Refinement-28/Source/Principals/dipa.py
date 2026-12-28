"""The coronation lamp. Shared offering frame with a raised lotus pedestal."""
from atelier import *
from wares import ring,lathe
from padma import thali
from jewels import colours
def deepam(M):
 node=M.node("Five lights",None)
 M.flower=node
 thali(M,node)
 bronze,gold,pale,gem,hide,_=colours(M,'982125','572516')
 gem=M.material('Solar ruby',tint('850721'),.572,.19)
 flame=M.material("Deepam",tint("fc963c"),.0,.488)
 halo=M.material('Dipa halo',tint('ff9832'),.0,.785)
 M.j['materials'][halo]['alphaMode']='BLEND'
 M.j['materials'][halo]['pbrMetallicRoughness']['baseColorFactor'][3]=.056
 M.j['materials'][flame]['emissiveFactor']=[1.,.416,.014]
 g=Metalwork(M)
 lathe(g,bronze,[(.0,.033),(.007,.045),(.011,.036),(.016,.024),(.024,.017),(.044,.014),(.047,.043),(.052,.054),(.064,.065),(.065,.063),(.056,.039),(.054,.006)],84)
 for y,r,w in [(.006,.041,.002),(.01,.038,.002),(.017,.026,.0012),(.041,.016,.0032),(.052,.054,.0014),(.063,.065,.002)]:
  ring(g,gold,y,r,w,61)
 lathe(g,gold,[(.056,.019),(.087,.011),(.092,.018),(.098,.009),(.118,.006),(.132,.0015)])
 g.oval(gem,[0.,.118,.0],[.009,.018,.009],14,9)
 for j in range(5):
  t=2*pi*j/5
  v=np.array([sin(t),0.,cos(t)])
  axis=np.array([cos(t),0.,-sin(t)])
  for side in [-1.,1.]:
   g.wire(pale,[v*(.064-.013*e)+[0,.065-e*.012,0]+side*axis*(.017*sin(e*pi)+.038*e)for e in np.linspace(0.,1.,17)],.00124)
  p=v*.057+[0,.067,0]
  g.wire(hide,[p-.011*v-[0,.008,0],p,p+v*.004+[0,.004,0]],.00223,6)
  u=np.linspace(0,1,19)[:,None,None];a=np.arange(16)*pi/8
  circle=(np.sin(a)[:,None]*axis+np.cos(a)[:,None]*v)[None,:,:]
  radial=.00776*np.sin(.001+(pi-.002)*u)**.592*(1.71-1.55*u)
  P=p+circle*radial+u*[0,.047+.004*sin(t),0]+u**2*[.0072,.0,.0]+.0039*v
  g.oval(halo,p+[.003,.019,.0],[.041,.05,.041],24,16)
  g.grid(flame,P,norm(np.cross(np.roll(P,-1,axis=1)-np.roll(P,1,axis=1),np.gradient(P,axis=0))))
 g.finish(node,'Panchapradipa')
