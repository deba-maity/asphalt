"""Tapered 8-joint sweep and soft guard hairs. The ivory strand and the two
strands of rudraksha lie in separate layers over the animated chest."""
from vayu import *
from locks import sample
from coif import Curl
from vesture import skin

def brush(M,pr):
 at=pr['attributes']
 J=M.arr(at['JOINTS_0'])
 W=M.arr(at['WEIGHTS_0'])
 f=M.arr(pr['indices']).reshape(-1,3)
 ids=np.unique(f[(J[f,0]>=65).all(1)])
 # Reconstruct the centreline from the imported rings. The duplicate seam
 # contributes no area, otherwise the spline drifts toward one side.
 q=M.arr(at['POSITION'])[ids].reshape(-1,23,3)[:,:22]
 count=len(q);t=np.linspace(0.,1.,106)
 centres=sample(q.mean(1),t)
 direction=norm(np.gradient(centres,axis=0))
 across=norm(sample(q[:,0]-q.mean(1),t))
 side=norm(np.cross(across,direction))
 across=norm(np.cross(direction,side))
 u=np.linspace(0.,1.,45);phi=u[None,:,None]*2*pi
 n=across[:,None]*np.cos(phi)+side[:,None]*np.sin(phi)
 radius=(.047-.0191*t+.0021*np.sin(t*pi)-.0037*ramp(t,.905,.988))
 p=centres[:,None]+n*radius[:,None,None]
 low=np.sin(2*phi+.37)*.079+np.cos(phi)*.056
 colour=(.87+low-.46*ramp(t,.839,.991)[:,None,None])*np.array([.88,.694,.558])
 k=np.arange((len(t)-1)*len(u)).reshape(-1,len(u))[:,:-1].reshape(-1,1)
 tri=(k+[0,len(u),1,1,len(u),len(u)+1]).reshape(-1,3)
 weight=np.zeros((count,len(M.j['skins'][0]['joints'])))
 ii=ids[::23]
 np.add.at(weight,(np.arange(count)[:,None],J[ii]),W[ii])
 weight=np.maximum(0.,sample(weight,t))
 jj=np.argsort(-weight,axis=1)[:,:4]
 ww=np.take_along_axis(weight,jj,1)
 ww/=ww.sum(1,keepdims=True)
 mat=M.material('Tawny tail',[.578,.422,.311],0.,.794,actor/'vanara-fur.webp')
 out=M.primitive(p.reshape(-1,3),n.reshape(-1,3),tri,mat,colour.reshape(-1,3))
 uv=np.stack(np.meshgrid(u,t),-1).reshape(-1,2)
 out['attributes']['TEXCOORD_0']=M.put(uv)
 return joints(M,out,np.repeat(jj,len(u),0),np.repeat(ww,len(u),0))
def tuft(M,who):
 gold,sun,old,ruby,jade,pearl,*_=M.metal
 root=M.attach('Tail07')
 g=Metalwork(M)
 direction=norm(np.array([.18,-.406,.898]))
 a=norm(np.cross(direction,[0.,1.,0.]));b=np.cross(direction,a)
 point=lambda t,d,h:(a*cos(t)+b*sin(t))*d+direction*h
 g.oval(old,[0,0,0],[.0255,.0255,.024],20,15)
 if who in ('Hanuman','Tara','Vali','Angada','Sugriva'):
  for y,r,m in [(-.012,.0034,sun),(-.006,.0045,old),(.0,.005,gold),(.007,.0038,sun),(.013,.0031,old)]:
   g.wire(m,[point(t,.026,y) for t in np.linspace(.0,2*pi,36)],r,7)
  for i in range(13):
   g.oval(pearl if i%2 else ruby,point(2*pi*i/13,.03,-.002),.0038,7,4)
 g.finish(root,'Tail ferrule')
 c=Curl(M,dict(grey=.0,var=837))
 rng=c.seed
 for k in range(36):
  t=pi*2*k*.61803
  u=rng.uniform(.90,1.12)
  outer=k>=15
  r=rng.uniform(.72,1.) if outer else rng.uniform(.0,.603)
  strand=[]
  for v in np.linspace(.0,1.,9):
   delta=1.16*sin(3.4*v+.5*t)*v+.283*v
   path=point(t+delta,(19+17*sin(pi*v**.832)-15*v**3)*r,0.)
   path+=np.array([10*v+11*sin(v*4),-v*(36+127*v)+9*sin(v*6)*v,117*v+32*sin(v*pi)])
   path+=np.array([11*sin(t*3),-9*cos(t),8*sin(t*2)])*v
   path*=1.+(u-1.)*v
   strand.append(path)
  c.lock(strand,[5.,7.7,9.5,8.9,6.,4.,1.7,.092],3 if outer else 0,23,int(rng.choice([0,1,2,3],p=[.23,.36,.26,.15])),7)
 for i in range(31):
  t=2*pi*i/31
  path=[point(t+v*.92-.39*sin(3*v),22+v*7.5+16*sin(v*pi)-24*v*v,0.)+[v*15,-v*(32+128*v),119*v+37*sin(v*pi)]for v in np.linspace(.0,1.,8)]
  path=np.asarray(path)*rng.uniform(.954,1.08)
  c.lock(path,[.53,.68,.58,.19,.037],0,15,i%4,4)
 c.finish(root)
