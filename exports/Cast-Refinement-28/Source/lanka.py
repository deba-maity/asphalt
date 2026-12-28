"""Ten flame crests, gold granulation and pomegranate stones. Coordinates in metres."""
from action import *
from jewels import signet,guard

def enamel(M):
 return tuple(M.material('Lanka | '+k,tint(c),m,r) for k,c,m,r in [
  ("bronze","82451c",.642,.341),("gold","d69137",.69,.26),("burnished","ffe0a1",.63,.217),
  ("garnet","c5061f",.36,.158),("obsidian","191422",.32,.372),("sindoor","800c1c",.184,.45),
  ("armour","343144",.69,.283),("blackened","24141c",.37,.39),("sand","e6a952",.5,.41),
  ("heart","ff5223",.274,.193)])
def band(g,mat,f,lo,hi,steps=12,sides=64):
 P=np.array([[f(t,y)for t in np.arange(sides)*2*pi/sides]for y in np.linspace(lo,hi,steps)])
 n=norm(np.cross(np.roll(P,-1,axis=1)-np.roll(P,1,axis=1),np.gradient(P,axis=0)))
 g.grid(mat,P,n)
def ribbon(g,mat,f,y,w,n=73):
 g.wire(mat,[f(t,y)for t in np.linspace(0,2*pi,n)],w,8)
def gem(g,mat,at,width,height,depth,theta,roll=0.):
 t=np.arange(12)*2*pi/12
 y=np.array([[0],[.293],[.817],[1.]])
 w=np.array([[.791],[1],[.625],[.037]])
 pos=np.stack([np.sin(t)*w*width,np.cos(t)*w*height,(y+0*t)*depth],-1)
 rot=euler(0,theta/RAD,roll)
 data=np.stack([rotate(rot,ax)for ax in xyz])
 p=(pos@data)+at
 for i in range(p.shape[0]-1):
  for j in range(len(t)):
   a=p[[i,i,i+1,i+1],[j,(j+1)%len(t),(j+1)%len(t),j]]
   normal=norm(np.cross(a[3]-a[0],a[1]-a[0]))
   g.geometry[mat].append((a,np.tile(normal,(4,1)),np.array([[0,3,1],[1,3,2]])))
def comb(g,mats,pos,width,height,theta):
 # The leaf sits off the velvet cap with a raised midrib and two lines of milgrain.
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 x0=width*.5
 y0=height
 at=np.array(pos)
 fwd=np.array([sin(theta),0,cos(theta)])
 along=np.array([cos(theta),0,-sin(theta)])
 def coord(u,r,h=0):
  return at+along*(u*x0)+[0,y0*r,0]+fwd*h
 def leaf(u,y,d=0):
  w=max(.002,(1.-y)**.714*(.681+.73*sin(y*pi)))
  return coord(u*w,y,d+.003+.005*(1.-u*u)-.006*sin(y*pi))
 ts=np.arange(14)*2*pi/14
 points=np.array([[leaf(sin(t),y,.0044*cos(t))for t in ts]for y in np.linspace(.0,1,13)])
 g.grid(bronze,points,norm(np.cross(np.roll(points,-1,axis=1)-np.roll(points,1,axis=1),np.gradient(points,axis=0))))
 for side in [-1,1]:
  g.wire(gold,[leaf(side,y,.002)for y in np.linspace(.0,1,24)],np.linspace(.00277,.00142,24),7)
  g.wire(shine,[leaf(side*.86,y,.0047)for y in np.linspace(.0,.98,21)],.00072,5)
  for y in np.linspace(.17,.8,6):
   g.oval(old,leaf(side*.76,y,.0052),.00176,7,4)
  g.wire(gold,[leaf(side*sin(t*pi)*.756,t*.552+.089,.004)for t in np.linspace(0.,1.,21)],.00182,7)
 g.wire(gold,[leaf(0.,t,.005)for t in np.linspace(.06,1.,16)],.002,7)
 for t in [.662,.729,.794]:g.oval(shine,leaf(0,t,.008),.00228,8,5)
 root=leaf(0,.329,.006)
 gem(g,red,root,x0*.468,y0*.217,.0074,theta)
 g.oval(fire,root+fwd*.007+x0*.153*along,[.00132,.00156,.00129],8,5)
 g.oval(gold,leaf(0,1.,.002),.00348,8,5)
