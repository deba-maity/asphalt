"""Temple, parting, chignon and face-framing strands combed on the character's skull."""
from locks import Comb,sample
from action import *
def hide_part(M,labels):
 for idx,mesh in enumerate(M.j['meshes']):
  reduced=[p for p in mesh['primitives'] if M.j['materials'][p['material']]['name'] not in labels]
  if reduced:mesh['primitives']=reduced
  else:
   for n in M.j['nodes']:
    if n.get('mesh')==idx:
     n.pop('mesh',None);n.pop('skin',None)
class Curl:
 def __init__(self,M,r):
  self.M=M
  self.g=Comb(M)
  self.seed=np.random.default_rng(r['var'])
  grey=r['grey']
  tone=tint(['241716','241719','1e1318','291719'][r['var']%4])
  self.mats=[M.material('Signature locks '+str(i),tone*factor*(1.-grey*.84)+tint('d7c6ac')*grey**2.36*lum,.04,.58) for i,(factor,lum)in enumerate(((.53,.143),(1.,.28),(1.64,.51),(2.32,.94)))]
 def lock(self,p,width,n=2,steps=32,level=1,sides=9):
  rng=self.seed;t=np.linspace(0,1,steps)
  pts=sample(np.array(p)*.001,t)
  w=.001*np.interp(t,np.linspace(0,1,len(width)),width)
  self.g.wire(self.mats[level],pts,w,sides)
  if n==0:return
  df=norm(np.gradient(pts,axis=0))
  axis=xyz[np.abs(df).max(0).argmin()]
  x=norm(np.cross(df,axis));y=norm(np.cross(x,df))
  for j in range(n):
   angle=2*pi*(j+rng.uniform(-.16,.16))/n+rng.uniform(-.72,.88)*t+.16*np.sin(t*8+j)
   pos=pts+(x*np.sin(angle[:,None])+y*np.cos(angle[:,None]))*(w*rng.uniform(.95,1.09))[:,None]
   shade=(level+1 if j==0 else rng.choice([0,1,2,3],p=[.39,.22,.18,.21]))
   self.g.wire(self.mats[int(min(3,shade))],pos,np.clip(w*rng.uniform(.041,.09),.000025,.00126),5)
 def finish(self,h):self.g.finish(h,'Combed filaments')
