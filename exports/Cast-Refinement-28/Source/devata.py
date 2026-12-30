"""Divine attributes, animated thunderbolt, sea trident and swept pinions."""
from raj import *
def flame_material(M,kind,code):
 index=M.material('Radiance '+kind,tint(code),.025,.513)
 M.j['materials'][index]['emissiveFactor']=(.43*tint(code)).tolist()
 return index
def corona(M,F,r,m):
 # A luminous open-work nimbus with granulated rays. No opaque disc across the scenery.
 name=r['name']
 if name in ['Tumburu','Matali','Mainaka']:return
 bronze,gold,sun,stone,leather,edge=m
 aura=flame_material(M,'aqua' if name=='Ocean' else 'blue' if name=='Indra' else 'sun','9de2ec' if name in ['Ocean','Indra'] else 'ffbd51')
 g=Metalwork(M)
 size={'Brahma':.402,'Indra':.34,'Ocean':.298,'Agni':.301}[name]
 y0={'Brahma':.075,'Indra':.143,'Ocean':.119,'Agni':.127}[name]
 depth=.299 if name=='Brahma' else .236
 def p(a,v):
  return np.array([size*v*sin(a),y0+size*v*cos(a),-depth+.014*v])
 for v,w,mat in [(.865,.0023,bronze),(.888,.0021,aura),(.912,.0017,gold),(.995,.00273,gold),(1.,.00347,aura)]:
  g.wire(mat,[p(t,v) for t in np.linspace(0,2*pi,121)],w,7)
 count=44 if name=='Brahma' else 34
 for j in range(count):
  t=j*2*pi/count
  a=p(t,.889)
  b=p(t,.954)
  c=p(t,1.017)
  if j%2==0:
   span=pi/count*.9
   for s in [-1,1]:
    arc(g,bronze,[a,p(t+s*span*.844,.949),c,p(t+s*span*.364,1.069),p(t,1.11)],[.0014,.0021,.0014,.0018,.0001],6,13)
   g.oval(stone,b,[.0034,.006,.004],9,5)
  else:
   g.wire(gold,[a,b,c],.0013,7)
   g.oval(aura,b,.004,8,5)
  ray=p(t,1.167+.153*(j%2))
  g.wire(aura,[c,ray],[.0027,.00007],5)
 g.finish(F,'Celestial circle')