def crown(M,frame,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 # Front band dips just above the brows.
 def crown_base(t,y,d=.0):
  x=.091+.014*y-.018*y*y+d
  return np.array([x*sin(t),.126+.169*y-.059*(1.-max(.0,cos(t))**.9)*(1.-y)**2-.011*(max(cos(t),0)**26)*(1.-y),(.107+.001*y-.013*y*y+d)*cos(t)-.012-.012*y])
 band(g,dark,crown_base,0,.626,23,76)
 for y,w,mat in [(0,.003,bronze),(.029,.002,shine),(.063,.003,gold),(.201,.0036,bronze),(.232,.0022,shine),(.259,.0037,gold),(.58,.003,gold),(.631,.004,bronze)]:
  ribbon(g,mat,crown_base,y,w)
 for i in range(50):
  t=i*pi/25
  g.oval(gold,crown_base(t,.127,.0006),[.0056,.006,.006],9,6)
  g.oval(shine if i%2 else red,crown_base(t,.127,.0049),.00355,8,5)
  g.oval(old,crown_base(t,.225,.0021),.0028,7,5)
 # Upper turban swells above the brow band then converges into a kalasha.
 def rib(t,y,d=.0):
  r=(.084+.024*sin(pi*y)-.077*y*y)+d
  return np.array([r*sin(t),.18+.139*y,(r+.011*(1.-y))*cos(t)-.02])
 band(g,silk,rib,.0,1.,26,96)
 for i in range(20):
  t=pi*i/10
  g.wire(gold,[rib(t,y,.002)for y in np.linspace(.06,.91,24)],np.linspace(.004,.0025,24),9)
  g.wire(shine,[rib(t+.047,y,.004)for y in np.linspace(.156,.92,24)],.001,6)
  for y in np.arange(.509,.795,.073):g.oval(old,rib(t+.151,y,.003),.0038,8,5)
 for y,w,k in [(.423,.004,gold),(.473,.0025,shine),(.771,.005,bronze),(.806,.0036,gold),(.859,.002,shine),(.891,.005,gold),(.963,.0031,shine)]:
  ribbon(g,k,rib,y,w)
 for i in range(10):
  t=i*pi/5
  base=crown_base(t,.145,.005)
  comb(g,mats,base,.056 if i==0 else .047,.122 if i==0 else .092+.0075*cos(t*2.),t)
  a=t+pi/10
  for d in [-1,1]:
   pts=[crown_base(a+d*.138*sin(y*pi),.255+y*.311,.01)for y in np.linspace(.0,1.,14)]
   g.wire(gold,pts,.00247,7)
  g.oval(shine,crown_base(a,.41,.011),.0071,10,7)
  g.oval(red,crown_base(a,.41,.015),.005,9,7)
 for y,w,h,k in [(.309,.033,.006,bronze),(.314,.032,.006,gold),(.32,.023,.006,shine),(.333,.023,.017,silk),(.336,.018,.015,red),(.348,.016,.006,gold),(.353,.011,.006,shine),(.361,.008,.013,gold)]:
  g.oval(k,[0,y,-.02],[w,h,w],18,7)
 for t in np.arange(8)*pi/4:g.wire(gold,[[.025*sin(t)*sin(v),.333+.014*cos(v),-.02+.025*cos(t)*sin(v)]for v in np.linspace(.41,2.8,9)],.00225)
 signet(g,mats[:6],[0,.144,.108],.0237,12)
 top=g.finish(frame,"Ten crowns")
 M.j["nodes"][top].update(translation=[.0,.023,-.009],scale=[1.048,.975,1.062])
 g=Metalwork(M)
 for d in [-1,1]:
  x=.091*d
  center=np.array([x,.054,.039])
  g.wire(gold,[center-[0,0,.028],center],.0041)
  signet(g,mats[:6],center,.011,9)
  for r,h,k in [(.019,.0027,bronze),(.017,.0014,gold),(.013,.0018,shine)]:
   g.wire(k,[center+[d*(.005+r*sin(t)),r*cos(t)-.027,.006+.003*cos(t)] for t in np.linspace(0,2*pi,31)],h)
  for i in range(5):
   t=(i-2)*.345
   g.oval(old,center+[d*(.005+.019*sin(t)),-.027-.019*cos(t),.006],.00395)
  g.oval(red,center+[d*.005,-.052,.006],[.0046,.0081,.0052])
 g.finish(frame,"Lanka pendants")

def lanka(M,frame):
 mats=enamel(M)
 crown(M,frame,mats)
 from locks import hair
 hair(M,frame)
 from armour import shell
 shell(M,frame,mats)
 sceptre(M,mats)

def sceptre(M,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 hand=M.attach("hand_r")
 mount=M.node("Royal sceptre",None,hand,translation=[-.076,-.024,-.005],rotation=inverse(R_GRIP).tolist())
 f=M.node("Crescent",None,mount,rotation=euler(0,28.,0).tolist())
 g=Metalwork(M)
 g.wire(black,[[0,y,0]for y in [-1.184,-1.03,-.22,-.065,.062,.163,.581]],[.021,.02,.018,.014,.014,.018,.021],24)
 def circ(k,y,r,w):
  g.wire(k,[[r*sin(t),y,r*cos(t)] for t in np.linspace(0,2*pi,31)],w,8)
 for lo,hi in [(-1.129,-.131),(.135,.512)]:
  for d in [-1,1]:
   for j in range(3):
    ts=np.linspace(lo,hi,56)
    g.wire(bronze,[[.019*sin(d*y*24+j*2*pi/3),y,.019*cos(d*y*24+j*2*pi/3)] for y in ts],.0016,6)
  for t in np.linspace(lo,hi,6 if hi<0 else 3):circ(gold,t,.019,.00266)
 for y in [-1.147,-.113,.109,.528]:
  for j in [-1,1]:circ(shine,y+j*.013,.025,.0024)
  g.oval(bronze,[0,y,0],[.032,.023,.032])
  circ(gold,y,.028,.006)
 for y in np.arange(-.082,.082,.013):circ(old,y,.014,.00089)
 for y,r,h,k in [(-1.167,.028,.019,gold),(-1.182,.021,.009,bronze),(.551,.044,.03,gold),(.581,.051,.034,silk),(.613,.044,.027,gold)]:
  g.oval(k,[0,y,0],[r,h,r],15,8)
 for t in np.arange(12)*pi/6:
  r=.052
  g.wire(gold,[[sin(t)*r*sin(v),.581+.057*cos(v),r*cos(t)*sin(v)] for v in np.linspace(.27,2.86,14)],.004,6)
 # Crescent forks. Tapered metal cross sections produce a sharp cutting ridge.
 for d in [-1,1]:
  for j,k in [(0,bronze),(1,gold)]:
   a=np.array([[0,.601,.0],[.072*d,.652,.0],[.135*d,.719,.0],[.137*d,.786,.0],[.121*d,.841,.0],[.149*d,.884,.0]])
   if j:
    a[:,2]+=.012
    a[:,0]*=.976
   r=np.array([.022,.028,.027,.021,.009,.0004])*(1.-j*.44)
   g.wire(k,a,r,10)
  g.wire(shine,[[d*x,y,z] for x,y,z in [(.0,.63,.023),(.067,.657,.028),(.127,.718,.027),(.13,.786,.022),(.12,.84,.011),(.148,.881,.011)]],[.005,.005,.005,.005,.003,.0003])
  g.oval(red,[.132*d,.721,.03],[.011,.019,.008])
 g.wire(gold,[[0,.582,0],[0,.852,0]],.016)
 signet(g,mats[:6],[0,.69,.026],.071,12)
 for d in [-1,1]:
  g.wire(bronze,[[0,.725,0],[d*.039,.846,0],[0,.989,0]],[.014,.019,.00053])
  g.wire(shine,[[0,.709,.016],[d*.036,.847,.014],[.0,.986,0]],[.003,.005,.00058])
 g.wire(gold,[[0,.744,0],[0,.834,0],[0,.874,0],[0,.992,0]],[.018,.047,.03,.00056],6)
 gem(g,red,[0,.835,.026],.014,.039,.014,0)
 g.finish(f,"Crescent and spear")
