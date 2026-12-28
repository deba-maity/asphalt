"""A hand-tooled quiver, attached at the original moving joints."""
from atelier import *
from jewels import colours
def quiver(M,name):
 blue=name=='Rama'
 cloth='015765' if blue else 'aa200d'
 antique,gold,shine,stone,hide,lining=colours(M,cloth,'3a1611' if blue else '451917')
 feather=M.material('Feather barbs',tint('00646b' if blue else '872426'),.115,.449)
 milk=M.material('Ivory tips',tint('fff0c1'),.085,.42)
 stripe=M.material('Golden shaft',tint('a45b21'),.199,.389)
 sk=M.j['skins'][0]
 def origin(i):return np.linalg.inv(M.arr(sk['inverseBindMatrices'])[i].reshape(4,4).T)[:3,3]
 def slot(key):return sk['joints'].index(M.nameid(key))
 kit=next(p for p in M.j['meshes'] if p['name']=='RiverKit')
 strap=kit['primitives'][0]
 a=strap['attributes']
 anchor=M.arr(a['JOINTS_0'])[:,0]
 points=M.arr(a['POSITION'])
 pivot=slot('TravelQuiver')
 tri=M.arr(strap['indices']).reshape(-1,3)
 tri=tri[(anchor[tri]<pivot).all(1)]
 strap['indices']=M.put(tri.ravel(),True)
 kit['primitives']=[strap]
 # Calibrate the angle of each shaft against the old reed's ends. Keep the
 # joint centres and timing so the feathers move independently when he turns.
 top=np.array([-.202,1.554,-.222])
 bottom=np.array([.113,1.049,-.085]) if blue else np.array([.087,1.027,-.052])
 pole=norm(top-bottom);length=np.linalg.norm(top-bottom)
 def axes(pole):
  ex=norm(np.cross(pole,[0,0,1]))
  return ex,norm(np.cross(pole,ex))
 for k in range(4):
  key='TravelReed'+str(k)
  part=slot(key);v=points[anchor==part]
  low=(v-v.mean(0))@pole<0
  high=v[~low].mean(0)
  base=v[low].mean(0)
  axis=norm(high-base)
  high+=axis*(.008 if k==3 else .0)
  X,Y=axes(axis);g=Metalwork(M)
  def mark(h,w=0.,angle=0.):
   return high-origin(part)-h*axis+w*(X*cos(angle)+Y*sin(angle))
  g.wire(hide,[mark(.0),mark(.27)],.00468,14)
  for off,rad,width,metal in [(0.,.00551,.0062,milk),(.006,.00564,.012,gold),(.018,.0053,.005,hide),(.024,.00542,.004,shine),(.109,.00536,.011,stripe),(.121,.00511,.004,gold)]:
   g.wire(metal,[mark(off),mark(off+width)],rad,11)
  for step in range(3):
   phase=.59+k*.89+2*pi*step/3
   for j,h in enumerate(np.linspace(0,1,42)):
    span=.0127*min(1.,h*9)**.57*(1.-h**1.7)**.62
    x=.026+h*.080
    tip=x-.0074*span/.0127
    turn=phase+.106*h
    r=.0044+span
    col=milk if j<=6 or j in (13,14)else feather
    g.wire(col,[mark(x,.0031,turn),mark((x+tip)*.5,.0021+r*.5,turn+.014),mark(tip,r,turn+.06)],[.00179,.00154,.00099],4)
   g.wire(milk,[mark(.026+h*.080,.0044+.0127*min(1.,h*9)**.57*(1.-h**1.7)**.62,phase+.106*h+.06)-axis*(-.0074*min(1.,h*9)**.57*(1.-h**1.7)**.62)for h in np.linspace(.046,1.,23)],.00067,5)
  g.finish(M.attach(key),'Vaned reed '+str(k))
 X,Y=axes(pole)
 apex=top-origin(pivot)
 g=Metalwork(M)
 def mark(h,t,r=0.):
  return apex-h*pole+(.0674-.018*h/length+r)*(X*cos(t)+Y*sin(t))
 def hoop(h,r,wire,colour):
  g.wire(colour,[mark(h,t,r)for t in np.linspace(0,2*pi,52)],wire,9)
 def surface(profile,mat,reverse=1):
  th=np.arange(64)*pi/32
  v=np.array([[mark(z,t,r)for t in th]for z,r in profile])
  n=norm(np.cross(np.gradient(v,axis=0),np.roll(v,-1,axis=1)-np.roll(v,1,axis=1)))
  if np.dot(n[1,0],X)*reverse<0:n=-n
  g.grid(mat,v,n)
 surface([(h,.0005*sin(h*76))for h in np.linspace(0,length,41)],hide)
 surface([(0,-.004),(.16,-.004),(.24,-.015),(.25,-.0583)],lining,-1)
 surface([(length,.000),(length+.008,-.006),(length+.011,-.041),(length+.0111,-.049)],antique)
 for h in (0.,.064,.141,.518,length-.013,length):
  hoop(h,.001,.0034,gold);hoop(h+.005,.0014,.00111,shine)
  hoop(h-.006,.00023,.0011,antique)
 for h in (.009,.053,.126,length-.029):
  hoop(h,.0016,.00253,stone)
 for j in range(15):
  t=j*2*pi/15
  for d in [-1.,1.]:
   v=np.linspace(0,1,15)
   g.wire(gold,[mark(.011+.038*u,t+d*.179*sin(pi*u)**1.44,.00149) for u in v],.00121+.00045*np.sin(v*pi),6)
   g.wire(antique,[mark(.083+.035*u,t+d*.195*sin(pi*u),.001) for u in v],.00166,6)
   g.wire(gold,[mark(.079+.012*u,t+.198+d*.137*u,.0014)for u in v],.00109,5)
  g.oval(gold,mark(.031,t,.0012),.0061,10,6)
  g.oval(stone,mark(.031,t,.0038),.0047,10,6)
  g.oval(shine,mark(.043,t,.002),.0024,7,5)
  g.oval(shine,mark(.095,t,.001),.0021,7,5)
 g.finish(M.attach('TravelQuiver'),'Inlaid quiver')
 if not blue:
  # The end tab is already skinned to the quiver pivot. Bring the tab
  # and the end cap together with the same falloff as the moving joint.
  j=M.arr(a['JOINTS_0']);w=M.arr(a['WEIGHTS_0'])
  tip=np.sum(w*(j==pivot),axis=1)
  u=np.unique(tri)
  tip*=np.clip((1.18-points[:,1])/.09,0.,1.)
  points[u]+=tip[u,None]*[-.050,-.008,-.005]
  M.set(a['POSITION'],points)
