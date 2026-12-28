"""Mithila's perched pigeons and the cream flock in flight."""
from joints import *
def bird(M,r):
 light=r['gear']=='Ivory'
 P=M.material('Breast',tint(r['skirt']),.03,.68)
 silk=M.material('Crown',tint(r['sash']),.035,.64)
 tips=M.material('Barred feathers',tint('d6c2ae' if light else '323949'),.06,.59)
 under=M.material('Flank',tint('eee5d6' if light else 'aebaca'),.016,.69)
 neck=M.material('Green neck',tint('f8f3e6' if light else '386564'),.159,.397)
 violet=M.material('Violet sheen',tint('e5d7d1' if light else '544562'),.174,.379)
 rachis=M.material('Quill',tint('f7eddc' if light else '9f9dac'),.02,.45)
 beak=M.material('Bill',tint(r['gem']),.057,.428)
 black=M.material('Eye',tint('201719'),.065,.206)
 iris=M.material('Orbital ring',tint('894435' if light else 'd68137'),.023,.369)
 feet=M.material('Toes',tint('b56555' if light else '9d4640'),.027,.503)
 def feather(g,c,start,end,width,curve,side=False,tilt=.0):
  a=np.array(start);b=np.array(end);v=b-a
  vec=np.array([0.,tilt,1.]) if side else np.array([1.,tilt,0.])
  ax=norm(np.cross(v,vec))
  if ax[1]<0:ax=-ax
  s=np.linspace(0.,1.,15)[:,None,None]
  t=np.linspace(0,2*pi,10,endpoint=False)[None,:,None]
  center=a+s*v+np.sin(pi*s)*curve
  thick=width*(.056+np.sin(s*pi)**.576)
  q=center+thick*(np.cos(t)*vec+.077*np.sin(t)*ax-.237*np.cos(t)**2*ax)
  n=norm(.077*np.cos(t)*vec+np.sin(t)*ax+np.zeros_like(q))
  g.grid(c,q,n)
  g.wire(rachis,(center+thick*.091*ax)[1:-1,0,:],np.linspace(.00193,.00048,13),6)
 body=M.node('Back',None,M.base,translation=[0,.355,.0])
 swing(M,body,[2.613,2.713,.467],.38,[-7.3 if not light else 1.3,0.,0.],2)
 g=Metalwork(M)
 g.oval(P,[0,0,.0],[.164,.164,.307],36,23)
 g.oval(under,[0,-.033,.021],[.148,.142,.261],30,19)
 g.wire(silk,[[0,.014,.133],[0,.111,.174],[0,.192,.214],[0,.244,.224]],[.133,.123,.096,.086],26)
 # Pairs of overlapping fan feathers and an iridescent gorget.
 for j in range(-6,7):
  h=j/6
  feather(g,tips if abs(j)%3==0 else silk,[h*.079,.03,-.218],[.155*h,-.023+.032*h*h,-.517+.053*h*h],.026,[0,.015,0])
 for j in range(7):
  for z in range(-12,13):
   phi=(z+.45*(j%2))*.127
   u=.201-j*.017
   span=np.array([np.sin(phi),0,np.cos(phi)])
   side=np.array([np.cos(phi),0,-np.sin(phi)])
   at=np.array([0,u,.198-.004*j])+np.array([.099+.004*j,0,.091+.0028*j])*span
   # A rounded overlapping tip and a tapered root, pressed into the crop.
   angle=np.linspace(-pi,pi,11,endpoint=False)[None,:,None]
   step=np.linspace(.0,1.,9)[:,None,None]
   shingle=.0003+.0123*np.sin(pi*step**1.56)**.68
   plane=at+(.0045*np.sin(step*pi)+step*.012)*span+[0,0,0]-step*[.0,.04,.0]
   point=plane+side*shingle*np.cos(angle)+.157*span*shingle*np.sin(angle)
   colour=neck if np.cos((z+.271)*.913+j*.529)>.12 else violet
   g.grid(colour,point,norm(.154*np.cos(angle)*side+np.sin(angle)*span+np.zeros_like(point)))
 g.finish(body,'Ruff and fan')
 head=M.node('Gaze',None,body,translation=[0,.245,.23])
 swing(M,head,[11.,-17.4,3.],.92,[1.4,3.,1.4],2)
 g=Metalwork(M)
 g.oval(silk,[0,0,0],[.109,.107,.126],34,22)
 g.oval(P,[0,-.042,.041],[.092,.078,.088],24,15)
 for s in [-1,1]:
  g.oval(silk,[s*.095,.012,.04],[.016,.026,.024],17,13)
  g.oval(iris,[s*.103,.012,.044],[.014,.021,.019],17,13)
  g.oval(black,[s*.111,.012,.046],[.012,.0145,.013],20,16)
  g.oval(rachis,[s*.121,.018,.049],.0042,10,7)
 g.wire(beak,[[0,-.007,.082],[0,-.012,.129],[0,-.024,.181],[0,-.043,.211]],[.038,.027,.017,.003],17)
 g.wire(black,[[0,-.027,.108],[0,-.035,.149],[0,-.044,.201]],[.021,.017,.003],13)
 for s in [-1,1]:
  g.oval(under,[s*.012,.003,.143],[.015,.013,.024],15,9)
  g.oval(tips,[s*.019,.003,.156],[.004,.003,.008],10,8)
 g.finish(head,'Bird portrait')
 for sign in [-1,1]:
  joint=M.node("Wing "+str(sign),None,body,translation=[.094*sign,.053,.08])
  wing=Metalwork(M)
  if light:
   swing(M,joint,[-6.,11.*sign,55.*sign],.584,[.0,-sign*4.,sign*14.],8)
   wing.oval(P,[sign*.116,.016,-.039],[.187,.047,.148],24,12)
   for layer in range(3):
    for j in range(15):
     v=j/14
     a=[sign*(.192-.123*v),.031*layer,.06-.226*v]
     b=[sign*(.812-.511*v**1.4)*(1.-layer*.223),.033*layer-.083*v,.019-.361*v+.026*layer]
     feather(wing,(silk,under,P)[layer],a,b,.057-.006*layer,[.048*sign,.072,.013],True,-sign*.174)
  else:
   swing(M,joint,[2.,-1.1*sign,3.*sign],.26,[6.,-sign*6.,-sign*3.],2)
   wing.oval(silk,[.043*sign,-.051,-.11],[.056,.122,.229],29,19)
   for layer in range(3):
    for j in range(12):
     v=j/11
     a=[sign*(.076-.013*layer),.028-v*.108,-.019]
     b=[sign*(.024+.041*layer),.02-v*.094,-.511+.146*layer+.112*v]
     feather(wing,(tips,under,silk)[layer],a,b,.031,[.055*sign,.029,.0],False,sign*.74)
   for k in (.235,.309):
    wing.wire(tips,[[sign*(.109-.034*t),-.106+.143*t,-k-.086*t] for t in np.linspace(0,1,11)],.009)
  wing.finish(joint,'Separated flight feathers')
  g=Metalwork(M)
  if light:
   g.wire(feet,[[sign*.066,.301,0],[sign*.074,.253,-.102],[sign*.072,.213,-.182]],[.016,.014,.007])
   for j in range(-1,2):g.wire(feet,[[sign*.072,.213,-.182],[sign*.066+.019*j,.204,-.231]],.006)
  else:
   g.wire(feet,[[sign*.066,.257,-.037],[sign*.077,.118,-.042],[sign*.078,.032,.011]],[.022,.012,.011])
   for j in [-1,0,1]:g.wire(feet,[[sign*.078,.032,.011],[sign*.077+j*.04,.018,.078],[sign*.078+j*.056,.009,.117-.02*abs(j)]],[.011,.01,.004])
   g.wire(feet,[[sign*.078,.031,.01],[sign*.076,.009,-.069]],.006)
  g.finish(M.base,'Grasping foot')
 return M
