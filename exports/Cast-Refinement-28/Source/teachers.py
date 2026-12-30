"""Portrait direction for forest teachers and their attendants."""
from coif import *
# texture and topology, beard length (mm), beard width, hair line, crest height, split, front fall
plans={
 'Ascetic':('janaka',92,.886,'swept',246,1,6),
 'HanumanAscetic':('ketu',51,1.034,'mane',218,0,6),
 'Vishvamitra':('vishvamitra',132,1.02,'high',280,0,15),
 'Gautama':('janaka',91,.91,'swept',214,1,6),
 'Parashurama':('ketu',61,1.135,'mane',264,0,16),
 'Guest06':('vishvamitra',44,.95,'bald',0,0,17),
 'WeddingPriest':('janaka',28,.74,'braid',208,0,6),
 'Father':('vishvamitra',74,.82,'bald',0,1,10),
 'Vasishtha':('dasharatha',157,1.25,'swept',222,0,17),
 'Bharadvaja':('janaka',107,1.08,'mane',248,1,20),
 'Valmiki':('vishvamitra',169,.97,'coils',308,1,9),
 'Atri':('dasharatha',98,1.2,'coils',263,0,17),
 'Sharabhanga':('vishvamitra',102,.75,'bald',195,0,17),
 'Sutikshna':('janaka',58,.81,'swept',229,0,8),
 'Agastya':('dasharatha',131,1.18,'high',268,1,14),
 'Visitor':('janaka',115,.97,'high',231,1,11),
 'WaterPriest':('vishvamitra',74,.96,'braid',222,0,9)}
def person(spec):
 return plans.get(spec['name'])
def facepieces(q,n,it,color,plan):
 # Keep the grain on the brows, temples and jaw but replace the duplicated knot.
 x,y,z=q.T
 front=(z>.028)&(y<.128)
 keep=(front | ((y<.154)&(y>.052)&(z>.008)))
 it=it[keep[it].all(1)]
 ids,it=np.unique(it.ravel(),return_inverse=True)
 q=q[ids].copy()
 x,y,z=q.T
 ratio=plan[1]/dict(vishvamitra=82,dasharatha=44,janaka=25,ketu=27)[plan[0]]
 mask=ease((.023-y)/.041)*ease((z-.037)/.036)
 q[:,0]*=1.+mask*(plan[2]-1.)
 q[:,1]-=(ratio-1.)*np.maximum(.004-y,0.)*mask*.78
 q[:,2]+=mask*.0085
 if plan==plans['Vasishtha']:
  # Tuck the lighter underbeard into the longer curls along the jaw.
  q[:,0]*=1.-.166*mask
  q[:,2]+=.006*mask
 return q,n[ids],it.reshape(-1,3),color[ids]
