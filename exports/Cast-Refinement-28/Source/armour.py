"""Armour patterns cut for each war band and its captain. The shield is a separate forearm fitting."""
from action import *
from jewels import colours,signet
from couture import open_sheet
from vesture import skin
from locks import sample
from coif import hide_part
from wares import box
# shell, headgear, shoulder, crest, metal, cloaking colour. No roll of the dice for a named insignia.
KIT={
 'EarlierPrince':('harness','open','asymmetric','sun','883721','733329'),
 'RivalPrince':('coat','open','ring','lotus','584638','1c3948'),
 'ThirdClaimant':('gorget','open','cape','wing','725230','913444'),
 'HermitageLancer':('coat','reed','low','fang','423a3d','8e2926'),
 'HermitageSlinger':('harness','fold','asymmetric','fang','61372d','6d3322'),
 'HermitageShield':('bands','reed','low','fang','753d33','612526'),
 'PalaceGuard':('bands','dome','lion','sun','744225','912c27'),
 'BannerBearer':('harness','fold','cape','lotus','9e592d','943f25'),
 'Warden':('coat','crest','lion','sun','424557','692029'),
 'GateSentry':('bands','dome','low','lotus','7b5134','802d24'),
 'Footman01':('coat','dome','low','sun','73502a','7d2826'),
 'Footman02':('bands','dome','ring','sun','784328','7a3726'),
 'Footman03':('harness','dome','ring','sun','714526','84312b'),
 'ChariotGuard':('scale','fang','fin','wing','44384e','812334'),
 'GroveGuard':('harness','open','ring','leaf','335456','195141'),
 'Watchman':('bands','mask','fin','wing','432f47','63253a'),
 'Guard':('coat','mask','fin','fang','353447','6d1c32'),
 'Herald':('harness','spire','cape','wing','713329','871b26'),
 'Attendant01':('scale','reed','low','petal','453a53','253d3d'),
 'Attendant02':('harness','open','asymmetric','petal','684439','2f4e4d'),
 'Attendant03':('coat','open','ring','petal','4b3549','235251'),
 'Attendant04':('gorget','fold','cape','petal','533537','325052'),
 'SiegeDrummer':('harness','fang','ring','wing','732d25','411b22'),
 'SpearGuard':('scale','mask','fin','wing','46405a','542242'),
 'Shyenagami':('scale','wing','fin','wing','465366','4f1c25'),
 'Prithugriva':('gorget','mask','lion','bull','564233','144b42'),
 'Yajnashatru':('bands','fang','low','flame','6d3728','772c25'),
 'Vihangama':('coat','wing','cape','sun','344257','893329'),
 'Durjaya':('coat','bull','lion','bull','302b42','3d1b41'),
 'Karaviraksha':('scale','spire','ring','petal','573632','813044'),
 'Parusha':('harness','fang','fin','fang','3d3938','5c2229'),
 'Kalakarmuka':('scale','mask','low','lotus','28364b','29233c'),
 'Hemamali':('gorget','spire','cape','sun','926026','601a26'),
 'Mahamali':('bands','bull','fin','petal','413348','731932'),
 'Sarpasya':('harness','cobra','fin','serpent','17524b','142b35'),
 'Rudhiraksha':('coat','fang','lion','flame','742623','5e161f'),
 'Mahakapala':('scale','bull','lion','fang','5a5044','313443'),
 'Sthulaksha':('bands','mask','ring','sun','734839','6a3521'),
 'Pramathi':('harness','wing','fin','flame','604043','34182a'),
 'RakshasaArcher':('coat','fang','low','wing','3b3349','6e2535'),
 'RakshasaSpearman':('bands','mask','fin','wing','423148','841d27'),
 'RakshasaCaptain':('scale','crest','lion','wing','312a41','79242a'),
 'MarichaHost':('coat','wing','cape','wing','65392a','4d2337'),
 'Subahu':('gorget','bull','lion','flame','6d2735','7a1823'),
 'Viradha':('harness','open','fin','fang','593825','663d24'),
 'Khara':('scale','bull','lion','bull','572431','802226'),
 'Dushana':('bands','cobra','lion','serpent','1d5154','196259'),
 'Trishira':('coat','spire','fin','wing','273249','5d1f31'),
 'Lankini':('scale','wing','fin','wing','562841','58152e'),
 'Indrajit':('scale','crest','fin','flame','242738','5a0c28'),
 'Aksha':('gorget','spire','cape','sun','97552f','8d3123'),
 'Jambumali':('harness','fang','asymmetric','fang','6d3330','681735'),
 'Prahasta':('coat','wing','lion','wing','243245','2b243a'),
 'Kumbhakarna':('coat','open','lion','bull','4f3731','4a1726'),
 'Atikaya':('coat','spire','fin','wing','473441','581a41'),
 'Narantaka':('bands','crest','cape','serpent','653123','662128'),
 'Devantaka':('scale','bull','lion','fang','273653','63242c'),
 'Mahodara':('bands','fang','lion','sun','6d3529','70212a'),
 'Mahaparshva':('gorget','wing','fin','lotus','303449','352449'),
}
FANGED=set('Shyenagami Prithugriva Yajnashatru Vihangama Durjaya Karaviraksha Parusha Kalakarmuka Hemamali Mahamali Sarpasya Rudhiraksha Mahakapala Sthulaksha Pramathi MarichaHost Subahu Viradha Khara Dushana Trishira Jambumali Mahodara Mahaparshva Devantaka Lankini RakshasaArcher RakshasaCaptain RakshasaSpearman'.split())
def arc(g,mat,pts,r,n=8,count=24):
 t=np.linspace(0,1,count)
 g.wire(mat,sample(np.array(pts,dtype=float),t),np.interp(t,np.linspace(0,1,len(r)),r),n)
