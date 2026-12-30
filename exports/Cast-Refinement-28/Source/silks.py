"""Layered ceremonial cloth and goldwork for Videha, Kosala, Lanka and the deities."""
from raj import *
from locks import sample
# over-shoulder side, second panel, terminal length and extent
CUT={
 'Prince':(-1,0,.598,.066),'Guest02':(1,0,.642,.072),
 'Janaka':(-1,1,.824,.069),'Dasharatha':(1,2,.966,.079),
 'Vibhishana':(-1,1,.617,.057),'Suparshva':(1,1,.688,.072),
 'Bharata':(-1,0,.692,.063),'Shatrughna':(1,0,.571,.048),'BharataRegent':(-1,0,.662,.059),
 'Tumburu':(-1,0,.671,.082),'Mainaka':(-1,2,.697,.069),'Ocean':(1,1,.873,.073),
 'Matali':(-1,0,.586,.053),'Indra':(1,2,.782,.069),'Brahma':(-1,1,.981,.067),'Agni':(1,2,.641,.057)}
def silk(M,r,wrap=None):
 name=r['name']
 if name not in CUT and wrap is None:return
 side,other,fall,half=CUT[name] if wrap is None else wrap[:4]
 hide_part(M,{'MalaThread','Rudraksha','CourtSilk','HouseholdMantle','RoadIndigo'})
 mats=colours(M,r['gem'],r['skirt'])
 old,gold,light,stone,band,lining=mats
 sage=wrap is not None
 teacher=name in ('Vishvamitra','Vasishtha','Parashurama')
 hunter=name in ('Prince','Guest02') or sage
 if sage:accent,mark=r['skirt'],'sun'
 elif hunter:accent,mark=('1f5b44','sun') if name=='Prince' else ('27445b','leaf')
 else:style,height,metal,accent,mark,hairstyle,locks,chin=court[name]
 pearl=M.material('Pearl white',tint('f5e7c5'),.21,.316)
 cord=M.material('Embroidered cord',tint('9e5724'),.562,.433)
 under=M.material('Forge | silk',tint(accent),.21,.553)
 plain=name=='BharataRegent' or sage
 if sage:
  cord=M.material('Sage | woven border',tint(wrap[4]),.094,.617)
  under=M.material('Sage | dyed linen',tint(r['sash'])*.713,.024,.773)
  seed=M.material('Sage | prayer wood',tint('72351f'),.084,.463)
  grain=M.material('Sage | worn seeds',tint('944520'),.111,.476)
  brass=M.material('Sage | copper spacers',tint('ce8442'),.48,.342)
 from court_fit import PRINCES
 tailored=name in PRINCES or hunter
 if tailored:
  # The wide new band replaces the older triangular waist binding.
  hide_part(M,{'RoadJourneyBrocade'})
 hefty=r['body'] in ('dasharatha','janaka')
 # Follow each character's chest profile, falling forward with the belly of the older kings.
 depth=.204 if hefty else .154
 width=.175 if hefty else .163
 from conform import Surface
 body=Surface(M).prepare()
 layers=[]
 g=Metalwork(M)
 for panel in range(1+(other>0)):
  cloth=Metalwork(M)
  material=M.material('HouseholdMantle' if panel else 'RoadIndigo',tint(r['skirt'] if panel else r['sash']),.14,.603,fit/'silk-leaf.webp')
  sign=side if not panel else -side
  across=(not panel and name not in ['Dasharatha','Indra','Mainaka','Agni']) or (panel and other==2)
  behind=.131 if hefty else .117
  # From the bottom of the train at the back, over the shoulder and down past the belt.
  alt=.983-fall*.316
  curve=[(.241,.578,-.265),(.196,.859,-.237),(.177,1.148,-.204),(.156,1.423,-behind-.033),(.149,1.548,-.085),(.149,1.574,.012),
    (.142,1.528,.096),(.131,1.456,depth*.809),(.093 if across else .147,1.357,depth*1.02),(-.014 if across else .167,1.233,depth*1.111)]
  if across:
   curve+=[(-.091,1.141,depth*1.08),(-.144,1.052,depth*.88),(-.146,.993,depth*.73),(-.14,.957,depth*.62)]
  else:
   curve+=[(.165,1.073,depth*1.07),(.174,.976,depth*.987),(.179,alt+.091,depth*1.06),(.201,1.538-fall,depth*1.16)]
   curve[-2]=(.179,(.976+1.538-fall)*.5,depth*1.081)
  if teacher:
   settle=.014 if name=='Parashurama' else .006
   def rest(x,y,z):
    if y>1.22:x-=settle
    if y<1.45 and z<0:z+=.057 if y<1.21 else .014
    return x,y,z
   curve=[rest(*p)for p in curve]
  steps=83;span=39
  U=np.linspace(0,1,steps)
  axis=sample(np.array(curve),U)
  out=norm(np.cross(np.gradient(axis,axis=0),[1,0,0]))
  across_vec=norm(np.cross(out,np.gradient(axis,axis=0)))
  def layout(i,y):
   v=y*2.-1.
   w=half*(1.-.291*panel)*(.846+.368*abs(U[i]-.415)*2.)
   increase=1.-.411*U[i] if across else 1.
   wave=.0068*cos(11.78*v+3.5*U[i])+.0025*sin(19*v-4.12*U[i])
   bead=.003*cos(28*v-U[i]*2.4)
   depth1=.009+.009*panel+wave+bead-.024*v*v*max(0.,U[i]-.524)
   p=axis[i]+out[i]*depth1+across_vec[i]*(w*v*increase)
   p[0]*=sign
   x,y,z=p
   if 1.376<y and i<45:
    elevation=body.shoulder(x,z)
    if elevation>1.402:
     weight=np.clip((y-1.441)*14.,0,1)
     target=elevation+(.011 if tailored else .018)+wave+.004*panel-.11*max(0,abs(x)-.193)
     p[1]=p[1]*(1-weight)+target*weight
   if i>34 and z>.064 and 1.058<y:
    face=body.forward(x,y)
    if face>0.:
     target=face+(.015 if tailored else .022)+.009*panel+wave
     mix=np.clip(min((y-1.058)*10.,(z-.064)*10.),0,1)
     p[2]=z+(max(target,z-.038)-z)*mix
   if not across and i>61:
    p[0]+=(.027*sin(v*1.16+U[i]*14)+.031*v)*sign*(U[i]-.71)*3.3
    p[2]+=.023*cos(v*5+U[i]*25)*max(0,(U[i]-.69)*3.)
   p[1]+=.018*v**2*((1.-U[i])**6+U[i]**6)
   if tailored and across and i>50 and y<1.156:
    # Turn the hem under the top fold of the belt. Leave the drape
    # supported on the hip above it, and hide the cut end inside.
    u=np.clip(((1.053 if hunter else 1.065)-y)/.050,0.,1.)
    v1=np.clip((1.152-y)/.080,0.,1.)
    k=np.hypot(p[0]/(.194 if other else .184),(p[2]-.034)/((.146 if hefty else .116)+.006*other))
    radius=(1.249-.417*u*u*(3.-2.*u)) if hunter else (1.109-.325*u*u*(3.-2.*u))
    fit=1.+v1*v1*(3.-2.*v1)*(radius/max(k,.12)-1.)
    p[0]*=fit
    p[2]=.034+(p[2]-.034)*fit
    p[1]+=.016*u
   return p
  arr=np.array([[layout(i,y)for y in np.linspace(0,1,span)] for i in range(steps)])
  if sage:
   # Draw the loose panel inward at the upper arm. Let the side of the
   # shoulder rotate under its edge as the hand rises in blessing.
   from Principals.proportions import ramp
   for i,row in enumerate(arr[11:],11):
    for j,p in enumerate(row):
     u=j/(span-1)
     if panel:
      tuck=.043-.022*ramp(p[1],1.416,1.515) if teacher else .043
      p[0]-=sign*tuck*ramp(p[1],1.04,1.343)
      p[2]+=.018*ramp(abs(p[0]),.076,.17)*ramp(p[1],1.314,1.431)*ramp(i,25,36)
     if i>32 and p[2]>.03:
      face=body.forward(p[0],p[1])
      lift=ramp(p[1],1.041,1.097)*ramp(p[2],.03,.07)
      relief=.0053*cos(23.56*u+3.5*U[i])+.0019*sin(38.*u-4.12*U[i])
      p[2]+=max(.0,face+.019+.007*panel+relief-p[2])*lift
      if name=='Father':
       p[2]+=.045*ramp(p[1],1.031,1.086)*(1.-ramp(p[1],1.192,1.309))
      if panel:
       p[2]+=max(0.,.208+relief-p[2])*ramp(p[1],.997,1.092)*(1.-ramp(p[1],1.175,1.262))
     if not panel and i>43 and p[1]<1.119:
      p[0]*=1.-.07*(1.-ramp(p[1],1.066,1.119))
  if tailored:
   if hefty or name in GODS:
    # The tightened waistband sits on a different curve from the abdomen.
    # Carry the crossed panel over that curve and turn it under the belt lip.
    # Keep the free panel in front of the fold as it falls over the hip.
    from Principals.proportions import ramp
    for i in range(28,steps):
     for j,p1 in enumerate(arr[i]):
      x,y,z=p1
      if z<.035 or y<1.013:continue
      u=j/(span-1)
      if not across:
       # Carry the loose panel in front of the crossed one. Both can sit
       # against the chest above the crossing, then separate at the belt.
       bridge=(.243 if hefty else .201)-.264*max(0.,abs(x)-.096)+.0037*cos(23.56*u+3.5*U[i])
       lift=ramp(y,1.012,1.096)*(1.-ramp(y,1.203,1.29))
       p1[2]+=max(0.,bridge-z)*lift
       z=p1[2]
      clearance=.023+.005*panel+.0041*cos(23.56*u+3.5*U[i])+.0023*sin(38*u-4.12*U[i])
      face=body.forward(x,y)
      if face<=0.:continue
      turn=ramp(y,1.026,1.059) if across else 1.
      p1[2]+=max(0.,face+clearance-z)*turn*ramp(z,.035,.071)
   # Draw the train straight down behind the shoulder. Round the turn
   # at the collar across the full panel including its embroidered edges.
   arr[:29,:,0]-=sign*np.linspace(.045,.0,29)[:,None]
   arr[:29,:,2]+=np.linspace(.049,.0,29)[:,None]
   if teacher:
    # The rear selvedge hangs from the shoulder blade. Keeping it
    # inboard of the arm lets the raised hand pass in front of it.
    x,y,z=arr[:27].transpose(2,0,1)
    x-=.041*sign*ramp(abs(x),.076,.206)*ramp(y,.91,1.312)*(1.-ramp(y,1.373,1.483))
   for _ in range(7):
    arr[18:45]=.5*arr[18:45]+.25*(arr[17:44]+arr[19:46])
   for row in arr[23:(45 if hefty else 38)]:
    for v in row:
     level=body.shoulder(v[0],v[2])
     v[1]=max(v[1],level+(.012 if hefty else .0064))
   if sage:
    # Spread the turn around the acromion. Support the hem from the
    # neighbouring warp threads so the corner will not stand upright.
    for _ in range(10):
     cross=arr[19:48]
     cross[:,1:-1]=.58*cross[:,1:-1]+.21*(cross[:,:-2]+cross[:,2:])
     cross[:,0]=.74*cross[:,0]+.26*cross[:,1]
     cross[:,-1]=.74*cross[:,-1]+.26*cross[:,-2]
     arr[19:48]=.58*arr[19:48]+.21*(arr[18:47]+arr[20:49])
  for _ in range(4):
   arr[1:-1]=.5*arr[1:-1]+.25*(arr[:-2]+arr[2:])
   arr[:,1:-1]=.7*arr[:,1:-1]+.15*(arr[:,:-2]+arr[:,2:])
  if sage:
   # Project *after* smoothing. Averaging around the convex cap takes
   # the middle of the linen down through the shoulder on thin actors.
   reach=arr[18:49]
   x,y,z=reach.transpose(2,0,1)
   level=np.array([[body.shoulder(p[0],p[2])for p in row] for row in reach])
   support=np.maximum(0.,np.minimum(.034,level+.0097-y))
   support*=ramp(y,1.413,1.473)*ramp(abs(x),.056,.087)
   for _ in range(7):
    pad=np.pad(support,1,mode='edge')
    support=np.maximum(support,.264*(pad[:-2,1:-1]+pad[2:,1:-1])+.223*(pad[1:-1,:-2]+pad[1:-1,2:]))
   reach[:,:,1]+=support
   if teacher:
    # Round the selvedge onto the shoulder's slope without pushing
    # the innermost panel into the side of the neck.
    outer=ramp(abs(x),.095,.192)*ramp(y,1.39,1.482)
    reach[:,:,1]-=np.minimum(.038,np.maximum(.0,y-level-.006))*outer*.89
    for _ in range(6):
     reach[1:-1]=.56*reach[1:-1]+.22*(reach[:-2]+reach[2:])
     reach[:,1:-1]=.66*reach[:,1:-1]+.17*(reach[:,:-2]+reach[:,2:])
   if hasattr(M,'sash'):
    # The second panel needs to lie on the slope of the shoulder.
    # Round the raised corner of its selvedge towards the sleeve.
    x,y,z=reach.transpose(2,0,1)
    outer=ramp(abs(x),.159,.217)*ramp(y,1.382,1.486)
    reach[:,:,1]-=np.minimum(.043,np.maximum(.0,y-level-.008))*outer*.74
    for _ in range(5):
     reach[1:-1]=.56*reach[1:-1]+.22*(reach[:-2]+reach[2:])
     reach[:,1:-1]=.66*reach[:,1:-1]+.17*(reach[:,:-2]+reach[:,2:])
    if panel:
     # Clear the full width of the belt along the hanging edge.
     for row in arr[45:]:
      for p in row:
       extra=ramp(p[1],.867,.978)*(1.-ramp(p[1],1.096,1.184))
       p[2]+=max(.0,.199-.18*abs(p[0])-p[2])*extra
  if name=='Sumantra' and panel:
   # Carry the loose outer edge around the sash and under the left
   # hand. The inner edge still covers the red diagonal at the belt.
   x,y,z=arr[45:].transpose(2,0,1)
   fall=ramp(y,.832,.981)*(1.-ramp(y,1.138,1.294))
   z-=(.077*ramp(x,.126,.218)+.124*np.maximum(x-.176,0.))*fall
  layers.append(arr.reshape(-1,3))
  def point(i,y):return arr[i,int(round((span-1)*y))]
  open_sheet(cloth,material,arr)
  skin(M,cloth,'Uttariya')
  attributes=M.j['meshes'][0]['primitives'][-1]['attributes']
  coords=np.array([[(u,v) if not panel else (v,u)for v in np.linspace(0,1,span)]for u in U]).reshape(-1,2)
  attributes['TEXCOORD_0']=M.put(coords)
  for x in (0.,.045,.955,1.):
   g.wire(cord if plain else old if x==0 or x==1 else gold,[point(i,x)for i in range(steps)],.0023 if x==0 or x==1 else .00125)
  if not across:
   for j in range(15):
    p=point(steps-1,(j+.5)/15)
    arc(g,under if j%3 else old,[p,p+[.0,-.022,.004],p+[.005,-.028,.003],p+[.005,-.057,.002]],[.0015,.0026,.004,.001],7,13)
  if not plain:
   p=point(45,.49)+[0,.016,.006]
   badge(g,mats,p,.03,mark)
 if other==2:
  cloak=Metalwork(M)
  lining=M.material('HouseholdMantle',tint(accent),.082,.681,fit/'silk-star.webp')
  def point(u,v):
   if (hefty and tailored) or name in GODS:
    # Round the cape over the scapulae, close to the woven panels.
    edge=abs(u)
    fold=.017*cos(18*u+v*2.)-.009*sin(8*u+v*6.)
    # Hide the short end of the cape's gold wire under the shoulder.
    pin=edge**6*(1.-v)**6 if name=='Dasharatha' else 0.
    return [(.172+.146*v-.029*pin)*u,
            1.502-.173*(1.-u*u)*(1.-v)-v*(1.143-.073*u*u)-.051*edge**9*(1.-v)+.022*pin,
            -.12-.173*v+fold*(.48+.52*v)+.035*edge**6*(1.-v)-.047*pin]
   return [(.21+.139*v)*u,1.545-.208*(1.-u*u)*(1.-v)-v*(1.11-.081*u*u),-.172-.18*v+.023*cos(18*u+v*2.)-.011*sin(8*u+v*6.)]
  arr=np.array([[point(u,v)for u in np.linspace(-1,1,57)]for v in np.linspace(0,1,43)])
  open_sheet(cloak,lining,arr)
  skin(M,cloak,'Kingly mantle')
  coords=np.array([[(u,v)for u in np.linspace(.0,1,57)]for v in np.linspace(0,1,43)]).reshape(-1,2)
  M.j['meshes'][0]['primitives'][-1]['attributes']['TEXCOORD_0']=M.put(coords)
  for x in (-1.,-.966,.966,1.):
   g.wire(old,[point(x,v)for v in np.linspace(0.,1.,45)],.0039)
 # Open neck garlands with drop pearls, a centred pectoral and wide sash.
 garment=np.vstack(layers)
 for j in range(len(wrap[5]) if sage else 2 if plain or hunter else 3):
  if name=='Janaka' and j==0:continue
  down=[.121,.163,.229][j]
  if sage:down=wrap[5][j]
  elif hunter:down=[.112,.196][j] if name=='Prince' else [.147,.228][j]
  if name in ['Suparshva','Brahma','Ocean']:down+=.081
  if name=='Shatrughna':down*=.926
  def necklace(t):
   p=abs(sin(t))**1.21
   x=(.101+j*.013)*sin(t)*(1.-.493*p**5)
   y=1.573-down*(1.-p)-.053*(1-p**2)
   z=body.forward(x,y)+.011+.003*j
   fabric=garment[(abs(garment[:,0]-x)<.011)&(abs(garment[:,1]-y)<.015),2]
   if len(fabric):z=max(z,float(fabric.max())+.008)
   return np.array([x,y,z])
  ps=np.array([necklace(t)for t in np.linspace(-1.58,1.58,125)])
  for _ in range(13):
   ps[1:-1]=.55*ps[1:-1]+.225*(ps[:-2]+ps[2:])
  if tailored:
   from court_fit import thread
   ps,division=thread(M,name,j,down)
  def necklace(t):
   q=(t+1.58)/3.16*(len(ps)-1)
   return np.array([np.interp(q,np.arange(len(ps)),ps[:,i])for i in range(3)])
  g.wire(under if plain else old,[necklace(t)for t in np.linspace(-1.58,1.58,67)],.00324)
  half_count=23+j*3 if name in ('Janaka','Vibhishana','Shatrughna') else 29+j*4
  if tailored:half_count=division
  arc_end=1.58 if tailored else 1.49
  for i,t in enumerate(np.linspace(-arc_end,arc_end,half_count*2+1)):
   pt=necklace(t)
   rad=.005+.0011*cos(t)**2
   m1=cord if plain else pearl if j==1 else gold
   if sage:
    m1=seed if i%3 else grain
    if (i-half_count)%9==0:m1=brass
    if i==half_count:
     g.oval(seed,pt+[0,-.013,.003],[.0091,.0109,.0091],11,8)
     g.oval(brass,pt+[0,-.023,.003],[.0043,.003,.0043],9,6)
    elif m1!=brass:
     g.oval(grain if m1==seed else seed,pt+[0.,.0008,.0051],.00178,6,5)
   g.oval(m1,pt,rad,8,5)
   decoration=((i-half_count)%4==0 and pt[2]>.06) if tailored else i%4==1
   if decoration and j!=1 and not plain:
    g.oval(old,pt,[rad*1.61,rad*1.862,rad],10,6)
    g.oval(stone,pt+[0,0,.005],[rad,rad*1.34,rad*.784])
   if j==2 and cos(t)>(.865 if tailored else .69) and i%3==1 and not plain:
    g.oval(gold,pt+[0,-.009,0],[.003,.008,.004])
    g.oval(pearl,pt+[0,-.018,0],[.004,.007,.004])
 if not plain:
  p=necklace(0)
  badge(g,mats,p+[0,.0,.009],.043 if other else .033,mark)
  for i in range(-2,3):
   base=p+[.009*i,-.033+.002*i*i,.014]
   g.wire(old,[base,base+[0,-.018,.0]],.0016)
   g.oval(pearl,base+[0,-.021,.0],[.0043,.0087,.0043],10,6)
 def waist(t,u):
  if hasattr(M,'sash'):return M.sash.point(t,u)
  d=.0031*cos(3*pi*u)
  k=1.-.081*(u-.17)+.046*sin(u*pi)
  taper=.146 if hefty else .116
  if hefty and tailored:
   taper+=.017+.004*u
   k+=.049*u*u
  frac=.972 if name in ('Bharata','Shatrughna','BharataRegent','Tumburu') else 1.
  if hunter:
   # The archer's tunic is wider at both the belly and the gathered
   # trousers. Match the two lips of the band to those separate sections.
   b=.195+.007*cos(2*pi*u)+d
   d1=.127+.008*cos(2*pi*u)+.003*u+d
   if sage:
    b+=.003*other-.008-.012*u
    if name in ('Bharadvaja','Agastya','Vasishtha'):b+=.009*(1.-u)
    d1+=.009*u+.003*other
    if teacher:
     lip=u*u
     forward=.5+.5*cos(t)
     cut=.011 if name=='Vasishtha' else .017
     d1-=lip*(.023*(1.-forward)+cut*forward)
     b-=.005*lip
     if name=='Parashurama':b+=.004*(1.-u)
    if name=='Father':d1+=.012*u
    b+=.0023*sin(2.*pi*u+2.*t)
   return np.array([b*sin(t),.959+.107*u-.006*cos(t),.028+d1*cos(t)])
  return np.array([((.191+.003*other+d)*k*frac)*sin(t),.966+.096*u-.012*cos(t),.034+(taper+.006*other+d)*cos(t)*k])
 ts=np.arange(64)*pi/32
 q=np.array([[waist(t,u)for t in ts]for u in np.linspace(0.,1.,18)])
 g.grid(under,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
 for u in [0.,1.]:
  def fold(t,v):
   p=waist(t,u)
   return p*np.array([1.-.27*v,1.,1.-.32*v])+np.array([0.,(.009 if u==1. else -.009)*sin(pi*v),.0])
  surface=np.array([[fold(t,v)for t in ts]for v in np.linspace(0,1,8)])
  g.grid(under,surface,norm(np.cross(np.roll(surface,-1,axis=1)-surface,np.gradient(surface,axis=0))))
 for u in (.017,.083,.193,.749,.927,.99):
  g.wire(cord if plain else gold,[waist(t,u)for t in np.linspace(-pi,pi,73)],.0029)
 if sage:
  for j in [0,1]:
   g.wire(seed if j==0 else cord,[waist(t,.316+.15*j+.082*sin(2*t+j))for t in np.linspace(-pi,pi,105)],.0041)
  a=.638*side
  for j in [-1.,1.]:
   p=waist(a,.351)+[j*.004,0,.008]
   arc(g,under,[p,p+[.009*j,-.016,.021],p+[.029*j,-.057,.028],p+[.025*j,-.119+.022*j,.037]],[.008,.006,.006,.004],8,18)
   g.oval(brass,p+[.025*j,-.118+.022*j,.037],.006,9,6)
 elif not plain:
  for t in np.linspace(-1.51,1.51,23):
   p=waist(t,.5)
   g.oval(old,p,[.011,.017,.01],10,6)
   g.oval(light,p+[.007*sin(t),0,.007*cos(t)],.006,9,6)
  badge(g,mats,waist(0,.5)+[0,0,.017],.05,mark)
 skin(M,g,'Pectoral and waistband')
 from conform import inherit
 inherit(M,M.j['meshes'][0]['primitives'],blend=tailored and (hefty or hunter))
