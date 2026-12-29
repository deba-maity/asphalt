"""Curved single-edged steel with a ridged spine and a disc pommel."""
from action import *
from jewels import colours,signet

def sword(M):
 M.sword=True
 fit=M.attach("hand_r")
 from mudra import hilt as handle
 hilt=M.node("The watch",None,fit,translation=handle(M).tolist(),rotation=inverse(R_GRIP).tolist())
 g=Metalwork(M)
 mats=colours(M,"a8162a","392127")
 bronze,gold,glint,ruby,hide,claret=mats
 steel,ridge,edge=[M.material(k,tint(c),w,r) for k,c,w,r in [
 ("Wootz","7896ae",.61,.289),("Ridge","425375",.64,.256),("Edge","e0f4fc",.53,.157)]]
 g.wire(hide,[[0,-.102,0],[0,.083,0]],.01615,18)
 for k in range(15):
  h=(k-7)*.0098
  g.wire(gold if k%5==1 else bronze,[[.01615*cos(t),h+.0045*sin(t),.01615*sin(t)] for t in np.linspace(0,2*pi,23)],.0013)
 def ferrule(y,r,h,mat):
  g.oval(mat,[0,y,0],[r,h,r],25,8)
  g.wire(glint,[[r*cos(t),y,r*sin(t)] for t in np.linspace(.0,2*pi,35)],.00144)
 for y in [-.073,.07]:ferrule(y,.022,.008,gold)
 ferrule(-.084,.042,.008,bronze)
 ferrule(-.092,.035,.006,gold)
 ferrule(-.099,.021,.009,claret)
 g.oval(gold,[0,-.111,0],[.011,.019,.011])
 ferrule(-.132,.008,.006,ruby)
 g.oval(bronze,[0,.091,0],[.041,.027,.021])
 for side in [-1,1]:
  pts=[[side*(.014+.088*x),.084+.027*x*x-.007*sin(pi*x),0]for x in np.linspace(0,1,29)]
  g.wire(gold,pts,np.linspace(.016,.005,len(pts)),10)
  g.oval(bronze,pts[-1],.012)
  g.oval(ruby,np.array(pts[-1])+[0,0,.009],[.007,.007,.005])
  g.wire(bronze,[[0,.095,.012*side],[0,.149,.008*side],[.004,.235,.005*side]],[.016,.012,.001])
  g.wire(glint,[[0,.095,.023*side],[0,.149,.019*side],[.004,.23,.007*side]],[.003,.002,.00046])
 signet(g,mats,[0,.092,.018],.029,10)
 for k in range(4):
  g.oval(ruby,[0,.128+.0155*k,.021-.00177*k],.00411-.00052*k,9,5)
 # Quillon curves down into a fine knuckle bow.
 # A continuous swept knuckle bow with an inset gold line along its outside.
 t=np.linspace(0.,1.,53)
 arc=np.stack([-.075-.109*t*(1.-t)+.05*t**3,.088-.166*t-.042*t**3*(1.-t),t*.0],axis=1)
 g.wire(bronze,arc,.0047+.0022*(2*t-1)**4,14)
 for side in (-1,1):
  g.wire(glint,arc+[0,0,side*.00464],.00084,7)
 def width(t):
  return (.028-.005*sin(pi*t)+.008*np.exp(-((t-.807)/.119)**2))*(1.-.997*ease((t-.871)/.129)**1.92)
 def point(t,x,z):
  bend=.128*t**2.72-.019*t
  return [bend+width(t)*x,.093+.831*t,z*(1.-.83*t**4)*(1.-.989*ease((t-.93)/.07))]
 # The fuller and the cutting edge have distinct surface normals.
 ts=np.linspace(0,1,90)
 section=[(-1,.0),(-.653,.004),(.133,.0068),(.33,.0047),(.52,.0051),(.865,.004),(1,.0)]
 for side in [1,-1]:
  for i,((x,z),(xx,zz)) in enumerate(zip(section,section[1:])):
   points=np.array([[point(t,x,z*side),point(t,xx,zz*side)]for t in ts])
   p=points.reshape(-1,3)
   n=norm(np.cross(np.gradient(points,axis=1),np.gradient(points,axis=0))).reshape(-1,3)*side
   idx=np.arange(len(ts)-1)[:,None]*2
   tri=(idx+[0,1,2,1,3,2]).reshape(-1,3)
   g.geometry[[edge,steel,ridge,steel,ridge,edge][i]].append((p,n,tri if side==1 else tri[:,::-1]))
  for k in [-1,1]:
   g.wire(gold,[point(t,.677+.093*k*sin(27*t),.0049*side)for t in np.linspace(.021,.886,94)],.00072,5)
  for i in range(8):
   t=.111+i*.092
   g.oval(glint,point(t,.69,.005*side),.00188,7,5)
 g.finish(hilt,"Steel and garnets")
