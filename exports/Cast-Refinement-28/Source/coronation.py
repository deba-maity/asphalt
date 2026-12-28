"""Two fitted Ayodhya headpieces. The campaign reuses their separate head joints."""
from atelier import Metalwork,tint,np,pi,sin,cos,norm
def pair(m,frame,r):
 if r["name"] not in ("RamaKing","SitaQueen"):return
 sita=r["name"]=="SitaQueen"
 g=Metalwork(m)
 gold=m.material("Raised gold",tint("efb550"),.8,.271)
 rim=m.material("Sun facets",tint("ffd683"),.68,.22)
 shade=m.material("Antique gold",tint("8c4821"),.51,.334)
 enamel=m.material("Jewel lining",tint("721930" if sita else "14545a"),.22,.287)
 gem=m.material("Solar ruby" if sita else "Cabochons",tint("cf2445" if sita else "14937d"),.42,.126)
 milk=m.material("Seed pearl",tint("fff2d1"),.19,.294)
 zc=-.009 if sita else -.013
 y=.151 if sita else .149
 def ring(t,h=0,extra=0,shrink=1):
  if sita:
   # Centre the circlet above the swept temples. Account for the
   # front rolls on either side of the parting and the tighter nape.
   bulge=.017*np.exp(-((cos(t)-.75)/.272)**2)*min(1.,abs(sin(t))*3.31)
   return np.array([(.102*shrink+extra+bulge)*sin(t),y+h+.008*sin(t)**2+.007*(cos(t)-1),.002+(.1155*shrink+extra+bulge)*cos(t)])
  return np.array([((.105 if sita else .118)*shrink+extra)*sin(t),y+h+.01*sin(t)**2+.006*(cos(t)-1),zc+((.124 if sita else .142)*shrink+extra)*cos(t)])
 def band(thick,heights,material,flip=False):
  a=np.linspace(0,pi*2,80,endpoint=False)
  pts=np.array([[ring(t,h,thick,s)for t in a] for h,s in heights])
  dr=np.stack([np.sin(a),0*a,np.cos(a)],1)
  n=norm(np.cross(np.gradient(pts,axis=1),np.gradient(pts,axis=0)))
  if (dr*n).sum()<0:n=-n
  g.grid(material,pts,-n if flip else n)
 def line(h,mat,radius,extra=0.,scale=1.):
  g.wire(mat,[ring(t,h,extra,scale)for t in np.linspace(0,2*pi,96)],radius,7)
 def jewel(t,h,rad,x=.004,z=.0,s=1):
  p=ring(t,h,z,s)
  axis=np.array([sin(t),0,cos(t)])
  g.oval(gold,p,[rad,rad*1.21,rad],9,6)
  g.oval(gem,p+axis*(rad*.367),[rad*.747,rad,rad*.747],16,11)
  if sita:
   tangent=np.array([cos(t),0,-sin(t)])
   for j in range(12):
    phi=j*pi/6
    point=p+rad*(axis*.569+tangent*.817*cos(phi)+[0.,1.038*sin(phi),0.])
    g.oval(rim if j%2 else milk,point,.001356,8,5)
  g.oval(milk,p+axis*rad+np.array([-.001,rad*.56,0]),rad*.109,6,4)
 def petal(t,h,l,arc,pad,top=1.,tone=gold):
  for k in [-1,1]:
   g.wire(tone,[ring(t+k*arc*sin(pi*u)**.8,h+u*l,pad+.0035*sin(pi*u),1.+u*(top-1.)) for u in np.linspace(0,1,11)],.00197,6)
 band(.0,[(.0,1.),(.011,1.016),(.023,1.009),(.033,1.)],enamel)
 for h,w in [(0,.0033),(.005,.0014),(.028,.0016),(.033,.0034)]:line(h,gold if h<.03 else rim,w,.002)
 for i in range(56):
  t=i*pi/28
  g.oval(milk if i%2 else rim,ring(t,-.004,.001),.00286,7,4)
 for t in np.linspace(-pi,pi,30,endpoint=False):
  petal(t,.003,.027,.088,.004)
  g.oval(milk,ring(t,.016,.004),[.0036,.005,.0036],8,5)
 if not sita:
  bands=[(.032,1.),(.041,1.012),(.067,.957),(.085,.93),(.104,.853),(.117,.842),(.133,.768),(.149,.753),(.174,.57),(.179,.437),(.184,.218),(.192,.115)]
  band(.0,bands,shade)
  for n in range(26):
   a=n*pi/13.
   path=[ring(a,h,.0009,k)for h,k in bands[:-1]]
   g.wire(gold,path,np.linspace(.0044,.0027,len(path)),6)
   g.oval(rim,ring(a,.091,.0035,.908),.0037,7,4)
  for i,(h,k) in enumerate(bands):
   if i in (1,3,5,6,7,9):line(h,gold,.0046,.002,k);line(h+.005,rim,.0017,.001,k)
  for t in np.linspace(-pi,pi,18,endpoint=False):
   petal(t,.036,.054,.134,.006,.925,rim)
   jewel(t,.063,.008,z=.006,s=.982)
   g.oval(milk,ring(t,.118,.006,.84),.0037,8,5)
  g.oval(gold,[0,y+.193,zc],[.026,.021,.026],16,8)
  g.oval(gem,[0,y+.214,zc],[.012,.022,.012],14,9)
  g.oval(milk,[0,y+.237,zc],.005,8,5)
 for i in range(-7,8):
  t=.208*i
  l=(.077 if i==0 else .061 if abs(i)%2==0 else .046)*max(.38,1-abs(i)*.081)
  if not sita:l*=.841
  petal(t,.019,l,.116,.012,1.031)
  jewel(t,.019+l*.46,.0079 if i else .013,z=.014,s=1.02)
  g.oval(milk,ring(t,.019+l,.012,1.031),.003,7,5)
 if sita:
  for side in [-1.,1.]:
   for j in range(14):
    t=.42+j*.079
    h=-.031*sin(pi*j/13)-.008
    g.oval(milk,ring(t*side,h,.0021),.00321,8,5)
   g.wire(rim,[ring(side*(.42+.079*u),-.031*sin(pi*u/13)-.008,.0019)for u in np.linspace(0,13,43)],.00084,6)
 else:
  for n in range(18):
   a=pi*n/9
   u=ring(.0,.072,.013)
   d=np.array([sin(a),cos(a),.0])
   g.wire(rim,[u+d*.018,u+d*(.037 if n%2 else .044)],np.array([.0032,.0004]),6)
  g.oval(gold,u,.022,12,8)
  g.oval(gem,u+[.0,.0,.011],.015,12,8)
 jewel(0,.009,.014,z=.009)
 g.oval(milk,ring(.0,-.011,.014),[.004,.006,.004],9,6)
 node=g.finish(frame,"Court diadem")
 m.j["nodes"][node].update(scale=[.831,.786,.868] if sita else [.799,.725,.869],translation=[0.,.027,.001] if sita else [0.,.051,-.002])
