"""Kabandha. Long-reaching separate arms, a single eye set in the sternum
and a jaw in the abdomen, with a recessed palate and a shawl of matted hair."""
from abyss import *
def reach(M,r):
 mats=colours(M,r)
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 root=M.node('Trunk',None,M.base)
 swing(M,root,[1.,2.811,.861],.147)
 g=Metalwork(M)
 p,v=section([[0,.087,-.072,1.129,.926],[0,.393,-.154,1.351,1.082],[0,1.132,-.01,1.688,1.188],[0,1.811,0,1.503,1.107],[0,2.347,0,1.743,1.294],[0,2.823,.071,2.297,1.431],[0,3.172,.123,2.392,1.361],[0,3.671,.194,2.027,1.127],[0,3.931,.021,1.198,.717],[0,4.097,0,.668,.641],[0,4.188,0,.006,.004]],121,104)
 x,y,z=p.transpose(2,0,1)
 belly=np.clip((z-.304)*2,0.,1.)*np.exp(-((y-1.618)/.69)**6-(x/1.134)**6)
 p[:,:,2]-=belly*.729
 p[:,:,2]+=.135*np.sin(x*3.11)**2*np.exp(-((y-2.971)/.431)**2)
 p[:,:,2]+=.094*np.sin(y*14.19)*np.exp(-((y-1.922)/.773)**4)*np.clip(abs(x)-.528,0,1)
 p[:,:,2]+=.039*np.sin(y*5.76+x*6.092)*np.sin(x*8.57)
 g.grid(lava,p,surface(p,v))
 for side in [-1,1]:
  s=side
  # A bent leg under the shoulder, with powerful cupped claws.
  pipe(g,skin,[[.91*s,1.84,-.29,.209,.237],[1.18*s,1.278,-.323,.672,.704],[1.522*s,.873,.159,.591,.741],[1.459*s,.649,.361,.52,.551],[1.38*s,.269,.312,.49,.564],[1.339*s,.014,.556,.484,.617]],55,38)
  g.oval(lava,[s*1.513,.897,.678],[.489,.479,.326],27,17)
  for i in range(4):
   c=np.array([s*(1.024+.241*i),.192,.841-.071*i])
   end=c+[s*(i-1.3)*.068,-.019,.372]
   spline(g,skin,[c,end,end+[.0,-.047,.217]],[.197,.182,.101],21,14)
   tooth(g,onyx,end,end+[s*.09,-.158,.438],[s*.021,.06,.057],.147)
  c=np.array([1.48*s,.419,.39])
  for j in range(2):
   t=np.linspace(.0,pi*2,51)
   g.wire(bronze,c+np.stack([.542*np.cos(t),j*.123-.074*np.sin(t),.677*np.sin(t)],-1),.049,8)
  # Collar ridges wrap around a central socket.
  for j in range(4):
   h=j*.109
   spline(g,ridge if j==0 else skin,[[-s*.016,3.161+h,1.871-h*.464],[s*.438,3.341+h,1.775-h*.336],[s*.927,3.57+h*.67,1.352-h*.38],[s*1.703,3.548+.442*h,1.059],[s*2.263,3.224,.52]],[.148,.184,.151,.146,.029],32,14)
  spline(g,lava,[[-s*.009,3.174,1.876],[s*.492,3.358,1.791],[s*.853,3.271,1.689],[s*1.157,3.214,1.353]],[.139,.167,.211,.081],41,17)
  for j in range(5):
   h=j*.121
   spline(g,lava if j==1 else skin,[[s*.443,2.141+h,1.289],[s*.769,2.401+h,1.484],[s*1.163,2.703+h*.92,1.416],[s*1.732,2.873+h*.93,1.224],[s*2.087,3.014+h*.722,.622]],[.018,.048,.079,.101,.012],37,13)
  for j in range(4):
   h=j*.191
   spline(g,skin if j!=2 else ridge,[[s*.937,1.499+h,1.054],[s*1.296,1.756+h,.842],[s*1.513,1.904+h,.522],[s*1.689,2.187+h,.087]],[.041,.172,.174,.027],28,13)
  at=np.array([s*.978,3.129,1.413])
  tooth(g,onyx,at,at+[s*1.262,1.291,-.778],[s*.451,-.017,.382],.28)
  for i in range(6):
   u=(i+1)*.026
   a=np.linspace(0,2*pi,40)
   b=at+np.array([s*2.636*u,1.289*u,.434*u])
   g.wire(bronze if i in [1,4] else onyx,b+(.283-.227*u)*np.stack([s*(-.416*np.cos(a)-.23*np.sin(a)),np.cos(a),np.sin(a)],-1),.026,8)
  for j in range(5):
   start=at+[-s*.243+j*s*.264,.309-j*.074,-.663]
   tooth(g,onyx,start,start+[s*(.226+j*.092),.811-.086*j,-.716],[s*.063,.194,.148],.163)
 g.oval(ink,[0.,1.636,.674],[1.155,.691,.527],58,36)
 g.oval(blood,[0,1.431,.823],[1.158,.397,.496],61,38)
 g.oval(ink,[0.,1.687,1.069],[1.064,.491,.284],53,34)
 for s in [-1,1]:
  spline(g,lava,[[0.,2.287,1.348],[.486*s,2.329,1.347],[.874*s,2.074,1.187],[1.133*s,1.814,1.024],[1.161*s,1.521,.773]],[.152,.249,.229,.181,.014],37,19)
  for i in range(3):
   v=i*.07
   spline(g,ridge if i==0 else skin,[[0,2.419+v,1.461],[.417*s,2.431+v,1.412],[.856*s,2.212+v,1.354],[1.191*s,1.791+v,.88]],[.018,.048,.037,.022])
  spline(g,blood,[[.0,2.142,1.517],[.426*s,2.061,1.508],[s*.817,1.871,1.373],[s*1.046,1.611,1.179]],[.129,.141,.119,.062],27,11)
  for j in range(9):
   t=(j+.466+.058*sin(j*4.91+s*.6))/9.
   point=np.array([s*t*1.086,2.102-.457*t**2,1.494-.291*t*t])
   major=j==4
   depth=.561 if major else .277+.056*cos(2.73*j)+.055*sin(j+s)
   g.oval(blood,point,[.122 if major else .086,.082,.091],13,8)
   tooth(g,ivory,point,point+[s*(.018-t*.061),-depth,.039],[s*.021,-.057,.136 if major else .071],.107 if major else .077,major)
 for j in range(9):
  t=np.linspace(-1.,1.,42)
  g.wire(blood,np.column_stack([t*.88,1.463-.023*j+.327*t**2,1.266-.53*t*t]),.021,7)
 g.oval(skin,[0,3.353,1.779],[.219,.329,.249],31,19)
 for s in [-1,1]:
  for j in range(3):
   q=j*.091
   if s>0:
    spline(g,ridge,[[-.793,3.163+q,1.737],[-.592,3.251+q,1.891],[-.367,3.224+q,1.981],[.0,3.128+q,2.001],[.367,3.224+q,1.981],[.592,3.251+q,1.891],[.793,3.163+q,1.737]],[.019,.084,.089,.073,.089,.084,.019],42,12)
  g.oval(lava,[.687*s,2.934,1.542],[.184,.268,.153],23,16)
  u=np.linspace(0.,pi,53)
  pos=np.column_stack([.691*np.cos(u),2.914+s*(.473 if s==1 else .342)*np.sin(u)**.91-(.269 if s==1 else 0.)*np.sin(u)**8.,1.517+.324*np.sin(u)])
  g.wire(ink,pos,.093,15)
  g.wire(lava,pos+[0,.076*s,.04],.129,19)
  if s<0:
   for j in range(3):
    v=pos+[0.,-.176-j*.053,-.021-j*.031]
    g.wire(ridge if j==0 else skin,v,.071 if j<2 else .041,11)
 g.finish(root,'The hollow')
 socket=M.node('Gaze',None,root,translation=[0.,2.898,1.387])
 swing(M,socket,[4.2,10.1,-1.6],1.276,[1.,2.,0],2)
 g=Metalwork(M)
 iris=M.material('Terror | 13',tint('b64119'),.131,.143)
 g.oval(iris,[0.,0.,0.],[.708,.51,.493],83,61)
 g.finish(socket,'The single eye')
 jaw=M.node('Chin',None,root)
 swing(M,jaw,[.0,.126,-.054],2.816,[0,.907,1.136],2,'translation')
 g=Metalwork(M)
 g.oval(lava,[0,0,.0],[1.189,.498,.431],48,28)
 g.oval(gum,[0,.289,.043],[1.049,.193,.472],44,30)
 g.oval(blood,[0,.348,.004],[.792,.188,.361],34,24)
 g.oval(gum,[0,.412,.117],[.583,.148,.242],33,17)
 for i in range(4):
  v=np.linspace(-1.,1.,41)
  g.wire(skin,np.column_stack([v*.942,-.269+.078*i+.191*v*v,.386+.02*i-.32*v*v]),.065*(1.1-v**4),11)
 for k in range(-7,8):
  t=(k+.061*cos(k*4.718))/7
  point=np.array([t*1.007,.311-.066*t*t,.391-.196*t*t])
  depth=.459 if abs(k)==5 else .237+.057*abs(t)**2+.063*sin(k*1.68)
  g.oval(blood,point,[.101,.079,.106],17,12)
  tooth(g,ivory,point,point+[t*.015,depth,.011],[t*.063,.036,.092],.114 if abs(k)==5 else .071)
 g.finish(jaw,'Underbite')
 shroud(M,mats,root)
 for s in [-1,1]:limb(M,mats,root,s)
 return M

