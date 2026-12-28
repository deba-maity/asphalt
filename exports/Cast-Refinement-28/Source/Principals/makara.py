"""Lanka armour. Fluted, overlapping lame plates and pair of guardian faces."""
from lanka import *
def lame(g,material,rows,open_back=True):
 v=np.asarray(rows)
 # Closed cross-section around the rim, including the bevel on the edge.
 h,w=v.shape[:2]
 normal=np.cross(np.gradient(v,axis=1),np.gradient(v,axis=0))
 if (normal[:,:,1]).mean()<0:normal*=-1
 normal=norm(normal)
 if not open_back:
  g.grid(material,v,normal)
  return
 verts=v.reshape(-1,3)
 k=np.arange(h*w).reshape(h,w)[:-1,:-1].reshape(-1,1)
 tri=(k+np.array([0,1,w,w,1,w+1])).reshape(-1,3)
 if np.sum(np.cross(verts[tri[:,1]]-verts[tri[:,0]],verts[tri[:,2]]-verts[tri[:,0]])*normal.reshape(-1,3)[tri[:,0]])<0:tri=tri[:,::-1]
 g.geometry[material].append((verts,normal.reshape(-1,3),tri))

def wing(M,s,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 parent=M.attach('spine_03')
 def cap(t,u,r=0.):
  # The high point rolls across the clavicle. The outer tips flare
  # rearward as the rim turns under the leading edge of the deltoid.
  apex=np.clip(1.04-abs(t)*.49,.0,1.)
  span=.279-.037*sin(t)**2-.018*max(0.,sin(t))
  x=.121+span*u+.006*sin(pi*u)
  y=.106-.088*u**1.7-.021*max(0.,sin(t))+.016*cos(t)
  dy=.1+.026*sin(pi*u)-.027*u+.018*u**3+.009*apex*u**2
  dz=.151-.022*u+.025*sin(pi*u)

  return np.array([s*x,y+(dy+r)*cos(t),.016-.045*u*u+(dz+r)*sin(t)+.037*u*max(.0,sin(t))])
 # Inside, a broad black steel cup with a narrow gold edge below the mantle.
 g.oval(black,[s*.245,.108,.003],[.148,.103,.129],36,14)
 lame(g,dark,[[cap(t,u,-.003)for t in np.linspace(-1.956,1.864,54)] for u in np.linspace(0,.955,23)])
 for t in [-1.956,1.864]:
  for m,k in [(bronze,.0),(old,-.052)]:g.wire(m,[cap(t+np.sign(t)*k,u)for u in np.linspace(0,.956,49)],.0037)
 for i in range(3):
  # Each plate has a concave shoulder, seven chased flutes and an
  # individually turned relief at its leading edge. No open tube ends.
  start=[.0,.356,.663][i];end=[.362,.668,.98][i]
  low=-1.949+i*.045;high=1.833-.035*i
  def scale(t,v,d=.0):
   wing=1.-abs(t)/2.1
   scroll=(.038+.018*cos(7.*t))*wing**2+.007*cos(14.*t)
   point=scroll*(v if i==0 else 1.)+.079*v**3*wing**2*(i==2)
   u=start+v*(end-start)+point
   raised=.012+.0085*sin(pi*v)**2+.005*(1.+cos(14.*t))*(sin(pi*v)**2)
   raised+=.077*v**3*wing**2*(i==2)
   return cap(t,u,raised+d)
  ts=np.linspace(low,high,89)
  lame(g,steel if i!=1 else dark,[[scale(t,u)for t in ts]for u in np.linspace(0.,1.,22)])
  for h,r,k,m in [(0.,.0038,.0028,bronze),(.073,.00144,.003,shine),(.9,.0022,.003,gold),(.982,.0056,.0038,bronze),(1.,.0028,.007,gold)]:
   g.wire(m,[scale(t,h,k)for t in ts],r,7)
  for t in [low,high]:g.wire(old,[scale(t,v,.0014)for v in np.linspace(.0,1.,24)],.0044,8)
  for idx in range(-4,5):
   t=idx*pi/7
   if i and abs(t)<.91:continue
   if i==2 and abs(t)<1.36:continue
   for k in [-1,1]:
    ts=np.linspace(.0,1.,23)
    # Nested lotus leaves stand above the steel backing.
    line=[scale(t+k*.197*sin(pi*v)**1.29,.115+.758*v,.0041)for v in ts]
    g.wire(bronze,line,.0022+.0021*np.sin(pi*ts),7)
    line=[scale(t+k*.197*sin(pi*v)**1.29,.115+.758*v,.0077)for v in ts]
    g.wire(old,line,.0013+.0008*np.sin(pi*ts),6)
    line=[scale(t+k*.102*sin(pi*v),.252+.503*v,.0032) for v in ts]
    g.wire(gold,line,.0015,5)
   g.oval(gold,scale(t,.481,.0028),[.011,.010,.010],11,7)
   g.oval(red if idx%2==0 else gold,scale(t,.481,.00786),[.009,.0087,.0087],11,7)
   g.oval(shine,scale(t,.812,.0041),.00377,9,6)
 # Swept talons. Close the tip by tapering both cross-section axes
 # continuously. The chased lines follow the ridge to the sharp edge.
 for k in [-1.,.0,1.]:
  t=k*.757
  d=abs(k)
  root=cap(t,.724,.009)
  def blade(u,v,h=.0):
   skew=(.038*cos(k*1.73)-.084)*u
   l=1.-u
   w=(.044-.009*d)*l**.65+.012*sin(pi*u)**1.5
   r=(.028-.005*d)*l**.86
   edge=(.76+.24*abs(cos(v)))
   p=u**1.8
   x=.038*u+(.115-.058*d)*p-.012*l+r*cos(v)*(.077+u)*.753
   y=.117*u-.066*d*u+.039*sin(pi*u)+.009*u**9
   z=skew-.064*u**2+.022*k*u
   y+=(r*edge+h)*cos(v)
   x-=r*edge*cos(v)*(1.-u)
   z+=(w+h)*sin(v)
   return root+np.array([s*x,y,z])
  us=np.linspace(.0,.997,31)
  ts=np.arange(16)*pi/8.
  for j in range(4):
   vs=ts[:5]+j*pi/2
   lame(g,[bronze,steel,steel,bronze][j],[[blade(u,v)for v in vs]for u in us])
  for v,m in [(0.,shine),(pi/2.,gold),(pi*1.5,gold),(pi,bronze)]:
   g.wire(m,[blade(u,v,.0006)for u in us],.00035+.0031*(1.-us),7)
  for h in (.137,.194,.24):
   g.wire(gold if h!=.194 else red,[blade(h,v,.0012) for v in np.linspace(0.,2*pi,30)],.0025,7)
 # Close the end over the arm with a chased steel return below the flare.
 for d in (0.,.064):
  def endcap(t,u):
   m=cap(t,.911-.18*d,.0)
   b=np.array([s*(.371-d*.36),.014-.022*u,.006])
   q=(1.-u)*m+u*b
   q[0]+=s*(.041-.34*d)*sin(pi*u);q[1]-=.092*u
   return q
  if not d:
   lame(g,black,[[endcap(t,v) for t in np.linspace(-1.943,1.827,49)] for v in np.linspace(.0,1.,19)])
   for v in [.773,.828]:
    g.wire(bronze,[endcap(t,v)for t in np.linspace(-1.95,1.851,49)],.0041)
   for t in np.arange(-1.7,1.71,.414):
    g.wire(gold,[endcap(t,v)for v in np.linspace(.0,.791,18)],.0022)
 # Chased guardian face spans the sternum side of each wing.
 g.finish(parent,'Black steel and sun gold '+str(s))
 guardian(M,parent,s,mats)

def guardian(M,parent,s,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 f=M.node('Kirti '+str(s),None,parent,translation=[s*.217,.081,.197],scale=[.905,.905,.905],rotation=euler(-8.,s*19.,s*-11.).tolist())
 def xyz(x,y,z):return np.array([x,y,z])*.001
 def relief(m,coords,r):
  p=np.array(coords)*.001
  g.wire(m,p,np.array(r)*.001,9)
 # Embossed face drawn in repoussé on a thick steel backing.
 g.oval(black,xyz(0,0,1),xyz(67,64,20),28,14)
 g.oval(bronze,xyz(0,0,10),xyz(62,57,22),28,14)
 for u in [-1,1]:
  for i in range(8):
   a=.077+2.91*i/7
   dx=u*sin(a);dy=cos(a)
   vec=[(dx*42,dy*47,24),(dx*58,dy*61,26),(dx*71,dy*69,17),(dx*82,dy*74,7)]
   relief(gold if i%2 else bronze,vec,[9,12,7,.7])
   relief(old,[(x,y,z+7.8)for x,y,z in vec[:-1]],[2.6,3.1,.7])
  for off in [0,1,2]:
   relief(bronze if off==0 else gold,[(u*4,8+6*off,30),(21*u,24+7*off,39-off*6),(u*48,29+8*off,31-off*5),(u*65,44+9*off,23-off*6)],[6,9,6,1])
  # Short beak, cheek scroll and pointed tooth.
  g.oval(black,xyz(u*26,5,34),xyz(22,14,7),16,8)
  g.oval(old,xyz(u*26,6,39),xyz(15,8,6),16,8)
  gem(g,red,xyz(u*23,5,42),.009,.006,.009,.087*u,14.*u)
  g.oval(shine,xyz(u*24,8,50),.0021,8,5)
  relief(gold,[(u*7,2,41),(u*16,-5,43),(u*31,-8,41),(u*46,1,39),(u*47,12,32)],[2,4,4.8,5,.5])
  g.oval(old,xyz(u*14,-21,35),xyz(18,12,14),15,9)
  relief(bronze,[(u*4,-17,48),(u*15,-25,47),(u*31,-24,39),(u*47,-16,32),(u*58,-2,29)],[3.5,4,6,4,.5])
  relief(shine,[(u*25,-22,38),(28*u,-37,42),(33*u,-49,45),(33*u,-53,48)],[6,4.7,2,.48])
  for i in range(3):
   relief(gold,[(u*30,-16,39),(u*42,-23-11*i,31),(u*51,-21-12*i,22)],[3.6,5,.52])
  relief(black,[(u*11,-24,41),(u*16,-31,43),(u*3,-34,46)],[3.6,4.7,1.7])
  relief(gold,[(u*2,-39,39),(u*14,-39,39),(u*22,-36,37)],[4.7,4.,.6])
  for j in range(3):
   g.oval(shine,xyz((j*4+3)*u,-30,46),xyz(2,3.6,2),7,4)
  # A garnet drop beneath each cheek.
  for k in range(4):
   g.oval(gold,xyz(u*41,-47-7*k,17),.00466,8,6)
  g.oval(red,xyz(u*41,-76,17),xyz(6,9,6),10,8)
 relief(gold,[(0,42,23),(0,16,36),(0,1,41),(0,-14,45)],[4,6,8,10])
 g.oval(black,xyz(0,-15,49),xyz(11,6,6),13,8)
 gem(g,red,xyz(0,31,36),.008,.014,.008,.0)
 g.finish(f,'Twin guardians '+str(s))