def chain(M,jewel):
 gold,sun,old,ruby,jade,pearl,jet,sable,copper,clay,red,seed=M.metal
 g=Metalwork(M)
 def trail(knots,step):
  # Arc length sampling gives the beads even gaps as the curve goes up
  # over the shoulder and starts down the back.
  q=sample(np.asarray(knots)*.001,np.linspace(0,1,131))
  a=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(q,axis=0),axis=1))]
  f=np.linspace(.0,a[-1],int(a[-1]/step)+1)
  return np.stack([np.interp(f,a,q[:,i]) for i in range(3)],1)
 strands=[
 [[0,1408,218],[38,1419,213],[67,1451,203],[86,1489,154],[96,1521,107],[98,1552,70],[94,1581,25],[93,1593,-36],[86,1571,-87],[65,1514,-134],[24,1493,-142],[0,1491,-144]],
 [[0,1337,219],[34,1348,214],[69,1387,219],[99,1443,210],[118,1485,160],[128,1524,103],[130,1543,60],[128,1568,11],[125,1583,-41],[123,1566,-93],[108,1492,-131],[61,1452,-156],[0,1430,-162]]]
 from pavana import strand,thread_weights,ease
 stations=[]
 weights=[]
 for i,knots in enumerate(strands):
  knots=[[x,y,z-6.2*ramp(z,118.,174.)] for x,y,z in knots]
  size=.0086 if i==0 else .0097
  half=trail(knots,.005)
  loop=np.vstack([half,half[-2:0:-1]*[-1.,1.,1.]])
  # The lower part is drawn forward by the pendants. The upper part rolls
  # across the clavicle and follows the changing slope of each shoulder.
  fit,influence=strand(M,loop,size+.00243,True)
  x,y,z=loop.T
  travel=ease(abs(x),.044,.093)*ease(y,1.414,1.463)
  path=loop+(fit-loop)*travel[:,None]
  # The white cord crosses under both malas on its descent from the left.
  # Leave the seed strings room at the crossings and keep each pendant still.
  cross=ease(x,.012,.056)*ease(z,.101,.176)*ease(y,1.408,1.435)
  path[:,2]+=.0108*cross
  path[:,1]+=.0042*cross
  crest=ease(abs(x),.084,.122)*ease(y,1.406,1.462)*ease(z,.038,.104)*ease(z,.199,.148)
  path[:,1]+=.0039*crest
  path[:,2]+=.0043*crest
  path[:,1]+=.0019*ease(y,1.476,1.538)*ease(z,-.107,-.045)*ease(z,.102,.046)
  stations.append(path)
  weights.append(influence)
  for segment in (path[:len(half)],np.vstack([path[0],path[:len(half)-2:-1]])):
   g.wire(old if i else gold,segment,.0033,7)
   a=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(segment,axis=0),axis=1))]
   r=np.linspace(.0,a[-1],round(a[-1]/(2.17*size))+1)[1:-1]
   bead=np.stack([np.interp(r,a,segment[:,j])for j in range(3)],1)
   for k,p in enumerate(bead):
    # Almost spherical, with the irregular incised segments of a seed.
    cut=(k+3*i)%6==3
    g.oval(gold if cut else seed,p,[size,size*.987,size*.957],10,7)
    if cut:
     g.oval(sun,p+[.0,.0,size*.318],size*.79,9,6)
    elif p[2]>.039:
     for s in (-1,1):
      g.wire(old if k%7==0 else copper,[p+[s*.46*size*sin(a)**.81,size*cos(a),.82*size*sin(a)]for a in np.linspace(0,pi,8)],.00063,4)
  g.oval(seed,path[len(half)-1],size,9,6)
  g.oval(old,path[0],size,10,7)
 # Orient the two medallions so their top edges overlap the bead loops.
 jewel(g,[0.,1.393,.215],.027,ruby)
 jewel(g,[0.,1.31,.211],.039,jade)
 g.oval(gold,[0.,1.264,.213],[.006,.012,.006])
 g.oval(pearl,[0.,1.252,.216],[.007,.01,.007])
 g.oval(sun,[0.,1.353,.216],[.008,.007,.008])
 # Continue the thread across the shoulder and diagonally across the back.
 thread=[[148,1530,-119],[149,1570,-63],[149,1576,-18],[157,1569,12],[164,1547,54],[161,1518,97],[144,1488,151],[104,1455,193],[56,1418,209],[6,1360,207],[-51,1302,201],[-99,1252,180],[-143,1201,152],[-161,1178,126],[-173,1151,90],[-179,1122,37],[-172,1102,-19],[-157,1101,-81],[-119,1125,-116],[-54,1211,-145],[12,1306,-169],[89,1421,-157],[137,1479,-132], [148,1504,-119]]
 from pavana import lay_cord
 points,thread_bind=lay_cord(M,trail(thread+[thread[0]],.006)[:-1])
 seeds,g=g,Metalwork(M)
 for i in range(3):
  t=np.linspace(.0,66*pi,len(points))+i*2*pi/3
  g.wire(clay if i!=2 else pearl,points+np.stack([np.cos(t)*.713,-np.cos(t)*.7,np.sin(t)],1)*.0028,.00227,6)
 for p in points[25:30]:
  g.oval(pearl if p[1]>.15 and p[1]<1.548 else gold,p,.0056,8,6)
 on_shoulder=thread_weights(np.vstack(stations),np.vstack(weights))
 def bind(q,bones):
  x,y,z=q.T
  u=abs(x)
  area=ramp(u,.064,.16)*ramp(y,1.302,1.385)
  clav=ramp(u,.069,.189)*(.53+.42*ramp(y,1.433,1.533))*area
  lower=1.-ramp(y,1.17,1.34)
  hip=1.-ramp(y,1.048,1.209)
  W=np.stack([hip*lower,(1.-hip)*lower,1.-lower-clav,clav],1)
  J=np.tile(np.array([bones[j]for j in ('pelvis','spine_02','spine_03','clavicle_l')],'<u2'),(len(x),1))
  J[x<0,3]=bones['clavicle_r']
  j,w=on_shoulder(q,bones)
  strength=ease(y,1.418,1.466)*ease(u,.049,.093)
  # Retain the original pendant binding where the fingers settle.
  inf=np.zeros((len(q),len(bones)))
  rows=np.arange(len(q))[:,None]
  np.add.at(inf,(rows,J),W*(1.-strength[:,None]))
  np.add.at(inf,(rows,j),w*strength[:,None])
  J=np.argsort(-inf,axis=1)[:,:4].astype('<u2')
  W=np.take_along_axis(inf,J,axis=1)
  return J,W/W.sum(axis=1,keepdims=True)
 skin(M,seeds,'Rudraksha',bind)
 skin(M,g,'Sacred thread',thread_bind)
