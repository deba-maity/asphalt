"""Lanka. Articulated cuirass and lamellar abdominal guard."""
from makara import *
def plate(M,mats):
 bronze,gold,shine,red,dark,silk,steel,black,old,fire=mats
 g=Metalwork(M)
 def curve(h,values):
  return np.interp(h,[.0,.12,.24,.34,.48,.635,.718,.834,.91,1.],values)
 levels=np.linspace(0.,1.,35);angles=np.arange(80)*2*pi/80
 def fit(t,h,r=.0):
  # A broad front with a raised midrib. Pull in below the pectorals,
  # then return over the belt. Leave a deep cut beneath each armpit.
  waist=curve(h,[.217,.214,.215,.219,.222,.229,.234,.213,.177,.158])
  front=curve(h,[.202,.197,.197,.20,.211,.219,.222,.216,.204,.173])
  back=curve(h,[.129,.129,.131,.135,.139,.147,.153,.146,.131,.116])
  height=1.001+h*.536
  c=cos(t);u=sin(t)
  f=max(.0,c)
  height-=.109*abs(u)**5*h**4
  height+=.044*(1.-f)*h**2
  height+=.027*h**6*(.744-np.cos(t*3.))
  tip=.016*np.exp(-np.square(u/.122))*np.sin(pi*h)**2*f
  z=(.5*(front+back)+r)*c+(.5*(front-back))+.034*f*u*u+tip
  x=u*(waist+r)*(.958+.075*f)
  # Roll the hidden skirt inward, beneath the overlapping girdle.
  roll=np.clip((.242-h)/.081,.0,1.)
  return np.array([x*(1.-.047*roll),height,z*(1.-.069*roll)])
 band(g,dark,fit,.0,1.,36,72)
 for h,r,col in [(1.,.008,black),(.989,.0048,bronze),(.973,.0025,gold),(.958,.002,shine)]:
  ribbon(g,col,fit,h,r,84)
 for v in range(4):
  def locus(t,k,r=.0):
   b=v*.063+.196
   h=b+.099*k+.122*abs(sin(t))**1.34+.025*abs(sin(2*t))
   return fit(t,h,.003+.014*(1.-k)**1.7+r)
  angles=np.linspace(-1.526,1.526,77)
  lame(g,black if v%2==0 else dark,[[locus(t,k)for t in angles]for k in np.linspace(0.,1.,12)])
  for h,k,r in [(0.,bronze,.00427),(.051,old,.00161)]:
   g.wire(k,[locus(t,h,.0016) for t in angles],r,7)
  for s in [-1.,1.]:
   for k in [.43,.93,1.41]:
    g.oval(gold,locus(k*s,.207,.004),.0047,10,6)
 # Fan-like collar with a low central pendant. Both crescent halves
 # connect beneath the guarded scales of the pauldrons.
 for s in [-1,1]:
  def throat(t,k,d=.0):
   y=.405+.249*np.sin(t*1.51)**1.26
   h=y+(.909+.043*sin(t*pi)-.102*t-y)*k
   return fit(s*t*1.418,h,.015+.0032*abs(sin(t*6*pi))*k+.004*cos(.91*np.pi*k)+d)
  ts=np.linspace(0.,1.,60)
  lame(g,steel,[[throat(t,k) for t in ts]for k in np.linspace(0.,1.,27)])
  for h,colour,w in [(0.,bronze,.0061),(.036,gold,.0021),(.064,old,.00096),(.937,gold,.0037),(.997,silk,.0073)]:
   g.wire(colour,[throat(t,h,.0023)for t in ts],w,7)
  for k in range(6):
   # Scored rays in the obsidian, deliberately quieter than the collar.
   t=.073+k*.119
   points=np.linspace(.0,1.,22)
   curve0=[throat(t+u*.089,.129+.706*u,.00135)for u in points]
   g.wire(bronze,curve0,.00136,6)
   g.oval(old,curve0[0],.0027,7,5)
 for t in (.465,.537,.606,.677,.748,.818):
  g.oval(bronze,fit(0.,t,.016),[.0057,.023,.007],10,7)
  g.oval(old,fit(0.,t,.02),[.0028,.019,.005],8,6)
 signet(g,mats[:6],fit(0.,.702,.032),.036,10)
 mount=g.finish(None,'Inlaid breastplate')
 # The plates track the moving spine. Bind them at their actual heights,
 # leaving the bosses entirely on the chest.
 M.j['nodes'][mount]['skin']=0
 skin=M.j['skins'][0]
 lookup=[skin['joints'].index(M.nameid(k)) for k in ('pelvis','spine_01','spine_02','spine_03')]
 for p in M.j['meshes'][M.j['nodes'][mount]['mesh']]['primitives']:
  a=p['attributes']
  v=M.arr(a['POSITION']);y=v[:,1]
  x=np.interp(y,[1.,1.113,1.234,1.345],np.arange(4))
  weights=np.maximum(.0,1.-abs(np.arange(4)-x[:,None]))
  j=np.tile(np.array(lookup,dtype='<u2'),(len(v),1))
  a['JOINTS_0']=add(M.j['accessors'],dict(bufferView=M.block(j.tobytes()),componentType=5123,count=len(v),type='VEC4'))
  a['WEIGHTS_0']=M.put(weights)
