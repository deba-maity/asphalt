"""The elder guardian, the survivor and the solar courier."""
from joints import *
from quills import Quills
from locks import sample

def wings(M,r):
 old=r['name']=='Jatayu'
 singed=r['name']=='Sampati'
 sun=not old and not singed
 tones=(['37201b','653928','874c28','bd8046','e1b775','fff2c6'] if old else
       ['1e1a20','35252a','573838','95604b','ae8460','d5b88f'] if singed else
       ['391520','641927','b1381a','c57423','f5ad38','ffde80'])
 for side,label in [(-1,'West'),(1,'East')]:
  rng=np.random.default_rng(222+7*side)
  P=Quills(M,seed=199+side)
  node=M.nameid(label)
  # Each flight feather keeps its own root and tip. Lower ranks are pale
  # on the underside. Ends on the burned side break at different lengths.
  def point(x,y,z):
   f=min(1.,max(.0,x/2.25))
   if singed:
    x*=.81 if side==-1 else .697
    y-=.123*f+.57*f**2
    z-=.741*f
   elif old:
    y+=.286*np.sin(3.983*f)-.301*f*f+.071*np.sin(f*pi)
    z-=.44*f+.353*f*f
   else:
    y+=.481*f+.237*np.sin(5.17*f)+.313*f*f
    z-=.377*f-.314*f*f
   return np.array([x*side,y,z])
  for j in range(12):
   f=j/11.
   tip=2.377-.726*f**1.42+.044*np.sin(j*1.23)
   if singed:tip=1.08+(tip-1.08)*rng.uniform(.157,.824)
   if old and j in (2,6):tip-=.14
   start=point(.989+.248*(1-f),.127-.106*f,.16-.57*f)
   end=point(tip,.042-.176*f+.238*np.exp(-((f-.133)/.279)**2),.413-1.53*f+.229*f*f)
   arc=[.091*side,.083+.06*cos(j),-.107]
   P.vane(start,end,arc,.147+.035*f,[0,.72,.94],tones[1] if not sun else tones[2],tones[3 if sun and j%3==0 else 0],taper=.91,shape=(29,11),tatters=.498 if singed else .147)
  for i in range(20):
   t=i/19
   a=point(-.129+1.322*t,.02+.131*t,.123-.119*t)
   l=.889+.121*sin(t*pi)
   if singed:l*=rng.uniform(.445,1.)
   b=point(.093+1.573*t,-.013-.146*t,-l)
   P.vane(a,b,[side*.004,.137,-.009],.091,[0,1,.083],tones[2],tones[1],.72,(23,11),tatters=.31 if singed else .099)
  for under in [-1,1]:
   for row in range(5):
    count=24+row*4
    for j in range(count):
     f=(j+rng.uniform(-.14,.14))/(count-1)
     h=(row+.179*np.cos(9*f))/5.
     length=1.389-.097*row-.069*sin(f*13.46)
     start=-.186+length*f
     a=point(start,.094+.069*f+.022*under*(row+1),.026-.309*(1.-h)+.103*f)
     y0=.081+.09*f+under*((.183-.017*row)*(.91-.41*f))-.118*(1.-h)
     b=point(start+.158+.407*f**2,y0,.038+.102*f-(.761*(1.-h)+.163)+rng.uniform(-.043,.043))
     if singed:b[1]-=.128*rng.random()*f
     u=2 if row<3 else 3
     if sun and row>2:u+=1
     end=u+1 if rng.random()<(.26 if old else .51) else u
     P.vane(a,b,[side*.021,.048*under,-.033],(.069-.003*row),[side*.17,under,.594],tones[u-1],tones[end],taper=.98,shape=(13,7),rake=.38*side,tatters=.28 if singed else .119)
  # Long coverts close the leading edge from the wrist back to the scapula.
  for row in range(5):
   for j in range(25):
    t=(j+.366*(row%2))/24
    a=point(-.124+.75*t,.068+row*.014,.055+.043*t)
    reach=.057+1.347*t-.054*row+.067*sin(row*pi*.781+t*19)
    b=point(reach,-.111+(.084-.024*t)*row+.127*t-.166*t*t+.036*sin(3*pi*t+row)+rng.uniform(-.045,.057),.134+.167*t+.049*sin(t*pi)-.129*t*t)
    P.vane(a,b,[side*.046,.057,.094],.081,[0,.181,1.],tones[1+int(sun)],tones[2+int(sun)+(j%4==2)],taper=.962,shape=(15,7),tatters=.081)
  # The alula and outer coverts break up the leading edge near the primaries.
  for j in range(29):
   t=j/28.
   a=point(.665+.32*t,.078+.028*sin(t*10),.17-.211*t)
   b=point(1.309+.433*sin(t*pi)+.106*cos(t*12.),.135+.121*cos(t*3.45)+rng.uniform(-.022,.022),.302-.701*t)
   P.vane(a,b,[side*.111,.06,.166],.091,[0,.719,1.],tones[2],tones[2+int(sun)+(j%4==0)],taper=.834,shape=(21,9))
  parent=P.finish(node,'Flight '+str(side))
  # Replace the demonstration wing shell while keeping the original joint.
  nd=M.j['nodes'][node];nd.pop('mesh',None);nd.pop('weights',None)
  extra=M.j['nodes'][parent]
  pr=M.j['meshes'][extra['mesh']]['primitives'][0]
  at=pr['attributes']
  q=M.arr(at['POSITION'])
  normals=M.arr(at['NORMAL'])
  # Sweep, pronation and flexion increase towards the wing tip.
  t=(q[:,0]*side-.337).clip(0.,2.5)
  f=np.clip(t/1.681,0,1)
  a=(.186 if singed else .426)*f
  b=(.514 if old else .27)*f
  def flex(x,z):
   X=x[:,0]-z*side*.337;Y=x[:,1];Z=x[:,2]
   X1=X*np.cos(a)-side*Z*np.sin(a)
   Z1=Z*np.cos(a)+side*X*np.sin(a)
   return np.column_stack([X1*np.cos(b)-side*Y*np.sin(b)+side*z*.337,Y*np.cos(b)+side*X1*np.sin(b),Z1])
  pr['targets']=[dict(POSITION=M.put(flex(q,1.)-q),NORMAL=M.put(flex(normals,0.)-normals))]
  mesh=M.j['meshes'][extra['mesh']]
  mesh.update(weights=[.0],extras={'targetNames':['Extension']})
  times=np.linspace(0,5.2,67)
  turn=times*pi/2.6
  swing(M,node,[3.05,side*2.67,side*(5.1 if singed else 12.6)],phase=.72,base=[-5.,side*(7.71 if old else 5.1 if sun else 21.),side*(7.6 if old else 8.7 if sun else -29.)])
  M.track(parent,'weights',times,.51+.412*np.sin(turn-.04))