def teacher(M,h,r,head):
 name=r['name']
 if name not in plans:return
 base,drop,width,style,top,split,flow=plans[name]
 c=Curl(M,dict(r,grey=min(1.,r['grey']*[.921,1.,1.064,.977][r['var']%4])))
 rnd=c.seed
 ash=Metalwork(M)
 bronze=M.material('Sage | binding',tint('986341'),.41,.36)
 seed=M.material('Sage | rudraksha',tint('71331a'),.08,.6)
 muslin=M.material('Sage | muslin',tint(r['sash']),.07,.72)
 # Each lock begins in the cheek or chin, preserving a small notch at the mouth.
 if drop>29:
  for j in range(-10,11):
   k=j/10;u=abs(k);sign=-1 if j<0 else 1
   x=k*53
   root=-2+33*u**2
   z=(105 if base=='vishvamitra' else 107)-39*u**2
   end=-drop*(1.-(.48 if split else .65)*u*u)+rnd.normal(0,4)+split*14*(1-u)**4
   terminal=(x*(.32+u*.04)+split*sign*12.+rnd.uniform(-3,3))*width
   w=5.3+2.5*rnd.random()
   phase=k*pi*4
   pts=[]
   for t in np.linspace(0,1,12):
    yy=root*(1.-t)+end*t
    zz=z*(1.-t)+(.91+.08*k)*131*t+6*cos(9*t+k*6.)
    zz+=flow*sin(pi*t)+.16*max(0.,-yy-36)
    xx=(1.-t*t)*x+t*t*terminal
    xx+=width*(4.6*sin(6*t+phase)+1.7*sin(14*t+phase))*sin(pi*t)+.82*sign*t
    pts.append([xx,yy,zz])
   c.lock(pts,[w*.48,w,w*.97,w*.86,.24],3 if abs(k)<.81 else 2,29,1+j%2)
   # A lighter outer layer with broken, irregular ends across chin and jaw.
   for jp in range(4):
    tail=rnd.uniform(-9.,7.)
    ends=[]
    for l,(xx,yy,zz) in enumerate(pts):
     u0=l/(len(pts)-1)
     fuzz=2.3*sin(jp*3.+3.1*j+7.63*u0)
     ends.append([xx+(jp-1.54)*2.+fuzz,yy+tail*u0+2.*sin(jp+9*u0)+6.*(1-u0),zz+(4.7+1.23*cos(3*j+11*u0))*sin(pi*u0)**.6+.74*fuzz])
    c.lock(ends,[.26,1.27,1.88,1.54,.87,.014],1,26,1+(j+jp)%3,5)
  for side in [-1,1]:
   for j in range(6):
    end_y=-.41*drop+j*1.65
    c.lock([[side*(42+3*j),28+j*3,79-j*3],[side*(47+2*j),12+j*2,82-j*2],[side*(44+3*j),-10.+j*2,94-j*2],[side*(36+3*j),end_y*.74,104-j],[side*(28+j*4),end_y,112-j*3]], [.67,5,7,5,.16],2,22,1+j%2)
  if name in ['Agastya','Valmiki','Visitor']:
   for side in [-1.,1.]:
    y=-drop*.74;z=130+flow*.71+.15*max(0,-y-36)
    for dy in [-2,1,3]:
     ash.wire(bronze,[[.001*(side*14+14*cos(a)),.001*(y+dy),.001*(z+9*sin(a))]for a in np.linspace(0,2*pi,24)],.00115)
 # Layer hairs above the corners instead of covering the lips.
 if drop>30:
  for side in [-1.,1.]:
   for j in range(6):
    y=32+j*1.1
    up=2.3 if style in ['coils','high'] else -1
    c.lock([[side*2,y+1,111],[side*10,y+1,119],[side*19,y-4,118],[side*29,y-10,112],[side*36,y-18+up*j,101],[side*40,y-26+up*j,95]], [.96,2.15,2.83,2.5,1.6,.059],2,24,1+j%2)
 if style in ['high','coils','mane','swept']:
  for s in [-1,1]:
   peak=149. if style in ('high','coils') else 143.
   for i in range(26):
    u=(i+.035)/26
    x=u*71.
    skew=8.9*sin(len(name)+r['var']*.01)
    yy=peak-33*u**2.36+2.*sin(1.49*i)
    zz=(108. if base in ('ketu','vishvamitra') else 101.)-38.*u**2
    pts=[[s*x,yy-6.,zz-11.],[s*(x+1.),yy,zz-1.6],
     [s*(x+3.3),yy+14,zz+1.2],[s*(x+5.)+skew,yy+29.,zz-3.4],
     [s*(x+4.)+skew,yy+42.,zz-17.-4*u],
     [s*(x-5.)+skew,yy+55.,zz-49.],[s*x*.62,207.-44.*u,-.78]]
    c.lock(pts,[.61,2.26,4.77,6.73,7.29,8.76,3.],3,29,1+int(i%4==2),8)
   for i in range(43):
    u=rnd.random()
    xx=66.*u
    yy=peak-35*u**2.36+rnd.uniform(-6.3,1.4)
    zz=(108. if base in ('ketu','vishvamitra') else 101.)-38.*u**2
    drift=rnd.uniform(2.6,6.)
    c.lock([[s*xx,yy,zz-6.],[s*(xx+drift),yy+7.,zz+1.2],[s*(xx+drift*1.3),yy+16.,zz+3.8],[s*(xx+drift*1.9),yy+27.,zz-.3],[s*(xx+7.),yy+36.,zz-8.]], [.03,.42,.55,.82,.06],0,16,1+i%3,5)
   for i in range(18):
    u=i/17
    line=(145 if style in ['high','coils'] else 137)+2.6*sin(2*i+s)+1.74*sin(7*i)
    x=(u*.92+.021)*72;sweep=sin(u*1.66)
    width0=rnd.uniform(7.6,10.4)
    x1=s*x
    c.lock([[x1,line-40*u*u,88-48*u*u],[x1*1.16,line+23-42*u*u,71-35*u*u],
            [x1*1.23,194-45*u*u,34-59*u*u],[x1*.81,208-31*u*u,-12-42*u*u],
            [x1*.55,209-19*u,-44-22*u],[x1*.18,185,-76]], [2.8,width0,width0+2,width0+2,9,3],3,28,1+i%2)
   # Loose hair along the front of the topknot, swept away from the brow.
   for j in range(31):
    xx=2.1*j
    yy=(142. if style in ['high','coils'] else 136.)-38.*(j/31.)**3+2.43*sin(j*2.)
    zz=98.-47*(j/31.)**2
    c.lock([[s*xx,yy-2.,zz-3],[s*(xx+4.),yy+6.,zz],[s*(xx+6.),yy+18,zz-5],[s*(xx+9.),yy+32,zz-16],[s*(xx+6.),yy+48,zz-29]], [.052,1.13,1.8,1.1,.049],1,18,1+j%3,6)
   for j in range(7):
    b=j*4
    c.lock([[s*64,99+b,39],[s*75,115+b,28],[s*81,120+b,3],[s*83,133+b,-28],[s*57,151+b,-66],[s*9,172,-79]], [1.,7,9,11,12,8],2,24,1)
 if style in ('mane','swept','coils'):
  # Falls of hair down the nape, with independent curled tips.
  for s in (-1,1):
   for j in range(10):
    t=j/9
    x=(82-36*t)*s
    z=-46-36*t
    length=(235 if style=='mane' else 170)-j*2.
    y0=135+j*2
    pts=[]
    for k in np.linspace(0,1,13):
     if name in ('Vasishtha','Parashurama'):
      # Sweep locks from the temple around the skull, tapering into
      # the nape and breaking up the tips at different heights.
      arc=.17+1.36*t
      long=name=='Parashurama'
      tip=k*k
      fall=(221 if long else 162)+8*sin(8*t+2*s)+16*t
      curl=sin(8*k+6*t+1.3*s)
      width=72.+7*sin(pi*k)-(27. if long else 16.)*tip
      sweep=width*cos(arc)+tip*(5*curl+4*sin(7*t))
      back=-19-(86.+10.*sin(pi*k)-24.*tip)*sin(arc)-19.*tip
      pts.append([s*sweep,y0-k*fall,back+6.*curl*k])
     else:
      pts.append([x+s*(5*sin(9*k+t*7)+12*k*k+9*sin(k*4))*k,y0-k*length,z-31*sin(3*k)+18*sin(k*6+t)*k])
    c.lock(pts,[6,11,13,8,6,.25],2,27,1+j%2)
 if style in ['bald','braid']:
  for s in [-1,1]:
   for j in range(4):
    c.lock([[s*65,115+j*3,32],[s*73,121+j*3,18],[s*75,122+j*4,-11],[s*56,128+j*5,-62],[s*30,109,-76]],[1,3,4,6,8],3,20,1)
 if top>0:
  y=top
  back=-52 if style in ('swept','braid','bald') else -15
  reach=38 if style=='braid' else (72 if style=='coils' else 54)
  mid=(y+175)*.5
  depth=(y-161)*.52
  from jata import tie,wisps
  tie(c,ash,r,style,top,mid,back,reach,depth,seed,bronze)
  wisps(c,r,style,base)
  ash.oval(c.mats[0],[0,mid*.001,back*.001],[.00087*reach,.00081*depth,.00087*reach],30,18)
  for f in range(14):
   az=(f+.12)*pi/14.
   curve=[]
   for t in np.linspace(-1.68,1.68,13):
    u=az+.336*sin(t)
    v=reach*.905*sin(t)
    curve.append([v*sin(u),mid+depth*cos(t)+2.3*sin(3*t+f),back+v*cos(u)])
   c.lock(curve,[9,10,11,10,6],3,33,1+f%2)
  for j in range(9):
   r0=j/9.;a0=.96*j
   w=reach*(.49+.42*sin(pi*r0))
   pts=[]
   for t in np.linspace(a0,a0+5.24,14):
    pts.append([w*sin(t),mid+depth*(1.73*r0-.805)+13*sin(t+.74*j),back+w*cos(t)])
   c.lock(pts,[5,10,10,9,6],3,36,1+j%2)
  for j in range(3):
   ash.wire(seed if j!=1 else bronze,[[(reach+4)*.001*sin(t),.001*(181+4*j+4*sin(t)),.001*(back+(reach+5)*cos(t))] for t in np.linspace(0,2*pi,41)],.00265)
  if style=='coils':
   for i in range(32):
    t=i*pi/16;rad=(reach+9)*.001
    ash.oval(seed,[rad*sin(t),.195+.008*cos(t*3),back*.001+rad*cos(t)],.00651,8,6)
 c.finish(h)
 ash.finish(h,'Knotted hair and prayer beads')
