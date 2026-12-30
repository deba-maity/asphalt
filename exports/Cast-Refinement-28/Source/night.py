"""Rakshasa designs for the forest and the waking giant. Sculpted head, mantle and finger fittings."""
from action import *
from couture import open_sheet
from armour import arc, badge
from vesture import skin
from coif import Curl,hide_part
from jewels import colours
from locks import sample
def flex(g,mat,line,radii,band=None,rings=0):
 u=np.linspace(0.,1.,47)
 q=sample(np.asarray(line,dtype=float),u)
 along=norm(np.gradient(q,axis=0))
 axis=xyz[np.abs(along).max(0).argmin()]
 n=norm(np.cross(axis,along));b=norm(np.cross(along,n))
 def circular(i,phi,w):
  return q[i]+w*(cos(phi)*n[i]+sin(phi)*b[i])
 for i,m in enumerate(np.interp(u,np.linspace(0,1,len(radii)),radii)):
  radius=m*(1+.035*sin(i*1.645))
  ring=np.asarray([circular(i,a,radius*(1+.033*sin(a*7+u[i]*3)))for a in np.arange(20)*pi*.1])
  if i==0:sets=[]
  sets.append(ring)
 p=np.asarray(sets)
 g.grid(mat,p,norm(np.cross(np.roll(p,-1,axis=1)-np.roll(p,1,axis=1),np.gradient(p,axis=0))))
 if rings:
  for j in range(rings):
   row=6+j*3
   g.wire(band,np.vstack([p[row],p[row,0]]),.00185,7)