def badge(g,mats,pt,size,token,accent=True):
 brown,gold,bright,gem,leather,shade=mats
 center=np.array(pt)
 signet(g,mats,center,size*.665 if accent else size*.78,{'sun':14,'petal':8,'lotus':6,'fang':5,'wing':9}.get(token,9))
 if not accent:return
 def line(points,radius):
  arc(g,gold,[center+size*np.array([x,y,z])for x,y,z in points],[size*r for r in radius],7,13)
 if token in ('wing','bull','fang'):
  for sign in [-1,1]:
   for j in range(3 if token=='wing' else 1):
    k=sign*(1.-.142*j);dy=.32*j
    up=-1 if token=='fang' else 1
    line([(.43*sign,.11-dy*.51,.02),(.91*k,(.21-dy)*up,.07),(1.28*k,(.47-dy)*up,.06),(1.54*k,(.984-dy)*up,.007)],[.097,.14,.09,.003])
   g.oval(bright,center+size*np.array([sign*.92,.31*up,.109]),size*.079)
 else:
  count={'petal':7,'lotus':8,'sun':12,'flame':5,'serpent':6}.get(token,6)
  for i in range(count):
   a=i*pi*2/count;x,y=sin(a),cos(a)
   for s in [-1,1]:
    line([(.38*x,.38*y,.01),(.767*x+s*.12*y,.767*y-s*.12*x,.08),(x*1.11,y*1.11,.0)],[.033,.047,.01])
   if i%2==0:g.oval(bright,center+size*np.array([x*.813,y*.813,.078]),size*.057,8,5)
