"""Cobra guardian and shadow catcher. The skull and mandible turn around a shared hinge."""
from natural import *
from locks import Comb
from jewels import signet
def colours(M,r):
 cobra=r['name']=='Surasa'
 beast=r['name']=='Kabandha'
 inks=[r['sash'],r['skirt'],r['gem'],'b5682a','ead6b1','160f14','832b32','fff1ce','71463a','f2bf66','632c26','390f1a','42312a']
 if cobra:inks[1]='4b906b';inks[8]='887b4e'
 if beast:inks[1]='753932';inks[8]='824231'
 return [M.material('Terror | '+str(i),tint(c),.594 if i in [3,9]else .041,.293 if i in [3,4,5,9,11,12] else .466) for i,c in enumerate(inks)]
def spline(g,m,points,width,n=22,sides=10):
 t=np.linspace(0.,1.,n)
 x=np.interp(t,np.linspace(.0,1.,len(width)),width) if isinstance(width,(list,tuple)) else np.full(n,width)
 g.wire(m,sample(np.array(points,float),t),x,sides)
def tooth(g,mat,point,end,arc,w,shard=False):
 u=np.linspace(0.,1.,21)[:,None]
 p=(1.-u)*point+u*end+4.*u*(1.-u)*arc
 tg=norm(np.gradient(p,axis=0))
 h=norm(np.cross(tg,[.913,.213,.017]))
 b=np.cross(tg,h)
 a=np.linspace(.0,2*pi,19,endpoint=False)[None,:]
 f=np.sin(a*6.+u*3.)*.041+.017*np.cos(46.*u)
 r=w*((1.-u)**(.679 if shard else .809)+.004)*(1.+f)
 offset=(h[:,None,:]*np.cos(a)[:,:,None]+.84*b[:,None,:]*np.sin(a)[:,:,None])*r[:,:,None]
 v=p[:,None,:]+offset
 g.grid(mat,v,surface(v,offset))

def eye(g,mats,center,r,lizard=True):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 at=np.array(center)
 g.oval(ink,at,np.array([1.07,.883,.644])*r,34,18)
 # The amber iris sits behind a rounded corneal surface.
 g.oval(amber,at+[0,0,.045*r],np.array([.837,.76,.671])*r,41,28)
 sliver=.194 if lizard else .271
 g.oval(ink,at+[0,0,.686*r],np.array([sliver,.552,.061])*r,31,23)
 g.oval(spark,at+np.array([-.243,.302,.669])*r,.078*r,11,7)
 g.oval(spark,at+np.array([-.339,.233,.647])*r,.032*r,11,7)
 for i in range(64):
  a=i*2*pi/64
  t=np.linspace(.33+.114*sin(i*23.),.987,9)
  v=np.column_stack([.837*t*cos(a),.76*t*sin(a),.048+.671*np.sqrt(1.-t*t)])
  g.wire([gold,amber,gold,bronze,ink][i%5],at+v*r,(.009+.005*sin(i*3.))*r,6)
 for s in [-1,1]:
  a=np.linspace(.0,pi,41)
  pos=at+r*np.column_stack([1.019*np.cos(a),s*np.sin(a)*(.641 if s>0 else .739),.194+.326*np.sin(a)])
  if not lizard:
   pos[:,1]+=r*(.143*np.sin(a)-.389*np.sin(a)**5.1) if s>0 else .149*r*np.sin(a)
   pos[:,2]+=r*(.116+.132*np.sin(a)**3.62)
  g.wire(ink,pos,r*(.053+.085*np.sin(a)),9)
  g.wire(skin,pos+r*np.array([.0,s*.099,.021]),r*(.089+.097*np.sin(a)),12)
def fan(M,g,mats):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 for side in [-1,1]:
  u=np.linspace(.0,1.,110)[:,None]
  v=np.linspace(.0,1.,50)
  w=.592+2.468*np.sin(pi*(u**1.16))**.682
  shape=np.stack([side*w*v,-3.183+u*5.486+.287*v*v*np.sin(u*4.872),-1.211+(.118+.718*np.sin(u*pi))*v**1.71+.035*np.sin(u*91.+1.2*v)*v],axis=-1)
  shape[:,:,0]*=1.+.071*np.sin(4.81*u+.651*side)*v+.029*np.sin(25.*u+.551*side)*v*v
  shape[:,:,1]+=.206*v*np.cos(3.925*u+side*.788)
  shape[:,:,2]+=.129*v*np.sin(14.*u-.286*side)
  back=shape[:,-2:0:-1].copy()
  back[:,:,2]-=.129
  body=np.concatenate([shape,back],1)
  g.grid(skin,body,surface(body,body-body.mean(1)[:,None,:]))
  for j in range(5,109,5):
   base=shape[j,:,:].copy()
   base[:,2]+=.027
   g.wire(ridge if j%4 else pale,base,np.linspace(.017,.052,len(base)),7)
  for j,mat in zip([48,45,41],[bronze,ink,gold]):
   g.wire(mat,shape[:,j,:]+[0,0,.11],.054 if j==48 else .038,9)
  for i in range(52,106,6):
   corner=shape[i,-1]
   tooth(g,ivory,corner,corner+[side*(.083+.284*sin(i*.111)),.401+.141*cos(i*.278+side),-.384],[side*.156,.029,.08],.103)
  # A ringed ocellus nested between the upper ribs.
  for j,c in enumerate([ink,pale,bronze,skin,ink,amber,ink]):
   g.oval(c,[side*2.128,.36,-.786+.041*j],[.545-.071*j,.813-.102*j,.163],39,24)
  for j in range(22):
   a=j*2*pi/22
   g.oval(gold,[side*(2.128+.412*cos(a)),.365+.617*sin(a),-.583],.034,10,8)