def beard(M,r):
 old=r['name']=='Jatayu'
 ash=r['name']=='Sampati'
 sun=not old and not ash
 rng=np.random.default_rng(144)
 pale='f6dcac' if old else 'b9a9a3' if ash else 'ffdb81'
 warm='b8a08b' if old else '74615e' if ash else 'e8a32b'
 dark='5f3d31' if old else '3e2d31' if ash else 'a33815'
 for parent in ['Ruff','Gaze']:
  P=Quills(M)
  if parent=='Ruff':
   for k in range(7):
    for j in range(-28,28):
     a=(j+.39*(k%2))*pi/28
     if k<3 and abs(a)<.43:continue
     top=.245-.05*k
     height=rng.uniform(.104,.181)*(.871+.251*abs(sin(a)))
     rad=np.interp(top,[-.22,-.1,-.03,.06,.13,.24,.31],[.309,.309,.322,.295,.27,.184,.167])
     up=np.array([sin(a),0.,cos(a)])
     pts=up*[rad,.0,rad+.029]+[0,top,-.022]
     end=up*[rad+.028,.0,rad+.036]+[sin(a)*.017,top-height,-.076]
     drift=.012*sin(j+k)
     P.vane(pts,end,up*.031+[drift,-.012,0],rng.uniform(.029,.049),up,warm,pale if rng.random()>.25 else warm,shape=(11,7),tatters=.133)
  else:
   # Reduce the block-like orbital pad and comb the feathers over it.
   pr=M.j['meshes'][M.j['nodes'][M.nameid('Gaze')]['mesh']]['primitives'][0]
   at=pr['attributes'];p=M.arr(at['POSITION']);u=M.arr(at['TEXCOORD_0']);c=M.arr(at['COLOR_0'])
   brow=(u[:,0]==2)&(abs(c[:,0]-.738)<.004)&(abs(c[:,1]-.539)<.005)
   p[brow,1]=.117+.23*(p[brow,1]-.111)+.10*(abs(p[brow,0])-.146)
   p[brow,2]=.089+.712*(p[brow,2]-.077)
   c[brow,:3]=tint('6f5138' if old else '461f14' if sun else '352424')
   pale0=(u[:,0]==2)&(abs(c[:,0]-.831)<.01)
   c[pale0,:3]*=1.-.47*np.clip((np.abs(p[pale0,0:1])-.047)/.068,.0,1.)
   # Colour the cere and the hard bill as continuous horn across their seam.
   xx,yy,zz=p.T
   culmen=np.arange(len(p))
   bill=(culmen>=1887)&(culmen<2457)
   factor=np.clip((zz[bill]-.243)/.151,.0,1.)[:,None]**1.19
   c[bill]=(.63+.36*np.clip((yy[bill]+.023)/.104,0.,1.))[:,None]*((1.-factor)*tint('e39828' if old else 'ffbe2c' if sun else 'b37a41')+factor*tint('502b22'))
   # Keep the reflected light inside the visible cornea at glancing angles.
   glint=(u[:,0]>3.5)
   p[glint,0]*=.983
   p[glint,2]-=.0017
   if ash:
    p[bill,2]+=.029*np.clip((zz[bill]-.168)/.228,0.,1.)
    p[bill,1]-=.018*factor[:,0]
   M.set(at['POSITION'],p)
   M.set(at['COLOR_0'],c)
   g=Metalwork(M)
   lid=M.material("Eyelid",tint("603526" if old else "8e4f21" if sun else "42232a"),.0,.517)
   khol=M.material("Lash",tint("220f17"),.03,.48)
   top=M.material("Cere",tint("b36d24" if old else 'b77c29' if sun else '6e4630'),.055,.447)
   for d in [-1,1]:
    # The two orbital rims have a darker base and follow the curve of the iris.
    eye=np.array([.167*d,.084,.124])
    across=np.array([.594*d,0.,-.804])
    out=np.array([.804*d,0.,.594])
    for j,(label,h,wid) in enumerate([(lid,-.006,.0092),(khol,.0005,.0027)]):
     def arc(t):
      return eye+across*(.038*cos(t))+np.array([0.,.032*sin(t)+.004*cos(t),0.])+out*h
     g.wire(label,[arc(t)for t in np.linspace(0.,pi*2.,39)],wid,8)
    for j in range(46):
     t=.78*pi+j*pi*1.347/45
     outward=across*cos(t)+[0.,sin(t),0.]
     a=eye+outward*.044-out*.006
     b=a+.042*outward+np.array([.009*d,-.012,-.025])-out*.022
     P.vane(a,b,.013*out,.0087,out,dark,warm,.83,(9,5))
    nostril=np.array([(.0821 if not ash else .083)*d,.064,.238 if not ash else .245])
    across=np.array([.312*d,.27,-.898])
    up=np.array([-.383*d,.903,.131])
    g.wire(top,[nostril+.0189*across*cos(t)+.0093*up*sin(t) for t in np.linspace(0,pi*2.,33)],.00162,7)
    for j in range(25):
     f=j/24
     p0=np.array([.003+d*(.009+.073*f),.119+.003*f,.196-.021*f])
     p1=np.array([d*(.007+.123*f),.195+.012*sin(pi*f)-.041*f,.146-.035*f])
     P.vane(p0,p1,[0,.011,.013],.0093,[d*.27,.384,1.],warm,pale,.85,(11,5))
    # Swept brow and long auricular plumes.
    for j in range(22):
     u=j/21.
     a=np.array([d*(.038+.1*u),.116+.041*u,.197-.061*u])
     b=np.array([d*(.173+.031*u),.137+.026*sin(u*pi)-.008*u,.135-.147*u])
     P.vane(a,b,[d*.005,.011,.024],.019,[d*.35,.246,.671],dark,warm if old else dark,.97,(11,7))
    for j in range(30):
     u=j/29.
     a=[d*(.055+.11*u),.06-.073*sin(u*pi),.186-.096*u*u]
     b=[d*(.089+.121*u),-.016-.072*sin(u*pi)+.109*u*u,.171-.176*u]
     P.vane(a,b,[d*.011,.016,.019],.016,[d*.71,0.,1.],warm,dark if j<6 else pale,shape=(11,5))
    for j in range(35):
     u=j/34.
     a=np.array([d*(.12+.046*u),-.004+.134*u,.144-.178*u])
     b=np.array([d*(.17+.063*u),-.184+.311*u,-.045-.289*u])+rng.uniform(-.019,.019,3)
     P.vane(a,b,[d*.036,.013,.018],.029,[d,.07,.31],warm,pale if j%5 else dark,taper=1.,shape=(16,7),tatters=.148)
    # Fine separate feathers across the lower mandible.
    for j in range(23):
     u=j/22.
     a=np.array([d*(.044+.071*u),-.047-.027*u,.149+.002*u])
     b=np.array([d*(.151*u+.037),-.19-.05*u,.149-.104*u])
     P.vane(a,b,[d*.027,.0,.031],.014,[d*.15,0.,.71],pale,warm if j%2 else pale,taper=.96,shape=(11,5))
   g.finish(M.nameid('Gaze'),'Nares and orbital rims')
   for j in range(-23,24):
    t=j/23.
    a=np.array([t*.121,.184-.042*t*t,.176-.062*t*t])
    b=np.array([t*.073,.116+.027*abs(t)+rng.uniform(-.006,.006),.213-.026*t*t])
    P.vane(a,b,[.0,.003,.009],.0061,[.12*t,.32,1.],warm,pale,.86,(13,5))
   for j in range(-26,27):
    u=j/26.
    a=[u*.166,.19-.056*u*u,-.114]
    b=[u*.237,.201-.115*u*u+rng.uniform(-.092,.039),-.384+.132*u*u]
    P.vane(a,b,[.018*u,.052,.011],.029,[u,.71,-.065],warm,pale if j%3 else dark,taper=1.,shape=(14,7))
  P.finish(M.nameid(parent),'Cervical mantle '+parent)
