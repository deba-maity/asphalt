"""The river, palace and market. Tied headcloths, loose hair and work clothes."""
from action import *
from coif import Curl,hide_part
from couture import open_sheet,cloth
from armour import arc
from vesture import skin
from jewels import colours,signet
# head dress, colour, torso, lower drape, belt, beard
looks={
 'LankaDriver':('fan','784124','single','short','sash','thin'),
 'Ketu':('band','194e50','single','short','cord','short'),
 'Guest02':('fan','31597c','dual','long','sash','rolled'),
 'Guest03':('coil','935531','dual','long','formal','elder'),
 'Guest05':('curls','56402d','single','long','formal','clean'),
 'WaterBearer':('tie','cca461','single','short','cord','thin'),
 'FestivalDrummer':('fan','be5024','single','short','sash','rolled'),
 'Pilot':('tie','642615','single','short','sash','short'),
 'Ferryman':('band','886333','single','short','cord','full'),
 'Miller':('coil','dbb780','dual','long','cord','full'),
 'Prince':('swept','1e4429','dual','short','formal','clean'),
 'Ascetic':('coil','a44622','single','long','cord','full'),
 'Trijata':('band','bf9264','single','long','cord','elder'),
 'Mahout':('fan','905025','single','short','sash','rolled'),
 'Charioteer':('tie','993520','dual','short','formal','rolled'),
 'Boatman':('curls','254652','single','short','sash','full'),
 'Venu':('band','264841','single','short','cord','rolled'),
 'Coppersmith':('band','954820','apron','short','sash','short'),
 'Carrier':('tie','375484','single','short','sash','short'),
 'Elder':('coil','d39d67','dual','long','cord','elder'),
 'Bearer':('band','442c22','dual','long','cord','short'),
 'IslandElder':('band','714336','dual','long','formal','elder'),
 'Guha':('band','15524e','single','short','formal','full'),
 'Sumantra':('tie','7a2921','dual','long','formal','elder'),
 'BharataRegent':('curls','723621','single','long','cord','full'),
 'HanumanAscetic':('coil','ce6722','single','long','cord','thin')}