def locks(M,F,r):
 who=r['name'];c=Curl(M,r);rng=c.seed
 giant=who=='Kumbhakarna'
 witch=who=='Tataka'
 if not witch:
  hide_part(M,{'Hair','SweptHair','Diadem','KnotBinding'})
  g=Metalwork(M)
  mat=M.material('Underhair',tint('261516'),0,.729)
  g.oval(mat,[0,.117,-.018],[.092,.106,.109],36,26)
  g.finish(F,'Hair ground')
  for i in range(-12,13):
   x=i/12.
   y=142+9*abs(x)-20*x**4+4*sin(i*1.743)
   z=103-61*x*x
   phase=rng.uniform(-14,14)
   c.lock([[x*74,y,z-12],[x*84,y+32,z],[x*89,201-38*x*x,42],[x*78,218-49*x*x,-17],[x*66+phase,187-65*x*x,-92],[x*31+phase,111,-136]],
          [5,10,16,18,16,1],4,40,i%2)
 # Heavy ropes of hair sweep outward from the nape, blocked in individual tufts.
 for s in (-1,1):
  def point(x,y,z):
   return [s*x,y,z]
  if giant:
   for j in range(9):
    v=j/8.
    c.lock([[s*49.,172.-18.*v,62.],[s*72.,177.-37.*v,24.],
     [s*86.,159.-41.*v,-13.],[s*83.,116.-29.*v,-68.],
     [s*76.,62.-15.*v,-85.]], [2.,7.2,9.1,7.5,.16],3,33,j%3)
   for j in range(12):
    z=74.-9.*j
    c.lock([[s*54.,152.,z],[s*(73.+j*.96),132.,z-2.],[s*(81.+.59*j),102.,z-8.],
     [s*(77.+.63*j),82.,z-19.],[s*73.,63.,z-27.]], [3.,8.,8.,5.,.19],3,29,j%3)
  for i in range(0 if giant else 19):
   u=i/18;d=rng.uniform(-16,16)
   end=-rng.uniform(245,443)
   side=156+67*sin(3*u)+d
   c.lock([point(30+51*u,162-u*38,-75+u*88),point(72+23*u,134+d,-108+u*81),point(83+27*u,63,-143+u*112),
      point(72+58*u+d,-16+d,-151+u*89),point(88+87*u,.37*end,-221+u*87),point(side-d,.68*end,-211+u*29+d),
      point(side,.89*end,-209+u*44),point(side+27,end,-197+d)],[12,19,18,16,14,9,6,.12],3,44,i%3,9)
  for j in range(5):
   c.lock([point(64,144,53+j),point(83,112,42-j*4),point(79,73,52-j*4),point(81,49,48-j*3)],
       [5,7.2,4,.24],3,24,1)
  if witch or who=='Viradha':
   for j in range(4):
    k=j*10;off=rng.uniform(-17,16)
    c.lock([point(48+k*.61,139,73-k),point(68+k*.39,112,86-k),point(73+k*.61,47+off,68-k),
     point(81+k+off,-26+off,91-k),point(72+k,-87+off,106-k),point(92+k-off,-172+off,152-k),point(88+k+off,-229+off*2,179-k)], [2,3.2,4,3.4,2,1.1,.1],4,45,1+j%2)
  if not witch:
   # The whiskers root on the snout to avoid a second horizontal edge.
   for j in range(0 if giant else 11):
    h=j*.66
    c.lock([point(1+j*.84,39+h,118-h*.15),point(11,36+h,122),point(23,33+h,121),point(38,30+h,116-j*.18),
        point(48,26+h,108-j*.32),point(61,23+h,95),point(71,31+h,89)],[.91,2.1,3.,3.4,2.3,1.4,.03],2,30,j%2)
   for j in range(21):
    u=(j+.1)/21.
    x=u*73
    y=8+29*u**2+1.6*sin(j*.664)
    z=(118.6 if giant else 116.2)-42*u**2+9*u
    end=(63 if giant else 79)-43*u*u+rng.uniform(-11,4)
    c.lock([point(x,y,z-7),point(x*1.02,y-9,z+2),point(x*.96,-8+13*u,z+5),point(x*.79,-end*.57,z+6),
     point(x*.71,-end*.92,z-3),point(x*.61,-end,z-7)],[2.1,4.1,5.8,4.,2.,.07],3,25,1)
 if giant:
  from whiskers import Cheek
  face=Cheek(M)
  for side in (-1,1):
   # Comb the roots into the centre of the upper lip and then around the
   # emerging tusks. Vary the outside curve and the length of the tips.
   for j in range(103):
    u=rng.uniform(0.,1.)
    x0=rng.uniform(-3.2,1.2)+u**3*rng.uniform(0.,17.)
    reach=rng.uniform(43.,64.)
    t=np.linspace(0.,1.,17)
    x=x0+(reach-x0)*t
    y=42.1-2.5*u+(.32*u-.438)*x-2.46*np.sin(6.1*t)
    y-=rng.uniform(.0,10.)*np.exp(-.004*x*x)
    y+=(u*1.7-1.1)*np.sin(t*pi)+rng.uniform(-1.4,1.7)+6.7*t**6
    y=np.maximum(y,26.-.115*x+1.24*np.sin(j*.25+x*.167))
    z=face.depth(face.front,x*side,y)
    z+=np.interp(x,[0,4,13,26,36,52,64],[1.2,3.9,5.4,6.,5.,3.,1.])
    z+=1.46*np.sin(j*.373+t*2.37)-3.46*np.exp(-t*43.)
    w=rng.uniform(.48,1.08) if j<69 else rng.uniform(.16,.39)
    c.lock(np.column_stack([x*side,y,z]),w*np.array([.37,1.,.94,.81,.61,.04]),1,25,j%3,6)
   for i in range(98):
    u=(i+.2)/98.
    x=73*u
    end=55.-37.*u*u+3.9*sin(15.*u)+rng.uniform(-7.,12.)
    z=119.-39.*u*u+6*u
    phase=rng.uniform(-2.9,3.8)
    root=16.6+30.*u**2+2.1*cos(31.*u)
    chain=[[side*x,root,z-6.],[side*(x+1),root-8.,z+1.8],
      [side*(x+2),1.+20*u*u,z+6.6+phase],[side*(x*.89+phase),-end*.46,z+9.2+phase],
      [side*(x*.78+phase),-end*.75,z+3.3+phase],[side*x*.66,-end,z-5.+phase]]
    c.lock(chain,[.21,.82,1.36,1.12,.63,.024],2,24,i%3,6)
   for j in range(16):
    a=j/16.
    c.lock([[side*(6+56*a),149.-8*a,95.-30*a],[side*(8+58*a),163.-12*a,103.-26*a],
     [side*(10+62*a),190.-19*a,85.-32*a],[side*(9+62*a),213.-36*a,22.-15*a],[side*50*a,209.-32*a,-73.]], [.26,2.66,4.3,4.6,.51],2,28,j%3)
 c.finish(F)
 if giant:
  from nape import nape
  nape(M,r)
