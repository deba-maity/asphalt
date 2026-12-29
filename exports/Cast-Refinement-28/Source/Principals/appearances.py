"""Alternate costumes and performances for the principal cast."""
from action import *
def prepare(M,name,frame):
 part=M.edition
 omit=[]
 if name=='Sita':
  omit=['DawnVeil','ShoulderPearls']
  if part=='SitaQueen':omit=['DawnVeil']
  if part in ('SitaForest','FalseSita'):omit.append('Jewelwork')
 if name=='Rama' and part in ('RamaGroom','RamaKing'):
  for nd in M.j['nodes']:
   if nd.get('name')=='RiverKit':
    nd.pop('mesh',None);nd.pop('skin',None)
 if part=='RamaKing':
  for p in M.j['meshes'][0]['primitives']:
   tag=M.j['materials'][p['material']]['name']
   if tag in ('SweptHair','KnotBinding'):
    at=p['attributes'];a=M.arr(at['POSITION'])
    if tag=='KnotBinding':
     tri=M.arr(p['indices']).reshape(-1,3)
     p['indices']=M.put(tri[(a[:,1][tri]<1.778).all(1)].ravel(),True)
    else:
     f=np.clip((a[:,1]-1.781)/.093,0,1)
     a[:,2]=a[:,2]*(1.-.561*f)
     a[:,1]=1.797+np.minimum(a[:,1]-1.797,.0)+np.maximum(a[:,1]-1.797,.0)*.321
     M.set(at['POSITION'],a)
 for mesh in M.j['meshes']:
  mesh['primitives']=[p for p in mesh['primitives'] if M.j['materials'][p['material']]['name'] not in omit]
 if name=='Sita':
  for p in M.j['meshes'][0]['primitives']:
   mat=M.j['materials'][p['material']]['name']
   a=p['attributes'];pts=M.arr(a['POSITION']);x,y,z=pts.T
   if mat=='Jewellery' and part in ('FalseSita','SitaForest'):
    tri=M.arr(p['indices']).reshape(-1,3)
    retained=(y<1.52) | ((y>1.572)&(y<1.736)&(z>-.073))
    p['indices']=M.put(tri[retained[tri].all(1)].ravel(),True)
   if mat in ('Choli','WovenBorder','Drape'):
    fade=np.clip((y-1.497)/.054,0.,1.)*np.clip((abs(x)-.064)/.022,0.,1.)
    pts[:,1]-=.0032*fade
    if mat=='Drape':
     pts[:,0]-=np.clip((z+.078)/.053,0,1)*fade*.0023
     fall=np.clip((y-1.248)/.144,0.,1.)*np.clip((1.559-y)/.096,0.,1.)*np.clip((z-.033)/.066,0,1)
     fall=fall*fall*(3.-2.*fall)
     pts[:,2]+=.026*fall*np.clip((x+.11)/.149,.03,1)
    M.set(a['POSITION'],pts)
   if mat=='ShoulderPearls':
    wrap=np.clip((y-1.248)/.144,0.,1.)*np.clip((1.559-y)/.096,0.,1.)*np.clip((z-.033)/.066,0,1)
    pts[:,2]+=.027*wrap**2*(3-2*wrap)*np.clip((x+.11)/.149,.03,1)
    M.set(a["POSITION"],pts)
   if mat=='Choli':
    from pleat import ease_cap
    ease_cap(M,p)
  for mat in M.j['materials']:
   if mat['name']=='Drape':
    swatch={'SitaForest':'bd5720','FalseSita':'8b0b37','SitaCourtyard':'046762','SitaQueen':'26376c'}
    mat['pbrMetallicRoughness']['baseColorFactor']=[*tint(swatch[part]),1.]

def adorn(M,name,frame):
 part=M.edition
 sys.path.append(str(src.parent))
 if name=='Sita':
  from silhouette import belt
  from forelock import wisp
  wisp(M,frame,part in ('FalseSita','SitaForest'))
  from mallika import flowers
  belt(M)
  if part in ('SitaQueen','SitaCourtyard'):
   flowers(M,frame)
  if part=='SitaCourtyard':
   from mala import mala
   mala(M)
  if part=='SitaForest':
   from fruit import gathered
   gathered(M)
  if part=='SitaQueen':
   from coronation import pair
   pair(M,frame,dict(name=part))
   from dipa import deepam
   deepam(M)
 else:
  if part in ('RamaGroom','RamaKing'):
   from jewels import princes
   princes(M,name,frame)
   from coronation import pair
   pair(M,frame,dict(name=part))
   from wreath import jaymala
   jaymala(M,part,frame)
  elif part=='LakshmanaForest':
   from jewels import princes
   princes(M,name,frame)
   from dhanush import dhanush
   dhanush(M,name)
  else:
   from tailor import decorate
   decorate(M,name,frame)