def coiffure(M,r,F):
 name=r['name']
 if name not in looks or name in ['BharataRegent','HanumanAscetic','Ascetic']:return
 hat,hue,cloth_cut,length,waist,beard=looks[name]
 labels={'Diadem','Hair','SweptHair','KnotBinding'}
 if name!='Prince' and name!='Guest02':labels.update(['Fletching','Leather'])
 if cloth_cut!='dual':labels.update(['HouseholdMantle','CourtSilk'])
 hide_part(M,labels)
 # Discard redundant cap geometry on the anatomical head, retaining its eyebrows and beard.
 for mesh in M.j['meshes']:
  for p in mesh['primitives']:
   if M.j['materials'][p['material']]['name']!='Temples and beard':continue
   idx=M.arr(p['indices']).reshape(-1,3)
   q=M.arr(p['attributes']['POSITION'])
   show=(q[:,1]<.124)|(q[:,2]<-.061)
   p['indices']=M.put(idx[show[idx].all(1)].ravel(),True)
 g=Metalwork(M)
 c=Curl(M,r)
 brown=c.mats[0]
 silk,gold,light,pearl,gem=cloth(M,r)
 head=M.material('Handwoven cotton',tint(hue),.026,.76)
 edge=M.material('Fold shadow',tint(hue)*.57,.057,.72)
 from village import VILLAGE
 wrapped=name in VILLAGE
 if wrapped:
  from headcloth import hem,clasp,fan
  head=M.material('Twill | wrapped cotton',tint(hue)*.845,.0,.79)
  edge=M.material('Twill | underfold',tint(hue)*.579,.0,.83)
  thread=M.material('Twill | edging',tint('d7a45a'),.039,.68)
 dark=M.material('Hair root',.6*tint('291410')+.2*r['grey']**3.2*tint('bdb4a5'),0,.809)
 seed=r['var'];rng=c.seed
 if hat in ['curls','swept','band']:
  g.oval(dark,[0,.117,-.029],[.09,.091,.101],36,25)
  g.oval(dark,[0,.069,-.071],[.074,.092,.057],32,19)
  for j in range(-9,10):
   u=j/9.;x=u*79.
   root=142-51.*abs(u)**3
   slope=29 if hat=='swept' else 6
   v=5*sin(j*3.2)
   c.lock([[x,root,94-61*u*u],[x*1.11+slope*.5*(1-u*u),root+26+v,90-76*u*u],
           [x*1.2+slope*(1-u*u),205-75*u*u+v,45-67*u*u],
           [x*1.08,213-70*u*u,-15-43*u*u],[x*.89,173-49*u*u,-75],
           [x*.58,132-43*u*u,-105],[x*.6,68,-104]], [3,11,14,16,19,19,8],3,36,1+j%2)
  for side in [-1,1]:
   for j in range(9):
    lift=j*5.36
    c.lock([[side*69,103+lift,41],[side*83,122+lift,26],[side*88,123+lift,-21],[side*82,84+lift,-71],[side*54,35+lift,-104]], [3,8,13,9,5],2,24,1+j%2)
   if hat in ('curls','band'):
    for j in range(8):
     z=-60-7*j
     length=160 if name in ('Boatman','Guha','BharataRegent') else 106
     pts=[]
     for k in np.linspace(0,1,13):
      x=68-4.*j+k*(12*sin(12*k+j)+9*cos(17*k+j))
      pts.append([side*x,87+3*j-length*k,z+12*cos(k*11+j)+k*27])
     c.lock(pts,[10,12,12,7,1],2,29,1+j%2)
  if wrapped and hat=='curls':
   from headcloth import curls
   curls(c,r)
  elif hat=='curls':
   for j in range(-7,8):
    x=j*10;z=85-j*j*.81
    pts=[[x,169,z-16],[x+11,165,z+4],[x+4,159,z+12],[x-8,149,z+8],[x-7,135-j%3*3,z+11],[x+1,132-j%3*3,z+7]]
    c.lock(pts,[8,11,11,9,4,.43],3,25,1+j%2)
 if hat not in ('curls','swept'):
  isband=hat=='band'
  depth=.042 if isband else .099
  rise=.938 if hat=='coil' else (.892 if hat=='tie' else .984)
  if name=='Ascetic':rise=.808
  if not isband:
   # Only the narrow lower ring crosses the forehead. Keep the centre
   # of the wrap behind the brow so it never cuts into the eyes.
   g.oval(edge,[0,.161,-.019],[.096,depth*rise*.924,.108],38,29)
   for side in (-1.,1.):
    for j in range(9):
     t=j/8
     c.lock([[side*62,154,42.-89*t],[side*81,117,33.-67*t],[side*81,91,39.-89*t],[side*73,68,37.-114*t],[side*61,31,23.-122*t]],[6,10,6,4,.1],2,26,1+j%2)
   g.oval(dark,[0,.08,-.058],[.078,.092,.069],32,19)
  for j in range(4 if isband else 10):
   def scarf(t):
    ratio=j/10.
    lift=1.-.393*ratio**2 if not isband else 1.
    fold=.007*sin(t*2+j*.36)+.006*cos(3*t+j*.6)
    y=.119+(.022*cos(t))+(.011 if not isband else .008)*j*rise+fold
    if not isband:
     y+=.007*abs(sin(t))+.005*sin(t*2.+seed*.12)*sin(pi*ratio)
     y=max(y,.14+.008*sin(t*3.)*sin(t)**2-.055*(1.-cos(t)))
    k=lift*(1.+.029*cos(j*1.52+t))
    if name=='Guha':
     k*=.97+.02*cos(t)
     y-=.006
    z=.115*k*cos(t)-.008
    if wrapped and r['face']=='lakshmana':
     z+=.014*max(0.,cos(t))**2*(1.-.51*ratio)
    return np.array([.098*k*sin(t),y,z])
   if wrapped:
    hem(g,scarf,isband,j,head,edge,gold,thread,waist=='formal')
   else:
    ts=np.linspace(-pi,pi+.056,101)
    g.wire(head if j%4 else edge,[scarf(t)for t in ts],.011 if not isband else .007,12)
    if j in (0,2,6):
     g.wire(gold if waist=='formal' else silk,[scarf(t)+[.009*sin(t),.002,.009*cos(t)]for t in ts],.00137 if isband else .00287)
  if name in ('Guha','Sumantra'):clasp(M,g,r)
  s=(-1 if seed%2 else 1)
  g.oval(head,[s*.097,.121,-.016],[.029,.026,.034])
  if hat in ('fan','tie','band'):
   def flap(u,v):
    x=.093+.026*u+.019*sin(u*7)+.008*v
    z=-.019+v*(.036+.023*u)-.11*sin(1.79*u)+.009*cos(u*6+v)
    if wrapped:
     # Turn the loose tail of the wrap away from the ear, folding
     # it back into the shadow of the knot as the fabric drops.
     x-=.041*u-.014*v*u+.008*sin(6*u+4*v)
     z-=.018*u
    return np.array([s*x,.128-u*(.21+.037*v*v),z])
   open_sheet(g,head,[[flap(u,v)for v in np.linspace(-1,1,18)]for u in np.linspace(0,1,39)])
   for v in [-1,1]:
    g.wire(gold if waist=='formal' else edge,[flap(u,v) for u in np.linspace(0,1,32)],.0028)
  if hat=='fan' and wrapped:
   fan(g,s,head,edge,thread)
   signet(g,colours(M,r['gem'],hue),[s*.078,.151,.069],.018)
  elif hat=='fan':
   for j in range(9):
    dx=.113*cos(j*.236)
    dy=.09*sin(j*.236)
    end=[s*(.075+dx*.6),.196+dy,-.021]
    arc(g,head if j%2 else edge,[[s*.089,.124,-.023],[s*.096,.178,-.022],end],[.009,.011,.014])
   signet(g,colours(M,r['gem'],hue),[s*.078,.151,.069],.021)
 from whiskers import FIELD
 if name not in FIELD and beard in ['rolled','thin','full','elder']:
  for s in [-1,1]:
   for j in range(8):
    y=33+j*.944
    ups=21. if beard=='rolled' else (-7. if beard=='full' else 2.)
    if beard=='thin':
     a=j/7.;lean=4.5*sin(seed)
     c.lock([[s*.7,y-.7,116],[s*8,y+1,121],[s*14,y,119],[s*23,y-4,115],[s*(31.+3.*a),y-7.+lean*.6,109],[s*(35.7+4.*a),y-9.-j*.23+lean,104.1],[s*(47.4-2.*a),y-7.+lean+2*a,90.],[s*(53.8-4.*a),y-.6+lean+a,82.]], [.06,.91,1.33,1.05,.78,.53,.28,.016],2,32,1+j%2)
    else:
     c.lock([[s*1,y,116],[s*12,y+2,120],[s*22,y-2,116],[s*32,y-7,105],[s*44,y-9+ups*.34,93],[s*51,y-10.+ups,85],[s*42,y-7+ups,88]], [.36,1.5,2.39,2.29,1.78,1.34,.07],2,25,1+j%2)
  if beard=='elder' or beard=='full':
   for j in range(-11,12):
    x=j*4.76;u=abs(j/11);base=90 if beard=='elder' else 53
    pts=[[x,2+28*u*u,108-38*u*u],[x*.996,3*u,113-35*u*u],[x*.81,-.42*base+19*u,118-25*u*u],[x*.67,-.72*base+29*u,123-20*u*u],[x*.39+4*cos(j*2.),-base*(1.-.52*u)-4*sin(j),124-9*u*u]]
    c.lock(pts,[3,6,7,4,.29],2,21,1+j%2)
    for k in range(4):
     line=[[x+1.91*sin(3*k+j),4.+33*u*u,111-34*u*u],[x*.98,3*u,116.-32*u*u],[x*.86,-.36*base+19*u,122.-25*u*u],[x*.65,-.71*base+25*u,127.-17*u*u],[x*.38+5*sin(j+k),-base*(.978-.53*u)+rng.uniform(-9.,4.),121.-8*u*u]]
     c.lock(line,[.11,1.24,1.67,1.1,.036],1,20,1+(k+j)%3,6)
 g.finish(F,'Tied folds and knot')
 c.finish(F)
