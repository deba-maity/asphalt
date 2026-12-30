"""Six individually painted river and courtyard birds, including the dove in flight."""
import os
from natural import *
from quills import Quills
# Centre height, head position relative to body, head radii, bill, back,
# breast, crown, folded primaries, coverts, light markings, upper and lower mandible, eye and feet.
MARKS={
 'Slate':(.293,.211,.194,[.086,.092,.105],.187,'545878','9da7b5','4d5471','242435','888faa','bdced2','815f61','b98682','cf7325','ad4e54'),
 'Ivory':(.431,.162,.244,[.081,.083,.097],.176,'ddcdc3','fff2d7','fff4d8','bbaa9e','e5d9ca','fff6e1','9b5c51','d88b78','773938','c06b5a'),
 'Raven':(.366,.212,.241,[.099,.098,.138],.289,'272535','454047','171523','161829','242535','353954','251e24','1e1721','6c4c36','292027'),
 'River':(.269,.137,.147,[.114,.112,.159],.401,'077398','c0611b','006583','0d354d','115e81','30b5c5','232132','bf4e2b','4a241d','cc4d1f'),
 'Egret':(.655,.493,.259,[.084,.092,.129],.413,'f3e7d3','fff3db','ffefd7','bbad9e','ece7dc','fff2db','d08829','ffa72a','eed558','322820'),
 'Marsh':(.372,.193,.236,[.084,.092,.111],.334,'6a5444','dbccad','846d50','342721','795f4e','c5ae86','3c2423','936043','583920','95682c')
}
def flock(M,r):
 key=r['gear']
 h,hy,hz,dims,size,back,breast,top,primary,wing,light,bill,lower,iris,limb=MARKS[key]
 eyes=tint(iris);w,y,z=dims
 king=key=='River'
 dove=key=='Ivory'
 travelling=bool(os.environ.get('RAMAYANA_CAST_OUTPUT') and os.environ.get('CAST_ROOT'))
 if dove and travelling:h=.294
 long=key=='Egret'
 crow=key=='Raven'
 pigeon=key=='Slate'
 sand=key=='Marsh'
 rng=np.random.default_rng(42)
 # Real joint pivots for breathing, head turns and independent wings.
 body=M.node('Back',None,M.base,translation=[0,h,0])
 look=M.node('Gaze',None,body,translation=[0,hy,hz])
 swing(M,body,[2.328,1.292,.526],1.17,[.0,.0,0.])
 if dove and not travelling:swing(M,body,[0.,.064,.0],1.271,[0,h,0],2,'translation')
 down=M.material("Avian undercoat",[1.,1.,1.],.026,.761)
 plum=M.material("Tapered vanes",[1.,1.,1.],.013,.624)
 white=M.material('Cere',tint('c8c1b3'),.021,.695)
 dark=M.material('Naris',tint('311a19' if not crow else '100d11'),.014,.513)
 horn=M.material('Gape',tint('2c1c16'),.0,.657)
 tips=M.material('Bill ridge',tint(bill),.084,.367)
 base=M.material('Mandible',tint(lower),.059,.481)
 g=Metalwork(M)
 # The centre line rolls up through the crop to the nape.
 width=.115 if king else .131 if sand else .145
 keel=.091 if king else .101 if sand else .117 if crow or long else .124
 span=.672 if king else .923 if pigeon else 1.071 if long else 1.
 core=np.array([[0,.064,-.344*span,.008,.007],[0,.041,-.276*span,.072,.051],
    [0,.006,-.153*span,width*.798,keel*.747],[0,-.024,-.033*span,width*.976,keel],
    [0,-.021,.072*span,width,keel*1.073],[0,.013,.148*span,width*.936,keel*.873],
    [0,.064,.199*span,width*.768,keel*.699]])
 if long:
  spine=[[0,.132,.231,.067,.081],[0,.198,.241,.045,.049],[0,.279,.211,.042,.048],[0,.366,.178,.038,.045],[0,.432,.185,.042,.048],[0,.479,.225,.046,.049],[0,.498,.276,.027,.021]]
 else:
  spine=[[0,hy*.674,hz-.008,w*.913,y*.981],[0,hy*.829,hz-.005,w*.839,y*.911],[0,hy,hz-.016,w*.659,y*.687],[0,hy+.029,hz,.012,.012]]
 core=np.vstack([core,spine])
 points,ns=pipe(g,down,core,91,63)
 def body_dye(p,n):
  X,Y,Z=p.T
  under=np.clip(.713*n[:,2]-.639*n[:,1]-.099,.0,1.)
  a=grad(back,breast,(under+.011)/.76)
  if crow:
   a=grad(a,'5f5a60',(Z+.028)/.207)
   a=grad(a,top,(Y-.098+.43*(Z-.211))/.074)
  if king:
   a=grad(a,breast,(.033-Y)/.054)
   a=grad(a,back,(-Z-.036+.312*Y)/.094)
   a=grad(a,'f4dfbd',((Y-.061)+.62*(Z-.193))/.067)
  if sand:a=grad(a,'f6e7d2',(.028-Y)/.104)
  if pigeon:
   a=grad(a,'513552',(Y+.005)/.135)
   a=grad(a,'16685d',np.sin(11.8*Y+.084)*np.clip((Y-.008)/.058,0.,1.)*(.44+.45*n[:,2]))
  return a*(.924+.088*n[:,1,None])
 pigment(g,down,body_dye,body,'Crop and neck')
 # The skull narrows toward the bill and flares towards the occiput.
 g=Metalwork(M)
 profile=[[0,-.021,-1.209*z,.004,.004],[0,.0,-1.069*z,w*.532,y*.651],[0,.007,-.614*z,.912*w,.92*y],
  [0,.0,-.118*z,w,y],[0,-.001,.314*z,.973*w,.954*y],[0,-.007,z*.654,.783*w,.776*y],[0,-.015,.948*z,.438*w,.519*y],[0,-.021,z*1.102,.006,.005]]
 HH,HN=pipe(g,down,profile,53,48)
 def paint(p,n):
  X,Y,Z=(p/dims).T
  a=grad(top,breast,(-Y-.42)/.52)
  if crow:a=grad(top,'2a2938',(-Y-.35)/.66)
  if pigeon:a=grad(top,'1c625c',(-Y-.213)/.341)
  if king:
   a=grad(a,'111f2c',(.157-abs(Y-.147-.078*Z))/.082)
   a=grad(a,'b74b15',(.219-abs(Y+.162-.071*Z))/.083)
   a=grad(a,'feeecb',(.32-abs(Y+.234-.182*Z))/.18*np.clip((-Z-.16)/.27,0.,1.))
   a=grad(a,'ffe9c8',(-Y-.271+.345*Z)/.417)
  if long:a=grad(a,'bc9c40',np.clip((Z-.251)*3.7,0,1)*np.clip((.41-abs(Y-.071))/.237,0,1))
  if sand:
   a=grad(a,'231c1a',(.149-abs(Y-.136-.091*Z))/.061)
   a=grad(a,'f9e8d1',(.136-abs(Y-.398-.15*Z))/.115)
  return a
 pigment(g,down,paint,look,'Orbital mask')
 eye=.0152 if pigeon else .0167 if crow else .0189 if king else .015 if dove else .0144
 e=np.array([w*.891,.137*y,.358*z])
 # Upper mandible, nostril and cere. The two halves meet at the tomium.
 breadth=width
 width=w*(.253 if king else .265 if long else .347 if crow else .244)
 curve=.026 if crow else .016 if pigeon or dove else .009
 start=.574*z
 from swift import eye_pair, bill_pair
 bill_pair(M,look,key,tips,base,horn,start,size,width,-.116*y,curve)
 eye_pair(M,look,key,e,eye,eyes,travelling and crow)
 for d in [-1,1]:
  if pigeon or dove:
   g.oval(white,[.0057*d,.008,z*1.097],[.0078,.0081,.022],17,11)
  else:
   g.oval(dark,[d*width*.859,.38*width-.116*y,z*1.244],[.0037,.0036,.0112],14,10)
 g.finish(look,'Alert eyes and bill')
 contour(M,key,look,plum,dims,HH,HN,paint,e,eye)
 feathers(M,key,body,plum,span,breadth,points,ns,body_dye,travelling)
 toes(M,key,h,limb,travelling)
 return M

