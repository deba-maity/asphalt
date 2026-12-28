"""Jointed figures with separate eye, jaw and arm controls."""
from joints import *
def palette(M,r):
 def paint(name,code,metal=0,rough=.58):return M.material(name,tint(code),metal,rough)
 return [paint('Hide',r['sash']),paint('Scutes',r['skirt']),paint('Fire in the eye',r['gem'],.23,.22),paint('Burnished bronze','b05c2c',.57,.26),paint('Fangs','fae0a6',.0,.33),paint('Lid','240f15'),paint('Tongue','923338',.06,.37),paint('Glint','ffffe4',.12,.12),paint('Palm','764237'),paint('Quartz','ffe191',.34,.26)]
def spike(g,mat,at,to,bend,size):
 u=np.linspace(0,1,14)[:,None]
 g.wire(mat,(1-u)*np.array(at)+u*np.array(to)+u*(1.-u)*bend,size*(1.-u[:,0]**1.19)+.001,12)
def gaze(g,mats,center,w,scale=1.):
 skin,ridge,amber,brass,bone,black,mouth,shine,pale,glint=mats
 p=np.array(center)
 g.oval(black,p,[w,w*.796,w*.61],36,21)
 g.oval(amber,p+[0,0,.041*w],[w*.946,w*.716,w*.639],34,24)
 g.oval(black,p+[0,0,.657*w],[w*.213*scale,w*.607,w*.076],22,19)
 g.oval(shine,p+[-w*.211,w*.324,w*.627],w*.103)
 for j in range(50):
  t=j*pi/25
  q=np.linspace(.53,.945,8)
  g.wire(brass if j%2 else glint,p+w*np.column_stack([q*np.cos(t)*.938,q*np.sin(t)*.711,.639*np.sqrt(1.-q*q)+.043]),w*.011,6)
