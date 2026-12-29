"""Kabandha. Long-reaching separate arms, a single eye set in the sternum
and a jaw in the abdomen, with a recessed palate and a shawl of matted hair."""
from abyss import *
import ravine
def reach(M,r):
 mats=colours(M,r)
 skin,ridge,amber,bronze,ivory,ink,gum,spark,pale,gold,lava,blood,onyx=mats
 root=M.node('Trunk',None,M.base)
 ravine.feet(M,mats)
 ravine.gesture(M,root,[(-1.,-4.,-1.3),(-1.,-7.,-2.7),(-2.,-7.,-1.7),(-2.,1.,-.4),
                        (-.7,5.,2.2),(.5,7.,1.8),(-.6,.0,.4),(-1.,-4.,-1.3)])
 g=Metalwork(M)
 p,v=section([[0,.087,-.072,1.129,.926],[0,.393,-.154,1.351,1.082],[0,1.132,-.01,1.688,1.188],[0,1.811,0,1.503,1.107],[0,2.347,0,1.743,1.294],[0,2.823,.071,2.297,1.431],[0,3.172,.123,2.392,1.361],[0,3.671,.194,2.027,1.127],[0,3.931,.021,1.198,.717],[0,4.097,0,.668,.641],[0,4.188,0,.006,.004]],121,104)
 x,y,z=p.transpose(2,0,1)
 belly=np.clip((z-.304)*2,0.,1.)*np.exp(-((y-1.618)/.69)**6-(x/1.134)**6)
 p[:,:,2]-=belly*.729
 p[:,:,2]+=.135*np.sin(x*3.11)**2*np.exp(-((y-2.971)/.431)**2)
 p[:,:,2]+=.094*np.sin(y*14.19)*np.exp(-((y-1.922)/.773)**4)*np.clip(abs(x)-.528,0,1)
 p[:,:,2]+=.039*np.sin(y*5.76+x*6.092)*np.sin(x*8.57)
 p[:,:,1]=np.maximum(.094,p[:,:,1])
 g.grid(lava,p,surface(p,v))
 for side in [-1,1]:
  s=side
  # Collar ridges wrap around a central socket.
  for j in range(2):
   h=j*.214+.117
   spline(g,ridge if j==0 else skin,[[-s*.016,3.161+h,1.871-h*.464],[s*.438,3.341+h,1.775-h*.336],[s*.927,3.57+h*.67,1.352-h*.38],[s*1.703,3.548+.442*h,1.059],[s*2.263,3.224,.52]],[.178,.214,.194,.173,.029],32,14)
  spline(g,lava,[[-s*.009,3.174,1.876],[s*.492,3.358,1.791],[s*.853,3.271,1.689],[s*1.157,3.214,1.353]],[.139,.167,.211,.081],41,17)
  for j in range(2):
   h=j*(.241-.031*s)+.146
   spline(g,lava if j==1 else skin,[[s*.443,2.141+h,1.289],[s*.769,2.401+h,1.484],[s*1.163,2.703+h*.92,1.416],[s*1.732,2.873+h*.93,1.224],[s*2.087,3.014+h*.722,.622]],[.016,.107,.163,.212,.012],37,13)
  for j in range(2):
   h=j*.367+.105
   spline(g,skin if j==0 else ridge,[[s*.937,1.499+h,1.054],[s*1.296,1.756+h,.842],[s*1.513,1.904+h,.522],[s*1.689,2.187+h,.087]],[.073,.244,.234,.027],28,13)
  at=np.array([s*.978,3.129,1.413])
  tooth(g,onyx,at,at+[s*1.262,1.221+.164*s,-.778-.104*s],[s*.451,-.017,.382],.28)
  for i in range(6):
   u=(i+1)*.026
   a=np.linspace(0,2*pi,40)
   b=at+np.array([s*2.636*u,1.289*u,.434*u])
   g.wire(bronze if i in [1,4] else onyx,b+(.283-.227*u)*np.stack([s*(-.416*np.cos(a)-.23*np.sin(a)),np.cos(a),np.sin(a)],-1),.026,8)
  for j in range(5):
   start=at+[-s*.243+j*s*.264,.309-j*.074,-.663]
   tooth(g,onyx,start,start+[s*(.226+j*.092),.811-.086*j,-.716],[s*.063,.194,.148],.163)
 throat=M.material('Throat depth',tint('19070c'),.0,.966)
 g.oval(throat,[0.,1.636,.674],[1.155,.691,.527],58,36)
 g.oval(blood,[0,1.431,.823],[1.158,.397,.496],61,38)
 g.oval(throat,[0.,1.687,.97],[1.064,.496,.281],53,34)
 for side in [-1.,1.]:
  spline(g,blood,[[side*.682,1.009,.864],[side*.861,1.243,1.153],
                  [side*.943,1.57,1.091],[side*1.074,1.728,.94]],
         [.219,.168,.151,.072],37,19)
 for s in [-1,1]:
  spline(g,lava,[[0.,2.287,1.348],[.486*s,2.329,1.347],[.874*s,2.074,1.187],[1.133*s,1.814,1.024],[1.161*s,1.521,.773]],[.152,.249,.229,.181,.014],37,19)
  spline(g,ridge,[[0,2.45,1.461],[.417*s,2.462,1.412],[.856*s,2.243,1.354],[1.191*s,1.822,.88]],[.018,.048,.037,.022])
  u=np.linspace(.0,1.,53)
  arch=np.column_stack([s*1.062*u,2.116-.461*u*u,1.508-.327*u*u])
  g.wire(blood,arch,.145-.043*u*u,17)
  g.wire(lava,arch+[.0,.073,.058],.12-.024*u,16)
  for j,t in enumerate([.061,.196,.324,.517,.692,.811,.922]):
   point=np.array([s*t*1.062,2.081-.461*t*t,1.533-.327*t*t])
   major=j==3
   depth=.637+.026*s if major else .314+.048*cos(2.73*j)+.051*sin(j+s)
   w=.123 if major else (.084 if j<2 else .069)
   g.oval(blood,point,[w*1.19,.129,.114],21,14)
   tooth(g,ivory,point,point+[s*(.012-t*.074),-depth,.233 if major else .012],
         [s*.024,-.036,.169 if major else .087],w,major)
 for j in range(6):
  t=np.linspace(-1.,1.,42)
  g.wire(blood,np.column_stack([t*.971,1.328-.047*j+.411*t**2,1.241-.187*t*t]),.042,11)
 g.oval(skin,[0,3.353,1.779],[.219,.329,.249],31,19)
 spline(g,ridge,[[-.793,3.241,1.737],[-.592,3.329,1.891],[-.367,3.302,1.981],[.0,3.206,2.001],[.367,3.302,1.981],[.592,3.329,1.891],[.793,3.241,1.737]],[.019,.113,.122,.128,.131,.093,.019],42,12)
 for s in [-1,1]:
  g.oval(lava,[.687*s,2.934,1.542],[.184,.268,.153],23,16)
  u=np.linspace(0.,pi,53)
  pos=np.column_stack([.691*np.cos(u),2.914+s*(.473 if s==1 else .342)*np.sin(u)**.91-(.269 if s==1 else 0.)*np.sin(u)**8.,1.517+.324*np.sin(u)])
  g.wire(ink,pos,.093,15)
  g.wire(lava,pos+[0,.076*s,.04],.129,19)
  if s<0:
   g.wire(ridge,pos+[0.,-.176,-.021],.071,11)
 g.finish(root,'The hollow')
 socket=M.node('Gaze',None,root,translation=[0.,2.898,1.387])
 ravine.gesture(M,socket,[(1.,-2.,.0),(3.,-3.,-1.),(.0,6.,-1.),(1.,4.,1.),
                          (7.,3.,.0),(6.,3.,.0),(4.,-8.,-1.),(2.,-7.,-1.),(1.,-2.,.0)])
 g=Metalwork(M)
 iris=M.material('Terror | 13',tint('b64119'),.131,.143)
 g.oval(iris,[0.,0.,0.],[.708,.51,.493],83,61)
 g.finish(socket,'The single eye')
 jaw=M.node('Chin',None,root)
 ravine.gesture(M,jaw,[[0.,.731,1.17],[.02,.807,1.142],[.05,.833,1.141],[.013,.701,1.167],
                       [.0,.576,1.169],[-.039,.709,1.18],[-.024,.863,1.161],[0.,.731,1.17]],'translation')
 g=Metalwork(M)
 g.oval(lava,[0,0,.0],[1.189,.498,.431],48,28)
 g.oval(gum,[0,.289,.043],[1.049,.193,.472],44,30)
 g.oval(blood,[0,.348,.004],[.792,.188,.361],34,24)
 g.oval(gum,[0,.431,.111],[.591,.161,.243],43,23)
 spline(g,blood,[[.0,.562,.024],[.0,.592,.131],[-.026,.552,.266],[-.037,.491,.32]],
        [.009,.014,.012,.002],31,9)
 for i in range(2):
  v=np.linspace(-1.,1.,41)
  g.wire(skin,np.column_stack([v*.942,-.278+.174*i+.191*v*v,.361+.04*i-.28*v*v]),.099*(1.1-v**4),13)
 v=np.linspace(-1.136,1.136,95)
 arch=np.column_stack([v*1.032,.362+.113*v*v,.42-.231*v*v-.611*np.maximum(abs(v)-.91,.0)])
 g.wire(blood,arch,.151-.023*v*v,21)
 g.wire(lava,arch+[.0,-.083,.082],.161-.022*v*v,23)
 for s in [-1.,1.]:
  spline(g,lava,[[.616*s,-.21,.209],[.931*s,-.081,.243],
                 [1.109*s,.172,.158],[1.125*s,.38,.075],[1.031*s,.42,-.114]],
         [.016,.193,.206,.143,.014],27,16)
 for k in range(-6,7):
  t=(k+.046*cos(k*4.718))/6.32
  point=np.array([t*1.021,.339+.039*t*t,.348-.21*t*t])
  major=abs(k)==5
  depth=.478 if major else .299+.033*abs(t)**2+.054*sin(k*1.68)
  g.oval(blood,point+[.027*t,.056,.064],[.138 if major else .111,.131,.141],21,14)
  tooth(g,ivory,point,point+[t*.145,depth,.181 if major else .044],
        [t*.063,.036,.117 if major else .081],.11 if major else .08)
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
  ravine.reach(M,frame,s,j)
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
 ravine.reach(M,wrist,s,2)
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
  swing(M,digit,[1.12,2.31,8.6*s],j*.8+s,[0.,(-12.23*t if j<4 else -55.1)*s,([1.,7.,2.,-9.,-23.5][j])*s],2)
  ux=([.914,1.017,.861,.752,.741][j])*s
  g=Metalwork(M)
  end=np.array([.914*ux,-.129,.03*t])
  spline(g,skin,[[0.,0.,0.],[.31*ux,.068,0],[.545*ux,.029,.016*t],end],[.174,.178,.143,.114],33,19)
  g.oval(ridge,[.326*ux,.1,.0],[.169,.157,.155],18,14)
  g.oval(lava,end+[-s*.103,.029,.0],[.176,.155,.141],21,15)
  for h in range(2):
   a=np.linspace(-1.44,1.4,16)
   g.wire(ridge,end+np.column_stack([s*(-.166+.078*h+.026*np.cos(a)),
          .033+.143*np.cos(a),.137*np.sin(a)]),.021,7)
  tooth(g,onyx,end+[-s*.072,.054,0.],end+[-s*.036,-.571,-.051],[s*.216,-.081,.0],.141)
  g.finish(digit,'Talon')
