"""Seat the separate turbaned keeper at the base of the elephant's neck."""
from joints import *

def trunk(M,head,war):
 from refine import joint_data
 chain=head
 joints=[];centers=[]
 step=.143
 for i in range(14):
  u=i/13.
  v=M.node("Proboscis %02d"%i,None,chain,translation=[.0,-.057,.726] if i==0 else [.0,-step,0.])
  joints.append(v);centers.append([0.,2.091-i*step,1.943])
  # Keep the inlet ahead of the front knee at the base. A separate wave
  # reaches the tip later as the animal raises the loose end of its trunk.
  bend=1.19-(12.8 if war else 4.9)*u**1.83-(9.7 if war else 3.83)*u**4
  swing(M,v,[(2.42 if war else 2.02)+u*1.13,.467,.873],.48+u*1.19,
        [bend,.0,.327-np.sin(u*7)*.793])
  chain=v
 B=np.tile(np.eye(4),(len(joints),1,1))
 B[:,3,:3]=-np.asarray(centers)
 buf=M.block(B.astype('<f4').tobytes())
 inv=add(M.j['accessors'],dict(bufferView=buf,componentType=5126,count=len(B),type='MAT4'))
 skin=add(M.j['skins'],dict(joints=joints,inverseBindMatrices=inv,skeleton=joints[0],name='Trunk'))
 g=Metalwork(M)
 mat=M.material('Gaja | proboscis',tint('524748' if war else '655d59'),.009,.826)
 u=np.linspace(-.065,1.,284)[:,None];a=np.arange(47)*2*pi/47.
 r=np.interp(u,[-.065,.006,.034,.079,.17,.328,.624,.877,.987,1.],[.106,.205,.211,.186,.169,.132,.102,.079,.073,.071])
 theta=a-u*.44
 ribs=(1.+.0121*np.sin(17.*theta+np.cos(43.*u))+.015*np.sin(3.*theta))
 rings=(1.+.0095*np.sin(258.*u+.725*np.cos(4*theta))+.004*np.sin(539.*u+2.681*np.cos(6*theta)))
 r=r*ribs*rings
 x=r*np.sin(theta)
 y=2.091-u*(13*step)+.003*np.sin(2*theta)
 z=1.943+r*np.cos(theta)
 pts=np.stack([x,y,z],axis=2)
 n=norm(np.cross(np.gradient(pts,axis=0),np.roll(pts,-1,axis=1)-np.roll(pts,1,axis=1)))
 if np.sum(n*(pts-[.0,.0,1.943])*[1.,0.,1.])<0:n=-n
 g.grid(mat,pts,n)
 p,n,t=g.geometry[mat][0]
 part=M.primitive(p,n,t,mat)
 f=np.clip((2.091-p[:,1])/step,0.,12.999)
 j=np.zeros((len(f),4),dtype='<u2');j[:,0]=np.floor(f);j[:,1]=j[:,0]+1
 w=np.zeros((len(f),4));w[:,1]=f-j[:,0];w[:,0]=1.-w[:,1]
 part['attributes'].update(JOINTS_0=joint_data(M,j),WEIGHTS_0=M.put(w),TEXCOORD_0=M.put(np.ones((len(p),2))))
 M.node('Flexible trunk',[part],skin=skin)
 part_joint=Metalwork(M)
 dark=M.material('Nostrils',tint("1f181d"),.0,.657)
 part_joint.oval(mat,[.0,-.018,.0],[.072,.042,.074],31,17)
 part_joint.oval(mat,[0.,-.043,.051],[.023,.038,.027],22,16)
 for d in [-1,1]:
  part_joint.oval(dark,[.029*d,-.056,.001],[.021,.005,.022],13,8)
 part_joint.finish(joints[-1],'Prehensile lip')

def dress(M,root,head,r,mats):
 from jewels import signet
 from locks import sample
 from refine import joint_data
 gold0,gold,sun,ruby,leather,deep=mats
 war=r['name']=='WarElephant'
 from saddle import reins
 reins(M,root,head,mats)
 g2=Metalwork(M)
 for d in [-1,1]:
  # A gilt cheek guard follows the curvature from the temple down to the tusk.
  controls=np.array([[.011,.529,.602],[.151,.513,.657],[.243,.435,.711],[.296,.267,.76],[.317,.099,.781],[.262,-.093,.802],[.196,-.238,.832]])*[d,1,1]
  path=sample(controls,np.linspace(0.,1.,47))
  g2.wire(gold0,path,.019,9)
  for j,c in enumerate(path[::2]):
   g2.oval(gold if j%3 else sun,c,.021,10,7)
   g2.oval(ruby if j%4==0 else gold,c+[.002*d,.002,.011],.014,9,6)
 from gajamukha import eyes
 eyes(M,head,war)
 g2.finish(head,'Bridle')