def mane(M,mats,root):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 hair=[M.material('Signature locks | surf '+str(i),tint(c),.02,.497)for i,c in enumerate(['271022','32141c','672b2d','13101b','482331'])]
 g=Comb(M);rng=np.random.default_rng(426)
 for i in range(146):
  t=(i+.256)*pi*2./146
  normal=np.array([cos(t),sin(t),0.])
  axis=np.array([-sin(t),cos(t),0.])
  f=rng.uniform(.64,1.06)
  u=np.linspace(0,1,28)[:,None]
  p=(1.061+u*f*(1.756+.294*sin(6.*t)))*normal+axis*(.128*np.sin(9.541*u+3*t)+.811*u**3)
  p[:,2]=-.369+.54*np.sin(u[:,0]*4.321+t*.32)+rng.uniform(-.36,.56)-.418*u[:,0]
  p[:,1]-=.374*u[:,0]**2
  w=(1-u[:,0]**1.481+.003)*rng.uniform(.089,.203)
  g.wire(hair[rng.choice([0,1,1,3,4])],p,w,8)
  for j in range(3):
   v=p+w[:,None]*(np.cos(j*2.1+u)*axis+np.sin(j*2.1+u)*[0,0,1])
   g.wire(hair[rng.integers(0,5)],v+.197*u*u*sin(i+2*j)*axis,w*.1821,5)
 g.finish(root,'Drowned locks')

