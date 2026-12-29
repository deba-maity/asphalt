"""A freshly threaded jasmine mala. Follow both pinches with a fixed length of cord."""
from action import *
if __package__:
 from .mallika import petal
else:
 from mallika import petal

def mala(M,style='',parent=None):
 market=style=='GarlandMaker'
 white_rose=style=='Mourner'
 ivory=M.material('Marigold heart' if market else 'Jasmine buds',tint('ee710c' if market else 'fff6de'),.0,.51)
 white=M.material('Marigold petals' if market else 'Jasmine petals',tint('ffb625' if market else 'ffeed0'),.0,.54)
 pollen=M.material('Saffron pollen',tint('eeae47'),.01,.41)
 garnet=M.material('Gardenia heart' if white_rose else 'Rose heart',tint('f4dba8' if white_rose else 'ae0323'),.0,.51)
 silk=M.material('Gardenia petal' if white_rose else 'Rose petal',tint('fff8e8' if white_rose else 'd52a32'),.0,.47)
 stem=M.material('Rose sepal',tint('364322'),.0,.67)
 M.handwork=[]
 rng=np.random.default_rng(114)
 for i in range(35):
  g=Metalwork(M)
  size=.0135 if i in (3,4,16,17,18,30,31) else .0117
  rose=size>.013
  p=np.zeros(3)
  g.wire(stem,[[-.0109 if i else 0.,0.,0.],[.0109 if i!=34 else 0.,0.,0.]],.0014,6)
  if i not in (0,34):
   if rose:
    g.oval(garnet,p,[size*.71,size,size],11,9)
   else:
    if i in (1,33):size=.0071
    g.oval(ivory,p,[size*.73,size*.84,size*.84],11,8)
   for rep in range(3 if rose or market else 2):
    for k in range(5):
     a=pi*.4*k+.534*i+rep*.38
     v=np.array([rep*.45-.38,sin(a),cos(a)])
     loc=norm(v)*size*.62
     petal(g,(garnet if rep==0 else silk) if rose else (ivory if rep==1 else white),loc,v,size*rng.uniform(.743,1.0),rng.uniform(.0,pi),.498,.122)
     if not rose and k==0:g.oval(pollen,loc*2.1,.0026,7,4)
  else:
   # Small saffron knots compressed between the fingertip pads.
   g.oval(pollen,p,.00515 if i==0 else .00439,16,10)
  node=g.finish(parent,'Mala | %02d'%i)
  M.handwork.append(node)

def threading(rig,t,style=''):
 lift=ease((t-1.44)/2.57)*ease((6.94-t)/1.79)
 spread=ease((t-2.16)/1.56)*ease((8.31-t)/2.7)
 sway=sin(t*pi/4.8)
 marks=[]
 for s,d in [('r',-1),('l',1)]:
  wrist=np.array([d*(.142+spread*.048)+.009*sway,1.211+.136*lift+d*(.043+.035*lift-.021*sway),.297+.012*sway+d*(.031-.024*lift)])
  wrist[2]+=.049*lift if s=='l' else .019
  if style=='Mourner':
   wrist+=np.array([d*(.009-.012*spread),-.036-.066*lift-d*.026,.019])
  elif style=='Guest07':
   wrist+=np.array([d*.014,.027-.028*lift,.025])
  elif style=='GarlandMaker':
   wrist+=np.array([d*.019*spread,.021-d*.052*lift,-.009])
  rig.arm(s,wrist,[d*(.269+.018*lift),1.031,.044] if s=='r' else [d*(.295+.019*lift),1.032,.019])
  q=mul(euler(-6.6,d*(47.5-3.7*spread+4.9*d),-d*(4.7+9.4*lift+6.1*d)),euler(-69,0,180))
  # Carry a little of the forearm direction through the metacarpals.
  # The cord is threaded through the two resulting fingertip pinches.
  arm=wrist-rig.global_pose('lowerarm_'+s)[0]
  palm=rig.rest['middle_01_'+s][0]-rig.rest['hand_'+s][0]
  q=mul(blend(euler(),rotation(rotate(q,palm),arm),.319),q)
  # Let the thread drop clear of the ring finger as the two grips rise.
  roll=49.-12.*lift if s=='r' else 28.-18.*lift
  if s=='l' and style=='Mourner':roll+=10.
  q=mul(q,euler(roll,0.,0.))
  rig.orient('hand_'+s,mul(q,rig.rest['hand_'+s][1]))
  grip(rig,s,.517)
  for i,k in enumerate(['index','middle','ring','pinky']):
   for u,ang in enumerate([(34.,24.,28.,27.)[i],(50.,38.,46.,47.)[i],(42.,24.,28.,32.)[i]]):
    bone=f'{k}_0{u+1}_{s}'
    rig.rot[bone]=rig.orig[bone]
    rig.turn(bone,euler(ang,d*[.51,1.3,4.36,6.83][i] if not u else 0,0))
  for u,xyz in enumerate([[.045,-.035,.036],[.066,-.051,.03],[.079,-.057,.026]]):
   bone='thumb_0'+str(u+1)+'_'+s
   target='thumb_0'+str(u+2)+('_leaf' if u==2 else '')+'_'+s
   rig.align(bone,target,wrist+rotate(q,np.array(xyz)*[d,1,1]))
  # The finger bones extend past the pads. Use the midpoint of the two
  # closest surfaces in the wrist frame, measured on the posed skin.
  center=[-.09112,-.0552,.02281] if s=='r' else [.09204,-.05484,.02458]
  marks.append(wrist+rotate(q,center))
 rig.lei=marks

def string_motion(M,times,period=9.6):
 # Calculate arc length on the deformed thread, then place equal lengths
 # between the tied flowers so petals cannot stretch with the hands.
 all_points=[]
 for t,(begin,end) in zip(times,M.bends):
  u=np.linspace(0.,1.,129)[:,None]
  base=begin*(1.-u)+end*u
  phase=t*pi/(period*.5)
  unroll=4.*u*(1.-u)*np.array([.022*sin(phase),-1.,.129+.055*cos(phase)])
  low=0.;high=.335
  for rep in range(17):
   middle=(low+high)*.5
   line=base+unroll*middle
   distance=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
   if distance[-1]>.536:high=middle
   else:low=middle
  a=np.linspace(0,distance[-1],len(M.handwork))
  all_points.append(np.array([np.interp(a,distance,v)for v in line.T]).T+M.offset)
 p=np.stack(all_points)
 p[-1]=p[0]
 vec=norm(np.gradient(p,axis=1))
 for j,node in enumerate(M.handwork):
  pts=p[:,j]
  rot=np.stack([rotation([1,0,0],v)for v in vec[:,j]])
  for k,listing in [('translation',pts),('rotation',rot)]:
   M.j['nodes'][node][k]=listing[0].tolist()
   M.track(node,k,times,listing)
