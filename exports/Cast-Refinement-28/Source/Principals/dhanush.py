from atelier import *
if __package__:
 from .action import LEFT_CENTER
else:
 from action import LEFT_CENTER
# The bow is built in the bind orientation of the palm. +Z points to the upper tip.
def dhanush(M,name):
 royal=name=='Rama'
 parent=M.attach('hand_l')
 g=Metalwork(M)
 gold=M.material('Hammered sun gold',tint('d8953c' if royal else 'bd6030'),.46,.336)
 edge=M.material('Polished fillets',tint('ffe4a0'),.59,.225)
 timber=M.material('Blackwood',tint('411825' if royal else '1a2831'),.09,.39)
 binding=M.material('Bound handle',tint('642b25'),.03,.71)
 thread=M.material('Silk bowstring',tint('e7cda7'),.18,.45)
 enamel=M.material('Inlaid horn',tint('0f5361' if royal else '8b2712'),.31,.25)
 gem=M.material('Bow stones',tint('087964' if royal else 'e94217'),.38,.18)
 size=1. if royal else .93
 style=getattr(M,'bow_style',None)
 if style:
  size=style['length']
  for key,colour in ((timber,style['wood']),(gold,style['metal']),(enamel,style['inlay']),(gem,style['stone'])):
   M.j['materials'][key]['pbrMetallicRoughness']['baseColorFactor']=[*tint(colour),1.]
 center=LEFT_CENTER
 def aim(z,x=0,y=0):return center+np.array([x,y,z])
 g.wire(binding,[aim(z,z*.103) for z in [-.082,-.055,.055,.082]],.01235,18)
 g.wire(gold,[aim(x*.00074,.0125*cos(x)+x*.000079,.0125*sin(x)) for x in np.linspace(-99,99,425)],.00075,6)
 # Small horn ledge below the shaft, attached to the wrapped grip.
 g.wire(timber,[aim(.037,.004,-.009),aim(.042,.003,-.016),aim(.042,0.,-.030)],.0034,12)
 g.wire(edge,[aim(.038,.003,-.012),aim(.039,.003,-.022),aim(.039,.0,-.032)],.00117,10)
 g.oval(timber,aim(.042,.0,-.028),[.0044,.0032,.0031],12,7)
 # Tapered composite limbs with raised flutes and a reflex at the nocks.
 def profile(t):
  if royal:return .022*sin(t*pi*1.19)-.236*t*t+.075*np.exp(-((t-.966)/.065)**2)-.041*np.exp(-((t-.835)/.128)**2)
  return -.278*t*t+.101*np.exp(-((t-.982)/.115)**2)+.044*np.sin(t*2*pi)
 tips=[]
 for side in [-1,1]:
  def spine(t):return aim(side*(.075+t*.78*size),profile(t)*size+side*.006)
  def axis(t):
   tangent=norm(spine(t+.001)-spine(t-.001))
   return norm(np.array([abs(tangent[2]),0,-tangent[0]*side]))
  def width(t):return .012+.008*(1.-t)+.009*np.exp(-((t-.14)/.19)**2)+.006*np.exp(-((t-.79)/.095)**2)
  def limb(t,x=0,y=0):
   return spine(t)+x*axis(t)*width(t)+np.array([0,y*(.008+.006*(1.-t)),0])
  tips.append(limb(.867,-.89))
  ts=np.linspace(0,1,108)
  ang=2*pi*np.arange(18)/18.
  base=np.asarray([spine(t) for t in ts])
  axes=np.array([axis(t) for t in ts])
  w=np.array([width(t) for t in ts])[:,None,None]
  b=(.008+.006*(1.-ts))[:,None,None]
  x=axes[:,None,:]*np.cos(ang)[None,:,None];y=np.array([0,1,0])*np.sin(ang)[None,:,None]
  g.grid(timber,base[:,None,:]+w*x+b*y,norm(x/w+y/b))
  for k in [-1,1]:
   g.wire(gold,[limb(t,k) for t in ts],.00226)
   g.wire(enamel,[limb(t,.0,k*.825) for t in ts],.0059)
   for a in [-1,1]:
    g.wire(edge,[limb(t,a*.48,k*.87) for t in ts],.00133,7)
   for j in range(9):
    zz=.035+.087*j
    g.wire(gold,[limb(zz+.037*sin(i),.394*cos(i)*abs(cos(i)),k) for i in np.linspace(-pi/2,1.5*pi,23)],.0015,6)
    g.oval(gem if j in [0,1,7] else edge,limb(zz,0,k*1.25),[.0042,.0028,.0086],10,6)
  for t in [0.,.089,.205,.744,.867,.934]:
   for step in [-1,0,1]:
    pts=[limb(t+.006*step,1.055*cos(alpha),1.201*sin(alpha)) for alpha in np.linspace(0,2*pi,18)]
    g.wire(gold if not step else edge,pts,.00332 if not step else .00146,7)
  g.oval(gold,spine(.998),[.017,.011,.016])
  g.oval(edge,limb(.993,1.04),[.010,.009,.010])
  # Curved leaf or flame at the outer tip.
  for k in [-1,1]:
   line=np.linspace(0,1,26)
   g.wire(gold,[spine(.992)+np.array([.043*t+.013*k*sin(pi*t),.0,side*(.04*t-.037*t*t*t)]) for t in line],.001+.005*(1.-line))
  for z,r in [(.061,.015),(.068,.0165),(.074,.017)]:
   g.wire(edge if z==.061 else gold,[aim(side*z,r*cos(alpha)+.006*side,r*sin(alpha)) for alpha in np.linspace(0,2*pi,24)],.0026)
  if style:
   from archers import detail
   detail(g,limb,side,style,gold,edge,enamel,gem)
 stave=g.finish(parent,style['title'] if style else ('Kodanda' if royal else "Watchman's bow"))
 if not style and not royal and getattr(M,"edition","")!="LakshmanaForest":return
 # The two reflex tips bend inward together; draw is a true morph target.
 def deflect(q):
  z=q[:,2]-center[2]
  flex=np.clip((abs(z)-.15)/.607,0,1)**2
  return np.column_stack([-.086*flex,.0*z,-np.sign(z)*.018*flex])
 def target(i,delta):
  m=M.j['meshes'][M.j['nodes'][i]['mesh']]
  m.update(extras={'targetNames':['Draw']},weights=[.2])
  for part in m['primitives']:
   part['targets']=[dict(POSITION=M.put(delta(M.arr(part['attributes']['POSITION']))))]
 target(stave,deflect)
 silk=Metalwork(M)
 nock=aim(.049,-.240,-.027)
 lower,upper=tips
 points=[lower,nock,upper]
 silk.wire(thread,points,.00136,9)
 silk.wire(binding,[nock+.055*(p-nock) for p in [lower,nock,upper]],.002,10)
 cord=silk.finish(parent,"Bowstring")
 def cord_delta(q):
  delta=np.zeros_like(q)
  for end in tips:
   t=np.clip((q[:,2]-nock[2])/(end[2]-nock[2]),0.,1.)
   delta+=t[:,None]*deflect(np.array([end]))[0]
  t=np.where(q[:,2]>nock[2],upper[2],lower[2])
  delta[:,0]-=.48*np.clip(1.-(q[:,2]-nock[2])/(t-nock[2]),0,1)
  return delta
 target(cord,cord_delta)
 # Nock, rear vanes and leaf-shaped steel head, all at metre scale.
 shaft=Metalwork(M)
 iron=M.material('Wootz',tint('737e86'),.89,.198)
 ridge=M.material('Ridge',tint('54616e'),.72,.281)
 bright=M.material('Edge',tint('eef6ff'),.825,.205)
 reed=M.material('Reed',tint('9a5626'),.014,.556)
 feather=M.material('Kingfisher',tint('17515c' if royal else '95271d'),.12,.38)
 ivory=M.material('Fletching edge',tint('fff4d8'),.05,.37)
 smoke=M.material('Feather ink',tint('283a36'),.061,.542)
 shaft.wire(reed,[[0,0,-.006],[0,0,.788]],.00372,20)
 for z,length in [(0,.012),(.034,.004),(.147,.006),(.763,.029),(.749,.004)]:
  shaft.wire(edge,[[0,0,z],[0,0,z+length]],.00433,15)
 for z,dz in [(.009,.025),(.133,.027),(.718,.033)]:
  for t in np.linspace(0.,dz,12):
   shaft.wire(gold if t<.004 or t>dz-.004 else binding,[[.00411*sin(a),.00411*cos(a),z+t+.000417*sin(a)]for a in np.linspace(.0,2.*pi,14)],.000941,6)
 rng=np.random.default_rng(388)
 for k in range(3):
  ang=k*2*pi/3+.41
  for j in range(68):
   a=ang+j*.00113
   f=j/67
   pos=np.array([cos(a),sin(a),0])
   z=.033+f*.097
   span=.004+(.0097+rng.uniform(-.0006,.0005))*(1.-f**2)*(.68+.32*min(f*5.,1.))
   colour=smoke if .168<f<.217 or .277<f<.319 else feather if f>.22 else ivory
   shaft.wire(colour,[pos*.0032+[0,0,z+.013],pos*span+[0,0,z]],np.array([.00129,.000836]),6)
 # Four bevelled planes and a tapered diamond edge. The roll is
 # fixed at the fletching so the edge is legible on the draw.
 z=np.array([.0,.11,.254,.471,.712,.937,.996,1.])
 width=np.array([.002,.0139,.0146,.0114,.0076,.0022,.00031,.000081])
 rise=np.array([.00477,.00483,.00489,.00443,.00296,.00097,.00025,.000069])
 for s in [-1.,1.]:
  for u in [-1.,1.]:
   def section(t):
    a=u*t*width
    b=s*(1.-t)*rise
    return np.stack([.624*a-.781*b,.781*a+.624*b,.779+.088*z],1)
   for low,high,metal in [(.0,.214,ridge),(.214,.87,iron),(.87,1.,bright)]:
    a,b=section(low),section(high)
    P=np.stack([a,b],1)
    N=norm(np.cross(np.gradient(P,axis=0),np.gradient(P,axis=1)))*s*u
    ids=np.arange(len(a)-1)[:,None]*2+[0,2,1,1,2,3]
    shaft.geometry[metal].append((P.reshape(-1,3),N.reshape(-1,3),ids.reshape(-1,3)))
 shaft.wire(ridge,[[0,0,.755],[0,0,.781],[0,0,.812]],[.0045,.00552,.0027],14)
 M.mount_arrow=bool(style) or getattr(M,'study',None) in ('Rama','RamaForest','LakshmanaForest')
 shaft_id=shaft.finish(parent if M.mount_arrow else None,'The arrow')
 if M.mount_arrow:
  from action import L_GRIP,inverse
  M.j['nodes'][shaft_id]['rotation']=inverse(L_GRIP).tolist()
 M.archery=[cord,stave,shaft_id]
def archers_motion(M,times,flight):
 cord,bow,arrow=M.archery
 nock,axes,draw=map(np.asarray,zip(*flight))
 nock+=M.offset
 for node in [cord,bow]:
  v=(draw-.24)/.48
  v[-1]=v[0]
  M.j['meshes'][M.j['nodes'][node]['mesh']]['weights']=[float(v[0])]
  M.track(node,'weights',times,v)
 # With a hand-mounted stave the notch rides the same line as the cord.
 # Linear interpolation of two independent world tracks would separate
 # them between keyframes, particularly as the lead arm swings up.
 if M.mount_arrow:
  anchor=LEFT_CENTER+np.column_stack([-draw,np.full_like(draw,-.027),np.full_like(draw,.049)])
  channels=[(anchor,'translation')]
 else:
  channels=[(nock,'translation'),(axes,'rotation')]
 for x,k in channels:
  x[-1]=x[0]
  M.j['nodes'][arrow][k]=x[0].tolist()
  M.track(arrow,k,times,x)
