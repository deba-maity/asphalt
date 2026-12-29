"""Jasmine and damask roses for the wedding, a linked sun collar for the throne."""
from atelier import *
from torque import Contact
from locks import sample
from mallika import petal

def jaymala(M,part,frame):
 king=part=='RamaKing'
 wear=Contact(M)
 cream=M.material("Seed pearl",tint("fff1cc"),.13 if king else .022,.412 if king else .686)
 rose=M.material("Rose petals",tint("9b0a22"),.023,.518)
 verm=M.material("Hibiscus petals",tint("ec2130"),.044,.431)
 leaf=M.material("Lotus ribs",tint("314425"),.034,.483)
 seam=M.material("Antique gold",tint("803910"),.73,.284)
 gold=M.material("Raised gold",tint("dd8428"),.77,.285)
 sun=M.material("Sun facets",tint("ffcb68"),.691,.224)
 gem=M.material("Cabochons",tint("01987f"),.361,.177)
 g=Metalwork(M)
 s=M.j['skins'][0]
 idx=s['joints'].index(M.nameid('neck_01'))
 origin=np.linalg.inv(M.arr(s['inverseBindMatrices'])[idx].reshape(4,4).T)[:3,3]
 pts=np.array([[0,2,-77],[62,9,-64],[102,24,-27],[121,16,5],[135,-7,49],[143,-37,91],[141,-74,136],[135,-111,164],[122,-158,179],[109,-193,183],[99,-232,185],[86,-278,176],[68,-318,166],[45,-348,163],[22,-368,161],[0,-377,161]],float)
 if king:
  pts[3:9,0]*=.898
  pts[3:9,1]+=[6,8,9,13,17,20]
  pts=pts[:9].tolist()+[[94,-176,182],[70,-202,187],[41,-221,183],[0,-231,181]]
  pts=np.array(pts)
 path=sample(np.vstack([pts,pts[-2::-1]*[-1,1,1]])*.001,np.linspace(0.,1.,634))
 d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(path,axis=0),axis=1))]
 count=2*round(d[-1]/(.025 if king else .039))
 p=np.stack([np.interp(np.linspace(0,d[-1],count+1),d,c) for c in path.T],axis=1)+origin
 from drape_fit import fitted_path
 p=fitted_path(M,p,.008 if king else .019,.0023 if king else .0028)
 T=norm(np.gradient(p,axis=0))
 N=norm(np.stack([(p[:,0]-.002)*1.51,np.maximum((p[:,1]-1.462)*3,.0),p[:,2]+.004],axis=1))
 U=norm(np.cross(T,N));V=norm(np.cross(U,T))
 g.wire(seam if king else leaf,p,.005,9)
 if king:
  for j in [-1,1]:
   g.wire(gold,p+.007*U*j,.0018,8)
   g.wire(sun,p+.007*U*j+.0016*V,.00092,6)
  for k,x in enumerate(p[:-1]):
   g.oval(seam,x,.0074,9,6)
   g.oval(gem if k%2 else gold,x+.0031*V[k],.00623,11,8)
   g.oval(cream,x-.0114*U[k],.00312,8,6)
   g.oval(sun,x+.009*U[k],.00222,8,5)
  from jewels import signet
  a=p[count//2]+[0.,-.029,.002]
  signet(g,(seam,gold,sun,gem,gem,seam),a,.0341,16)
  for k in range(-3,4):
   f=k*.32
   g.oval(cream,a+[.036*sin(f),-.037*cos(f),.0],.004,8,6)
 else:
  rng=np.random.default_rng(8859)
  for i,(x,u,v,t) in enumerate(zip(p[:-1],U,V,T)):
   wick=abs(i-count//2)%14
   red=wick in (0,1,2)
   if wick in (3,11):
    g.oval(leaf,x,.0179)
   g.oval(rose if red else cream,x,.0158 if red else .013,9,7)
   for j in range(5):
    a=j*.4*pi+i*.577
    f=sin(a)*u+cos(a)*v
    if f[2]<-.13:continue
    c=x+f*.0115
    if red:
     for k in range(7):
      petal(g,verm if k<4 else rose,c,f,.012 if k<4 else .0097,(k%4)*1.571+.365*i-.862*(k//4),.478+.51*(k//4),-.114)
    else:
     for k in range(5):
      petal(g,cream,c,f,.0098*(1.+rng.uniform(-.13,.13)),k*1.257+i,.287,.136)
    g.oval(rose if red else cream,c+.006*f,.00411,8,6)
 wear.bind(g)
