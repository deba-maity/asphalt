"""Six individually painted river and courtyard birds, including the dove in flight."""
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
 long=key=='Egret'
 crow=key=='Raven'
 pigeon=key=='Slate'
 sand=key=='Marsh'
 rng=np.random.default_rng(42)
 # Real joint pivots for breathing, head turns and independent wings.
 body=M.node('Back',None,M.base,translation=[0,h,0])
 look=M.node('Gaze',None,body,translation=[0,hy,hz])
 swing(M,body,[2.328,1.292,.526],1.17,[.0,.0,0.])
 swing(M,look,[6.17 if not king else 3.74,19.7 if not long else 9.3,7.41 if crow else 2.36],.55,[1.3,4.1,0.],2)
 if dove:swing(M,body,[0.,.064,.0],1.271,[0,h,0],2,'translation')
 down=M.material("Avian undercoat",[1.,1.,1.],.026,.761)
 plum=M.material("Tapered vanes",[1.,1.,1.],.013,.624)
 black=M.material('Pupil',tint('0b0710'),.042,.193)
 white=M.material('Eye light',tint('eff6fb'),.2,.14)
 bronze=M.material('Iris',eyes,.055,.261)
 dark=M.material('Limbus',tint('2b1614' if not crow else '0d0b10'),.014,.513)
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
   a=grad(a,'feeecb',(.21-abs(Y+.284-.198*Z))/.13*np.clip((-Z-.27)/.38,0.,1.))
   a=grad(a,'ffe9c8',(-Y-.271+.345*Z)/.417)
  if long:a=grad(a,'bc9c40',np.clip((Z-.251)*3.7,0,1)*np.clip((.41-abs(Y-.071))/.237,0,1))
  if sand:
   a=grad(a,'231c1a',(.149-abs(Y-.136-.091*Z))/.061)
   a=grad(a,'f9e8d1',(.136-abs(Y-.398-.15*Z))/.115)
  return a
 pigment(g,down,paint,look,'Orbital mask')
 eye=.0163 if pigeon else .0189 if crow else .0191 if king else .0154 if dove else .0168
 e=np.array([w*.891,.137*y,.358*z])
 # Upper mandible, nostril and cere. The two halves meet at the tomium.
 breadth=width
 width=w*(.253 if king else .265 if long else .347 if crow else .244)
 curve=.026 if crow else .016 if pigeon or dove else .009
 start=.574*z
 for side,mat in [(1,tips),(-1,base)]:
  spine=[]
  for u,weight in [(0.,.841),(.148,1.),(.361,.786),(.635,.517),(.819,.312),(.971,.114),(1.,.013)]:
   v=start+(size-start)*u
   r0=width*weight
   tall=r0*(.759 if side==1 else .57)
   spine.append([0.,-.116*y+side*tall-.82*curve*u**2-.0075*u**4,v,r0,tall+.00037])
  pipe(g,mat,spine,35,24)
 g.wire(horn,[[0.,-.116*y-.82*curve*u*u-.0075*u**4,start+(size-start)*u] for u in np.linspace(0.,.959,27)],width*np.linspace(.818,.032,27),13)
 lid=M.material('Bare orbital skin',tint('d18f6d' if pigeon else 'ad6940' if king else bill if long else '4b3a30'),.02,.537)
 for d in [-1,1]:
  point=e*[d,1,1];out=np.array([d*.91,.09,.38])
  g.oval(dark,point,1.097*eye,27,17)
  g.oval(bronze,point+out*.265*eye,eye*1.094,26,18)
  g.oval(black,point+out*( .587 if pigeon or long else .511 if crow or dove else .417)*eye,eye*(.697 if pigeon else .813 if long else .872 if crow or dove else .984),31,22)
  g.oval(white,point+out*eye*1.261+[.0,eye*.336,eye*.475],eye*.156,11,8)
  g.oval(white,point+out*eye*1.213+[.0,-eye*.416,eye*.084],eye*.056,8,6)
  for mat,starta,enda,rad in [(lid,0,2*pi,.142),(dark,0,pi,.144)]:
   u=np.linspace(starta,enda,29)
   pts=point+out*.39*eye+(np.array([-.375*d,.012,.935])*np.cos(u[:,None])+np.sin(u[:,None])*[0,.881,0])*eye*1.17
   g.wire(mat,pts,eye*rad,8)
  if pigeon or dove:
   g.oval(white,[.0057*d,.007,z*1.153],[.0084,.0101,.023],17,11)
  else:
   g.oval(dark,[d*width*.833,.412*width-.055*y,z*.991],[.0039,.0043,.0121],14,10)
 g.finish(look,'Alert eyes and bill')
 contour(M,key,look,plum,dims,HH,HN,paint,e,eye)
 feathers(M,key,body,plum,span,breadth,points,ns,body_dye)
 toes(M,key,h,limb)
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
 for j in range(9,47,3):
  for i in range(j%2,48,2):
   a=p[j,i];u=n[j,i]
   if np.linalg.norm(np.abs(a)-e)<eye*1.5:continue
   if a[1]<-.38*y and a[2]<.0:continue
   k=max(0,j-rng.integers(4,10))
   offset=.016 if king and u[1]>.14 else .006 if u[1]<.0 else .008
   b=p[k,i]+n[k,i]*rng.uniform(.25,1.)*offset+[0.,.0,-offset*.6]
   c=colour[j,i]
   tip=tint(light) if king and j%3==0 and a[1]>.63*y and i%4==0 else c*1.114
   if sand and i%4==0:tip=.466*c
   if u[1]>.0 and j>29:c=c*.943
   P.vane(a-u*.001,b,.004*u,.0081 if king else .0071,u,c,tip,taper=1.,shape=(7,5))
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