def rake(M,F,r,mats):
 name=r['name'];witch=name=='Tataka';giant=name=='Kumbhakarna'
 old,gold,bright,gem,strap,linen=mats
 obs=M.material('Forge | horn',tint('332126' if giant else '553129'),.18,.43)
 ivory=M.material('Forge | bone',tint('dfbb87'),.09,.396)
 iron=M.material('Forge | iron',tint('422f27'),.45,.431)
 g=Metalwork(M)
 for s in [-1.,1.]:
  def pts(*line):return np.array([(s*x,y,z)for x,y,z in line])*.001
  if witch:
   line=pts((49,150,68),(86,175,57),(119,224,17),(149,254,-24),(137,301,-37),(158,347,-52))
   flex(g,obs,line,[.021,.015,.013,.011,.006,.00024],old,3)
   for a,w in [(pts((103,198,38),(155,212,53),(197,261,79)),.011),(pts((113,210,23),(94,248,53),(103,285,84)),.012),
      (pts((143,249,-22),(190,269,-42),(209,294,-57),(203,348,-86)),.008),(pts((148,260,-22),(158,298,-31),(179,318,-34)),.0064)]:
    flex(g,obs,a,[w,w*.67,.00014],old,1)
   for j in range(2):
    x=155+j*18
    arc(g,old,pts((x,213+j*14,51+j*10),(x,179,59+j*8),(x,164-j*24,58+j*10)),[.0013,.0011])
    g.oval(old,pts((x,164-j*24,58+j*10))[0],[.004,.007,.005])
  elif giant:
   flex(g,obs,pts((76,133,43),(128,132,27),(182,165,6),(194,205,-37),(175,249,-89)),[.034,.032,.021,.013,.00016],gold,5)
  else:
   flex(g,obs,pts((64,145,44),(98,175,84),(135,225,111),(121,271,104),(96,293,86)),[.03,.028,.02,.01,.0001],old,4)
  if witch:
   line=pts((18,37,99),(18,33,109),(17,25,111),(15,20,110))
   flex(g,ivory,line,[.0041,.0034,.0017,.00009])
  else:
   if giant:
    line=pts((26,15,103),(35,17,122),(43,28,136),(47,45,138),(42,62,132))
   else:
    line=pts((26,12,104),(33,14,119),(41,23,131),(46,39,132),(43,74,129))
   flex(g,ivory,line,[.009,.008,.006,.004,.00014],old,2)
  # bronze upper ear cuffs
  for j in range(2):
   g.wire(old,[[s*(.083+.011*cos(t)),.061+.006*j+.001*cos(t),.011+.016*sin(t)]for t in np.linspace(0,2*pi,27)],.0021)
 def contour(t,k=0):
  y=.144+.009*sin(abs(t)*2.)-.041*abs(t/pi)**1.68+(.015 if giant else .012)*k
  return np.array([(.101+.001*k)*sin(t),y,.118*cos(t)+.002*k])
 if not witch:
  for w in (-.36,.69):
   g.wire(old,[contour(t,w)for t in np.linspace(-pi,pi,79)],.0031)
  open_sheet(g,iron,[[contour(t,w)for t in np.linspace(-pi,pi,79)]for w in [-.36,.31,.69]])
  for t in np.linspace(-1.46,1.46,17):
   g.oval(gold,contour(t,.12),.0037)
  badge(g,mats,contour(0,.155)+[0,.001,.004],.018,'bull' if giant else 'fang')
 else:
  for s in (-1.,1.):
   arc(g,old,[[s*.077,.171,.084],[s*.052,.146,.097],[s*.029,.143,.112],[0,.13,.115]],[.0018,.0015])
   arc(g,obs,[[0,.179,.093],[s*.017,.158,.113],[s*.011,.134,.117],[0,.122,.113]],[.0021,.005,.003,.00013])
   g.oval(gem,[0,.142,.12],[.007,.011,.004])
 g.finish(F,'Forest regalia')