def sea(M,r):
 cobra=r['gear']=='Cobra'
 mats=palette(M,r)
 skin,ridge,amber,brass,bone,black,mouth,shine,pale,glint=mats
 root=M.base
 anchor=M.node('Sea',None,root,translation=[0,2.934,0])
 swing(M,anchor,[1.,7.,2.3],0,[0.,0.,0.])
 g=Metalwork(M)
 if cobra:
  g.wire(skin,[[1.2*cos(u*4.73),-7.99+8.*u,-1.318-.417*sin(4.19*u)] for u in np.linspace(0,1,58)],np.linspace(1.8,.992,58),36)
  for side in [-1,1]:
   u=np.linspace(.002,.998,67)[:,None]
   v=np.linspace(0.,1.,23)
   width=.19+2.68*np.sin(pi*u)**.652
   surface=np.stack([side*v*width,-3.15+u*5.58+.0*v,-1.512+(.13+.78*np.sin(u*pi))*v**1.71+.046*np.sin(u*97.+v*2.1)*v],axis=-1)
   g.grid(skin,surface,side*norm(np.cross(np.gradient(surface,axis=1),np.gradient(surface,axis=0))))
   for i in range(1,65,2):
    g.wire(ridge,surface[i]+[.0,.0,.023],np.linspace(.021,.049,23))
   g.wire(brass,surface[:,-1],.107,14)
   for layer,col in enumerate([brass,amber,black,ridge]):
    g.oval(col,[side*1.949,.31,-.711+.037*layer],[.542-.107*layer,.731-.149*layer,.125],28,16)
   for j in range(10):
    pt=surface[34+j*3,-1]
    spike(g,ridge,pt,pt+[.29*side,.39,-.31],[.54*side,.16,.0],.127)
 else:
  g.oval(skin,[0,0,-1.37],[1.888,2.063,1.732],48,32)
  for i in range(89):
   t=i*pi*2/89
   direction=np.array([sin(t),cos(t),0])
   bend=np.array([-cos(t),sin(t),0])
   u=np.linspace(0,1,24)[:,None]
   coords=(1.21+(1.304+.322*sin(5.*t)+.157*sin(i*12.3))*u)*direction+.156*np.sin(u*6.43+t*4)*bend+u*u*.514*bend
   coords[:,2]=-.652-.32*cos(i*.93)+.54*np.sin(u[:,0]*4.9)
   g.wire([ridge,skin,black][i%3],coords,np.linspace(.214,.004,24),9)
 g.oval(black,[0,0,.104],[1.275,1.249,.464],34,19)
 g.finish(anchor,'Raised hood' if cobra else 'Flaring mane')
 for k in [1,-1]:
  pivot=M.node('Gaze' if k>0 else 'Jaw',None,anchor)
  swing(M,pivot,[-10.86*k,.0,.0],.29,[-17.6 if k==1 else 25.,0.,0.],2)
  g=Metalwork(M)
  if k==1:
   g.oval(skin,[0,.538,.893],[1.362,.769,1.386],47,31)
   g.oval(ridge,[0,.298,1.773],[1.081,.485,.697],46,21)
   g.oval(black,[0,.012,1.311],[1.251,.176,1.172],41,21)
   for s in [-1,1]:
    eye=np.array([s*.917,.736,1.731])
    gaze(g,mats,eye,.328)
    g.wire(ridge,[eye+[s*(.421-.813*u),.288-.226*u,.196*sin(pi*u)-.027] for u in np.linspace(0,1,13)],np.linspace(.185,.084,13))
    g.oval(black,[.381*s,.488,2.377],[.121,.072,.053])
    if not cobra:
     spike(g,bone,eye+[.15*s,.138,-.396],eye+[.727*s,1.167,-1.141],[.624*s,.097,.171],.249)
    for row in range(5):
     for i in range(11):
      t=.172+i*.138
      g.oval(ridge if row%2 else skin,[1.316*s*sin(t),.528+.114*row,.912+1.311*cos(t)],[.118,.089,.093],9,6)
   if cobra:
    g.oval(brass,[0,1.161,1.361],[.341,.278,.276])
    g.oval(amber,[0,1.272,1.511],[.196,.143,.191])
  else:
   g.oval(skin,[0,-.218,1.133],[1.236,.382,1.326],38,21)
   g.oval(mouth,[0,-.04,1.138],[1.163,.224,1.224],34,22)
   g.oval(pale,[0,.089,1.474],[.462,.158,.832],24,15)
   for s in [-1,1]:
    g.wire(mouth,[[0,.18,1.877],[0,.198,2.294],[.13*s,.288,2.611]],[.077,.063,.005])
  for s in [-1,1]:
   for i in range(10):
    t=.111+i*.161
    pt=np.array([1.069*s*sin(t),.0,1.254+1.039*cos(t)])
    major=i==2 and k==1
    h=.751 if major else .332 if i==3 else .216+.046*sin(i*3.78)
    spike(g,bone,pt,pt+[-.062*s,-k*h,-.146],[.1*s,.0,.423 if major else .107],.124 if major else .079)
  g.finish(pivot,'Upper fangs' if k==1 else 'Lower fangs')
 return M