def glance(part,t,natural):
 if part=='RamaGroom':
  return curve([(0,3.,16.,3.),(1.76,4.,19.,1.),(2.56,4.,19.,1.),(3.68,17.,.1,-.7),(4.342,16.,.1,-.7),(5.9,2.,-8.,-2.3),(7.687,1.,-9.,-2.4),(9.6,3.,16.,3.)],t)
 if part=='RamaKing':
  return curve([(0,1.,-.3,-.7),(1.16,2.,-8.4,-1.8),(2.55,5.,-12.,-.3),(3.49,1.5,11.,-.7),(4.97,1.,14.,-.8),(6.47,-2.7,1.,1.1),(8.71,2.,-2.,.2),(9.6,1.,-.3,-.7)],t)
 if part=='LakshmanaForest':
  return curve([(0,1.,18.,-1.),(1.54,-2.1,27.,1.4),(2.55,-2.,28.,1.),(3.56,1.,52.,-2.),(4.99,2.,52.,-2.),(6.12,1.,36.,-.4),(7.78,3.,-11.,-3.),(9.6,1.,18.,-1.)],t)
 if part=='FalseSita':
  return curve([(0,12.1,8.,6.),(1.5,-1.9,12.9,-5.3),(2.7,-1.7,13.,-5.4),(3.44,1.,-12.,-2.2),(4.947,.2,-16.,-2.9),(6.791,9.,3.,5.1),(8.34,12.3,7.,6.),(9.6,12.1,8.,6.)],t)
 if part=='SitaCourtyard':
  return curve([(0,6.,6.,3.6),(1.61,-1.1,13.1,-3.9),(2.46,-.49,13.,-4.),(3.97,17.9,10.,-4.5),(5.19,16.7,2.,-3.3),(6.78,2.6,-11.,2.4),(7.81,1.3,-13.,3.87),(9.6,6.,6.,3.6)],t)
 return natural
def gesture(rig,t,high,part):
 if part=='SitaCourtyard':
  from mala import threading
  threading(rig,t)
 elif part=='FalseSita':
  recoil(rig,t)
 elif part in ('SitaQueen','SitaForest'):rig.lotus=offering(rig,t)
 elif part.endswith('Forest'):rig.shot=archery(rig,t,high)
 elif part=='RamaGroom':namaste(rig,t)
 elif part=='RamaKing':abhaya(rig,t)

def expression(part,t,row):
 if part in ('RamaGroom','RamaKing'):
  bow=pulse(t,2.13,3.99,5.6)
  smile=pulse(t,4.45,6.618,9.43)
  soft=.157+.078*smile if part=='RamaKing' else .297+.153*smile-.125*bow
  row.update(Welcome=soft*.885,Smile=soft,LookLeft=.004,LookRight=.017,LookDown=.085+.175*bow,Focus=.037,Steady=.078,Squint=.141+.089*smile,mouthSmileLeft=.056+.045*smile,mouthSmileRight=.084+.059*smile,cheekSquintLeft=.074+.126*smile,cheekSquintRight=.061+.148*smile,browDownLeft=.031,browDownRight=.038,mouthPressLeft=.008,mouthPressRight=.008,jawOpen=.022+.016*smile)
  if part=='RamaGroom':row['Blink']=max(row['Blink'],ease((t-3.11)/.416)*ease((4.95-t)/.61))
 if part=='LakshmanaForest':
  row.update(LookLeft=.098,LookRight=.016,Mouth06=.0)
 if part=='SitaCourtyard':
  concentration=ease((t-2.45)/1.34)*ease((6.61-t)/1.14)
  glance=pulse(t,.37,2.12,3.06)
  row.update(Smile=.257+.151*glance-.126*concentration,Welcome=.278+.077*glance,Blink=max(pulse(t,2.73,2.82,2.981),pulse(t,5.74,5.82,5.999),pulse(t,8.62,8.727,8.897)),eyeBlinkLeft=.086+.29*concentration,eyeBlinkRight=.091+.292*concentration,LookDown=.397*concentration,LookLeft=.017*glance,LookUp=.009*glance,cheekSquintLeft=.1*glance,mouthSmileLeft=.069*glance,mouthSmileRight=.084*glance,browInnerUp=.041+.075*concentration,jawOpen=.036+.023*glance)

 elif part=='FalseSita':
  fright=pulse(t,.0,1.97,4.103)+pulse(t,3.85,4.77,6.725)
  pause=pulse(t,2.52,3.55,4.443)
  row.update(Blink=max(pulse(t,2.73,2.82,2.981),pulse(t,5.74,5.82,5.999),pulse(t,8.62,8.727,8.897)),Loss=.277+pause*.143,Concern=.25+.16*fright,Smile=.0,Welcome=0.,mouthSmileLeft=.0,mouthSmileRight=.0,browInnerUp=.416+.157*fright,browDownLeft=.116,browDownRight=.174,eyeWideRight=.159*fright,eyeWideLeft=.154*fright,mouthFrownLeft=.164,mouthFrownRight=.14,jawOpen=.043+.183*fright,LookDown=.13*(1.-fright),LookUp=.066*fright,LookRight=.13*pause,Squint=.147*(1.-fright))
 elif part=='SitaForest':
  row.update(Welcome=.312,Smile=.377,cheekSquintRight=.128,cheekSquintLeft=.107,eyeBlinkLeft=.081,eyeBlinkRight=.069)
 elif part=='SitaQueen':
  row.update(Smile=.261,Welcome=.223,Steady=.102,mouthDimpleRight=.064,jawOpen=.039,cheekSquintRight=.081,cheekSquintLeft=.07,LookLeft=.019,Squint=.114)