def thorns(M,r,m):
 old,gold,light,red,strap,linen=m
 bone=M.material('Forge | bone',tint('c2a179'),.183,.483)
 thorn=M.material('Forge | thorn',tint('483425'),.19,.519)
 black=M.material('Forge | strap',tint('27191a'),0,.644)
 g=Metalwork(M)
 if r['name']=='Tataka':
  from kanta import grow
  grow(M,old,thorn,black,bone)
 for s in ([] if r['name']=='Tataka' else [-1,1]):
  for j in range(12):
   u=j/11
   a=1.08+1.45*u
   p=np.array([s*(.127+.11*u),1.521-.026*u,.087-.157*u])
   q=p+[s*(.019+.027*u),.036+.029*u,.008]
   h=q+[s*(.047+.088*u),.099-.029*u,-.031+.019*cos(j*4)]
   t=h+[s*(.051-.011*u),.009+.06*sin(j*1.63),-.047]
   arc(g,thorn if j%3 else black,[p,q,h,t],[.023,.016,.01,.0001],12)
   arc(g,thorn,[q,(q+h)*.5+[s*.001,.028,.013],h+[s*.009,.048,.04]],[.011,.006,.00011])
   if j%2==0:
    g.oval(red,q+[0,.007,.009],.009)
  for j in range(8):
   u=j/7
   p=np.array([s*(.09+.134*u),1.475-.034*u,.114-.027*u])
   arc(g,black,[p+[0,.073,-.063],p,p+[.029*s,-.068,-.004],p+[.04*s,-.092,-.032]],[.019,.029,.024,.0003],11)
 for j in range(3):
  ts=np.linspace(-1.54,1.54,73)
  def branch(t):
   return np.array([(.151+.021*j)*sin(t),1.554-(.092+.027*j)*cos(t),.024+(.138+.014*j)*cos(t)])
  g.wire(old if j==1 else black,[branch(t) for t in ts],.008 if j!=1 else .0046,9)
  for t in np.linspace(-1.32,1.32,19):
   p=branch(t)
   if j==2:
    arc(g,bone,[p,p+[.004,-.019,.01],p+[0,-.036,.012],p+[-.005,-.064+.025*abs(sin(t)),.004]],[.008,.007,.004,.00016])
   g.oval((red if r['name']!='Tataka' else thorn) if j==1 else old,p,.009,10,7)
   if j==1 and r['name']=='Tataka':
    g.oval(red,p+[.007*sin(t),0.,.007*cos(t)],.0033,9,6)
 skin(M,g,'Thorns and teeth')
 for side,s in [('l',1),('r',-1)]:
  for j,f in enumerate(['index','middle','ring','pinky']):
   g=Metalwork(M)
   if r['name']=='Viradha':
    # A short hooked nail clears the leather windings on his weapon hand.
    l=(.032 if side=='r' else .047)*[1.,1.09,.98,.84][j]
    arc(g,thorn,[[s*.006,.002,.0],[s*l*.57,.006,.0],[s*l*.79,.0065,-.001],[s*l,.002,-.002],[s*l*1.07,-l*.163,-.002]],[.0041,.0057,.0041,.002,.00004])
   else:
    arc(g,thorn,[[0.,0.,0.],[s*.017,.003,.0],[s*.039,.005,-.003],[s*.057,-.005,-.003],[s*.064,-.026,-.002]],[.007,.006,.005,.003,.00004])
   g.wire(old,[[.005*s,.0084*sin(t),.0084*cos(t)]for t in np.linspace(0,2*pi,17)],.0014)
   g.finish(M.attach(f+'_03_'+side),'Thorn nails')
def night(M,F,r):
 name=r['name']
 if name not in ('Kumbhakarna','Tataka','Viradha'):return
 mats=colours(M,r['gem'],r['skirt'])
 locks(M,F,r);rake(M,F,r,mats)
 if name!='Kumbhakarna':thorns(M,r,mats)