def ledge(M,r):
 g=Metalwork(M)
 seed=np.random.default_rng(188)
 stone=M.material('Quarry slab',tint('5b4641'),.04,.917)
 fissure=M.material('Ledge shadow',tint('1d1820'),.02,.917)
 p=np.arange(39)*2*pi/39
 for x,z,k,h,y in [(0.,.005,1.,1.,-.787),(-.34,-.18,.62,.72,-.896),(.417,.049,.45,.68,-.948),(-.24,.233,.42,.58,-1.021),(.257,.387,.27,.39,-1.153),(-.061,-.313,.758,.86,-.926)]:
  levels=np.array([[.007,.0],[.631,-.005],[.824,-.026],[.962,-.067],[.986,-.12],[.891,-.176],[1.,-.198],[1.182,-.389],[1.021,-.434],[1.416,-.66],[.025,-.731]])
  R=levels[:,0:1]*(1.+.074*np.cos(p*3.27)+.093*np.sin(7*p)+seed.uniform(-.058,.058,(len(levels),len(p))))
  xz=R*np.sin(p)*k
  stone_p=np.stack([x+.452*xz,y+h*levels[:,1:2]+R**3*.017*np.cos(p*3.177),z+.371*k*R*np.cos(p)+.041*xz],axis=2)
  n=norm(np.cross(np.gradient(stone_p,axis=0),np.roll(stone_p,-1,axis=1)-np.roll(stone_p,1,axis=1)))
  if n[0,:,1].mean()<0:n=-n
  g.grid(stone,stone_p,n)
 g.finish(M.nameid('Mantle'),'Weathered basalt')
def guardians(M,r):
 name=r['name']
 if name=='Sampati':
  nd=M.j['nodes'][M.nameid("Gaze")]
  nd['scale']=[.914,.946,1.035]
  # The elder carries his head low.
  M.j['nodes'][M.nameid('Ruff')]['translation']=[0.,.226,.29]
 wings(M,r)
 beard(M,r)
 ledge(M,r)
