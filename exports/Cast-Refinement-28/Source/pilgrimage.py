"""Age, body language and the planting of a staff. Coordinates are in the local skeleton frame."""
from action import *
from teachers import plans
from safar import looks

def story(rig,r,key,t):
 name=r['name']
 if name not in plans and name not in looks:return
 if name in ('Guha','Sumantra','HanumanAscetic','BharataRegent'):return
 a=t*pi/2.6
 h=.5-.5*cos(a)
 j=r['var'];flip=1 if j%2 else -1
 pitch,yaw,roll=1.3+3.4*sin(a),flip*(3.1+9.6*cos(a)),1.9*sin(a+1.34)
 bow=0.;tilt=0.
 if name in ('Pilot','Venu','Ferryman','Boatman','Carrier','Ketu'):
  pitch=7.86+6.*sin(a)
  yaw=flip*(6.+16.*cos(a))
  tilt=flip*7.9
  bow=5.6 if name in ('Pilot','Carrier') else 1.9
 if name in ('Ketu','FestivalDrummer'):roll=flip*(2.9+2.9*sin(2.*a))
 if name in ('Guest06','Trijata','Elder','IslandElder','Gautama','Atri','Sharabhanga','Visitor','Valmiki'):
  bow=5.9+1.76*cos(a)
  pitch=4.4+6.6*h
  yaw=flip*(9.+12.3*cos(a))
  tilt=3.92*flip
 if name in ('Vasishtha','WeddingPriest','Bharadvaja','WaterPriest','Sutikshna','Miller'):
  pitch=7.8+8.6*h
  roll=2.33*cos(a+.1*j)
 if name=='Valmiki':pitch=10.1+7.8*h;yaw=-9.+13.*h
 if name=='Father':bow=12.1+4.33*h;pitch=14.9+7.37*h;roll=-6.27;tilt=-11.4
 if name=='Visitor':bow=12.+3.*sin(a);pitch=4.6-8.*h;yaw=-17.+25.*h
 if name=='Vishvamitra':pitch=-1.93+5.71*h;yaw=16.-29.*h;roll=-2.8+2.*h;tilt=7.
 if name=='Parashurama':pitch=2.89+2.3*sin(a);yaw=-14.+21.*h;tilt=9.7-16.31*h
 rig.worldturn('spine_01',euler(.3*bow,tilt*.486,roll*.2))
 rig.worldturn('spine_02',euler(.55*bow,tilt*.489,roll*.36))
 rig.worldturn('neck_01',euler(.32*pitch,.26*yaw,roll*.187))
 rig.orient('Head',mul(euler(pitch,yaw,roll),rig.rest['Head'][1]))
 if key=='Staff':
  lean=1.7+2.16*sin(a)+1.1*flip
  offset=np.array([-.378 if name!='Vishvamitra' else -.451,.0,.287 if name!='Visitor' else .421])
  shaft=euler(lean,-33.+7.*cos(a),-1.+3.41*flip)
  cuff=mul(shaft,R_GRIP)
  pin=offset+rotate(shaft,[0,1.18 if name not in ('Visitor','Gautama','Vishvamitra') else 1.19,0.])
  rig.arm('r',pin-rotate(cuff,[-.076,-.024,-.005]),[-.57,1.12,-.064])
  rig.orient('hand_r',mul(cuff,rig.rest['hand_r'][1]))
  grip(rig,'r',.927)
 if key not in ('Oarsman','Staff','Reins','Axe') and name not in ('Father','IslandElder','Guest05','Elder','Guest03'):return
 def hand(side,p,pole,curl,twist):
  sign=1. if side=='l' else -1.
  rig.arm(side,p,pole)
  wrist='hand_'+side
  axis=norm(rig.global_pose(wrist)[0]-rig.global_pose('lowerarm_'+side)[0])
  aim=norm(axis+[.0,-.097,-.052])
  cuff=mul(rotation([sign,0.,0.],aim),euler(twist*sign,0.,0.))
  rig.orient(wrist,mul(cuff,rig.rest[wrist][1]))
  grip(rig,side,curl)
  for k,key in enumerate(['index','middle','ring','pinky']):rig.turn(key+'_01_'+side,euler(k*3.,sign*(3.-2.*k),.0))
 if name=='Father':
  hand('l',[.079,1.251+.023*h,.388],[.397,1.084,.104],.233,72.)
  hand('r',[-.132,1.28+.04*h,.343],[-.416,1.097,.067],.163,46.)
 elif name=='Guest05':
  hand('r',[-.159,1.261+.071*h,.276],[-.384,1.056,.037],.184,-58.)
 elif name=='Vishvamitra':
  hand('l',[.327+.087*h,1.143+.18*h,.282+.062*h],[.51,1.035,.0],.198+.029*h,-61.)
 elif name in ('Elder','IslandElder','Gautama','Visitor','Guest06','Guest03'):
  hand('l',[.163,1.136+.055*h,.276 if name!='Visitor' else .314],[.398,1.084,-.11],.246,-21.)
 elif name in ('Ferryman','Boatman','Mahout','LankaDriver','Charioteer'):
  hand('l',[.334,1.004+.113*h,.186+.033*h],[.478,1.069,-.134],.228+ .059*h,4.)
 else:hand('l',[.317,.984+.01*h,.112],[.437,1.064,-.119],.214 if name!='Parashurama' else .863,7.)

