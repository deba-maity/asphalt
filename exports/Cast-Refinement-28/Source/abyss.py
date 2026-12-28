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
  v=np.column_stack([.837*t*cos(a),.76*t*sin(a),.048+.671*np.sqrt(1.-t*t)]) if lizard else np.column_stack([.957*t*cos(a),.876*t*sin(a),.168+.579*np.sqrt(1.-t*t)])
  g.wire([gold,amber,gold,bronze,ink][i%5],at+v*r,(.009+.005*sin(i*3.))*r,6)
 for s in [-1,1]:
  a=np.linspace(.0,pi,41)
  pos=at+r*np.column_stack([1.019*np.cos(a),s*np.sin(a)*(.641 if s>0 else .739),.194+.326*np.sin(a)])
  if not lizard:
   pos[:,1]+=r*(.143*np.sin(a)-.389*np.sin(a)**5.1) if s>0 else .149*r*np.sin(a)
   pos[:,2]+=r*(.116+.132*np.sin(a)**3.62)
  g.wire(ink,pos,r*(.053+.085*np.sin(a)),9)
  g.wire(skin,pos+r*np.array([.0,s*.099,.021]),r*(.089+.097*np.sin(a)),12)
def mouth(g,mats,k,cobra):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 # Palatal folds recede toward the throat. Height is relative to the hinge.
 w=1.18 if cobra else 1.354
 length=2.61 if cobra else 2.161
 front=lambda t:np.array([w*sin(t),k*(.018+.038*sin(t)**2),.932+(length-.932)*cos(t)])
 g.oval(blood,[0.,k*.061,1.201],[w*.931,.159,length*.473],58,32)
 for i in range(14):
  y=i/14.
  z=.38+(length-.641)*y
  span=w*(.861-.357*y**4)
  spline(g,gum if k>0 else blood,[[-span,.095*k,z],[0,-.091*k,z+.24],[span,.095*k,z]],[.019,.051,.032],27,9)
 ts=np.linspace(-1.985,1.985,107)
 arc=np.array([front(t)for t in ts])
 g.wire(blood,arc+[0,.079*k,-.03],.163,17)
 g.wire(gum,arc+[0,.021*k,-.027],.093,14)
 g.wire(skin,arc+[0,.149*k,.027],.146,19)
 for side in [-1,1]:
  rng=np.random.default_rng(119+side)
  for i in range(13):
   t=(i+.503)*.134
   at=front(t*side)+[0,-k*.016,-.047]
   tusk=i==(2 if cobra else 3) and k==1
   major=i in [1,4,7] and not cobra
   h=(.919 if cobra else .693) if tusk else rng.uniform(.236,.412) if major else rng.uniform(.121,.271)
   if k<0:h*=.743
   wide=.128 if tusk else (.079 if major else .057)*rng.uniform(.78,1.29)
   g.oval(gum,at+[0,k*.025,0],np.array([1.27,1.023,1.31])*wide,13,9)
   tooth(g,ivory,at,at+[-.339*side*wide,-k*h,-h*.421],[.024*side,.0,.191*h],wide,tusk)
  for i in range(22):
   t=(i+.164)*.088
   at=front(t*side)
   aim=np.array([side*sin(t),0.,cos(t)])
   center=at+aim*.113+[0,k*.209,0]
   g.oval(ridge if cobra and i%3 else skin,center,[.113,.098-.019*sin(t),.057 if cobra else .032],17,10)
   if cobra and k>0 and i in [1,3,6,7]:g.oval(ink,center+aim*.067,.027,11,8)
 if k<0:
  pipe(g,gum,[[0,.079,.01,.2,.094],[0,.131,.341,.676,.171],[0,.217,.759,.822,.22],[0,.228,1.184,.651,.249],[0,.189,1.623,.471,.18],[0,.139,1.934,.211,.136],[0,.16,2.,.003,.004]],43,41)
  for s in [-1,1]:
   spline(g,blood,[[0,.443,.721],[0,.482,1.196],[.06*s,.37,1.621],[.01,.29,1.9]],[.01,.015,.01,.001])
   if cobra:spline(g,gum,[[0,.287,1.859],[0,.293,2.351],[.126*s,.332,2.81],[.294*s,.291,3.135]],[.064,.057,.033,.0009],30,12)

