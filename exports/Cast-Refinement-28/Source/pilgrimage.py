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
  from ashrama import free_hand
  free_hand(rig,[.146-.057*h,1.191+.097*h,.384+.057*h],[.334,1.057,.136],
            [-.54,.76,-.467],.169+.154*h,.024)
  free_hand(rig,[-.152+.042*h,1.208+.104*h,.351+.024*h],[-.418,1.047,.119],
            [.48,.61,-.81],.187+.122*h,.026,'r')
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

 from ashrama import WRAPS
 from silks import silk
 silk(M,r,WRAPS[name])
 if name!='Visitor':return
 from vesture import skin
 from locks import sample
 from wares import box
 from couture import open_sheet
 g=Metalwork(M)
 leather=M.material('Sage | ochre hide',tint('653925'),.018,.67)
 thread=M.material('Sage | flax stitch',tint('bf8046'),.05,.76)
 flap=M.material('Sage | worn suede',tint('8d4825'),.014,.69)
 brass=M.material('Sage | binding',tint('b77e41'),.61,.41)
 c=np.array([-.218,.925,.166])
 box(g,leather,c,[.184,.158,.082],.029,.007)
 # A continuous strap, two keeper loops and a flap turned over the seam.
 path=np.array([c+[-.084,.038,-.01],[-.237,1.144,.172],[-.181,1.352,.168],
    [-.145,1.484,.127],[-.139,1.558,.051],[-.138,1.567,-.013],
    [-.138,1.521,-.096],[-.196,1.374,-.138],[-.217,1.139,-.143],
    [-.22,.993,-.106],[-.231,.952,.006],[-.221,.946,.103],c+[.079,.036,-.007]])
 curve=sample(path,np.linspace(0.,1.,101))
 rim=norm(np.cross(np.gradient(curve,axis=0),[1.,0.,0.]))
 side=norm(np.cross(rim,np.gradient(curve,axis=0)))
 strip=curve[:,None,:]+side[:,None,:]*np.linspace(-.013,.013,9)[None,:,None]
 open_sheet(g,leather,strip)
 for j in (1,-2):
  g.wire(thread,strip[:,j],.00127,6)
 for sign in (-1.,1.):
  loop=c+[sign*.083,.038,-.008]
  g.wire(brass,[loop+[.017*cos(t),.019*sin(t),0.] for t in np.linspace(0.,2.*pi,21)],.00325)
 def tongue(u,v):
  return c+[.083*u*(1.-.131*v*v),.074-(.093-.036*u*u)*v+.003*sin(4.*u),.048+.006*sin(pi*v)-.013*u*u]
 panel=np.array([[tongue(u,v)for u in np.linspace(-1.,1.,41)]for v in np.linspace(0.,1.,15)])
 open_sheet(g,flap,panel)
 g.wire(leather,panel[-1],.0033)
 for j in range(0,40,2):
  g.wire(thread,panel[-2,j:j+2]+[.0,.0,.0014],.00131,6)
 buckle=c+[0.,.013,.057]
 g.oval(brass,buckle,[.016,.016,.004],24,14)
 for j in range(9):
  t=j*2*pi/9.
  g.oval(leather,buckle+[.011*sin(t),.011*cos(t),.004],.00236)
 g.oval(brass,buckle+[0,0,.005],.005)
 skin(M,g,'Pilgrim satchel')