def recoil(rig,t):
 up=pulse(t,.24,2.7,8.37)
 start=pulse(t,.16,1.46,4.56)
 for s,d in [('l',1),('r',-1)]:
  if d<0:
   pos=np.array([-.076+.012*up,1.294+.054*up,.206+.012*up+.009*pulse(t,3.14,4.57,6.19)-.015*pulse(t,6.41,7.867,9.6)])
   wrist=euler(-1.,-6.-6.*up-5.*start,38.+8.*start)
  else:
   pos=np.array([.064-.015*up,1.149+.032*start,.162-.005*up])
   wrist=euler(-5.,-2.8,-3.-6.*up)
  rig.arm(s,pos,[d*.197,1.042,.108])
  rig.orient('hand_'+s,mul(mul(wrist,euler(-78.,0.,180.)),rig.rest['hand_'+s][1]))
  grip(rig,s,.069+.018*start)
  for i,key in enumerate(['index','middle','ring','pinky']):
   rig.turn(key+'_01_'+s,euler(-3.1+1.73*i,d*(1.65-i)*3.19,.0))
  for j in range(3):
   bone=f'thumb_0{j+1}_{s}'
   rig.rot[bone]=rig.orig[bone]
   end='thumb_0'+str(j+2)+('_leaf' if j==2 else '')+'_'+s
   axis=mul(wrist,euler(-78.,0.,180.))
   dr=np.array([[.044,-.007,.035],[.071,-.002,.05],[.096,.002,.059]][j])*[d,1,1]
   rig.align(bone,end,pos+rotate(axis,dr))

def namaste(rig,t):
 rise=ease((t-1.749)/1.38)*ease((7.727-t)/1.466)
 bow=pulse(t,2.97,3.96,5.17)
 gaze=np.sin(t*pi/4.8)
 for side,d in [('l',1),('r',-1)]:
  # Start at the breastbone. With hands held down by the belt the wrists
  # had to fold through a right angle to make the fingertips meet.
  h=np.array([d*(.0206+.0006*(1-rise)),1.25+.080*rise+.038*bow,.297-.022*rise+.009*bow])
  h[1]+=.005*gaze
  rig.arm(side,h,[d*(.398+.041*rise),1.024,.052])
  coord=mul(euler((1.-rise)*23.+8.-2.*bow,0.,0.),euler(0.,180.,d*90.))
  rig.orient('hand_'+side,mul(coord,rig.rest['hand_'+side][1]))
  grip(rig,side,.052)
  for idx,p in enumerate([[.041,-.005,.038],[.069,-.007,.045],[.094,-.009,.047]]):
   key=f'thumb_0{idx+1}_{side}';end=f'thumb_0{idx+2}'+('_leaf' if idx==2 else '')+'_'+side
   rig.align(key,end,h+rotate(coord,np.asarray(p)*[d,1.,1.]))
def abhaya(rig,t):
 up=ease((t-.861)/1.04)*ease((7.6-t)/1.261)
 flick=.5-.5*cos(t*pi/4.8)
 for s,d in [('l',1),('r',-1)]:
  if s=='r':
   low=np.array([-.314,.992,.196])
   pos=(1.-up)*low+up*np.array([-.317-.032*flick,1.375+.04*flick,.312])
   angle=blend(euler(0.,36.,55.),mul(euler(8.,-13.,-87.),euler(-90.,0.,0.)),up)
   grip_amount=.341-.275*up
  else:
   pos=np.array([.146+.013*flick,1.075-.015*flick,.165])
   angle=mul(euler(0.,3.,21.),euler(-64,191,0.))
   grip_amount=.269+.054*flick
  rig.arm(s,pos,[d*.537,.994,-.161])
  rig.orient('hand_'+s,mul(angle,rig.rest['hand_'+s][1]))
  grip(rig,s,grip_amount)
  if s=='r':
   for k,u in zip(['index','middle','ring','pinky'],[-6.,-3.,1.,6.]):
    rig.turn(k+'_01_r',euler(0,0,u*up))
   for i,w in enumerate([[.038,.018,.022],[.067,.035,.026],[.087,.051,.031]]):
    start=f'thumb_0{i+1}_r';end=f'thumb_0{i+2}'+('_leaf' if i==2 else '')+'_r'
    rig.align(start,end,pos+w,up)