def pinions(M,F,r,m):
 g=Metalwork(M)
 old,gold,light,stone,tie,band=m
 hues=[M.material('Forge | auric '+str(i),tint(c),.48,.41)for i,c in enumerate(['8d4823','ce7927','c49d4b','ebac43','edc263','cf9437'])]
 for side in (-1.,1.):
  wing=M.node('Rising wing '+str(side),None,M.attach('spine_03'),translation=[.115*side,.027,-.109])
  times=np.linspace(0,5.2,15)
  qs=np.array([euler(-10+sin(2*pi*t/5.2)*4.,side*(14.+5*cos(2*pi*t/5.2)),side*(5.+3*sin(4*pi*t/5.2)))for t in times])
  qs[-1]=qs[0]
  M.track(wing,'rotation',times,qs)
  def point(x,y,z):
   return np.array([side*x,y,z])
  spine=[point(0,.0,0),point(.216,.224,-.151),point(.473,.234,-.173),point(.733,.479,-.106)]
  arc(g,hues[0],spine,[.087,.066,.047,.0005],15)
  arc(g,gold,[p+[0,.038,.036]for p in spine],[.016,.017,.009,.0006],12)
  # Double rows of articulated coverts, swept with the pinion bone.
  for i in range(29):
   u=i/29.
   lead=point(.023+.646*u,.051+.339*u+.044*sin(5.8*u),-.095*sin(u*2.5))
   base=lead+point(.018,-.067,.033)
   tip=lead+point(.064+.054*u,.004+.126*u,.025)
   arc(g,hues[4-i%2],[base,lead,tip],[.022,.034*(1.-.45*u),.0004],11)
   arc(g,gold,[base+[0,0,.022],lead+[0,0,.033],tip],[.003,.005,.0002],6)
  signet(g,m,point(.05,.012,.078),.061,12)
  # The primaries turn upwards at the tip. The secondaries overlap into the arm.
  # Short rounded coverts bridge the carpal to the flight-feather roots.
  for j in range(28):
   u=(j+.37)/28.
   p0=point(.014+.646*u,.089+.339*u+.044*sin(5.8*u),-.083*sin(u*2.5))
   p1=point(.056+.675*u,.018+.302*u+.046*sin(5.8*u),.002-.071*u)
   p2=point(.116+.705*u,-.146+.231*u+.232*u*u,.013-.107*u)
   # Inset root and a sliding pointed lamella, with the rachis in relief.
   arc(g,hues[2+j%2],[p0,p1,p2],[.003,.029-.004*u,.001],13,27)
   def covert(v,x):
    w=(.034-.006*u)*sin(pi*v)**.63
    mid=p0*(1.-v)**2+2.*p1*v*(1.-v)+p2*v*v
    return mid+point(w*x+.034*v*v,.202*w*x,.008+w*(.85+.42*(1.-abs(x))+.27*x)+.026*v*v)
   open_sheet(g,hues[3+j%3],[[covert(v,q)for q in np.linspace(-1.,1.,11)]for v in np.linspace(.001,.999,23)])
   for edge in [0.,.98]:
    g.wire(gold if not edge else old,[covert(v,edge)for v in np.linspace(.045,.96,25)],.00146,6)
  for j in range(4):
   count=17+j*4
   for i in range(count):
    u=i/(count-1)
    start=point(.049+.566*u,.032+.166*u+.162*u**4,-.116*u+.044*j)
    end=point(.145+1.065*u+.181*sin(2.74*u),-.723+.73*u+.97*u**3,-.247-.147*(1.-u))
    r0=start+(end-start)*(.964-.221*j+.014*sin(i*3.46))
    r0[2]+=.046*j
    dir1=norm(r0-start)
    width=norm(np.cross([0.,0.,side],dir1))*(.086-.0138*j)*(1.-.21*u)
    def pen(v,x):
     curve=start*(1-v)+r0*v+point(.068*sin(v*pi),-.093*sin(v*pi),.103*sin(v*pi))
     k=sin(pi*(.047+.945*v))**.61
     curve+=width*x*k*(1.-.163*v+.172*x)
     curve[2]+=.0135*k*(1.-x*x)
     return curve
    open_sheet(g,hues[(i%2+4-j)%6],[[pen(v,x)for x in np.linspace(-1,1,11)]for v in np.linspace(.001,1.,23)])
    arc(g,gold,[pen(v,0.)for v in np.linspace(0.,1.,13)],[.0034,.00191,.0001],6,18)
    for k in range(11):
     off=.13+.067*k
     g.wire(old if j<2 else light,[pen(off+.105,-.93),pen(off,.0),pen(off+.091,.977)],.00077,5)
  # Sweep the lower coverts behind the elbow throughout the welcome.
  # Keep the root fixed and shear the quills and gold trim together.
  # Normals follow the inverse transpose of the same shear.
  for pieces in g.geometry.values():
   for pos,normal,_ in pieces:
    pos[:,2]+=.18*pos[:,1]-.39*side*pos[:,0]
    normal[:,0]+=.39*side*normal[:,2]
    normal[:,1]-=.18*normal[:,2]
    normal/=np.maximum(1.e-9,np.linalg.norm(normal,axis=1,keepdims=True))
  g.finish(wing,'Layers of gold')
  g=Metalwork(M)