def shroud(M,mats,root):
 hair=[M.material('Signature locks | wild '+str(i),tint(c),.03,.459)for i,c in enumerate(['1b1113','1a1113','341c19','131015','4f2e22'])]
 g=Comb(M);rng=np.random.default_rng(129)
 for i in range(181):
  u=np.linspace(0.,1.,32)[:,None]
  a=(i+.234)*2*pi/181
  x=sin(a);z=cos(a)
  forward=max(z,0.)**3
  h=rng.uniform(.46,.981)
  p=sample(np.array([[1.824*x,3.431+.191*z,.998*z],[2.079*x,3.914*h*.23+3.553,.953*z],[2.449*x,4.391+.287*h,.481*z-.284],[2.807*x,3.821+.633*forward,-.439-.333*z],[2.462*x,2.741+1.291*forward,-1.039-.651*z],[2.209*x,.97+2.71*forward+1.273*h,-1.433-.816*z]]),u[:,0])
  p+=np.sin(u*12.271+a*3.5)*[.109,.041,.126]
  p+=np.sin(u*11.+a*2.3)*rng.normal(0,.119,(1,3))
  w=rng.uniform(.051,.147)*(1.-u[:,0]**1.611+.003)
  g.wire(hair[rng.choice([0,1,2,3])],p,w,8)
  for j in range(3):
   angle=a+1.91*j+u[:,0]*3.
   v=p+w[:,None]*np.column_stack([np.sin(angle),.61*np.sin(angle),np.cos(angle)])
   g.wire(hair[rng.choice([0,1,2,3,4])],v+u*u*rng.normal(0,.116,(1,3)),w*.237,5)
 g.finish(root,'Tangled mantle')
