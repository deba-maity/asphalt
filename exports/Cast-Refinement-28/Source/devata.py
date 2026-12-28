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
 size={'Brahma':.41,'Indra':.279,'Ocean':.265,'Agni':.259}[name]
 y0=.079 if name!='Brahma' else .089
 def p(a,v):
  return np.array([size*v*sin(a),y0+size*v*cos(a),-.296+.014*v])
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
 gripframe=M.node('Divine sign',None,M.attach('hand_r'),translation=[-.076,-.024,-.005],rotation=inverse(R_GRIP).tolist(),extras={'reviewProp':True})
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
   for i in [-1,1]:
    spark=np.array([[.014*i,.2*s,0],[.081*i,.315*s,.017*i],[.048*i,.301*s,.032],[.132*i,.461*s,0],[.073*i,.432*s,-.007],[.193*i,.579*s,.051*i]])
    spark[:,2]+=.043
    g.wire(hot,spark,[.003,.009,.004,.006,.003,.0003],6)
 elif name=='Ocean':
  turn(g,old,[(-1.086,.016),(-.089,.013),(.084,.019),(.459,.014),(.49,.037),(.549,.041),(.589,.016)])
  for y in [-1.068,-1.04,-.118,-.102,.103,.119,.351,.365,.419,.444,.484,.514,.553]:rim(g,gold,y,.021 if y<.479 else .041,.004)
  for s in (-1,1):
   arc(g,gold,[[0,.469,0],[s*.047,.573,0],[s*.131,.586,0],[s*.125,.713,0],[s*.157,.771,0],[s*.119,.867,0]],[.011,.023,.019,.014,.01,.0004],12)
   arc(g,hot,[[0,.51,0],[s*.096,.628,0],[s*.112,.695,0],[s*.067,.769,0],[s*.075,.813,0]],[.009,.011,.01,.005,.00015])
   for i in range(7):
    k=i*.47
    g.oval(pearl,[s*(.105+.033*sin(k)),.713+.059*cos(k),.011],.006,9,5)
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
  g.oval(hot,[0,.204,0],[.119,.071,.12],28,13)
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
   u=np.linspace(0.,1.,22)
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
def offer(rig,r,t):
 name=r['name']
 if name not in ['Agni','Brahma','Indra','Ocean','Mainaka']:return
 a=t*pi/2.6
 side=.395 if name=='Ocean' else .31
 if name=='Mainaka':
  for s,h in [(-1,'r'),(1,'l')]:
   rig.arm(h,[s*.512,1.298+.055*sin(a),.254],[s*.48,1.092,-.144])
   grip(rig,h,.204)
  return
 pitch=2.*sin(a);roll=26. if name=='Indra' else .5
 cuff=mul(euler(pitch,-14.+2.*sin(a),roll+3.38*cos(a)),R_GRIP)
 pos=np.array([-side,1.224+.063*sin(a),.39])
 rig.arm('r',pos-rotate(cuff,[-.076,-.024,-.005]),[-.516,1.015,-.052])
 rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
 grip(rig,'r',.968)
 axis,target,bend={'Agni':([141.,-59.,-8.+8*sin(a)],[.273,1.268,.297],.174),'Brahma':([46.,-66.,-33.],[.353,1.144,.213],.218),
  'Indra':([16.,-48.,-57.],[.297,.998,.147],.537),'Ocean':([144.,-78.,4.+6*sin(a)],[.325,1.264,.335],.193)}[name]
 q=euler(*axis)
 rig.arm('l',np.array(target)+[.0,.041*sin(a),.0]-rotate(q,[.071,-.007,.0]),[.452,1.037,.022])
 rig.orient('hand_l',mul(q,rig.rest['hand_l'][1]))
 grip(rig,'l',bend)