def held(M,r):
 name=r['name']
 if name not in ['Agni','Brahma','Indra','Ocean']:return
 g=Metalwork(M)
 m=colours(M,r['gem'],r['skirt'])
 old,gold,gleam,stone,strap,inner=m
 pearl=M.material('Sea pearl',tint('fcefd4'),.23,.24)
 hot=flame_material(M,'aqua' if name=='Ocean' else 'blue' if name=='Indra' else 'sun','8decfc' if name in ['Ocean','Indra']else 'ffb84b')
 gripframe=M.node('Divine sign',None,M.attach('hand_r'),translation=M.shaft_offset.tolist(),rotation=inverse(R_GRIP).tolist(),extras={'reviewProp':True})
 # Fitted segmented grip under the fingers, including a gilded sleeve
 # around the much thinner live lotus stem.
 turn(g,old,[(-.089,.01),(-.078,.019),(-.067,.0187),(.067,.0187),(.078,.019),(.09,.01)])
 for y in [-.082,-.073,.073,.082]:rim(g,gold,y,.0192,.0024)
 for j in range(8):
  h=j*pi/4.
  g.wire(gold,[[.01823*sin(h+u),.021*u,.01823*cos(h+u)]for u in np.linspace(-3.1,3.1,29)],.00061,6)
 if name=='Indra':
  turn(g,old,[(-.214,.013),(-.154,.044),(-.121,.03),(-.109,.024),(-.093,.018),(.093,.018),(.109,.024),(.121,.03),(.154,.044),(.214,.013)])
  for s in (-1,1):
   for j in range(6):
    t=pi*j/3
    def core(y,w,a=0):return np.array([w*sin(t+a),s*y,w*cos(t+a)])
    arc(g,gold,[core(.119,.021),core(.158,.033),core(.202,.084),core(.271,.126),core(.326,.112),core(.364,.069),core(.384,.023)],[.011,.016,.015,.013,.011,.009,.0001],10,37)
    arc(g,old,[core(.181,.068),core(.246,.048),core(.303,.026),core(.378,.002)],[.011,.008,.005,.00013])
    for y,w in [(.166,.049),(.276,.124)]:g.oval(stone,core(y,w),.013,13,7)
   for y,w in [(.098,.025),(.11,.028),(.129,.035),(.163,.046),(.185,.043)]:rim(g,gold,y*s,w,.004)
   arc(g,hot,[[0,s*.146,0],[0,s*.257,0],[0,s*.338,0],[0,s*.496,0]],[.009,.031,.018,.0001],12)
   g.oval(hot,[0,s*.261,0],[.046,.098,.046],19,15)
   # Small arcing discharges travel between the inner crystal and the
   # twelve tips of the cage. Leave the outline of the vajra legible.
   rng=np.random.default_rng(181+s)
   for j in range(6):
    t=pi*j/3.
    steps=np.linspace(0.,1.,29)
    def bolt(v):
     noise=rng.normal(0.,.006,3)*sin(pi*v)**.7
     return core(.246+.115*v+.042*sin(v*pi*1.6),.02+.056*v+.041*sin(pi*v),.54*(v-1))+noise
    spark=[bolt(v) for v in steps]
    g.wire(hot,spark,.0008+.00131*np.cos(steps*8.3)**2,7)
    for i in range(9,22,6):
     tip=core(.36+.051*rng.random(),.047,.06)
     arc(g,hot,[spark[i],.54*spark[i]+.46*tip+rng.normal(0.,.009,3),tip],[.00144,.00084,.00001],6,9)
 elif name=='Ocean':
  from ashrama import SHOE
  g.oval(old,[0,-1.086,0],SHOE,24,14)
  turn(g,old,[(-1.086,.016),(-.089,.013),(.084,.016),(.459,.014),(.49,.037),(.549,.041),(.589,.016)])
  for y in [-1.068,-1.04,-.118,-.102,.103,.119,.351,.365,.419,.444,.484,.514,.553]:rim(g,gold,y,.021 if y<.479 else .041,.004)
  for s in (-1,1):
   arc(g,gold,[[0,.469,0],[s*.047,.573,0],[s*.131,.586,0],[s*.125,.713,0],[s*.157,.771,0],[s*.119,.867,0]],[.011,.023,.019,.014,.01,.0004],12)
   arc(g,hot,[[0,.51,0],[s*.096,.628,0],[s*.112,.695,0],[s*.067,.769,0],[s*.075,.813,0]],[.009,.011,.01,.005,.00015])
   def pearl_wire(k):return [s*(.112+.033*sin(k)),.713+.059*cos(k),.011]
   g.wire(gold,[[s*.071,.761,.0]]+[pearl_wire(k) for k in np.linspace(-.9,3.14,28)]+[[s*.128,.651,.0]],.0017,6)
   for k in np.linspace(.0,3.01,7):
    g.oval(pearl,pearl_wire(k),.006,11,7)
  arc(g,gold,[[0,.497,0],[0,.657,0],[0,.76,0],[0,.957,0]],[.037,.016,.043,.0001],12)
  arc(g,hot,[[0,.706,.02],[0,.774,.033],[0,.94,.002]],[.005,.014,.0001],10)
  signet(g,m,[0,.565,.023],.049)
  for s in [-1.,1.]:
   ts=np.linspace(0.,1.,91)
   # Counterwound tide curls anchored at the metal ferrules.
   for j in range(2):
    def tide(u):
     a=s*(u*4.55*pi+pi*.45*j)
     rad=.019+.041*u+.009*cos(20.*u)
     return [rad*cos(a),.102+.381*u,rad*sin(a)]
    g.wire(hot if j==0 else gold,[tide(t)for t in ts],.003,8)
    for t in ts[6::12]:g.oval(pearl,tide(t),.006,10,6)
 elif name=='Agni':
  turn(g,old,[(-.148,.001),(-.126,.041),(-.069,.018),(.094,.018),(.136,.047),(.189,.117),(.214,.129),(.226,.111),(.192,.077),(.166,.002)])
  for y,w in [(-.113,.036),(.128,.052),(.188,.118),(.203,.127),(.221,.128)]:rim(g,gold,y,w,.0046)
  for j in range(16):
   t=j*pi/8
   arc(g,gold,[[sin(t)*.04,.131,cos(t)*.04],[sin(t)*.098,.147,cos(t)*.098],[sin(t)*.132,.217,cos(t)*.132]],[.003,.012,.00013])
  g.oval(hot,[0,.204,0],[.113,.026,.113],28,13)
  orange=flame_material(M,'orange','ff5d15')
  for j in range(14):
   t=j*2*pi/14
   width=.078 if j%3 else .027
   pivot=M.node('Living fire '+str(j),None,gripframe,translation=[width*sin(t),.205,width*cos(t)])
   times=np.linspace(0,5.2,37)
   sc=np.array([[1.+.09*cos(8*pi*t0/5.2+j),.85+.238*sin(2*pi*t0*(3+j%3)/5.2+j*1.47),1.+.085*sin(6*pi*t0/5.2+j)]for t0 in times])
   sc[-1]=sc[0]
   M.track(pivot,'scale',times,sc)
   section=Metalwork(M)
   u=np.linspace(0.,1.,43)
   h=.139+.171*(.099-width)/.095+.056*sin(t*13)
   section.wire(orange if j%3 else hot,np.column_stack([.03*np.sin(u*6.9+j)*u,u*h,.016*np.cos(u*7.+j)]),.0003+.035*(1.-u**.88),11)
   section.finish(pivot,'Candle tongue')
 else:
  stem=M.material('Lotus stem',tint('61852c'),0,.57)
  petals=[M.material('Waterlotus '+str(i),tint(c),.007,.411)for i,c in enumerate(['cf4059','ff89a0','f7b6ae','fff2ca'])]
  arc(g,stem,[[0,-.194,0],[.0,-.033,0],[.0,.089,0],[-.024,.223,.001]],[.006,.006,.005,.006])
  def flower(t,v,x,j):
   h=(.047-.011*j)*sin(pi*v)**.643
   w=(.14-.023*j)*(v**.74)
   e=.024*cos(pi*.5*x)*sin(pi*v)
   return [-.024+sin(t)*w+h*x*cos(t),.223+(.051+.021*j)*v+e+.023*sin(pi*v),cos(t)*w-h*x*sin(t)]
  for j in range(4):
   for k in range(12-j):
    t=k*2*pi/(12-j)+j*.23
    open_sheet(g,petals[j],[[flower(t,u,x,j)for x in np.linspace(-1,1,9)]for u in np.linspace(.001,.999,18)])
  g.oval(hot,[-.024,.298,0],[.031,.014,.031])
 g.finish(gripframe,'Emblem of '+name)
def divine(M,r,F):
 name=r['name']
 if name not in GODS:return
 m=colours(M,r['gem'],r['sash'])
 corona(M,F,r,m)
 if name=='Mainaka':pinions(M,F,r,m)
 held(M,r)