def contour(M,key,look,plum,dims,p,n,paint,e,eye):
 P=Quills(M,plum)
 rng=P.rng
 x,y,z=dims
 _,_,_,_,_,back,breast,top,primary,wing,light,*_=MARKS[key]
 king=key=='River'
 sand=key=='Marsh'
 # Occipital and malar down. Feather rows follow the individual skull.
 colour=paint(p.reshape(-1,3),n.reshape(-1,3)).reshape(p.shape)
 for j in range(6,49,2):
  for i in range((j//2)%2,48,2):
   a=p[j,i];u=n[j,i]
   if np.linalg.norm(a*np.array([1 if a[0]>0 else -1,1,1])-e)<eye*1.48:continue
   if a[1]<-.38*y and a[2]<.0:continue
   k=max(0,j-rng.integers(4,9))
   offset=.012 if king and u[1]>.14 else .004 if u[1]<.0 else .006
   b=p[k,i]+n[k,i]*rng.uniform(.29,.83)*offset+[0.,.0,-offset*.51]
   if np.linalg.norm(b*[1 if b[0]>0 else -1,1,1]-e)<eye*1.19:continue
   c=colour[j,i]
   tip=tint(light) if king and a[1]>.37*y and (i+j//2)%4<2 else c*1.114
   if sand and i%4==0:tip=.466*c
   if u[1]>.0 and j>29:c=c*.943
   P.vane(a-u*.001,b,.0037*u,.0098 if king else .0086,u,c,tip,taper=.91,shape=(9,5),tatters=.18)
 for d in [-1,1]:
  for j in range(11):
   f=j/10
   a=e*[d,1.,1.]+[0.,eye*1.096,z*(.113-.239*f)]
   b=[d*x*(1.002-.429*f),y*(.315+.211*f),z*(-.369-.679*f)]
   P.vane(a,b,[d*.011,.019,.0],.0057,[d,.18,.0],top,light if king and j%3==0 else primary,shape=(9,5))
 if key=='Egret':
  for j in range(17):
   t=(j-8)/8.
   a=[.042*t,.072-.021*t*t,-.029]
   b=[.084*t,.006-.051*t*t,-rng.uniform(.265,.377)]
   P.vane(a,b,[.008*t,.039,-.008],.0082,[0,1,.05],top,light,shape=(21,5))
 P.finish(look,'Swept crown and whiskers')

def feathers(M,key,body,plum,span,width,p,n,paint,travelling=False):
 _,_,_,_,_,back,breast,top,primary,wing,light,*_=MARKS[key]
 P=Quills(M,plum)
 rng=P.rng
 king=key=='River'
 dove=key=='Ivory'
 crow=key=='Raven'
 tall=key=='Egret'
 pigeon=key=='Slate'
 # Tail fan spreads from the upper rump.
 length={'River':.32,'Slate':.572,'Raven':.681,'Ivory':.497,'Egret':.445,'Marsh':.477}[key]
 for j in range(-6,7):
  t=j/6
  a=np.array([.046*t,.024,-.152*span])
  b=np.array([t*(.23 if dove else .104),.049-.033*t*t-.038*int(crow),-length+(.116 if dove else .056)*t*t])
  P.vane(a,b,[.004*t,.014,.0],.036,[0.,1.,.0],wing,light if dove else primary,taper=.546,shape=(21,9))
 # Fine contour rows: no repeated sphere at the nape.
 cols=paint(p.reshape(-1,3),n.reshape(-1,3)).reshape(p.shape)
 for j in range(5,86,3):
  for i in range((j//4)%2,63,2):
   a=p[j,i];u=n[j,i]
   if a[1]>.077+MARKS[key][1]*.766 and not tall:continue
   k=max(0,j-rng.integers(4,8))
   amt=rng.uniform(.003,.009) if j>19 else rng.uniform(.008,.017)
   b=p[k,i]+n[k,i]*amt
   path=n[k,i]+u
   tone=cols[j,i]
   col=cols[k,i]
   if key=='Marsh' and u[2]>.04 and a[1]>.016 and i%3==1:col=tint(primary)
   P.vane(a-u*.0009,b,path*.0018,.0152 if not tall else .0123,u,tone,col,shape=(9,5),tatters=.172)
 if king:
  for row in range(4):
   for j in range(15):
    t=(j-7)/7
    A=[.061*t,.069+.016*row-.021*t*t,.074]
    B=[.066*t,.019+.018*row-.029*t*t,-.151-.008*row+.041*t*t]
    P.vane(A,B,[.034*t,.009-.004*row,.0],.021,[t,.81,0.],back,light if j%4 else wing,shape=(17,7))
 P.finish(body,'Scapulars, throat and fan')
 if travelling:
  # Begin on the ground. The campaign lifts the paired flight surfaces
  # at the shoulder and separately flexes the wrist on each upstroke.
  flight(M,key,body,plum,width)
  dove=False
 for d in [-1,1]:
  node=M.node('Wing '+str(d),None,body,translation=[d*width*(.669 if king else .641 if pigeon or crow else .674),.035 if king or pigeon or crow else .051,.045 if king else .059])
  if dove:swing(M,node,[8.16,3.12*d,48.63*d],.279,[.0,d*7.,d*18.],2)
  else:swing(M,node,[1.04,d*1.46,d*1.32],.12,[.0,0.,0.])
  P=Quills(M,plum)
  if dove:
   for j in range(21):
    t=j/20
    A=[d*.291*t,.064*t,.026]
    b=[d*(.144+.611*np.sin(t*pi*.5)),-.036+.108*t,-.321+.458*t**2.386]
    P.vane(A,b,[.057*d,.051,.043],.061,[0.,1.,.12],wing,light,shape=(27,9))
   for k in range(4):
    for j in range(21):
     t=j/20
     A=[.263*d*t,.05*t,.084]
     b=[d*(.106+(.438-.037*k)*t),.079+.039*t-.036*k,-.211+.074*k+.191*t*t]
     P.vane(A,b,[.034*d,.012,.041],.05,[0.,1.,.12],back,light,shape=(14,7))
  else:
   # Wrap the covert rows on an elliptical envelope. Each vane lies a few
   # millimetres above the preceding row, with lengths following the elbow.
   g=Metalwork(M)
   under=M.material('Carpal',tint(wing)*.53,.0,.762)
   if not king:g.oval(under,[d*.006,-.035,-.108*span],[width*.24,.067,.141*span],32,20)
   g.finish(node,'Wing base')
   def shell(z,t,pad=.0):
    a=(t-.5)*2.933
    taper=np.clip(1.-.878*z*z,.124,1.)**.747
    extent=.373*span*(1.227 if king else 1.)
    return np.array([(width*((.462+.069*z)*cos(a)*taper-.383*z*z+.016)+pad)*d,
      (-.061+.004*z-.103*sin(a)*taper+(.022 if king or pigeon or crow else .0))*(.754 if king else 1.),
      .083-extent*z-.068*(1.-cos(a))*(1.-z)])
   for j in range(13):
    t=j/12
    A=shell(.469,t,-.008)
    b=[d*(-.057+.048*t),.021-.061*t-.024*sin(t*pi)+rng.uniform(-.006,.006),
       -length*(1.+.037*sin(j*1.63))+.269*t**1.72*(.565 if king else 1.)]
    P.vane(A,b,[d*.027,-.021*t,.001],.0178,[d,.38-.58*t,.0],wing,primary,
           .715,(21,7),tatters=.11)
   for j in range(13):
    t=j/12
    A=shell(.389,t,-.014)
    B=shell(.858+.155*(1.-t)+rng.uniform(-.055,.024),t+.026,.012)
    bend=shell(.71,t+.019,.017)-(A+B)*.5
    P.vane(A,B,bend,.018,[d,.32-.52*t,.01],wing,light if j%4==1 and not crow else primary,
           .957,(16,7),tatters=.15)
   for row in range(6):
    for j in range(16):
     t=(j+rng.uniform(-.21,.21))/15
     f=row/5
     start=.622*f+.029*sin(j*.635)-.018
     end=start+.226+.071*np.sin(t*pi)+rng.uniform(-.023,.037)
     A=shell(start,t,-.019)
     b=shell(end,t+.02+.074*(1.-f),.007+.003*rng.random())
     bend=shell((start+end)*.5,t+.024,.009)-(A+b)*.5
     tone=wing;tip=grad(wing,light,np.array(rng.uniform(.0,.23)))
     if key=='Slate' and row in (2,4):tip=primary
     if crow:tip=light if j%4==0 else primary
     if king:tip=light if (j+2*row)%4==0 else back
     if key=='Marsh':tone=primary;tip=light if (j+row)%3==0 else wing
     uu=(t-.5)*2.55
     P.vane(A,b,bend,.016 if not king else .0187,[d*np.cos(uu),-np.sin(uu),.05],tone,tip,taper=.815,shape=(15,7),tatters=.073)
  P.finish(node,'Primaries and greater coverts')

def flight(M,key,body,plum,width):
 _,_,_,_,_,back,breast,top,primary,wing,light,*_=MARKS[key]
 span,chord={'Raven':(.872,.355),'River':(.532,.209),'Egret':(1.39,.445),
             'Marsh':(.971,.32),'Slate':(.751,.321),'Ivory':(.767,.323)}[key]
 pale=key in ('Egret','Ivory')
 for d in [-1,1]:
  pivot=[d*width*.611,.035,.039]
  elbow=M.node('Flight '+str(d),None,body,translation=pivot)
  # Secondaries overlap the inner edge of the hand even at full flexion.
  Q=Quills(M,plum)
  for row in range(4):
   for j in range(17):
    t=j/16
    x=d*span*(.412*t-.017)
    a=[x,.036*t,chord*(.168+.105*t)]
    z=chord*(.186*row-.926+.071*t)
    b=[x+.067*span*d,.039*t-.02+.017*row,z]
    tip=light if pale else primary if row==0 or (key=='Slate' and row==2) else wing
    Q.vane(a,b,[.023*d,.034,-.049],.058*span,[0.,1.,.06],back,tip,
           shape=(13,7),tatters=.076)
  Q.finish(elbow,'Scapula and secondaries')
  wrist=M.node('Fan '+str(d),None,elbow,translation=[.382*d*span,.031,.103*chord])
  Q=Quills(M,plum)
  for row in range(4):
   for j in range(15):
    u=j/14
    s=sin(u*pi*.5)
    a=[d*.116*span*u,.009*u,chord*(.076+.128*u)]
    x=span*(.113+(.518-.099*row)*s-.026*sin(u*2.*pi))
    # Separate the long outer primaries of the crow and egret.
    if key in ('Raven','Egret') and row==0:x*=1.-.102*u**9
    z=chord*(-.963+.23*row+(1.23-.195*row)*u**1.83)
    b=[x*d,.021*u+.017*row-.025,z]
    tip=light if pale or (key=='River' and row==2) else primary if row<2 else back
    Q.vane(a,b,[.04*d,.036,.14*chord],span*(.046 if j>10 else .061),
           [0.,1.,.12],wing,tip,taper=.49,shape=(19,7),tatters=.069)
  Q.finish(wrist,'Flight feathers and alula')

def toes(M,key,h,limb,travelling=False):
 lofty=key=='Egret'
 dove=key=='Ivory' and not travelling
 tiny=key=='River'
 g=Metalwork(M)
 cortex=M.material('Scales',tint(limb),.096,.461)
 nail=M.material('Claw',tint('482725' if not lofty else '151820'),.089,.281)
 ridge=M.material('Foot detail',tint(limb)*1.51,.037,.555)
 width=.0087 if not lofty else .0097
 for d in [-1,1]:
  ankle=np.array([d*.052,.0315,-.021*d+.007])
  ankle[1]+=.275 if dove else 0.
  ankle[2]-=.238 if dove else 0.
  knee=np.array([d*.061,.321 if lofty else max(h*.44,.135),-.079])
  if dove:knee+=[0,.203,-.101]
  thigh=np.array([d*.05,h-.053,-.025])
  g.wire(cortex,[thigh,(thigh+knee)*.5,knee,ankle],width*np.array([2.36,1.67,1.21,.843]),13)
  g.oval(cortex,knee,[.013,.016,.012],13,9)
  for j in range(17):
   t=j/17.
   c=ankle*(1.-t)+knee*t
   g.oval(ridge if j%4==0 else cortex,c,width*np.array([.982+.29*t,.291,.976+.29*t]),9,5)
  for j in [-1.,0.,1.,2.]:
   side=j if j!=2 else .31*d
   length=(.093-.018*abs(j) if j!=2 else -.065)*(.747 if tiny else 1.25 if lofty else 1.)
   q=ankle+[.039*side,-.0259,length]
   path=sample(np.array([ankle,ankle+[side*.012,-.021,.29*length],
                         ankle+[side*.023,-.024,.56*length],q]),np.linspace(0.,1.,19))
   width_t=np.linspace(.009,.0053,19)
   path[:,1]=np.maximum(path[:,1],width_t+.00011)
   g.wire(cortex,path,width_t,12)
   for i in (8,12,16):
    g.oval(ridge,path[i],[width_t[i]*1.14,width_t[i],.0073],11,7)
   claw=sample(np.array([q,q+[side*.006,.002,length*.13],q+[side*.01,-.0052,length*.217]]),np.linspace(0.,1.,11))
   g.wire(nail,claw,np.linspace(.00497,.00031,11),9)
 feet=g.finish(M.base,'Tarsus and folded toes')
 if dove:swing(M,feet,[0,.064,.0],1.271,[0.,.0,.0],2,'translation')