def robes(M,r):
 name=r['name']
 if name not in plans:return
 from vesture import skin
 from armour import arc
 from wares import box
 from couture import open_sheet
 g=Metalwork(M)
 shawl=M.material('Sage | muslin',tint(r['sash']),.013,.73)
 seam=M.material('Handwoven cotton',tint('c68449' if r['grey']<.89 else 'bb8653'),.034,.702)
 shade=M.material('Fold shadow',tint(r['sash'])*.69,.0,.775)
 seed=M.material('Sage | rudraksha',tint('8b4525'),.096,.527)
 old=M.material('Antique gold',tint('bc8049'),.534,.394)
 if name in ('Valmiki','Vasishtha','Visitor','Gautama','Bharadvaja','Sharabhanga'):
  # Broad cloth hanging from one shoulder. A closer fall at the neck clears the beard.
  sign=1. if name not in ('Visitor','Father','Valmiki') else -1.
  def P(u,v):
   x=sign*(.146+.056*u+.078*v+.016*sin(9.*u+v))
   z=-.056-.141*u-.134*sin(u*2.39)+.014*cos(11.*v+u*4.)+.013*sin(v*5-u*4.)
   return np.array([x,1.539-.819*u-.034*v-.054*v*v*u,z])
  open_sheet(g,shawl,[[P(u,v)for v in np.linspace(-1,1,25)]for u in np.linspace(0,1,29)])
  for v in [-1,-.9,.9,1]:
   g.wire(seam if abs(v)>.95 else shade,[P(u,v)for u in np.linspace(0,1,33)],.00284,7)
  for v in np.linspace(-1.,1.,23):
   p=P(1.,v)
   g.wire(seam,[p,p+[0,-.023,.0],p+[.005,-.061+.008*sin(13*v),.004]],[.002,.002,.00071],5)
 def waist(t,k):
  return [(.183-.001*k)*sin(t),1.013+.009*k+.024*sin(t+.31*k),.015+(.159-.003*k)*cos(t)]
 for j in range(3):
  g.wire(seam if j==1 else shade,[waist(t,j)for t in np.linspace(-pi,pi+.041,63)],.0054)
 if name in ('Parashurama','Visitor','Gautama','Atri','Guest06','Vishvamitra'):
  for k,t in enumerate(np.linspace(-1.62,1.62,54)):
   g.oval(old if k%7==0 else seed,waist(t,2),.0072,8,6)
 if name=='Visitor':
  # A faded canvas pouch with stitched flap, a brass closure and a shoulder strap.
  leather=M.material('Suede',tint('603520'),.018,.67)
  c=np.array([-.201,1.01,.137])
  box(g,leather,c,[.187,.181,.094],.022)
  for ext in [-1.,1.]:
   a=c+[ext*.068,.041,.031]
   g.wire(seam,[a,a+[.0,-.111,.018]],[.011,.009])
   arc(g,leather,[a,[-.178+ext*.068,1.247,.175],[-.14+ext*.028,1.422,.147],[-.136,1.542,.081],[-.139,1.516,-.136]], [.011,.009,.013,.015])
  box(g,shade,c+[0,.047,.047],[.18,.086,.014],.006)
  g.oval(old,c+[0.,.021,.063],[.016,.016,.004])
 skin(M,g,'Ascetic cloth')