def queen(M,h,r):
 name=r['name']
 if r.get('lead') or r['sex']!='F':return
 hide_part(M,{'Hair','SweptHair'})
 c=Curl(M,r);rng=c.seed
 high=name in ('Mandodari','Ruma','Malini','GarlandMaker','Kaikeyi','Shurpanakha','Ahalya','Guest04')
 old=r['grey']>.57;storm=name in ['Tataka','Shurpanakha','Lankini']
 v=r['var']
 g=Metalwork(M)
 core=c.mats[0]
 gold=M.material('Crown comb',tint('d29948'),.58,.32)
 # Inner mass closes the part, the sideburns and the nape.
 g.oval(core,[0,.103,-.026],[.082,.091,.104],42,30)
 g.oval(core,[0,.061,-.064],[.071,.077,.064],36,21)
 for d in (-1.,1.):
  g.oval(core,[d*.064,.118,.009],[.017,.043,.044],27,18)
 off=0 if high or name in ('Swayamprabha','Sumitra','Kausalya') else [-12,18,0,-23,5][v%5]
 styling={'Guest07':(15,.853),'GarlandMaker':(-18,1.08),'StallKeeper':(-9,.976),'Refugee':(-8,.87),'Manthara':(-17,.875),'Shabari':(-9,.92),'Mother':(-11,.906),'LankaMother':(16,.951),'Mourner':(4,.883),'TrijataLanka':(-16,.893),'Malini':(9,1.021),'Dipika':(-12,.93)}
 off,height_scale=styling.get(name,(off,1.))
 volume=2 if old else (6 if high else 4)
 for s in [-1,1]:
  # Parting starts at the hairline and turns back over the crown. Ribbons
  # pass above and behind the ear. Only the hairline edge touches the face.
  for j in range(15):
   u=j/14.;a=u*1.94
   y=142+49*height_scale*sin(a)+volume*u+3.4*sin(2.*a+v)*sin(a)
   z=97*cos(a)-11*u
   wav=(v%3)*2.+(4 if storm else 0.)
   pts=[[off*(1-u)+s*.38,y-2,z-3],
        [off*.75*(1-u)+s*22,y+7-.21*off*s,z],
        [s*46,y-1+4*sin(pi*u)-.21*off*s,z-7+wav*sin(j*1.6)],
        [s*67,127+41*sin(a),64-79*u+2*cos(j)],
        [s*(71+8*sin(a)),103+39*sin(a),39-87*u+wav*cos(j*2.)],
        [s*(79-7*u),98+22*sin(a),8-88*u],
        [s*(73-18*u),70+51*u,-44-54*u],
        [s*42,48+61*u,-89-21*u],[s*12,42+64*u,-109]]
   radius=8+volume*.32+.76*sin(j*3.3)
   if j==0:
    pts[0][1]-=4.;pts[0][2]+=5.
    pts[1][1]-=3.;pts[1][2]+=2.
    for k in [2,3]:pts[k][2]+=3.
   c.lock(pts,[4.1,radius*(.73 if j==0 else .91),radius,radius*1.12,12,13,10,12,4],3 if j<6 else 1,33,1+(j%4==2))
  # Fine, staggered temple sweeps following the raised hairline. Part
  # angle and side tendrils vary independently of the headdress.
  for j in range(68):
   t=rng.random()**1.4
   height=rng.uniform(-1.82,2.6)
   start=off+s*(.87+53*t)
   yy=139.+6.*sin(t*pi)-16.1*t*t+height
   zz=102.-18.6*t*t-7.8*t
   crest=7.+3.*sin(v)+1.4*cos(5.*t)
   p=[[start,yy,zz-4.7],[start+s*4.,yy+crest*.41,zz+1.1],[start+s*10.,yy+crest,zz+.39],[s*(48.+16*t),140.+6.*sin(t*pi)-4.*t,88.-26.*t],[s*(67.+4.*t),120.-4.*t,60.-17.*t]]
   c.lock(p,[.031,.28,.553,.38,.034],0,14,1+j%3,4)
  for j in range(9):
   u=j/8
   path=[[s*57,144.+12*u,79.-11*u],[s*(74+7*u),128.+21*u,61.-17*u],[s*(77+5*u),114.+12*u,45.-22*u],[s*(78+8*u),102.+6*u,10.-14*u],[s*82,87.,-24.-15*u]]
   c.lock(path,[1.73,4.2,5.81,4.1,.03],2,21,j%3,6)
  if old:
   # Cross the exposed temple with a fan of tapered locks curling above the ear.
   for j in range(11):
    u=j/10.
    chain=[[s*48,151+16*u,79.-14*u],[s*(63+6*u),144+17*u,76.-13*u],[s*(74+6*u),135+10*u,68.-12*u],[s*(80+7*u),126+6*u,57-10*u],[s*(82+8*u),116+6*u,42.-13*u],[s*(79+7*u),99+4*u,19-14*u],[s*(69+7*u),89,-26.-13*u]]
    for a in range(2,6):chain[a][0]+=s*4.3;chain[a][2]+=4.8
    c.lock(chain,[.1,3.2,6.72,7.23,6.01,4.89,.1],2,25,(1,2,1,1,2,1)[j%6],8)
  for j in range(4):
   shift=j*4
   c.lock([[s*48,142+shift,80-shift],[s*60,127+shift,71-shift],[s*67,111,61-shift],[s*70,93,45-shift],[s*65,79,45-shift],[s*67,65,46-shift]], [1.,6,7,5,2,.4],2,23,1)
  for j in range(3 if not old else 2):
   k=.8+j*.69
   dr=12 if high else -3
   c.lock([[s*65,119,64],[s*(67+k),103,54+k],[s*(65-1.3*k),87,52+k*2],[s*(62-1.9*k),67,56+k*2],[s*(63+2*k),54,48+k*4],[s*(70-k*2),43-dr,51+k*2],[s*(65-j),31-dr-j*6,57+k*4]], [1.1,1.74,1.37,1.33,.958,.49,.035],1,27,1)
  for j in range(8):
   start=rng.uniform(2,56)
   c.lock([[s*start,147-start*.26,96-start*.19],[s*(start+4),146-start*.26,96.7-start*.19],[s*61,126+j*.25,74],[s*70,112,54]], [.05,.47,.52,.08],0,16,2,5)
 # Small individual hairs along the part, swept into the larger ridges.
 for s in [-1,1]:
  for j in range(22):
   t=j/22.
   shift=-1.5*rng.random()
   c.lock([[off+s*(1+.28*(j%3)),139+height_scale*46*sin(t*1.35)+shift,104*cos(1.27*t)],
           [off+s*8,146+height_scale*50*sin(1.33*t)+shift,103*cos(1.34*t)],
           [off*.67+s*27,151+height_scale*49*sin(t*1.39)+shift,103*cos(t*1.37)],
           [s*56,143+height_scale*45*sin(t*1.39),84*cos(t*1.41)]],[.23,1.87,2.5,.42],1,18,1+j%2,6)
 # A braided bun or a folded plait behind the nape.
 from vesture import COVERED
 gathered=name in COVERED
 basey=128 if high else (43 if old else 74)
 if gathered:basey=81
 if name in ('Tataka','Shurpanakha'):basey=148
 for j in range(8):
  u=j*pi/4
  width,depth=(48,-97) if gathered else (66,-118)
  c.lock([[width*cos(t),basey+52*sin(t),depth+13*sin(3*t+u)-j] for t in np.linspace(u,u+3.56,9)],[7,16,17,14,10],1,28,1)
 for j in range(3):
  pts=[]
  for k in range(24):
   w=j*pi*2/3+.64*k
   if gathered:
    # Fold the plait at the nape instead of passing it through the veil.
    pts.append([18*sin(w)+3*sin(.23*k),52-5.*k,-103-12*sin(k*.12)-8*cos(w)])
   else:
    pts.append([21*sin(w)+4*sin(.23*k),52-14*k,-112-32*sin(k*.12)-9*cos(w)])
  c.lock(pts,[14,16,14,9,6,1],2,56,1+j%2)
 if high:
  for j in range(5):
   t=j*.38
   g.oval(gold,[.071*cos(t),basey*.001+.054*sin(t),-.124],[.003,.004,.018])
 for j in range(4):
  anchor,depth=(-.032,-.117) if gathered else (-.202,-.124)
  g.wire(gold,[[.028*sin(t),anchor-.005*j,depth+.018*cos(t)]for t in np.linspace(0,2*pi,26)],.0018)
 g.finish(h,'Knot and pins')
 c.finish(h)
