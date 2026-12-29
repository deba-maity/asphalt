"""Folded lengths, a loose border with tassels, and a cinched, tied cloth bundle."""
from atelier import *
from couture import open_sheet
from armour import arc
from locks import sample
def bolts(M,g,r,trim,muted):
 spec={
 'Dyer':['243351','6c2343','2a696b','e88c29'],
 'Anasuya':['b78449','ddba76','f1deb3','98462c'],
 'IslandDyer':['7b2334','c37025','e4ad55','214865']}[r['name']]
 mats=[M.material('Dyed thread '+str(i),tint(x),.031,.64)for i,x in enumerate(spec)]
 rng=np.random.default_rng(r['var'])
 # Each long fold turns back on itself. Give every corner a soft crease.
 for j in range(4):
  h=-.048+.0273*j
  w=.165-.002*j
  def vert(u,v):
   x=w*u+.011*sin(2.36*j)
   z=.089*np.tanh(4.9*np.sin(v))*1.081
   y=h+.0162*np.tanh(2.66*np.cos(v))
   z+=.0051*sin(5.2*u+j)-.0037*cos(13.*u-.59*j)
   y+=(.024-.0031*j)*u*u+.0038*sin(7.42*u-.21*j)+.0027*sin(14.*u+.6*v)
   z+=.005*cos(6.*v+.496*j)
   y-=.086*z*z
   return np.array([x,y,z])
  theta=np.arange(36)*pi/18
  grid=np.array([[vert(u,v)for v in theta]for u in np.linspace(-1.,1.,47)])
  n=norm(np.cross(np.gradient(grid,axis=0),np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1)))
  if n[len(grid)//2,0,1]<0:n=-n
  g.grid(mats[j],grid,n)
  for s in [-1.,1.]:
   for p in [.841,.901,.99]:
    g.wire(trim if p!=.901 else muted,[vert(s*p,v)for v in np.linspace(0,2*pi,56)],.0016,6)
   cap=grid[0 if s<0 else -1]
   # Roll the selvage over the visible end. Keep this edge attached to
   # the tube along its full perimeter even when the corner sags.
   middle=cap.mean(0)
   layers=[]
   for f in (0.,.17,.34,.51,.71,.87,.996):
    row=middle+(cap-middle)*[1.,1.-f,1.-.81*f*f]
    row[:,0]+=s*(.0016*sin(pi*f)+.00047*sin(5.*pi*f))
    row[:,1]+=.00092*np.sin(44.*row[:,2]+j)*f
    layers.append(row)
   panel=np.array(layers)
   normals=norm(np.cross(np.gradient(panel,axis=0),np.roll(panel,-1,axis=1)-np.roll(panel,1,axis=1)))
   if normals[3,:,0].mean()*s<0:normals=-normals
   g.grid(mats[j],panel,normals)
 # Draped end folds forward over the armful of cloth. Horizontal tension
 # relaxes toward the hem and resolves into twisted pairs of tassels.
 post=np.array([[-.047,.056],[.037,.058],[.082,.055],[.106,.044],[.117,.001],[.116,-.061],[.132,-.105],[.133,-.149]])
 guide=sample(post,np.linspace(.0,1.,47))
 def hem(t,i):
  f=i/46.
  z,y=guide[i]
  x=.015+.101*t-.041*f*f
  z+=.006*cos(3.*pi*t+.66*f)+.008*sin(12*t+f)*f+.008*t
  y+=.010*t*t-.011*t*f+.006*sin(t*pi*2.+.91*f)*f
  y+=.0028*sin(4.7*t)*max(.0,1.-3.*f)
  return np.array([x,y,z])
 grid=[[hem(t,i) for t in np.linspace(-1.,1.,41)]for i in range(47)]
 open_sheet(g,mats[3],grid)
 for d in (-1.,1.):
  for u in [1.,.957,.87]:
   g.wire(trim if u==1. else muted,[hem(u*d,i) for i in range(47)],.0022 if u==1. else .0013,6)
 for k in (37,38,41,44,46):
  g.wire(trim if k%2 else muted,[hem(t,k)for t in np.linspace(-1,1,63)],.0018,6)
 # Lay fine thread along the actual hanging sheet at fractional rows.
 def stitch(t,index):
  lo=int(index)
  return hem(t,lo)*(lo+1.-index)+hem(t,lo+1)*(index-lo)+[0,0,.0011]
 def line(mat,pairs,width=.00086):
  g.wire(mat,[stitch(x,k)for x,k in pairs],width,5)
 if r['name']=='Anasuya':
  # Lotus sprays on the gifted silk, with an ivory eye in each flower.
  for u in (-.54,.0,.54):
   petals=7 if u==.0 else 5
   for j in range(petals):
    a=j*2.*pi/petals
    path=[]
    for v in np.linspace(.0,2.*pi,21):
     h=.48-.39*cos(v)
     side=.21*sin(v)
     path.append((u+.194*(h*sin(a)+side*cos(a)),26.+3.74*(h*cos(a)-side*sin(a))))
    line(trim,path)
   g.oval(muted,stitch(u,26.),[.0036,.0036,.0018],9,5)
 elif r['name']=='Dyer':
  # Interlocked lozenges in two colours.
  for h in (24.,32.):
   for u in np.linspace(-.65,.65,5):
    for delta,thread in ((1.,mats[1]),(.55,trim)):
     a=.161*delta
     b=3.95*delta
     corners=np.array([[u-a,h],[u,h-b],[u+a,h],[u,h+b],[u-a,h]])
     line(thread,[corners[k]+t*(corners[k+1]-corners[k])for k in range(4)for t in np.arange(6)/6.]+[corners[0]])
 else:
  # Three curling breakers. The white edge follows the crest.
  for i,h in enumerate((22.5,27.9,33.3)):
   for k,mat in ((0.,mats[2]),(1.,muted)):
    line(mat,[(t,h+1.51*sin(14.*t+.75*i)+.44*sin(28.*t+1.5*i)+k) for t in np.linspace(-.83,.83,88)])
 for j in range(21):
  t=j*.1-1.
  p=hem(t,46)
  m=muted if j%2 else trim
  g.oval(m,p+[0,-.004,0],[.0034,.0043,.0034],8,5)
  h=rng.uniform(.023,.039)
  for d in [-1,0,1]:
   g.wire(mats[3] if d!=0 else m,[p,p+[.001*d,-.014,.004],p+[.003*d+.004*sin(j),-h,.003*cos(j)]],[.0014,.0022,.00023],5)
def satchel(M,g,r,trim,linen):
 rng=np.random.default_rng(279 if r['name']=='Refugee' else 672)
 base=M.material('Dyed thread bag',tint('783933' if r['name']=='Refugee' else '2c4757'),0.,.759)
 tie=M.material('Dyed thread cord',tint('97613d'),.046,.717)
 surface=np.array([[-.108,.017],[-.104,.098],[-.089,.132],[-.063,.157],[-.008,.161],[.051,.142],[.09,.102],[.127,.032],[.148,.029],[.169,.051],[.192,.052]])
 levels=sample(surface,np.linspace(.0,1.,47))
 def stitch(j,t):
  y,rad=levels[j]
  f=j/46.
  rip=sin(11.*t+2.4*f)+.51*sin(16.*t-.7*f)+.41*cos(21.*t+4.*f)
  rad+=.0061*rip*(.43+f)+.007*sin(5.*t+2.*y)
  return [.009+.033*f*f+rad*sin(t),y+.0047*rip+.023*sin(t*3)*f**7+.007*cos(2.*t),rad*.89*cos(t)+.014*sin(pi*f)]
 grid=np.array([[stitch(i,t)for t in np.arange(99)*2*pi/99]for i in range(47)])
 g.grid(base,grid,norm(np.cross(np.roll(grid,-1,axis=1)-np.roll(grid,1,axis=1),np.gradient(grid,axis=0))))
 for j in [-1.,1.]:
  for k in (0,.09,.137):
   g.wire(linen if k!=.09 else tie,[stitch(i,j*1.1+k+.43*(i/46.)**2) for i in range(44)],.0019,6)
 for i in [42,45,46]:
  g.wire(linen if i!=42 else trim,[stitch(i,t)for t in np.linspace(.0,2*pi,101)],.0023,6)
 g.wire(tie,[[.027+.044*sin(t),.127+.031*t/(6*pi),.008+.044*cos(t)]for t in np.linspace(0,6*pi,100)],.0063,9)
 for d in [-1,1]:
  arc(g,linen,[[.028,.143,.044],[.025+.076*d,.164,.056],[.028+.058*d,.13,.071],[.029,.133,.058],[.046*d,.105,.106],[.064*d,.049,.145]],[.0054,.006,.0059,.005,.004,.0023],8,32)
  g.oval(tie,[.036+d*.004,.142,.06],[.014,.009,.01],13,9)

# Fitted to the mesh on the corresponding side. Wrist (mm), frame (degrees),
# proximal finger turns and offsets for the three thumb goals (mm).
SUPPORT = {
 ('bundle','r'): ((198.33,-78.36,-34.21),(-32.94,38.66,201.60),(4.48,5.76,6.95,4.77),(-8.38,5.73,6.53)),
 ('bundle','l'): ((234.47,-73.95,-40.34),(-32.31,39.69,201.51),(13.99,12.44,12.22,6.61),(1.31,-.13,-.60)),
 ('folds','r'): ((224.48,-44.85,-42.),(-12.09,43.10,196.95),(12.18,10.76,13.84,15.14),(-7.78,7.35,-.13)),
 ('folds','l'): ((225.07,-40.71,-42.),(-8.13,43.98,197.97),(14.54,8.75,5.66,3.09),(6.66,8.02,.16))
}


def carry(rig,r,key,frame,t):
 from action import euler,rotate,inverse
 from offering import cradle
 name=r['name']
 kind='bundle' if key=='Bundle' else 'folds'
 a=t*pi/2.6
 wave=sin(a)
 lift=.5-.5*cos(a)
 if kind=='bundle':
  d=1. if name=='Refugee' else -1.
  origin=np.array([d*(.043-.024*lift),1.203+.079*lift,.315-.018*wave])
  tilt=euler(3.4-6.*lift,d*(8.-9.*wave),d*(-4.-4.*lift))
 elif name=='Anasuya':
  origin=np.array([.009*wave,1.204+.082*lift,.318+.088*lift])
  tilt=euler(4.+1.7*wave,6.*wave,-3.*cos(a))
 else:
  d=1. if name=='Dyer' else -1.
  origin=np.array([d*(.031-.05*lift),1.179+.056*lift,.293+.017*wave])
  tilt=euler(6.2+2.1*cos(a),d*(7.-5.*wave),3.7*d*cos(a))
 for side,d in [('r',-1),('l',1)]:
  wrist,angles,bend,delta=SUPPORT[kind,side]
  local=euler(angles[0],d*angles[1],d*angles[2])
  place=np.array(wrist)*[d*.001,.001,.001]
  thumb=(np.array([[-19,20,49],[-36,27,66],[-51,29,91]])+wrist+
         np.array([.24,.65,1.])[:,None]*delta)*.001
  cradle(rig,side,origin,tilt,lift,place,local,bend,thumb)
  if side=='r' and t==0.:
   rot=inverse(local)
   rig.M.j['nodes'][frame].update(translation=rotate(rot,-place).tolist(),rotation=rot.tolist())
