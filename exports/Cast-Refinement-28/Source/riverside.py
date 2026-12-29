"""Boat rope, cargo box and camera-facing gestures for the market."""
from action import *
from armour import arc
from wares import box
from couture import open_sheet

def coil(M,g,r,key):
 salt=key=='Fishing line'
 plant=M.material('Hemp cord',tint('966338' if salt else 'a67b4f'),.032,.821)
 fibre=M.material('Hemp fibres',tint('d89d55' if salt else 'd0a269'),.037,.722)
 brown=M.material('Coir shadows',tint('6d3f22'),.034,.735)
 seizing=M.material('Cinnabar twist',tint('923123' if salt else '532529'),.01,.67)
 width=.0064 if salt else .0082
 for i in range(6 if salt else 7):
  arc=np.linspace(0,2*pi,417)
  short=.121 if salt else .143
  d=.0047*sin(1.72*i)
  x=(short+.0031*np.cos(3*arc+i)+d)*np.sin(arc)
  y=(.157+d+.004*np.sin(5*arc))*np.cos(arc)-.128
  z=.005*np.sin(arc*4+i)+1.916*width*(i-3)
  center=np.stack([x,y,z],1)
  g.wire(brown,center,width*.89,8)
  radial=np.stack([np.sin(arc),np.cos(arc),0*arc],1)
  for j in range(3):
   t=arc*(33 if salt else 29)+j*2*pi/3.
   strand=np.cos(t)[:,None]*radial+np.sin(t)[:,None]*[0.,0.,1.]
   g.wire(plant if j else fibre,center+width*.56*strand,width*.57,6)
 for side in [-1.,1.]:
  for j in range(6):
   t=.674+.062*j
   c=np.array([side*short*sin(t),.157*cos(t)-.128,.0])
   g.wire(seizing if j in [0,1,4,5] else fibre,[c+[side*.021*sin(t)*sin(w),.024*cos(t)*sin(w),.062*cos(w)]for w in np.linspace(0,2*pi,39)],.00488,7)
 for i in range(2):
  xx=.139-i*.028
  # Begin on the actual winding, including the fibre's lateral wander.
  j=(5 if salt else 6)-i
  a=2.031-.12*i
  d=.0047*sin(1.72*j)
  pin=[(short+.0031*cos(3*a+j)+d)*sin(a),
       (.157+d+.004*sin(5*a))*cos(a)-.128,.005*sin(4*a+j)+1.916*width*(j-3)]
  g.wire(plant,[pin,[xx,-.19,.031],[xx+.02,-.221,.041],[xx+.012,-.287,.043],[xx+.034,-.39+.044*i,.017]],width,10)
  for j in range(7):
   g.wire(fibre if j%2 else plant,[[xx+.034,-.39+.044*i,.017],[xx+.033+j*.001,-.402+.044*i,.015],[xx+.017+j*.006,-.431+.044*i+.007*cos(6*j),.014+.006*sin(j)]],[.0039,.0023,.0004],5)

def crate(M,g,r):
 rnd=np.random.default_rng(207)
 colours=['815434','995e38','83492e','a16138']
 mats=[M.material('Teak '+str(i),tint(color),.043,.621)for i,color in enumerate(colours)]
 old=M.material('Teak heart',tint('583322'),.038,.633)
 fibre=M.material('Golden growth rings',tint('ca8558'),.075,.553)
 brass=M.material('Forge | iron',tint('73533f'),.66,.451)
 nail=M.material('Antique gold',tint('956341'),.63,.451)
 box(g,old,[0,-.018,0],[.328,.239,.208],.004)
 for i in range(5):
  y=-.116+.049*i
  box(g,mats[i%4],[0,y,0],[.347,.047,.218],.003)
  for s in [-1,1]:
   for j in range(11):
    h=rnd.uniform(-.018,.018)
    amp=rnd.uniform(.0004,.0023)
    a=rnd.uniform(-.163,.039)
    b=min(.166,a+rnd.uniform(.041,.261))
    pts=[[x,y+h+amp*sin(34*x+7*h+j)+.00094*cos(79*x),s*.1093]for x in np.linspace(a,b,18)]
    g.wire(fibre if j%4==0 else old,pts,rnd.uniform(.00029,.00078),4)
 for j in [-1,1]:
  for k in [-1,1]:
   box(g,mats[2],[.134*j,-.018,.112*k],[.027,.261,.016],.003)
   box(g,brass,[.133*j,-.12,.122*k],[.033,.035,.006],.002)
   for i in range(5):
    g.oval(nail,[.134*j,-.117+.049*i,.122*k],[.004,.004,.0024],9,6)
    g.wire(old,[[.134*j-.002,-.117+.049*i,.1241*k],[.134*j+.002,-.117+.049*i,.1241*k]],.0005,4)
  box(g,brass,[j*.17,-.099,0],[.011,.017,.223],.003)
  if r['name']!='Carrier':
   box(g,old,[j*.173,.043,0],[.008,.036,.093],.006)
   for h in [-.013,.013]:
    g.wire(mats[1],[[j*.18,.041,.053],[j*.198,.043+h,.034],[j*.198,.043+h,-.034],[j*.18,.041,-.053]],.006)
 for i in range(4):box(g,mats[i],[0,.113,-.086+.057*i],[.349,.01,.056],.002)
 for c in [-1,1]:
  for k in range(3):
   pts=[]
   for y,z in [(.122,.0),(.122,.127),(-.147,.127),(-.147,-.127),(.122,-.127),(.122,0.)]:
    pts.append([.106*c+(k-1)*.006,y,z])
   g.wire(fibre,pts,.0031,8)