def fan(m,head,d,r):
 # A convex sweep on the leading edge and fine scallops on the lower edge.
 hinge=m.node("Ear "+str(d),None,head,translation=[d*.373,.056,.197])
 swing(m,hinge,[4.,d*14.2,d*2.13],.379*d,[-6.,d*7.1,d*-3.61],2)
 from natural import surface
 from locks import sample
 g=Metalwork(m)
 skin=m.material("Gaja | fan",tint("634e48"),.02,.858)
 edge=m.material("Gaja | fold",tint("413437"),.0,.76)
 key=np.array([[.046,.018],[.147,.381],[.339,.43],[.537,.358],[.706,.211],[.748,.063],[.674,-.152],[.517,-.364],[.356,-.581],[.18,-.638],[.079,-.507],[.046,.018]])
 poly=sample(key,np.arange(129)/129.)
 u=np.linspace(.002,1.,39)[:,None]
 centre=np.array([.286,-.031])
 p=centre+(poly[None,:,:]-centre)*u[:,:,None]
 x,y=p.transpose(2,0,1)
 x+=.0062*u**5*np.sin(126*y)
 z=-.417*x+.071*u*u+.184*np.sin(x*3.39)+.061*y-.114*np.sin(u*pi)
 z+=.026*(u**1.738)*np.sin(y*21.+x*9.)
 P=np.stack([d*x,y,z],2)
 n=surface(P,[.0,.0,1.])
 g.grid(skin,P,n)
 g.wire(edge,np.vstack([P[-1],P[-1,0]]),.0153,10)
 for i in range(22,101,14):
  g.wire(skin,P[16:,i]+.004*n[16:,i],np.linspace(.006,.00061,len(P)-16),7)
 g.finish(hinge,"Pinna")

def plates(M,head,mats,war):
 from jewels import signet
 g=Metalwork(M)
 deep,gold,shine,gem,hide,lining=mats
 gem=M.material('Cabochons',tint('95193c' if war else '00746e'),.412,.176)
 enamel=M.material('Chased field',tint('15173a' if war else '671416'),.203,.387)
 rows=[[-.106,.024,.96],[-.037,.123,.952],[.028,.163,.916],[.126,.186,.907],[.231,.201,.884],[.318,.166,.839],[.392,.143,.776],[.458,.077,.727],[.514,.023,.663]]
 def local(t,x=.0,z=.0):
  y,width,depth=np.array([np.interp(t,np.linspace(.0,1.,len(rows)),arr)for arr in np.array(rows).T])
  return np.array([x*width,y,depth-.042*x*x+z])
 a=np.arange(52)*pi/26
 points=np.array([[local(t,sin(k),.014*cos(k)) for k in a] for t in np.linspace(0.,1.,89)])
 n=norm(np.cross(np.roll(points,-1,axis=1)-np.roll(points,1,axis=1),np.gradient(points,axis=0)))
 g.grid(enamel,points,n)
 for side in [-1,1]:
  for x,w,m in [(.999,.011,gold),(.842,.0058,shine),(.724,.0043,deep)]:
   g.wire(m,[local(t,side*x,.012)for t in np.linspace(0.,1.,74)],w,9)
  for j in range(23):
   t=(1.+j)/25.
   g.oval(gold,local(t,side*.788,.019),.0073,8,6)
   if j%3==0:g.oval(gem,local(t,side*.892,.019),.0072,10,7)
  for j in range(9):
   a=pi*(j+.5)/9
   g.wire(shine,[local(.304+.192*sin(t)*sin(a),side*(.496+.2*sin(3.*a))*cos(t),.021)for t in np.linspace(0.,pi,19)],.0031,6)
 signet(g,(deep,gold,shine,gem,hide,lining),local(.543,0.,.035),.108,14)
 signet(g,(deep,gold,shine,gem,hide,lining),local(.192,0.,.034),.043,8)
 signet(g,(deep,gold,shine,gem,hide,lining),local(.764,0.,.044),.049,9)
 for j in range(3):
  g.oval(shine,local(.886+.045*j,0.,.02),.012-j*.002,9,6)
 for d in [-1,1]:
  for t in [.0,.049,.098]:
   p=np.array([d*(.285+t*.205),-.353-t*.422,.921+t])
   rad=.081-t*.068
   g.wire(gold,[p+rad*np.array([.979*cos(v),.919*sin(v),.388*sin(v)-.199*d*cos(v)]) for v in np.linspace(0,pi*2,51)],.009,8)
 g.finish(head,'Brow plate and gilded tusk bands')
