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
 foundation=M.material('Mane underlayer',tint('180e0c'),.012,.852)
 g.oval(foundation,[0,.108,-.04],[.089,.108,.111],38,27)
 g.oval(foundation,[0,.073,-.061],[.079,.094,.095],40,24)
 g.oval(foundation,[0,.18,-.083],[.074,.066,.075],31,21)
 g.finish(F,'Black hair')
 def sweep(keys,width,n,steps,shade):
  # The neck turns much further than the collar. Comb the underside over
  # both arcs of the beads and free the ends below the shoulder blades.
  keys=np.array(keys,float)
  x,y,z=keys.T
  weight=ease((107.-y)/133.)
  fall=ease((46.-y)/132.)
  curl=ease((-121.-y)/91.)
  x*=1.-(.246+.162*(1.-curl)*ease((-x-18.)/64.))*weight
  inner=-116.-136.*fall+29.*curl
  inner-=ease((-x+9.)/61.)*(21.-9.*curl)
  inner+=23.*(x/113.)**2
  z+=weight*(inner+.232*(z+154.)-z)
  hair.lock(keys,width,n,steps,shade)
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
   sweep(path((d-29.,179,-28-44*k),(d,118.,-146.+136*k),(d+16.,61.,-154+130*k),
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
   ll=29-18*u+3.7*cos(j*.986)+rng.uniform(-6,6)
   width=4.07-2.87*u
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
 for side in (-1.,1.):
  for j in range(11):
   v=j/10.
   arc=np.array([[70.+6*v,136.,73.-9.*v],
                 [74.+7.*v,121.,66.-7.*v],
                 [77.+10.*v,104.,61.-6.*v],
                 [82.+9.*v,91.-7.*v,54.-9.*v],
                 [85.+12.*v,71.-9.*v,47.-11.*v]])
   hair.lock(arc*[side,1.,1.],[1.7,2.9,3.1,2.4,.044],2,22,(j%5)//2)
  for j in range(20):
   v=j/19.
   wind=2.*sin(1.48*j)
   pts=np.array([[78.+8.*v,147.,63.-42.*v],
                 [84.+7.*v,133.,62.-47.*v],
                 [89.+10.*v,113.-12.*v,55.-49.*v+wind],
                 [94.+9.*v,91.-13.*v,42.-51.*v+wind],
                 [98.+9.*v,65.-16.*v,31.-53.*v+wind],
                 [99.+11.*v,46.-11.*v,22.-52.*v]])
   hair.lock(pts*[side,1.,1.],[1.9,3.7,4.1,4.3,2.9,.039],2,24,(j%5)//2)
 # Join the raised crown sweep to the lower mane across the occiput.
 for i in range(-16,17):
  u=i/16.
  wide=abs(u)
  shift=rng.uniform(-12.,12.)
  drop=rng.uniform(39.,119.)
  sweep([[u*52,237.-33.*wide,-75.],[u*63,243.-41.*wide,-111.+wide*29.],
             [u*79,208.-56.*wide,-150.+wide**2*54.],
             [u*98,155.-39.*wide,-174.+wide**2*90.],
             [u*103,79.-9.*wide,-179.+wide**2*107.],
             [u*117+shift,16.,-188.+wide**2*98.],
             [u*122+shift*1.2,-drop,-194.+wide**2*65.]],
            [2.1,8.8,10.3,12.2,11.4,8.9,.051],3,34,(i%6)//3)
 # Looser locks follow the crest towards the nape, with a varying part.
 for s in (-1.,1.):
  for i in range(22):
   v=(i+rng.uniform(-.4,.4))/22.
   lift=12.*sin(i*.736)
   curl_z=-51.+36.*v
   line=np.array([[35.+29.*v,197.-33.*v,9.],
                  [75.+8.*v,181.-35.*v,curl_z+43.],
                  [89.+7.*v,156.-42.*v,curl_z],
                  [87.+12.*v,135.-61.*v,curl_z-52.+lift],
                  [74.+24.*v,84.-64.*v,curl_z-92.],
                  [59.+27.*v,14.-67.*v,curl_z-114.],
                  [63.+28.*v,-93.-57.*v,curl_z-122.]])
   sweep(line*[s,1.,1.],[1.4,3.8,5.8,5.5,4.1,2.3,.09],2,27,(i%5)//2)
  # Cover the temple above the rear band. Broader locks here turn into
  # the existing crest without a vertical break in the hair flow.
  for j in range(15):
   v=j/14.
   sweep(np.array([[67.+19.*v,167.-21.*v,38.-21.*v],
                   [70.+21.*v,189.-47.*v,13.-22.*v],
                   [74.+22.*v,202.-63.*v,-28.-27.*v],
                   [74.+24.*v,202.-81.*v,-71.-26.*v],
                   [69.+31.*v,166.-92.*v,-116.-8.*v],
                   [66.+39.*v,97.-67.*v,-151.+21.*v],
                   [50.+37.*v,27.-68.*v,-178.+42.*v],
                   [37.+35.*v,-72.-45.*v,-174.+37.*v]])*[s,1.,1.],
         [1.,5.1,7.3,8.2,8.7,6.6,4.,.095],3,29,(j%5)//2)
 for j in range(36):
  v=rng.uniform(-1.,1.)
  s=np.sign(v)
  a=abs(v)
  width=rng.uniform(1.2,3.6)
  sweep([[v*77.,218.-31.*a,-14.],
         [v*73.,251.-52.*a,-54.],
         [v*78.,250.-48.*a,-104.],
         [v*92.,209.-58.*a,-157.+62.*v*v],
         [v*88.+s*7.,153.-57.*a,-177.+64.*v*v],
         [v*116.,73.-48.*a,-213.+67.*v*v],
         [v*121.,-11.,-235.+58.*v*v],
         [v*113.+s*9.,-97.,-218.+52.*v*v],
         [v*104.+s*15.,rng.uniform(-211.,-119.),-251.+46.*v*v]],
        [.97,width,width*1.24,width*1.61,width*1.53,width*1.33,width,.67,.055],1,39,(j%7)//2)
 # Shorter combed tresses on both sides of the earring studs.
 for d in (-1.,1.):
  for j in range(9):
   v=j*.125
   hair.lock(np.array([[76.,164.,31.-53.*v],[88.+v*5.,126.,27.-51.*v],
                       [96.+v*6.,98.,21.-37.*v],[98.+v*7.,81.,11.-37.*v],
                       [93.+v*8.,56.,8.-34.*v],[90.+v*9.,45.,-23.-33.*v]])*[d,1.,1.],
             [1.6,4.,5.5,4.8,3.1,.067],2,25,j%3)
 # Taper the cheek ruff into finer strands under the jaw.
 for side in (-1.,1.):
  for j in range(123):
   u=rng.uniform(.0,1.)
   ax=side*(25.+29.*u+rng.normal(.0,2.))
   ay=-14.+24.*u+rng.normal(.0,4.1)
   az=depth(ax,ay)
   if az<38.:continue
   curl=side*rng.uniform(2.,5.)
   length=rng.uniform(3.,9.)*(.51+1.15*u)
   hair.lock([[ax,ay,az-3.2],[ax+.21*curl,ay-.28*length,az+.53],
              [ax+.71*curl,ay-.72*length,az+1.32],[ax+curl,ay-length,az-.93]],
             [.12,.24,.17,.009],0,9,j%4,4)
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
   pt=track[i]+wd*x*width[i]+dia[i]*pleat+[.0,.039*sin(3*x)*y**5,.0]
   # Roll the outside edge down the slope of the shoulder. The lining
   # passes under the necklace and opens again in the trailing folds.
   crown=np.exp(-((i-29.)/9.5)**4)
   back=ease((i-29.)/8.)
   outside=.5-.5*x
   pt[0]+=.017*outside*crown
   pt[1]-=crown*(.046*outside+.003*sin(outside*pi)-.026*back*(1.-outside))
   pt[1]+=.0045*crown
   pt[2]-=.019*crown*back*(1.-outside)
   # Gather the inner selvedge to keep the two seed necklaces in the open.
   inner=(1.-outside)**1.28
   gather=ease((i-12.)/12.)*(1.-ease((i-32.)/10.))
   pt[0]-=.056*inner*gather
   pt[1]-=.039*inner*ease((i-18.)/9.)*(1.-ease((i-30.)/13.))
   pt[2]-=.012*inner*gather*(1.-ease((i-25.)/5.))
   # Clear the raised shoulder when the mace swings back, keeping the
   # lower pleats on top of the cloth at the deepest point of the gather.
   pt[1]+=.0105*np.exp(-((i-31.)/4.7)**4)
   pt[2]-=.024*np.exp(-((i-39.)/4.)**2)*ease((x+.681)/1.043)
   pt[2]-=.005*np.exp(-((i-38.)/2.6)**2-((x+.62)/.31)**2)
   # Run the rear selvedge past the outer mala before opening the train.
   turn=ease((i-31.)/7.)*(1.-ease((i-40.)/5.))
   pt[0]-=.057*turn*inner
   pt[2]-=.0083*turn
   fold=np.exp(-((i-40.)/3.3)**2)*outside
   pt[1]-=.028*fold
   pt[2]-=.019*fold
   pt[2]+=(.0161+.0093*ease(i/4.))*inner*(1.-ease((i-6.)/6.))
   return pt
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
 return mats


def anklets(M,skin,trims):
 from vanara_feet import anklet
 old,gold,light,stone,strap,thread=trims
 for side in ('l','r'):
  station=anklet(M,skin,side)
  g=Metalwork(M)
  for j in range(4):
   def ring(t):return station(j,t)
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
 from pavana import settle_girdle,open_palm,elbow_folds
 from kushti import hilt
 a=t*pi/2.6
 lift=.5-.5*cos(a)
 stance(rig,'Ravana',t)
 rig.worldturn('spine_03',euler(-2.71+1.4*sin(a),10.7-16.3*lift,-2.3))
 rig.worldturn('Head',euler(1.16-4.3*lift,-13.2+20.6*lift,1.28*cos(a)))
 settle_girdle(rig,.038)
 target=np.array([-.409+.016*lift,1.109+.062*lift,.247+.091*lift])
 gripq=mul(euler(21.4-5.2*lift,-18.+8.8*lift,13.-5.3*lift),R_GRIP)
 rig.arm('r',target-rotate(gripq,hilt(rig.M)),[-.511,1.016,-.084])
 rig.orient('hand_r',mul(gripq,rig.rest['hand_r'][1]))
 grip(rig,'r',.933)
 p=np.array([.342-.171*lift,.995+.286*lift,.178+.136*lift])
 # Anchor the last part of the reach in the moving sternum frame.
 weight=ease((lift-.462)/.431)
 origin,rot=rig.global_pose('spine_03')
 offset=mul(rot,inverse(rig.rest['spine_03'][1]))
 wrist=np.array([.193,1.317,.2292])
 seat=origin+rotate(offset,wrist-rig.rest['spine_03'][0])
 p=p*(1.-weight)+seat*weight
 # A curved path clears both bead strings between the keyed poses.
 arc=.119*np.exp(-((lift-.636)/.184)**2)*(1.-ease((lift-.77)/.131))
 p+=rotate(offset,[.0,.006,1.])*arc
 rig.arm('l',p,[.456+.042*lift,1.017,-.091+.347*weight])
 angle=open_palm(rig,[.085+.57*lift,.4+.45*lift,1.-1.111*lift])
 flat=mul(offset,mul(euler(0.,10.,155.),euler(93.1,.0,.0)))
 angle=blend(angle,flat,ease((lift-.62)/.248))
 q=mul(angle,rig.rest['hand_l'][1])
 rig.orient('hand_l',q)
 grip(rig,'l',(.461-.381*lift)*(1.-.84*weight))
 # Relax the thumb out of the armpit and fan the fingertips across the heart.
 # The first two fingers find the higher loop. The little finger reaches
 # under the lower strand a fraction later, beside the jade pendant.
 for key,d,turn,knuckle,mid,tip,delay in [
    ('index',-.61,5.3,-.5,15.,9.,.0), ('middle',-.2,1.05,.9,14.5,10.,.014),
    ('ring',.5,-2.3,5.17,16.,14.9,.033), ('pinky',1.,-7.1,3.9,15.,11.,.061)]:
  fold=ease((lift-.54-delay)/.312)
  rig.turn(key+'_01_l',euler(d*(1.157+4.9*(1.-lift))+knuckle*fold,-lift*d*3.78,turn*weight))
  rig.turn(key+'_02_l',euler(5.7*d*(1.-lift)+fold*mid,0.,0.))
  rig.turn(key+'_03_l',euler(fold*tip,0.,0.))
 rig.turn('thumb_01_l',euler(9.8*lift,13.2*lift,5.2*lift))
 rig.turn('thumb_02_l',euler(-3.3*lift,6.1*lift,-.413*lift))
 center=rig.global_pose('hand_l')[0]
 for k,goal in enumerate([[.051,-.017,.051],[.079,-.022,.07],[.105,-.026,.079]]):
  rig.align('thumb_0'+str(k+1)+'_l','thumb_0'+str(k+2)+('_leaf' if k==2 else '')+'_l',center+rotate(angle,goal),weight)
 from pavanputra import reach
 reach(rig,lift)
 elbow_folds(rig)
