from joints import *
def wildlife(M,r):
 if r['kind']=='serpent':return coils(M,r)
 key=r['gear']
 raven=key=='Raven'
 blue=key=='River'
 high=key=='Egret'
 dove=key in ('Slate','Ivory')
 if dove:
  from dovecote import bird
  return bird(M,r)
 primary=M.material("Cobalt",tint(r['sash']),.046,.42)
 secondary=M.material("Mantle",tint(r['skirt']),.05,.417)
 gloss=M.material('Wing bar',tint("555a76" if raven else "9bd7c1" if blue else 'e7dfc3'),.108,.428)
 white=M.material('Glint',tint('fff6e4'),.107,.23)
 black=M.material('Lacquer',tint('171320'),.05,.296)
 beak=M.material('Bill',tint(r['gem']),.11,.369)
 body=M.node('Back',None,M.base,translation=[0,.626 if high else .392,0])
 swing(M,body,[2.123,1.57,.42],.38,[-6.,0,0])
 g=Metalwork(M)
 g.oval(primary,[0,0,0],[.151,.147,.283],34,21)
 g.oval(secondary,[0,-.039,.056],[.132,.132,.233],29,16)
 top=np.array([0,.234,.284] if not high else [0,.522,.263])
 g.wire(primary,[[0,.018,.173],[0,.136,.252],top+[0,-.084,-.052],top],[.125,.088,.077,.074] if not high else [.107,.063,.046,.043],22)
 def vane(g,mat,p1,p2,arc,width,lean=0):
  u=np.linspace(0,1,17)[:,None,None];v=np.linspace(-1,1,8)[None,:,None]
  n=np.array([1,0,lean])
  points=np.array(p1)*(1-u)+np.array(p2)*u+np.array(arc)*np.sin(u*pi)
  points=points+v*n*width*(.12+np.sin(u*pi)**.49)-v*v*[0,.009,0]
  g.grid(mat,points,norm(np.cross(np.gradient(points,axis=0),np.gradient(points,axis=1))))
  g.wire(gloss,points[1:-1,3,:],np.linspace(.0019,.00029,15),5)
 for i in range(-7,8):
  x=i/7
  vane(g,secondary if i%3 else primary,[x*.061,.035,-.189],[.129*x,-.023+x*x*.023,-(.587 if raven else .405)+.064*abs(x)],[0,.018,0],.027)
 g.finish(body,'Ruff and fan')
 head=M.node('Gaze',None,body,translation=top.tolist())
 swing(M,head,[9.3,-25.,3.17],.3,[0,5.,0],2)
 g=Metalwork(M)
 g.oval(primary,[0,0,0],[.112,.107,.132],31,19)
 g.oval(secondary,[0,-.036,.039],[.096,.079,.086],23,17)
 for s in [-1,1]:
  g.oval(gloss,[s*.098,.023,.041],[.014,.023,.022])
  g.oval(black,[s*.105,.023,.043],[.017,.019,.019])
  g.oval(white,[s*.119,.029,.049],.0047,9,7)
  if not raven:g.wire(white,[[s*.091,-.008,.084],[s*.12,-.009,-.019],[s*.078,.009,-.111]],[.018,.01,.002])
 length=.232 if raven else .376 if blue else .329
 for s in [-1,1]:
  g.wire(beak if s==1 else black,[[0,.006*s,.069],[0,.021*s,.153],[0,.011*s-.007,length*.79],[0,-.013,length]],[.043,.024,.013,.001],14)
 g.finish(head,'Bird portrait')
 for s in [-1,1]:
  wing=M.node('Wing '+str(s),None,body,translation=[s*.115,.043,.118])
  swing(M,wing,[-3.,-3.*s,s*7.],.16,[0.,-s*7.,-s*39.],2)
  g=Metalwork(M)
  g.oval(primary,[.057*s,-.029,-.112],[.083,.083,.193],24,14)
  for level in [0,1,2]:
   for j in range(14):
    x=j/13
    start=[s*.076,.032*level,-.128*x]
    end=[s*(.323-.155*x)*(1.-.223*level),.084*level-.142*x,-.476+.082*x+.093*level]
    vane(g,[primary,secondary,gloss][level],start,end,[s*.082,.055,0],.025,-.47*s)
  g.finish(wing,'Separated flight feathers')
  g=Metalwork(M)
  leg=black if not blue else beak
  g.wire(leg,[[s*.066,.605 if high else .367,-.009],[s*.088,.258 if high else .156,-.061],[s*.074,.035,.002]],[.024,.014,.012])
  for j in [-1,0,1]:
   g.wire(leg,[[s*.074,.037,.002],[s*.074+j*.044,.017,.068],[s*.074+j*.066,.004,.119-.026*abs(j)]],[.013,.009,.003])
  g.wire(leg,[[s*.074,.038,.002],[s*.074,.014,-.061]],.007)
  g.finish(M.base,'Grasping foot')
 return M
def coils(M,r):
 green=M.material('Lacquered scales',tint(r['sash']),.177,.38)
 copper=M.material('Belly',tint(r['skirt']),.163,.48)
 gold=M.material('Amber',tint(r['gem']),.21,.17)
 white=M.material('Enamel',tint('fff8da'),0,.261)
 dark=M.material('Ebony',tint('181217'),0,.284)
 red=M.material('Tongue',tint('a42019'),.11,.35)
 g=Metalwork(M)
 def path(t):
  q=4.481*t*pi
  return [.492*(1.-t*.37)*sin(q),.068+.263*t,.34*(1.-.2*t)*cos(q)]
 pts=np.array([path(t) for t in np.linspace(0,1,251)])
 g.wire(green,pts,.067,21)
 for i,pt in enumerate(pts[1::4]):g.oval(copper if i%4==0 else green,pt,.0683,14,9)
 g.finish(M.base,'Coil')
 mount=M.node('Neck',None,M.base,translation=pts[-1].tolist())
 swing(M,mount,[4.23,6.9,5.22],.637,[0,-23,0])
 g=Metalwork(M)
 neck=np.array([[-.24*sin(t*2.44),.666*t,.094*t]for t in np.linspace(0,1,31)])
 g.wire(green,neck,np.linspace(.068,.056,31),19)
 for pt in neck:g.oval(copper,pt+[0,0,.043],[.062,.016,.024],13,7)
 g.finish(mount,'Pattern')
 head=M.node('Gaze',None,mount,translation=neck[-1].tolist())
 swing(M,head,[5.,26.,-3.],.27,[0,17.,0],2)
 g=Metalwork(M)
 g.oval(green,[0,0,.093],[.113,.078,.163],27,18)
 g.oval(copper,[0,-.042,.116],[.102,.043,.141],26,12)
 for s in [-1,1]:
  g.oval(gold,[s*.089,.016,.166],.021)
  g.oval(dark,[s*.101,.016,.182],[.006,.017,.006])
  g.oval(white,[s*.098,.025,.183],.004)
  g.wire(red,[[0,-.039,.241],[0,-.056,.305],[s*.037,-.041,.372]],[.01,.006,.001])
 g.finish(head,'Forked tongue')
 return M
