"""Travel case and reed fletching for field archers, carried on the spine."""
from action import *
from armour import arc
from couture import open_sheet
from vesture import skin

def case(M,r,mats,red,timber,ivory):
 antique,gold,light,stone,leather,shade=mats
 g=Metalwork(M)
 # Case crosses the upper back from the right shoulder to the opposite flank.
 high=np.array([-.153,1.555,-.247])
 foot=np.array([.149,1.058,-.193])
 pole=norm(high-foot)
 h=np.linalg.norm(high-foot)
 x=norm(np.cross(pole,[0,0,1]))
 z=norm(np.cross(pole,x))
 def P(a,t=0,d=0):return high+pole*a+(x*cos(t)+z*sin(t))*d
 g.wire(timber,[P(-h),P(-.376),P(-.194),high],[.051,.051,.062,.067],48)
 for y in [-.507,-.485,-.192,-.173,-.056,-.01,0]:
  g.wire(antique if y<-.059 else gold,[P(y,t,.0685+.032*y) for t in np.linspace(0,pi*2,37)],.0041,8)
 for i in range(16):
  t=pi*i/8.
  for s in [-1,1]:
   g.wire(red if i%2 else gold,[P(-.012-v*.041,t+s*.151*sin(v*pi),.067) for v in np.linspace(0,1,9)],.0017,5)
  g.oval(light,P(-.033,t,.068),.0038,6,5)
 from archers import CHARACTERS
 if r['name'] in CHARACTERS:
  # Buckle into the rear of the armour in two places. Keep the steel clips
  # and strap within the side seam, behind the leading elbow.
  from locks import sample
  for t,side,u,v in [(-.51,1.,1.126,.164),(-.161,-1.,1.451,.151)]:
   line=np.array([P(t),[side*v,u-.034,-.179],[side*(v+.014),u,-.109],[side*(v-.031),u+.041,-.049]])
   def strap(w):
    return sample(line,np.linspace(0.,1.,23))+[w*.017*side,0.,0.]
   open_sheet(g,leather,np.stack([strap(w)for w in np.linspace(-1,1,7)],1))
   for w in [-1,1]:
    g.wire(antique,strap(w),.0021,7)
   g.oval(gold,strap(0.)[8],[.022,.006,.007],12,8)
 else:
  g.wire(leather,[P(-.518),[.214,1.131,-.122],[.167,1.171,.017]],[.035,.027,.016],12)
  g.wire(leather,[P(-.149),[-.159,1.477,-.113],[-.168,1.487,.012]],[.039,.034,.026],12)
 for j in range(5):
  phi=.62+j*2*pi/5.
  base=P(-.169,phi,.028)
  v=norm(pole+.101*(x*cos(phi)+z*sin(phi))+.051*x*(2-j))
  length=.397-.018*abs(j-2)+.018*sin(9*j)
  tip=base+v*length
  g.wire(timber,[base,tip],.00516,10)
  for a,span,mat in [(0,.014,ivory),(.016,.006,gold),(.113,.014,antique),(.13,.004,gold)]:
   g.wire(mat,[tip-v*(a+span),tip-v*a],.00597,10)
  for k in range(3):
   t=phi+k*pi*2./3
   def vane(u,b):
    d=.0048+b*.0147*sin(pi*(.062+.938*u))**.67
    a=t-.188*u
    return tip-v*(.023+.086*u-.007*b)+(x*cos(a)+z*sin(a))*d
   open_sheet(g,red if k!=1 else ivory,[[vane(u,b)for b in (0,.48,1)] for u in np.linspace(0,1,23)])
   for u in np.linspace(.041,.95,13):
    g.wire(ivory if k!=1 else antique,[vane(u,0.),vane(u-.036,1.)],[.00094,.00046],5)
 def anchor(points,bones):
  # Bind the entire solid case to a single spine joint so all the shafts
  # keep their length and direction while the archer looks away.
  return np.tile([bones['spine_03'],0,0,0],(len(points),1)).astype('<u2'),np.tile([1.,0.,0.,0.],(len(points),1))
 skin(M,g,'Guard quiver',anchor)