def limb(M,mats,root,s):
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 parent=root
 for j in range(2):
  at=[s*1.979,2.995,-.12] if j==0 else [s*4.381,0.,0.]
  frame=M.node(('Shoulder' if not j else 'Elbow')+str(s),None,parent,translation=at)
  swing(M,frame,[3.424,8.127*s,3.64*s],s*.723+.674*j,[0.,s*(23.1 if j==0 else -86.),(-17.34 if not j else 12.)*s])
  parent=frame
  g=Metalwork(M)
  if j==0:
   profile=[[-.52,.016,0,.321,.489],[-.059,.094,0,.77,.724],[.512,.091,.019,.802,.811],[1.122,-.019,.041,.664,.667],[1.863,-.079,.061,.667,.668],[2.496,-.031,.029,.639,.61],[3.26,-.037,.006,.458,.451],[4.27,0,0,.393,.431],[4.54,0,0,.279,.311]]
  else:
   profile=[[-.44,0,0,.146,.17],[0,.0,0,.471,.497],[.634,.027,.044,.562,.594],[1.21,.08,0,.61,.644],[1.947,.041,0,.504,.461],[3.201,.007,0,.366,.376],[4.42,0,0,.283,.273],[4.68,0,0,.222,.223]]
  controls=np.array(profile)
  controls[:,0]*=s
  p,v=section(controls,98,64,[0,1.,0.])
  theta=np.linspace(0,2*pi,65)[None,:-1]
  f=.083*np.sin(3.*theta+.821*p[:,:,0])+.044*np.cos(2.*theta-.431*p[:,:,0])+.014*np.sin(14.*theta+p[:,:,0])
  p+=f[:,:,None]*v
  g.grid(lava if j==0 else skin,p,surface(p,v))
  for strand in range(6):
   idx=np.arange(9,94,2)
   pts=p[idx,((8.661*strand+.177*idx+1.97*np.sin(idx*.146))%64).astype(int)]
   g.wire(ridge,pts,np.linspace(.014,.001,len(pts)),6)
  for i in range(5 if j else 3):
   idx=14+i*7
   tip=p[idx,1]
   tooth(g,onyx,tip,tip+[-s*(.481-.034*i),.52-.037*i,-.61],[.03*s,.091,.014],.189-.02*i)
  belt=range(68,81)if j else range(19,29)
  for i in belt:
   span=p[i]+v[i]*.047
   g.wire(bronze,np.vstack([span,span[0]]),.046,8)
   if i in [belt.start,belt.stop-1]:
    g.wire(gold,np.vstack([span,span[0]])+np.vstack([v[i],v[i,0]])*.092,.039,8)
   if i==int(np.mean(belt)):
    for h in range(0,64,4):
     g.oval(onyx,span[h]+.017*v[i,h],.072)
     g.oval(bronze,span[h]+.092*v[i,h],.058)
  g.finish(frame,'Brachial plate' if not j else 'Forearm')
 wrist=M.node('Palm'+str(s),None,parent,translation=[s*4.397,0.,0.])
 swing(M,wrist,[7.184,8.932*s,4.6*s],s*.79,[-17.,-42.*s,3.44*s])
 g=Metalwork(M)
 g.oval(lava,[s*.364,.0,0],[.673,.361,.641],41,25)
 for i in range(4):
  q=(i-1.5)/1.5
  line=[[s*.138,.118,.119*q],[s*.593,.248,.391*q],[s*.849,.189,.489*q]]
  spline(g,skin,line,[.083,.107,.082],19,11)
  g.oval(skin,line[-1],[.213,.184,.179],18,13)
 g.finish(wrist,'Knuckles')
 for j in range(5):
  t=(j-1.5)/1.5
  start=[s*.809,.132,.491*t] if j<4 else [.237*s,-.017,.43]
  digit=M.node('Finger%02d'%j+str(s),None,wrist,translation=start)
  swing(M,digit,[1.12,1.94,6.6*s],j*.8+s,[0.,(-9.23*t if j<4 else -57.1)*s,(3.-j if j<4 else -21.5)*s],2)
  ux=([.914,1.017,.861,.752,.741][j])*s
  g=Metalwork(M)
  end=np.array([.914*ux,-.129,.03*t])
  spline(g,skin,[[0.,0.,0.],[.31*ux,.068,0],[.545*ux,.029,.016*t],end],[.174,.178,.143,.114],33,19)
  g.oval(ridge,[.326*ux,.1,.0],[.169,.157,.155],18,14)
  tooth(g,onyx,end+[-s*.072,.054,0.],end+[-s*.036,-.571,-.051],[s*.216,-.081,.0],.141)
  g.finish(digit,'Talon')
