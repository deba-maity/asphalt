"""Hanuman's swept mane, the edge of the muzzle and the saffron shoulder cloth."""
from action import *
from armour import arc
from coif import Curl
from couture import open_sheet
from jewels import colours,signet
from locks import sample
def locks(M,F,Q,spec=None):
 r=spec or dict(grey=.11,var=624)
 hair=Curl(M,r);rng=hair.seed
 dark,light,mid,brown=hair.mats
 for i,k in enumerate(hair.mats):
  M.j['materials'][k]['pbrMetallicRoughness']['baseColorFactor']=[*tint(['211511','381c16','442318','5c3625'][i]),1.]
 g=Metalwork(M)
 g.oval(dark,[0,.108,-.04],[.094,.108,.115],38,27)
 g.oval(dark,[0,.048,-.085],[.081,.117,.087],40,24)
 g.oval(dark,[0,.18,-.083],[.074,.066,.075],31,21)
 g.finish(F,'Black hair')
 for i in range(-22,23):
  u=i/22;v=abs(u)
  h=140.-24.*v+2.3*sin(4.1*i)
  z=115.-84.*u*u
  hair.lock([[u*84,h,z-11],[u*93,h+24,z],[u*99,199.-57*v*v,69.-63*v],[u*86,235.-57*v+4*cos(i*5.12),-11.],
     [u*66,254.-52*v+3*sin(i*3.6),-88],[u*47,219-31*v,-143],[u*27,173,-124]],[5,8,11,11,10,9,.04],3,38,(i%5)//2)
 x,y,z=(Q*1000).T
 def depth(X,Y,at=0):
  dx=(x-X)**2+(y-Y)**2
  w=dx<6.9**2
  return max(at,np.max(z[w]-.514*np.sqrt(dx[w]),initial=0))
 for s in [-1.,1.]:
  def path(*a):return [[s*x0,y0,z0]for x0,y0,z0 in a]
  for j in range(28):
   k=j/27.;h=-89-65*cos(4.7*k)-rng.uniform(39,116)
   d=24.+66*k
   curve=rng.uniform(-21,13)
   hair.lock(path((d-29.,179,-28-44*k),(d,118.,-146.+136*k),(d+16.,61.,-154+130*k),
      (d+27.+curve,6,-149+91*k),(d+19.,h*.347,-168.+79*k+curve),(d+44.,h*.611,-198.+65*k),
      (d+37.,h*.844,-201+52*k),(d+21.+curve,h,-192+17*k)),
     [7,13,16,15,11,10,6,.22],4,41,(j%5)//2)
  for i in range(11):
   k=i/10.
   hair.lock(path((71,134,60.-32*k),(79+6*k,122,61.-38*k),(89+6*k,99.-5*k,45-36*k),
    (94+6*k,77.-15*k,28.-41*k),(99+5*k,49.-16*k,19.-46*k)),[4,6,7,5,.067],3,24,1)
  for j in range(65):
   u=j/64.
   xx=s*(83.-51.*u**1.63+rng.uniform(-3,3))
   yy=105.-115.*u**.861+rng.uniform(-2.,1.6)
   ll=29-14*u+4.4*cos(j*.986)+rng.uniform(-8,6)
   width=4.07-1.934*u
   zz=depth(xx,yy,29.)
   path1=[]
   for t in np.linspace(0,1.,10):
    xx1=xx+s*(sin(pi*t)*3.+t*(11.-7*u)+sin(t*6.+j)*1.75*t)
    yy1=yy-t*ll
    z0=depth(xx1,yy1,zz-18.*t)
    zz1=zz*(1.-t)+min(zz+6.,z0)*t
    path1.append([xx1,yy1,zz1+(2.7+u)*sin(t*pi)-5.*t**3-4.13*(1.-t)**3])
   hair.lock(path1,[width*.06,width*.861,width*.642,width*.281,.012],3,21,1+j%2)
  for i in range(245):
   u=rng.uniform(0.,1.)
   xx=s*(77.-38.*u**1.79+rng.uniform(-5,4))
   yy=91.-102.*u**.799+rng.uniform(-5.,6.)
   zz=depth(xx,yy,29.)
   length=rng.uniform(11.,32.)-6.*u
   hair.lock([[xx,yy,zz-2.37],[xx+4*s,yy-6.,zz+1.4],[xx+6*s,yy-length*.712,zz+.8],[xx+9*s,yy-length,zz-2.]],
      [rng.uniform(.093,.361),.51,.37,.016],0,13,i%4,5)
 from resolve import down
 down(hair,Q)
 hair.finish(F)
def vestments(M,r,Q):
 # The trailing shoulder cloth is doubled, with woven bands visible on both sides.
 old,gold,light,stone,strap,thread=mats=colours(M,'af1523','d5461a')
 silk=M.material('Maruti brocade',tint('a61b0d'),.044,.45,fit/'silk-star.webp')
 edge=M.material('Cloud lining',tint('731813'),.064,.553)
 g=Metalwork(M)
 # A short border crossing the upper arm, and two longer folds behind the body.
 for side in [-1,1]:
  if side>0:continue
  spine=np.array([[-.177,-.262,.133],[-.202,-.186,.147],[-.185,-.063,.182],[-.18,.042,.208],[-.166,.126,.169],[-.152,.191,.108],[-.156,.229,.044],[-.168,.228,-.042],[-.171,.172,-.099],
   [-.179,.124,-.122],[-.27,.016,-.197],[-.335,-.095,-.243],[-.36,-.271,-.312],
   [-.382,-.352,-.411],[-.466,-.492,-.49],[-.47,-.611,-.514],[-.361,-.758,-.524]],float)
  U=np.linspace(0.,1,74)
  track=sample(spine,U)
  n=norm(np.gradient(track,axis=0))
  dia=norm(np.cross(n,[1.,0.,.0]))
  width=norm(np.cross(dia,n))
  def fabric(i,x):
   y=U[i]
   wd=.028+.039*sin(pi*y)**.56+.064*y*y
   pleat=.007*sin(9.3*x+y*3.)+.003*cos(16*x+6*y)+.006*y*sin(7.2*x-1.31*y)
   return track[i]+wd*x*width[i]+dia[i]*pleat+[.0,.039*sin(3*x)*y**5,.0]
  surface=np.array([[fabric(i,x) for x in np.linspace(-1,1,36)]for i in range(len(U))])
  open_sheet(g,silk,surface)
  for x in [-.991,-.937,-.816,.816,.937,.991]:
   g.wire(old if abs(x)>.961 else gold,[fabric(i,x)for i in range(74)],.0028 if abs(x)>.961 else .0016,7)
  for i in (65,68,71,73):
   g.wire(gold if i%2 else old,[fabric(i,x)for x in np.linspace(-1,1,39)],.003)
  for t in np.linspace(-1,1,32):
   p=fabric(73,t)
   arc(g,edge if t<0 else old,[p,p+[.016,-.024,.006],p+[.024,-.058,.009]],[.002,.003,.001],6,10)
  signet(g,mats,fabric(17,0)+[0,0,.009],.038,10)
 anchor=g.finish(M.attach('spine_03'),'Windward stole')
 for pr in M.j['meshes'][M.j['nodes'][anchor]['mesh']]['primitives']:
  if pr['material']==silk:
   pr['attributes']['TEXCOORD_0']=M.put(np.array([[v,u]for u in U for v in np.linspace(0,1,36)]))
 # Chain around both ankles.
 for side,s in [('l',1.),('r',-1.)]:
  g=Metalwork(M)
  for j in range(4):
   def ring(t):return [(.049-j*.0021)*sin(t)+s*.006,-.313-j*.013,-.045+.056*cos(t)]
   g.wire(gold if j%2 else old,[ring(t) for t in np.linspace(0,2*pi,39)],.0054 if j%2 else .0075)
   if j==3:
    for i,t in enumerate(np.linspace(-1.64,1.64,13)):
     g.oval(light,np.array(ring(t))+[0,-.007,0],[.0042,.006,.0042])
   if j==1:
    for t in np.linspace(.0,pi*2,23,endpoint=False):
     pos=np.array(ring(t))
     n=np.array([sin(t),.0,cos(t)])
     g.oval(old,pos+n*.004,.0068,10,6)
     g.oval(stone,pos+n*.008,.0047,9,6)
  g.finish(M.attach('calf_'+side),'Sun anklets')
def poise(rig,t):
 a=t*pi/2.6
 lift=.5-.5*cos(a)
 stance(rig,'Ravana',t)
 rig.worldturn('spine_03',euler(-2.71+1.4*sin(a),10.7-16.3*lift,-2.3))
 rig.worldturn('Head',euler(1.16-4.3*lift,-13.2+20.6*lift,1.28*cos(a)))
 target=np.array([-.427+.028*lift,1.046+.118*lift,.227+.106*lift])
 gripq=mul(euler(6.7+6.*lift,-21.+16.8*lift,14.-6.3*lift),R_GRIP)
 rig.arm('r',target-rotate(gripq,[-.0893,-.0386,-.00625]),[-.581,1.016,-.036])
 rig.orient('hand_r',mul(gripq,rig.rest['hand_r'][1]))
 grip(rig,'r',.933)
 p=np.array([.385-.209*lift,1.013+.277*lift,.223+.117*lift])
 # Anchor the last part of the reach in the moving sternum frame.
 weight=ease((lift-.462)/.431)
 origin,rot=rig.global_pose('spine_03')
 offset=mul(rot,inverse(rig.rest['spine_03'][1]))
 wrist=np.array([.193,1.312,.247+.0087*ease((lift-.863)/.103)])
 seat=origin+rotate(offset,wrist-rig.rest['spine_03'][0])
 p=p*(1.-weight)+seat*weight
 # A curved path clears both bead strings between the keyed poses.
 arc=.119*np.exp(-((lift-.636)/.184)**2)*(1.-ease((lift-.77)/.131))
 p+=rotate(offset,[.0,.006,1.])*arc
 rig.arm('l',p,[.572,1.019,-.016])
 angle=blend(euler(14.,31.,-63.),mul(euler(.0,-9.,143.),euler(95.,0.,0.)),lift)
 flat=mul(offset,mul(euler(0.,1.,151.8),euler(93.1,.0,.0)))
 angle=blend(angle,flat,ease((lift-.328)/.512))
 q=mul(angle,rig.rest['hand_l'][1])
 rig.orient('hand_l',q)
 grip(rig,'l',(1.172-1.093*lift)*(1.-.84*weight))
 # Relax the thumb out of the armpit and fan the fingertips across the heart.
 for key,d in zip(['index','middle','ring','pinky'],[-.61,-.2,.5,1.]):
  rig.turn(key+'_01_l',euler(lift*d*1.157,-lift*d*3.78,0.))
 rig.turn('thumb_01_l',euler(9.8*lift,13.2*lift,5.2*lift))
 rig.turn('thumb_02_l',euler(-3.3*lift,6.1*lift,-.413*lift))
 center=rig.global_pose('hand_l')[0]
 for k,goal in enumerate([[.051,-.021,.051],[.079,-.026,.07],[.105,-.031,.079]]):
  rig.align('thumb_0'+str(k+1)+'_l','thumb_0'+str(k+2)+('_leaf' if k==2 else '')+'_l',center+rotate(angle,goal),weight)