def fan(M,g,mats):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 pipe(g,skin,[[.1,-5.99,-1.18,1.17,1.44],[-.68,-3.72,-.649,1.046,1.018],[-.43,-2.176,-.073,1.119,1.179],[.035,-.841,-.639,1.318,1.129],[0.,.361,-.536,1.243,.976],[0,.617,-.272,1.22,.826]],86,57)
 for side in [-1,1]:
  u=np.linspace(.0,1.,110)[:,None]
  v=np.linspace(.0,1.,50)
  w=.592+2.468*np.sin(pi*(u**1.16))**.682
  shape=np.stack([side*w*v,-3.183+u*5.486+.287*v*v*np.sin(u*4.872),-1.211+(.118+.718*np.sin(u*pi))*v**1.71+.035*np.sin(u*91.+1.2*v)*v],axis=-1)
  back=shape[:,-2:0:-1].copy()
  back[:,:,2]-=.129
  body=np.concatenate([shape,back],1)
  g.grid(skin,body,surface(body,body-body.mean(1)[:,None,:]))
  for j in range(5,109,3):
   base=shape[j,:,:].copy()
   base[:,2]+=.027
   g.wire(ridge if j%4 else pale,base,np.linspace(.017,.052,len(base)),7)
  for j,mat in zip([48,45,41],[bronze,ink,gold]):
   g.wire(mat,shape[:,j,:]+[0,0,.11],.054 if j==48 else .038,9)
  for i in range(53,107,5):
   corner=shape[i,-1]
   tooth(g,ivory,corner,corner+[side*(.104+.203*sin(i*.13)),.524,-.384],[side*.156,.029,.08],.103)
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
 cobra=r['gear']=='Cobra'
 mats=colours(M,r)
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 root=M.node('Sea',None,M.base,translation=[0.,2.912,0.])
 swing(M,root,[3.5,9.,3.],.611,[2.,4.,-1.8 if cobra else 3.6])
 g=Metalwork(M)
 if cobra:fan(M,g,mats)
 else:
  g.oval(skin,[0.,-.064,-.761],[1.939,1.975,1.314],53,31)
  pipe(g,skin,[[.0,-5.717,-.021,2.21,2.122],[-.631,-3.015,-.917,1.293,1.114],[.034,-2.14,-.683,1.104,1.108],[0.,-1.394,-.991,1.248,1.073],[0.,-.208,-.824,1.714,1.369]],69,58)
  for side in [-1,1]:
   for j in range(6):
    t=(j+.31)/6
    at=np.array([side*(1.11+.363*t),-.91-1.671*t,-.61])
    tooth(g,onyx,at,at+[side*(1.481-.32*t),.258+.473*sin(4*t),-.751],[side*.046,.391,-.02],.34)
  mane(M,mats,root)
 g.oval(blood,[0.,.037,.239],[1.249,1.097,.458],47,26)
 g.oval(ink,[0.,.062,.553],[.966,.791,.326],46,26)
 for j in range(9):
  a=np.linspace(.0,pi*2,61)
  span=1.08-j*.071
  g.wire(blood if j<3 else ink,np.column_stack([span*np.cos(a),.81*span*np.sin(a)+.106,.626+.036*j+.047*np.sin(4*a+.23*j)]),.059,9)
 for s in [-1,1]:
  for j in range(9):
   y=(j-4)*.239
   spline(g,skin if j%2 or not cobra else ridge,[[s*1.862,y*1.263,-.758],[s*1.536,y*.973,.313],[s*1.243,y*.85,1.059]],[.007,.147,.026],27,11)
   if not cobra:
    tooth(g,onyx,np.array([s*1.33,y*.877,.36]),np.array([s*2.063,y*1.473,-.863]),[s*.169,.11,0],.145)
 g.finish(root,'Spectacled hood' if cobra else 'Shadow ruff')
 for k in [1,-1]:
  joint=M.node('Gaze' if k==1 else 'Jaw',None,root)
  swing(M,joint,[-k*(4.217 if k>0 else 7.316),0.,0.],.284,[-10.7 if k==1 else (23.41 if cobra else 21.211),0.,0.],2)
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
    pos=np.array([s*(1.076 if cobra else 1.044),.778 if cobra else .984,1.552 if cobra else 1.483])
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
    na=np.array([s*(.47 if cobra else .268),.41 if cobra else .593,2.317 if cobra else 2.176])
    g.oval(ridge if cobra else onyx,na,[.294,.155,.181],23,16)
    g.oval(ink,na+[.038*s,.048,.122],[.161,.09,.084],27,16)
    spline(g,skin if cobra else ridge,[na+[-s*.171,.035,.112],na+[0,.136,.151],na+[s*.207,.085,.082],na+[s*.254,.027,-.039]],[.028,.033,.037,.017],19)
    for j in range(4):
     tooth(g,onyx if not cobra else ridge,pos+[s*.33,.109-j*.154,-.448],pos+[s*.941,.033-j*.188,-1.332],[.087*s,.106,.137],.169-j*.009)
   if cobra:
    signet(g,(bronze,gold,spark,amber,skin,blood),[0.,1.203,1.361],.323,13)
    for s in [-1,1]:
     spline(g,bronze,[[0.,1.188,1.373],[.503*s,1.26,1.101],[1.014*s,1.237,1.078],[1.318*s,1.118,.84]],.047,26,12)
   else:
    g.oval(onyx,[0,.595,2.178],[.472,.264,.162],27,14)
    for j in range(6):
     pt=[0.,1.096+j*.047,1.378-j*.132]
     tooth(g,onyx,np.array(pt),np.array(pt)+[0.,.386+j*.039,-.114],[.0,.0,.061],.134)
  else:
   w=1.18 if cobra else 1.354
   end=2.614 if cobra else 2.161
   p,v=section([[0,-.241,-.371,.259,.341],[0,-.283,.024,w*.87,.394],[0,-.251,.83,w,.391],[0,-.197,1.372,w,.396],[0,-.179,end-.442,w*.773,.33],[0,-.154,end-.129,w*.478,.253],[0,-.147,end,.046,.087]],69,63)
   p[:,:,1]-=np.maximum(p[:,:,1]+.098,0.)*.73
   g.grid(skin,p,surface(p,v))
  mouth(g,mats,k,cobra)
  if k>0:
   for s in [-1,1]:
    for j in range(3):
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
 return M