def layers(M,r,F):
 name=r['name']
 if name not in KIT:return
 shell,hat,pads,token,tone,cloak=KIT[name]
 mats=colours(M,r['gem'],cloak)
 old,gold,light,stone,braid,edge=mats
 plate=M.material('Forge | plate',tint(tone),.708,.338)
 dark=M.material('Forge | black',tint(tone)*.39,.661,.485)
 hide=M.material('Forge | strap',tint('522719'),.083,.668)
 red=M.material('Forge | silk',tint(cloak),.16,.52)
 horn=M.material('Forge | bone',tint('edc99a'),.11,.41)
 g=Metalwork(M)
 female=r['sex']=='F'
 if not female:
  # Replace the sash and any legacy mantle beneath the breastplate.
  hide_part(M,{'HouseholdMantle','CourtSilk','RoadIndigo','MalaThread','Rudraksha'})
  for nd in M.j['nodes']:
   if nd.get('name') in ('RiverKit','HouseholdMantle'):
    nd.pop('mesh',None);nd.pop('skin',None)
  if r['gear'] in ('Archer','Hunter') or name=='Indrajit':
   from fletcher import case
   case(M,r,mats,red,hide,horn)
 if not female and shell in ('coat','scale','bands'):
  for pr in M.j['meshes'][0]['primitives']:
   if M.j['materials'][pr['material']]['name']!='Skin':continue
   q=M.arr(pr['attributes']['POSITION']);idx=M.arr(pr['indices']).reshape(-1,3)
   internal=(q[:,1]>1.009)&(q[:,1]<1.47)&(abs(q[:,0])<.195)
   # Tuck the torso under the rigid shell while retaining boundary vertices.
   if name=='Kumbhakarna':
    inner=(q[:,1]>1.007)&(q[:,1]<1.357)&(abs(q[:,0])<.275)
    q[internal|inner,0]*=.847;q[internal|inner,2]*=.754
    from Principals.proportions import ramp
    x,y,z=q.copy().T
    back=ramp(-z,.002,.052)*(1.-ramp(abs(x),.161,.244))*ramp(y,1.388,1.478)*(1.-ramp(y,1.54,1.612))
    q[:,1]-=.043*back
    q[:,2]+=.031*back
   else:
    q[internal,0]*=.868;q[internal,2]*=.837
   M.set(pr['attributes']['POSITION'],q)
 width=.84 if female else (1.073 if name in ['Kumbhakarna','Mahodara'] else 1.)
 from archers import CHARACTERS
 from battle import FIGHTERS
 archer=name in CHARACTERS or name in FIGHTERS
 def chest(t,u,add=.0):
  # u is the normalised height from navel to shoulder
  rad=width*(.189-.008*sin(pi*u)+.016*u*u)
  if archer and shell not in ('harness','gorget'):
   rad+=.007+.015*max(0.,u)
  depth=(.168+.013*sin(pi*u)+(.008 if female else 0.))*(1.086 if name in ('Kumbhakarna','Mahodara') else 1.)
  if name=='Kumbhakarna':
   rad+=.028-.017*u+.004*sin(pi*u)
   depth+=.015-.008*u
  y=1.046+.417*u+.059*u**4*sin(t)**2
  belt=(.936 if name in ('Attendant02','Jambumali','Subahu','Mahaparshva') else .879) if not female and shell in ('harness','gorget') and u<.0 else 1.
  if name in ('Subahu','Mahaparshva') and u<0.:belt=1.002
  if name in ('Yajnashatru','Sthulaksha','Rudhiraksha') and u<0.:belt=1.029
  if name in ('ThirdClaimant','Attendant04') and u<0.:belt=.98
  return np.array([(rad+add)*sin(t)*belt,y,.014+(depth+add)*cos(t)*belt])
 if shell in ('bands','coat','scale'):
  ts=np.arange(86)*2*pi/86
  body=np.array([[chest(t,u,-.004) for t in ts]for u in np.linspace(0,1,24)])
  g.grid(dark,body,norm(np.cross(np.roll(body,-1,axis=1)-body,np.gradient(body,axis=0))))
  for u in [0.,.023,.474,.51,.976,1.]:
   g.wire(gold if u in (.023,.474,.976) else old,[chest(t,u,.007) for t in np.linspace(0,2*pi,77)],.0038)
  # A raised yoke connects the shoulder cups to the breastplate.
  def yoke(t,v):
   left=chest(t,1.,.006)
   if name in ('HermitageShield','HermitageLancer','SpearGuard'):
    left=chest(t,.994,.015)
   right=np.array([(.084+.041*abs(sin(t)))*sin(t),1.544+.028*abs(sin(t))+.014*sin(2.*t)**2,.015+.085*cos(t)])
   if name=='Kumbhakarna':
    right[0]*=.782
    right[1]-=.006+.012*abs(sin(t))
    right[2]=.014+.075*cos(t)
   if name=='Indrajit':
    right[0]*=.698
    right[1]+=.019-.015*abs(sin(t))
    right[2]=.019+.091*cos(t)
   mid=(left+right)*.5+np.array([.022*sin(t),.048*abs(sin(t)),.039*cos(t)])
   panel=left*(1.-v)**2+mid*(2.*v*(1.-v))+right*v*v
   if name in ('Kumbhakarna','Indrajit') and v>.823:
    # Roll the top edge of the plate into the neck. Otherwise the
    # underside shows above the collarbone when the head turns.
    lip=(v-.823)/.177
    panel[0]*=1.-.53*lip
    panel[1]-=lip*(.017+.009*abs(sin(t)))
    panel[2]=.008+(panel[2]-.008)*(1.-.394*lip)
   return panel
  q=np.array([[yoke(t,v)for t in ts]for v in np.linspace(.0,1.,12)])
  g.grid(plate,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
  for y in [0.,.161,.783,.824,.987]:
   g.wire(gold if y in (.161,.824) else old,[yoke(t,y)for t in np.linspace(0.,2*pi,85)],.0023 if y<.85 else .00371)
  for t in np.linspace(-1.3,1.3,17):
   g.oval(old,yoke(t,.49),[.006,.008,.008],9,6)
   g.oval(light,yoke(t,.49)+[0,.003,.006],.00293)
  for s in [-1,1]:
   if name=='Kumbhakarna':
    arc(g,old,[yoke(s*.66,.817),yoke(s*.712,.73),yoke(s*.738,.215),yoke(s*.753,.068)],[.008,.012,.012,.008])
   else:
    arc(g,old,[yoke(s*.75,.817 if name=='Indrajit' else .99),yoke(s*.86,.73),yoke(s*.943,.215),yoke(s*1.05,.0)],[.008,.012,.012,.008])
   if name in ('HermitageShield','HermitageLancer','SpearGuard'):
    pin=yoke(s*.75,.99)+[.002*s,.005,.003]
    g.oval(old,pin,[.017,.011,.016],17,9)
    g.oval(gold,pin+[0,.004,.004],[.013,.01,.012],16,9)
    g.oval(stone,pin+[0,.010,.011],.006,12,8)
   if name=='Kumbhakarna' or archer:
    pin=(yoke(s*.753,.068) if name=='Kumbhakarna' else yoke(s*1.05,.0))+[.005*s,.005,.008]
    g.oval(old,pin,[.019,.019,.014],16,9)
    badge(g,mats,pin+[0,0,.013],.015,token,False)
  if shell=='scale':
   for j in range(4):
    for k in range(-7,8):
     t0=(k+j%2*.5)*.199
     def scale(x,y):
      return chest(t0+.097*x,.066+j*.113+y*.128-.063*(1-x*x)*(1-y),.005+.008*(1.-y*y)+.004*(1.-x*x))
     open_sheet(g,plate if (j+k)%3 else old,[[scale(x,y)for x in np.linspace(-1,1,9)]for y in np.linspace(0,1,6)])
     g.wire(gold,[scale(x,0.)for x in np.linspace(-1,1,10)],.00191,6)
     g.oval(light,scale(0,.456),.0031,7,5)
  if shell=='bands':
   closed=np.linspace(-pi,pi,87) if name in FIGHTERS or name=='HermitageShield' else ts
   for j in range(4):
    open_sheet(g,plate if j%2 else old,[[chest(t,.024+.111*j+.102*u,.006+.006*sin(u*pi))for t in closed]for u in np.linspace(0,1,6)])
    for k in range(-5,6):
     g.oval(gold,chest(k*.248,.071+.111*j,.014),.005,8,5)
  if shell=='coat':
   for k in range(-7,8):
    open_sheet(g,hide if abs(k)%2 else plate,[[chest((k+.49*x)*.188,u,.003+.005*(1.-x*x))for x in np.linspace(-1,1,7)]for u in np.linspace(.024,.492,7)])
    for y in [.06,.44]:g.oval(light,chest(k*.188,y,.009),.0045,8,6)
  for side in [-1,1]:
   def muscle(x,y):
    return chest(side*(.023+1.3*x),.49+.503*y-.068*sin(pi*x)*(1.-y),.009+.036*(sin(pi*x)*sin(pi*y))**.84)
   open_sheet(g,plate,[[muscle(x,y)for x in np.linspace(0,1,26)]for y in np.linspace(0,1,16)])
   for y in [0,.065,.91,1.]:
    g.wire(old if y in (0.,1.) else gold,[muscle(x,y)for x in np.linspace(0,1,27)],.0035)
   for j in range(5):
    arc(g,gold,[muscle(x,y)for x,y in [(.01,.25+j*.069),(.29,.218+j*.087),(.58,.3+j*.105),(.86,.724+j*.06)]],[.004,.0024,.0031,.0008])
  if name in ('Indrajit','Prahasta','Kumbhakarna','Khara','Devantaka','Lankini') or name in FIGHTERS:
   arc(g,old,[chest(0,x,.017)for x in np.linspace(.487,1.,11)],[.007,.009,.006,.007],10,29)
   for jj in range(7):
    u=.49+.068*jj
    g.oval(light,chest(0,u,.025),.0037)
   for d in [-1.,1.]:
    arc(g,gold,[chest(d*.039,u,.018)for u in np.linspace(.5,1.,13)],[.0013,.0024,.0013])
  badge(g,mats,chest(0,.681,.055),.064,token)
  if name in ('Kumbhakarna','Mahodara'):
   from colossus import chain
   chain(g,mats,chest,plate)
 if shell in ('harness','gorget') and not female:
  from conform import Surface
  contact=Surface(M)
  contact.front=contact.grid(2)
 if shell=='harness':
  if archer:
   contact.top=contact.grid(1)
   back=Surface(M)
   back.cells[:,:,2]*=-1.
   back.front=back.grid(2)
  for side in [-1,1]:
   def strap(x,y):
    p=chest(side*(.102*x+.88*(2*y-1.)),y,.012+.006*cos(x*1.57))
    if not female:
     p[0]*=(1.102-.304*y**3) if archer else 1.116
     p[1]+=(-.035 if archer else .015)*y**4
     level=contact.forward(p[0],p[1])
     p[2]=max(.081 if y>.79 else .125-.029*abs(2*y-1.),level)+.015+.004*cos(x*1.57)
    return p
   open_sheet(g,hide,[[strap(x,y)for x in np.linspace(-1,1,8)]for y in np.linspace(0,1.018,32)])
   for x in (-.927,.927):g.wire(old,[strap(x,y) for y in np.linspace(0,1.021,32)],.002)
   for i in range(11):g.oval(gold,strap(0.,i*.093+.04),.0046,8,5)
  badge(g,mats,strap(0.,.50)+[0,0,.006],.044,token)
  if not female:
   for s in [-1.,1.]:
    pt=strap(0.,1.)*np.array([s,1.,1.])
    g.oval(old,pt,[.027,.026,.013])
    g.oval(gold,pt+[0,0,.008],.014)
    if archer:
     def shoulder_band(x,t):
      xx=pt[0]+s*(.017*x-.006*sin(pi*t))
      z=pt[2]*(1.-t)-.119*t
      y=pt[1]-.008*t+.042*sin(pi*t)
      fit=contact.shoulder(xx,z)+.006
      return np.array([xx,max(y,fit)+.002*cos(pi*x/2),z])
     paths=np.linspace(0,1,43)
     open_sheet(g,hide,[[shoulder_band(x,t)for x in np.linspace(-1,1,9)]for t in paths])
     for x in [-.934,.934]:
      g.wire(old,[shoulder_band(x,t)for t in paths],.00213)
     def crossback(x,t):
      start=shoulder_band(x,1.)
      xx=start[0]-s*.219*t
      y=start[1]*(1.-t)+1.023*t
      z=-max(.083,back.forward(xx,y))-.007-.002*cos(pi*x*.5)
      return [xx,y,z+(start[2]-z)*max(0.,1.-t*16)]
     open_sheet(g,hide,[[crossback(x,t)for x in np.linspace(-1,1,8)]for t in paths])
     for x in [-.932,.932]:g.wire(old,[crossback(x,t)for t in paths],.00203)
    else:
     arc(g,hide,[pt,pt+[s*.011,.035,-.031],pt+[0,.042,-.09],pt+[0,-.037,-.211]],[.018,.019,.021,.019])
 if shell=='gorget':
  if name in FIGHTERS:contact.top=contact.grid(1)
  def bib(t,v):
   x=(.082+.164*v)*sin(t)
   z=.018+(.056+.128*v+.041*sin(pi*v))*cos(t)
   y=1.551-v*(.084+.162*abs(cos(t))**1.6)-.023*v*cos(t)
   if cos(t)>.12:
    z+=.021*cos(t)
    if not female:z=max(z,contact.forward(x,y)+.018)
   if name in FIGHTERS:
    # Ease the inside of the ring over the shoulder before it meets the cap.
    drape=np.clip((y-1.407)/.107,0.,1.)*np.clip((abs(x)-.066)/.054,0.,1.)
    y+=drape*np.clip(contact.shoulder(x,z)+.012-y,0.,.042)
    z+=.004*cos(t)
   return np.array([x,y,z])
  for j in range(4):
   ts=np.linspace(0.,2*pi,80)
   open_sheet(g,plate if j!=2 else dark,[[bib(t,v)for t in ts]for v in np.linspace(.093+j*.22,.309+j*.22,7)])
   for v in (.109+j*.22,.291+j*.22):g.wire(gold if j%2 else old,[bib(t,v) for t in ts],.0037)
   for t in ts[::3]:g.oval(light,bib(t,.187+j*.22),.004,8,6)
  badge(g,mats,bib(0.,.822)+[0,.001,.027],.06,token)
 # Wide girdle and overlapping tassets. Clear the free hand when it turns in.
 for h in [-.025,.011,.046]:
  g.wire(red,[chest(t,-.036,.007)-[0,h,0]for t in np.linspace(-pi,pi,72)],.021,10)
  g.wire(old,[chest(t,-.036,.029)-[0,h+.017,0]for t in np.linspace(-pi,pi,72)],.004,8)
 if shell!='harness':
  for i in range(-4,5):
   t=i*.282
   def tab(x,h):
    u=t+.143*x
    p=chest(u,-.044,.016+h*.047)
    if name=='Kumbhakarna':
     p[0]*=.982-.061*h
     p[2]-=(.006+.022*h)*(1.-abs(sin(t))*.64)
    p[1]-=.044+h*(.096+.029*cos(t*4))+.026*(1-abs(x))*h**3
    return p
   open_sheet(g,plate if i%2==0 else hide,[[tab(x,h)for x in np.linspace(-1,1,7)]for h in np.linspace(0,1,11)])
   g.wire(old,[tab(x,1.)for x in np.linspace(-1,1,7)],.003)
   for h in [.271,.763]:g.oval(gold,tab(0.,h),.005,8,4)
 badge(g,mats,chest(0,-.05,.039),.038,token,False)
 skin(M,g,'Cuirass')
 if shell in ('harness','gorget') and not female:
  from conform import inherit
  inherit(M,M.j['meshes'][0]['primitives'],blend=(shell=='harness' and archer) or name in FIGHTERS)
 if pads=='cape' or name in ['Prahasta','MarichaHost','Indrajit','Khara','Devantaka','Lankini']:
  g=Metalwork(M)
  def mantle(x,u):
   return [.211*x*(1.+.521*u),1.542-u*(.968-.183*x*x),-.083-.257*u-.031*cos(x*20+u*4)*(.24+u)-.065*sin(u*pi)]
  open_sheet(g,red,[[mantle(x,u)for x in np.linspace(-1,1,49)]for u in np.linspace(0,1,20)])
  for x in [-1,-.95,.95,1]:
   g.wire(gold if abs(x)==1 else dark,[mantle(x,u)for u in np.linspace(0,1,21)],.0039)
  for u in [.958,.984,1.]:
   g.wire(old,[mantle(x,u)for x in np.linspace(-1,1,62)],.005)
  skin(M,g,'Battle cloak')
 from cuirass import guard_arms,boots
 guard_arms(M,r,mats,pads,token,plate,dark,hide,horn)
 if not female:boots(M,r,mats,plate,dark,hide,token,shell)
 if name=='Kumbhakarna':
  from colossus import wrists
  wrists(M,r)
 if hat!='open':helmet(M,F,r,hat,token,mats,plate,dark,red,horn)
 if name in FANGED and name not in ['Viradha','Lankini']:tusks(M,F,r,token,horn,gold)
 if r['gear'] in ['Shield','Dushana','General','Khara','Sword'] or name in ['Narantaka','Warden']:
  shield(M,r,token,mats,plate,dark,hide)
def helmet(M,F,r,hat,token,mats,plate,dark,red,horn):
 g=Metalwork(M)
 old,gold,light,stone,strap,edge=mats
 female=r['sex']=='F';name=r['name']
 if name=='Lankini':
  hide_part(M,{'Signature locks '+str(i)for i in range(4)})
  from coif import Curl
  c=Curl(M,r)
  g.oval(c.mats[0],[0,.073,-.045],[.092,.117,.099],34,20)
  for side in [-1.,1.]:
   for j in range(10):
    u=j/9.
    c.lock([[side*67,146,51.-106*u],[side*86,112,42.-87*u],[side*79,79,42.-131*u],[side*(76+11*u),24.,9.-135*u],[side*(83+14*u),-36.,-32.-119*u],[side*99.,-131+34.*u,-129.-18*u]],[6,10,12,11,8,.1],3,24,1+j%2)
   c.lock([[side*59,137,64],[side*66,91,62],[side*63,69,56],[side*67,54,59],[side*71,37,64],[side*68,28,66]],[1.2,2.6,2.81,2.,.92,.07],3,28,1)
  c.finish(F)
 if not female:hide_part(M,{'Diadem','Hair','SweptHair','KnotBinding','Loom Keeper','Loom Driver'})
 peak={'mask':.104,'crest':.126,'dome':.094,'bull':.093,'fang':.095,'spire':.179,'wing':.098,'reed':.099,'fold':.091,'cobra':.094}[hat]
 stitch=hat in ['fold','reed']
 from watch import CLOTH,cloth,sentinel
 high_brow=name in ('Indrajit','RakshasaArcher','Sarpasya') or r['face']=='lakshmana'
 def crown(t,u,lift=.0):
  def profile(a):
   if hat=='spire':return max(.004,(1.-a**1.63)**.73)*(.95+.09*sin(a*pi*5))
   return max(.01,cos(a*pi*.5))
  radius=profile(u)
  d=radius*(1.+.057*sin(12*t)*sin(u*pi)*sin(u*pi))
  y0=.133+.012*abs(sin(t))-.047*(1-cos(t))*.5
  y=y0+peak*(u if hat=='spire' else sin(u*pi/2))+.03*(1-cos(t))*u
  forehead=.0178*max(0.,cos(t))**1.66*(1.-u)**1.8 if high_brow else .0
  return np.array([(.0975*d+lift)*sin(t),y,(.119*d+lift)*cos(t)-.006-.017*u+forehead])
 ts=np.arange(76)*2*pi/76
 p=np.array([[crown(t,u)for t in ts]for u in np.linspace(0,1,21)])
 g.grid(red if stitch else plate,p,norm(np.cross(np.roll(p,-1,axis=1)-p,np.gradient(p,axis=0))))
 for u in [0.,.048,.138,.893]:
  g.wire(gold if u in [.048,.893] else old,[crown(t,u,.0014)for t in np.linspace(0,2*pi,73)],.0021 if u==.048 else .0046)
 if name in CLOTH:
  cloth(M,g,name,mats)
 elif stitch:
  for j in range(6):
   def pleat(t):
    h=.036+j*.091+(.047*sin(t+j*.296)-.046*cos(t*2))*(-1 if j>2 else 1)
    return crown(t,h,.005)
   g.wire(red if j%3 else strap,[pleat(t) for t in np.linspace(0,2*pi,65)],.01,12)
   if j==1:g.wire(gold,[pleat(t)+[0,.006,.009]for t in np.linspace(-1.42,1.42,33)],.00186)
 else:
  for i in range(16):
   t=i*pi/8
   g.wire(old if i%2 else gold,[crown(t,u,.0023)for u in np.linspace(.128,.89,22)],.00151 if i%2 else .0026)
   g.oval(light,crown(t,.083,.001),.00391,7,5)
  if hat=='spire':
   for u in [.355,.394,.582,.73,.787]:
    g.wire(gold,[crown(t,u,.002) for t in np.linspace(0,pi*2,49)],.0035)
   g.oval(old,crown(0,1.),[.015,.032,.015],16,9)
 for s in [-1,1]:
  pivot=crown(1.17*s,.136,.002)
  if name not in CLOTH:g.oval(old,pivot,[.012,.022,.018])
  if name=='RakshasaCaptain':
   from war_emblems import socket
   arc_horn=[pivot,pivot+[s*.038,.004,-.004],pivot+[s*.075,.029,-.007],
             pivot+[s*.09,.072,-.015],pivot+[s*.078,.112,.0],pivot+[s*.054,.132,.035]]
   socket(g,arc_horn,horn,mats)
  elif hat in ['wing','crest','cobra'] and name not in ('Dushana','Narantaka','Mahaparshva'):
   for j in range(5):
    root=pivot+np.array([s*.009,.003*j,-.01*j])
    theta=(.21+j*.256)
    reach=.103 if hat=='wing' else .064
    P=[[root[0]+s*(.036*q+.056*q*q),
       root[1]+q*reach*cos(theta)+q*q*.048+.016*k*sin(theta)*sin(pi*q),
       root[2]-reach*q*sin(theta)-.04*q+.018*k*cos(theta)*sin(pi*q)]for q in np.linspace(0,1,21) for k in [-1,0,1]]
    P=np.array(P).reshape(21,3,3);P[:,1,0]+=s*.006
    open_sheet(g,gold if j%2 else old,P)
    g.wire(light,P[:,1],.0014)
  if hat in ['bull','fang','mask']:
   pts=[pivot,pivot+[s*.034,.013,-.005],pivot+[s*.059,.048,-.024],pivot+[s*.058,.09,-.043],pivot+[s*.04,.12,-.062]]
   if hat=='fang':pts=[pivot,pivot+[s*.045,.015,-.016],pivot+[s*.073,.058,-.013],pivot+[s*.061,.082,.009]]
   if hat=='mask':pts=[pivot,pivot+[s*.025,.005,-.021],pivot+[s*.047,.069,-.077]]
   if name=='Subahu':
    pts=[pivot,pivot+[s*.032,.005,-.018],pivot+[s*.061,.029,-.068],
         pivot+[s*.083,.081,-.099],pivot+[s*.092,.118,-.087]]
   from war_emblems import socket
   socket(g,pts,dark if hat!='fang' else horn,mats)
  if hat not in ['fold','spire'] and name!='HermitageShield':
   pts=[[s*.082,.132,.039],[s*.084,.108,.056],[s*.079,.084,.052],[s*.074,.061,.041]]
   arc(g,old,pts,[.012,.011,.009,.005],10)
   g.oval(stone,[s*.083,.105,.063],[.005,.009,.005])
 if not stitch and hat not in ('spire','wing'):
  # Nape lames and hinged cheek guards with a cut-out for the ear.
  for side in (-1,1):
   def cheek(u,v):
    return np.array([side*(.085-.021*u*u+.008*sin(pi*v)),.136-.11*u+.017*u*v,.061-.04*v+.022*u])
   open_sheet(g,plate,[[cheek(u,v)for v in np.linspace(0,1,8)]for u in np.linspace(0,1,15)])
   for v in [0.,.954]:g.wire(old,[cheek(u,v) for u in np.linspace(0,1,14)],.0029)
   for u in (.273,.59,.86):g.oval(gold,cheek(u,.35),.0044)
  for j in range(3):
   def neck(t,v):
    a=t*1.27
    w=j+v*1.12
    return [.106*sin(a)*(1+.027*w),.127-.038*w+.029*(t*t),-.012-(.11+.007*w)*cos(a)]
   open_sheet(g,dark if j==1 else plate,[[neck(t,v)for t in np.linspace(-1,1,31)]for v in np.linspace(0,1,8)])
   g.wire(old,[neck(t,1.)for t in np.linspace(-1,1,31)],.0036)
 if name in ('MarichaHost','Subahu','Narantaka','Devantaka','Dushana','Aksha','Mahaparshva'):
  from war_emblems import crest
  crest(g,name,crown,mats,plate,dark,red,horn)
 if hat=='crest' and name!='Narantaka':
  from watch import brush
  brush(g,name,mats,red,dark)
 if hat=='cobra':
  arc(g,old,[[0,.14,.104],[0,.183,.117],[0,.232,.084],[0,.274,.085],[0,.285,.105]],[.009,.014,.018,.024,.01],12)
  for side in [-1,1]:
   def hood(u,v):
    w=.062*sin(u*pi)**.69
    return [side*(.009+w*v),.162+.128*u,.084+.023*(u-.4)**2-.011*v*v+.017*u**4]
   open_sheet(g,plate,[[hood(u,v)for v in np.linspace(0,1,13)] for u in np.linspace(0,1,22)])
   for u in np.linspace(.13,.87,11):g.wire(old,[hood(u+.068*v,v)for v in np.linspace(0,1,12)],.0017)
   g.wire(gold,[hood(u,1.)for u in np.linspace(0,1,27)],.0032)
   g.oval(gold,[side*.022,.247,.083],[.021,.032,.011])
   g.oval(stone,[side*.009,.277,.105],.0052)
 if hat=='dome':g.oval(old,[0,.229,-.015],[.014,.026,.014])
 if name not in CLOTH:
  badge(g,mats,[0,.156,.129 if high_brow else .114],.016 if stitch else .021,token,not stitch)
  if hat=='dome':sentinel(g,name,crown,mats,plate,dark)
 g.finish(F,'Engraved helmet')
def tusks(M,F,r,token,ivory,bronze):
 g=Metalwork(M)
 d={'bull':1.15,'wing':.71,'serpent':1.01,'fang':.88}.get(token,.68)
 from battle import CAPTAINS
 fitted=r['name'] in CAPTAINS or r['name'] in ('Durjaya','Subahu','Devantaka','Mahodara',
                                               'Khara','RakshasaArcher','Jambumali')
 for s in [-1,1]:
  if fitted:
   # The canines break the line of the lower lip at the corners. Position
   # each root behind that edge, including the actor's sculpted smile.
   width,height,depth={'lakshmana':(18.4,29.6,114.7),'ketu':(18.9,28.2,116.4),
                       'vishvamitra':(20.8,24.7,111.2),'janaka':(20.7,26.,112.1),
                       'dasharatha':(19.1,28.3,112.9)}[r['face']]
   tilt=height+.83*r['shape'][6]
   length={'Prithugriva':26.,'Rudhiraksha':19.,'Parusha':20.,'Hemamali':14.,
           'Mahamali':22.,'Sthulaksha':16.,'Khara':31.}.get(r['name'],d*23.3)
   length*=1.+.029*s
   curl=6.6+r['var']%5
   if r['name'] in ('Durjaya','Khara','Mahamali','Prithugriva'):
    width+=2.2
    tilt-=.74
    curl+=6.1
    length*=.87
   def point(w,h,z):
    return np.array([s*(width+w),tilt+h,depth+z])*.001
   pts=[point(-1.2,.3,-7.),point(.0,-.85,.6),point(2.1,.16,5.9),
        point(.59*curl,length*.31,8.4),point(.95*curl,length*.7,7.),
        point(curl,length,3.7)]
   arc(g,ivory,pts,[.0033,.00384,.00327,.00229,.0013,.000097],16,23)
   if length>23.:
    g.oval(bronze,point(.59*curl,length*.31,8.4),[.00278,.00089,.00298])
   continue
  y=.039 if r['sex']=='F' else .026
  z=.113 if r['face'] in ['lakshmana','dasharatha']else .107
  if r['face']=='kaikeyi':z=.104
  if token=='serpent':
   pts=[[s*.017,y+.01,z-.006],[s*.02,y+.005,z+.005],[s*.019,y-.006,z+.008],[s*.017,y-.013,z+.011]]
  else:
   # Emerge inside the corners of the lower lip and let the teeth curve
   # away from the moving cheek, instead of ending in the chin.
   p0=np.array([.019*s,y-.009,z-.012])
   pts=[p0,p0+[s*.004,.001,.016],p0+[s*.008,.004,.022],p0+[s*.012,d*.016,.022],p0+[s*.014,d*.033,.018]]
  arc(g,ivory,pts,[.0056,.00441,.00263,.000081],12,20)
  if d>.8 and token!='serpent':g.oval(bronze,pts[2],[.0046,.00105,.00449])
 g.finish(F,'Ivory points')
def shield(M,r,token,mats,plate,dark,leather):
 old,gold,light,stone,strap,edge=mats
 g=Metalwork(M)
 radius=.27 if r['gear']=='Shield' else .217
 def buckler(t,u,h=0.):
  return np.array([u*radius*sin(t),u*radius*cos(t),radius*(.46-.41*u*u)+h])
 ts=np.arange(66)*2*pi/66
 q=np.array([[buckler(t,u)for t in ts]for u in np.linspace(.002,1,20)])
 g.grid(plate,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
 from battle import FIGHTERS
 if r['name'] in FIGHTERS:
  from war_emblems import emboss
  from haft import handle
  emboss(g,r['name'],token,mats,plate,dark,leather,radius,buckler)
  handle(M,g,radius,leather,old,gold,light,large=True)
  return
 for u in [.29,.32,.37,.78,.86,.879,.939,1.]:
  g.wire(gold if u in (.32,.78,.939) else old,[buckler(t,u,.004)for t in np.linspace(0,pi*2,73)],.004 if u!=1 else .011)
 for j in range(28):
  t=j*pi/14
  g.oval(light,buckler(t,.907,.004),.006,8,6)
  if j%2==0:
   arc(g,old,[buckler(t,.367,.007),buckler(t+.041,.528,.004),buckler(t+.117,.74,.003)],[.006,.022,.002],9)
   g.oval(gold,buckler(t+.049,.529,.024),.009,9)
 for t in [pi*.25,pi*.75,pi*1.25,pi*1.75]:
  g.oval(old,buckler(t,.558,.013),.028,14,9)
  g.oval(light,buckler(t,.558,.036),.009)
 badge(g,mats,buckler(0,0,.0),radius*.297,token)
 if r['name']=='Lankini':
  from haft import handle
  handle(M,g,radius,leather,old,gold,light)
  return
 for d in [-1,1]:
  g.wire(leather,[[d*.09,0,.084],[d*.076,0,.015],[d*.054,0,-.008],[0,0,-.008]],.017)
 node=M.node('Grip Shield',None,M.attach('hand_l'),translation=[.076,-.024,-.005],rotation=inverse(L_GRIP).tolist(),extras={'reviewProp':True})
 g.finish(node,'Round shield')
def protect(rig,r,t):
 a=t*pi/2.6
 cuff=mul(euler(6+5*sin(a),24+8*cos(a),-9.),L_GRIP)
 target=np.array([.367+.026*sin(a),1.208+.063*sin(a),.356])
 rig.arm('l',target-rotate(cuff,[.076,-.024,-.005]),[.545,1.027,-.06])
 rig.orient('hand_l',mul(cuff,rig.rest['hand_l'][1]))
 grip(rig,'l',.886)