def sea(M,r):
 import maw, undertow
 cobra=r['gear']=='Cobra'
 mats=colours(M,r)
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 root=M.node('Sea',None,M.base,translation=[0.,2.912,0.])
 maw.gesture(M,root,[(3.,7.,-2.),(6.,13.,-4.),(4.,12.,-6.),(6.,5.,-4.),
                      (6.,-6.,-2.),(1.,-11.,1.),(-2.,-9.,4.),(1.,1.,1.),(3.,7.,-2.)]
             if cobra else [(6.,9.,3.),(9.,12.,5.),(7.,6.,9.),(3.,-8.,7.),
                            (1.,-13.,1.),(6.,-8.,-5.),(9.,1.,-6.),(8.,7.,-1.),(6.,9.,3.)])
 g=Metalwork(M)
 undertow.neck(g,mats,cobra)
 if cobra:fan(M,g,mats)
 else:
  g.oval(skin,[0.,-.064,-.761],[1.939,1.975,1.314],53,31)
  mane(M,mats,root)
 g.oval(blood,[0.,.037,.239],[1.249,1.097,.458],47,26)
 g.oval(ink,[0.,.062,.553],[.966,.791,.326],46,26)
 for j in range(9):
  a=np.linspace(.0,pi*2,61)
  span=1.08-j*.071
  g.wire(blood if j<3 else ink,np.column_stack([span*np.cos(a),.81*span*np.sin(a)+.106,.626+.036*j+.047*np.sin(4*a+.23*j)]),.059,9)
 for s in [-1,1]:
  for j in range(7):
   y=(j-3)*.311
   spline(g,skin if j%2 or not cobra else ridge,[[s*1.862,y*1.263,-.758],[s*1.536,y*.973,.313],[s*1.243,y*.85,.81]],[.007,.171,.041],27,11)
   if not cobra:
    tooth(g,onyx,np.array([s*1.33,y*.877,.36]),np.array([s*2.063,y*1.473,-.863]),[s*.169,.11,0],.145)
 g.finish(root,'Spectacled hood' if cobra else 'Shadow ruff')
 for k in [1,-1]:
  joint=M.node('Gaze' if k==1 else 'Jaw',None,root)
  maw.hinge(M,joint,cobra,k>0)
  g=Metalwork(M)
  if k>0:
   shape=[[0,.465,-.76,.493,.728],[0,.477,-.148,1.329,.839],[0,.471,.522,1.541,.924],[0,.429,1.104,1.459,.851],[0,.402,1.568,1.17,.59],[0,.251,2.08,.942,.442],[0,.207,2.494,.523,.247],[0,.172,2.661,.074,.093]]
   if not cobra:
    shape=[[x,y+(z>1.2)*.169,z if z<.8 else .8+(z-.8)*.794,a*1.117,b*(1.061 if z<1.1 else 1.153)] for x,y,z,a,b in shape]
   p,v=section(shape,95,96)
   p[:,:,1]+=np.maximum(.163-p[:,:,1],0.)*.968
   p[:,:,1]+=.021*np.sin(p[:,:,0]*7.61+p[:,:,2]*4.17)
   g.grid(skin,p,surface(p,v))
   for s in [-1,1]:
    pos=np.array([s*(1.002 if cobra else .953),.784 if cobra else 1.029,1.552 if cobra else 1.483])
    eye(g,mats,pos,.347 if cobra else .381,cobra)
    for j in range(3):
     spline(g,ridge if j==1 else skin,[pos+v for v in [[-.448*s,.027+.069*j,.077],[s*-.21,.082+j*.076,.229],[.106*s,.314+j*.078,.184],[.469*s,.371+j*.048,-.202],[.664*s,.572+j*.069,-.769]]],[.026,.137-.026*j,.162-.025*j,.153,.021],32,15)
    for j in range(6):
     source=pos+[s*.031,.017-j*.097,-.272]
     spline(g,skin if j%2 else ridge,[source,source+[s*.397,.047,-.132],source+[.589*s,.021-j*.063,-.436],source+[.587*s,.239-j*.057,-.851]],[.046,.122,.117,.003],24,12)
    if cobra:
     for j in range(3):
      at=pos+[.18*s-.091*s*j,.353+j*.08,-.44-.198*j]
      tooth(g,onyx,at,at+[(.538-.137*j)*s,.688+j*.091,-.722],[s*.133,.09,.122],.202-j*.029)
    else:
     at=pos+[s*.259,.244,-.598]
     spline(g,onyx,[at,at+[.419*s,.328,-.119],at+[.717*s,.968,-.534],at+[.596*s,1.48,-.908],at+[.392*s,1.931,-.833]],[.394,.357,.234,.114,.001],53,19)
     for j in range(8):
      t=j/8.
      a=np.linspace(.0,pi*2,38)
      rad=.344-.111*t
      center=at+[s*(.217+.401*t),.326+.562*t,-.114-.415*t]
      g.wire(bronze if j in [0,6,7] else onyx,center+np.column_stack([rad*np.cos(a),-.44*s*rad*np.cos(a)+.37*rad*np.sin(a),rad*np.sin(a)]),.046 if j==0 else .027,8)
    if cobra:
     na=np.array([s*.47,.41,2.317])
     g.oval(ridge,na,[.294,.155,.181],23,16)
     g.oval(ink,na+[.038*s,.048,.122],[.161,.09,.084],27,16)
     spline(g,skin,[na+[-s*.171,.035,.112],na+[0,.136,.151],na+[s*.207,.085,.082],na+[s*.254,.027,-.039]],[.028,.033,.037,.017],19)
    for j in range(4):
     tooth(g,onyx if not cobra else ridge,pos+[s*.33,.109-j*.154,-.448],pos+[s*.941,.033-j*.188,-1.332],[.087*s,.106,.137],.169-j*.009)
   if cobra:
    signet(g,(bronze,gold,spark,amber,skin,blood),[0.,1.203,1.361],.323,13)
    for s in [-1,1]:
     spline(g,bronze,[[0.,1.188,1.373],[.503*s,1.26,1.101],[1.014*s,1.237,1.078],[1.318*s,1.118,.84]],.047,26,12)
   else:
    undertow.snarl(g,mats)
    for j in range(6):
     pt=[0.,1.096+j*.047,1.378-j*.132]
     tooth(g,onyx,np.array(pt),np.array(pt)+[0.,.386+j*.039,-.114],[.0,.0,.061],.134)
  else:
   w=1.18 if cobra else 1.354
   end=2.614 if cobra else 2.161
   p,v=section([[0,-.241,-.371,.259,.341],[0,-.283,.024,w*.87,.394],[0,-.251,.83,w,.391],[0,-.197,1.372,w,.396],[0,-.179,end-.442,w*.773,.33],[0,-.154,end-.129,w*.478,.253],[0,-.147,end,.046,.087]],69,63)
   p[:,:,1]=np.minimum(p[:,:,1],-.179 if cobra else -.202)
   g.grid(skin,p,surface(p,v))
  maw.jaws(g,mats,k,cobra)
  if k>0:
   for s in [-1,1]:
    for j in range(3 if cobra else 0):
     t=j*.083
     spline(g,skin if j%2 else ridge,[[s*.071,.643+t,2.176],[s*.197,.86+t,1.89],[s*(.497+.37*t),.961+t,1.612],[s*.688,1.091+t,1.392]],[.031,.054,.058,.011])
    if not cobra:
     for j in range(3):
      at=np.array([s*(.996+.266*j),.114+.052*j,1.693-.263*j])
      tooth(g,onyx,at,at+[s*.733,-.332,-.481],[s*.137,.021,.093],.127)
  elif not cobra:
   for j in range(-4,5):
    at=np.array([.179*j,-.351,1.782-.027*j*j])
    tooth(g,onyx,at,at+[.041*j,-.402-.19*cos(.831*j),-.232],[0,-.017,.069],.156)
  g.finish(joint,'Frown' if k==1 else 'Throat')
 maw.web(M,root,mats,cobra)
 return M