def feathers(M,key,body,plum,span,width,p,n,paint):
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
 for j in range(19,86,3):
  for i in range((j//4)%2,63,2):
   a=p[j,i];u=n[j,i]
   if a[1]>.077+MARKS[key][1]*.766 and not tall:continue
   k=max(0,j-rng.integers(4,8))
   amt=rng.uniform(.003,.009)
   b=p[k,i]+n[k,i]*amt
   path=n[k,i]+u
   tone=cols[j,i]
   col=cols[k,i]
   if key=='Marsh' and u[2]>.04 and a[1]>.016 and i%3==1:col=tint(primary)
   P.vane(a-u*.0009,b,path*.0014,.0144 if not tall else .0113,u,tone,col,shape=(8,5),tatters=.102)
 if king:
  for j in range(13):
   t=(j-6)/6
   P.vane([.053*t,.131,.051],[.045*t,.082,-.181],[.021*t,.016,-.018],.017,[0,1,0],wing,light,shape=(17,7))
 P.finish(body,'Scapulars, throat and fan')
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
   if not king:g.oval(under,[d*.006,-.046,-.139*span],[width*.271,.083,.194*span],32,20)
   g.finish(node,'Wing base')
   def shell(z,t,pad=.0):
    a=(t-.5)*2.933
    taper=np.clip(1.-.878*z*z,.124,1.)**.747
    extent=.373*span*(1.227 if king else 1.)
    return np.array([(width*((.462+.069*z)*cos(a)*taper-.383*z*z+.016)+pad)*d,
      (-.061+.004*z-.103*sin(a)*taper+(.022 if king or pigeon or crow else .0))*(.754 if king else 1.),
      .083-extent*z-.068*(1.-cos(a))*(1.-z)])
   for j in range(16):
    t=j/15
    A=shell(.537,t)
    b=[d*(-.047+.039*t),.008-.062*t,-length+.189*t]
    P.vane(A,b,[d*.027,.016,.001],.0168,[d,.29,.0],wing,primary,.715,(20,7))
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

def toes(M,key,h,limb):
 lofty=key=='Egret'
 dove=key=='Ivory'
 tiny=key=='River'
 g=Metalwork(M)
 cortex=M.material('Scales',tint(limb),.096,.461)
 nail=M.material('Claw',tint('482725' if not lofty else '151820'),.089,.281)
 ridge=M.material('Foot detail',tint(limb)*1.51,.037,.555)
 width=.0087 if not lofty else .0097
 for d in [-1,1]:
  ankle=np.array([d*.056,.0335,-.021*d+.007])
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
   q=ankle+[.039*side,-.023,length]
   path=sample(np.array([ankle,ankle+[side*.012,-.015,.29*length],q]),np.linspace(0.,1.,12))
   g.wire(cortex,path,np.linspace(.009,.005,12),8)
   g.wire(nail,[q,q+[side*.006,.001,length*.13],q+[side*.01,-.008,length*.214]],[.005,.004,.00067],9)
 feet=g.finish(M.base,'Tarsus and folded toes')
 if dove:swing(M,feet,[0,.064,.0],1.271,[0.,.0,.0],2,'translation')