def working_clothes(M,r,F):
 who=r['name']
 if who not in looks or who in ('BharataRegent','Ascetic','HanumanAscetic'):return
 from village import SCARVES,attire
 if who in SCARVES:
  attire(M,r)
  return
 if who in ('Guest02','Prince'):
  from silks import silk as hunting_sash
  hunting_sash(M,r)
  return
 hat,hue,cloth_cut,length,waist,beard=looks[who]
 g=Metalwork(M)
 silk,gold,light,pearl,gem=cloth(M,r)
 accent=M.material('Broad belt',tint(hue),.083,.69)
 cord=M.material('Spun jute',tint('bf9360'),.016,.715)
 shadow=M.material('Suede',tint('52291f'),.036,.71)
 if cloth_cut=='apron':
  def apron(u,v):
   return np.array([(.126+.092*u)*v-.027*(1.-u)+.016*sin(pi*u),1.437-.756*u+.022*cos(10*v)*u**6,.179+.037*sin(u*3)-.048*v*v+.014*cos(13*v+u*3)*sin(pi*u)+.018*u**4*cos(8*v)])
  open_sheet(g,shadow,[[apron(u,v)for v in np.linspace(-1,1,29)]for u in np.linspace(0,1,33)])
  for s in [-1,1]:
   g.wire(accent,[apron(u,s) for u in np.linspace(0,1,44)],.005)
   g.wire(shadow,[apron(0,s),[s*.108,1.514,.143],[s*.094,1.568,.081],[s*.106,1.575,-.04],[s*.163,1.449,-.131],[s*.198,1.065,-.108]],.015)
   for y in [.0,.23,.48,.925]:
    g.oval(gold,apron(y,.92*s),.007)
 def wrap(t,j):
  return np.array([(.191-.002*j)*sin(t),1.+.011*j+.029*sin(t+.35*j),.024+(.155-.003*j)*cos(t)])
 if waist=='cord':
  for j in range(3):g.wire(cord,[wrap(t,j) for t in np.linspace(-pi,pi,62)],.006)
 else:
  for j in range(5):
   g.wire(accent if j<4 else silk,[wrap(t,j)for t in np.linspace(-pi,pi,66)],.022)
  for j in [-1,6]:
   g.wire(gold if waist=='formal' else cord,[wrap(t,j)for t in np.linspace(-pi,pi,66)],.004)
  if waist=='formal':signet(g,colours(M,r['gem'],hue),[0,1.033,.2],.036,9)
 if length=='long' or waist=='sash':
  left=1. if r['var']%2 else -1.
  fall=.574 if length=='long' else .317
  def panel(u,v):
   return [left*(.111+(.053+.026*u)*v+.027*sin(4*u)),1.005-u*(fall+.021*v*v),.162+.042*u-.047*v+.012*cos(9*v-u*2)]
  open_sheet(g,accent,[[panel(u,v)for v in np.linspace(-1,1,23)]for u in np.linspace(0,1,24)])
  for v in [-.97,-.89,.89,.97]:
   g.wire(gold if abs(v)>.9 and waist=='formal' else cord,[panel(u,v)for u in np.linspace(0,1,24)],.002)
  for v in np.linspace(-1,1,17):
   p=np.array(panel(1.,v))
   g.wire(cord if v>0 else accent,[p,p+[.005,-.027,.011],p+[0,-.032,.013]],[.002,.003,.002])
 skin(M,g,'Working folds')
 if who in ('Ketu','FestivalDrummer','Mahout','Boatman','Ferryman','Carrier','Coppersmith','Miller','Trijata','Pilot','WaterBearer','Venu','Bearer'):
  sandals(M,shadow)