def reach(M,r):
 mats=palette(M,r)
 skin,ridge,amber,brass,bone,black,mouth,shine,pale,glint=mats
 root=M.node('Trunk',None,M.base)
 swing(M,root,[1.,3.,.8],.14)
 g=Metalwork(M)
 g.oval(skin,[0,1.83,0],[1.97,1.97,1.26],48,32)
 g.oval(pale,[0,2.86,.101],[2.261,1.063,1.08],44,29)
 for i in range(45):
  t=i*2*pi/45
  p=np.array([1.947*sin(t),3.28+.443*cos(t),.344*cos(t)])
  spike(g,black,p,p+[.394*sin(t),.47+.2*cos(7*t),-.423],[.0,.29,.31],.237)
 for s in [-1,1]:
  g.oval(skin,[1.032*s,.378,.21],[.881,.504,.933],28,16)
  for j in range(6):
   u=np.linspace(.0,1,24)
   g.wire(pale,[[s*(.189+1.486*v),1.788+j*.19+.253*sin(3.33*v),1.19-.554*v*v] for v in u],.127-.079*u**.27)
  p=np.array([.67*s,3.035,1.183])
  spike(g,bone,p,p+[1.073*s,.781,-.627],[.219*s,-.057,.876],.203)
  for i in range(4):
   g.wire(black,[[s*.017,3.207+i*.051,1.42-i*.034],[.563*s,3.361+i*.053,1.268-i*.043],[1.114*s,3.26+i*.038,1.002]],.049)
  for j in range(5):
   g.oval(black,[s*(.731+.156*j),.142,.991-.054*j],[.233,.124,.317],15,8)
   spike(g,bone,[s*(.731+.156*j),.15,1.076-.054*j],[s*(.731+.156*j),.014,1.428-.054*j],[0,.12,.087],.096)
 g.oval(black,[0,1.334,1.107],[1.072,.574,.351],45,28)
 for i in range(16):
  t=(i-7.5)/8
  p=np.array([t,.0,1.44-.228*t*t])+[0,1.733-.136*t*t,.0]
  spike(g,bone,p,p+[-.033*t,-.198-.089*cos(i*3.37),.017],[0,0,.116],.078)
 g.finish(root,'The hollow')
 eye=M.node('Gaze',None,root,translation=[0,2.861,1.273])
 swing(M,eye,[0.,10.2,0],.42,[0,0,0],2)
 g=Metalwork(M)
 gaze(g,mats,[0,0,0],.597,1.57)
 g.finish(eye,'Single eye')
 jaw=M.node('Chin',None,root)
 swing(M,jaw,[.0,.058,.0],1.26,[0,1.017,1.247],3,'translation')
 g=Metalwork(M)
 g.oval(pale,[0,0,0],[1.012,.287,.346],32,18)
 g.oval(mouth,[.0,.209,.14],[.83,.134,.274],28,17)
 for i in range(13):
  t=(i-6.)/6
  p=np.array([t*.913,.176-.049*t*t,.367-.141*t*t])
  spike(g,bone,p,p+[-.063*t,.193+.184*t**4,0],[0,0,.096],.074)
 g.finish(jaw,'Grinding teeth')
 for s in [-1,1]:
  parent=root
  for j in range(2):
   at=[s*1.736,2.641,.015] if j==0 else [s*5,0,0]
   pivot=M.node(('Elbow' if j else 'Shoulder')+str(s),None,parent,translation=at)
   swing(M,pivot,[0,7.5*s,3*s],.92*s+.566*j,[0,s*(28 if j==0 else -79),(-15 if not j else 8)*s])
   parent=pivot
   g=Metalwork(M)
   for f in [-1,0,1]:
    g.wire(skin if not f else pale,[[s*t*5,.181*f*sin(t*pi),.062*cos(t*pi)]for t in np.linspace(0,1,48)],(.337-.075*j)+.169*np.sin(np.linspace(0,pi*2,48))**2,26)
   g.oval(skin,[0,0,0],[.619,.612,.644],26,19)
   for x in [.641,.836,4.131,4.38,4.63]:
    radius=.649-.064*j
    g.wire(brass if x!=4.38 else glint,[[s*x,radius*cos(t),.855*radius*sin(t)]for t in np.linspace(0,pi*2,48)],.071)
   g.finish(pivot,'Tendons')
  wrist=M.node('Palm'+str(s),None,parent,translation=[s*5,0,0])
  swing(M,wrist,[11.,13.*s,0],s,[0,-36*s,0])
  g=Metalwork(M)
  g.oval(pale,[.193*s,0,0],[.711,.441,.664],25,18)
  for j in range(5):
   u=(j-2)*.235
   pt=np.array([.53*s,.1,u])
   end=np.array([s*(1.394-abs(u)*.399),-.177,u*1.744])
   g.wire(pale,[pt,pt+[s*.58,.18,u*.254],end],[.178,.153,.101],14)
   spike(g,bone,end,end+[-.213*s,-.468,.138],[.677*s,-.056,.031],.127)
  g.finish(wrist,'Grasp')
 return M