def ground(rig,turn=-6.,spread=16.):
 # Flatten the leather and measure the lowest rolled edge of the sole.
 # The local floor is at +.078 before the cast wrapper is applied.
 pitch=-np.degrees(np.arctan(.204))
 m=rig.M
 if not hasattr(m,'heel'):
  m.heel={}
  for s in 'lr':
   parent=m.j['nodes'][m.nameid('foot_'+s)]
   part=next(rig.nodes[i] for j in parent['children'] if rig.nodes[j]['name']=='foot_'+s+'Fitting'
             for i in rig.nodes[j].get('children',[]) if rig.nodes[i]['name']=='Bound sandals')
   pr=m.j['meshes'][part['mesh']]['primitives'][0]
   coords=m.arr(pr['attributes']['POSITION'])
   vertical=rotate(inverse(euler(pitch,0.,0.)),[0.,1.,0.])
   m.heel[s]=(coords@vertical).min()
 for s,d in [('l',1.),('r',-1.)]:
  foot='foot_'+s
  rot=euler(pitch,spread*d+turn,0.)
  rig.orient(foot,mul(rot,rig.rest[foot][1]))
  heel=rig.global_pose(foot)[0][1]+m.heel[s]
  rig.shift('calf_'+s,[0.,.078-heel,0.])

def sandals(M,shadow):
  # Tanned sandals attached to the foot without baking the standing pose into the mesh.
  for s in ['l','r']:
   sk=M.j['skins'][0];b='foot_'+s;foot=M.nameid(b)
   bind=np.linalg.inv(M.arr(sk['inverseBindMatrices'])[sk['joints'].index(foot)].reshape(4,4).T)
   origin=bind[:3,3];g=Metalwork(M)
   sign=1. if s=='l' else -1.
   def sole(t,h,k=1.):
    z=.033+.152*k*cos(t)
    return np.array([origin[0]+.052*k*sin(t)*(1.+.103*cos(t)),.053-.204*z+h,z])-origin
   P=np.array([[sole(t,h,k)for t in np.arange(40)*pi/20]for h,k in [(-.013,.001),(-.013,.97),(-.01,1.),(-.003,1.),(.0,.98),(.0,.001)]])
   g.grid(shadow,P,norm(np.cross(np.roll(P,-1,axis=1)-P,np.gradient(P,axis=0))))
   for h in [-.012,.0]:
    g.wire(shadow,[sole(t,h) for t in np.linspace(0,2*pi,46)],.0043)
   for z in [.086,.127]:
    curve=[]
    for t in np.linspace(-1.47,1.47,27):
     curve.append(np.array([origin[0]+.056*sin(t),.055-.202*z+(.063 if z<.1 else .045)*cos(t),z-.018*sign*sin(t)])-origin)
    g.wire(shadow,curve,.0075)
   g.finish(M.attach(b),'Bound sandals')
