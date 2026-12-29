"""A chased, lobed gada with a flared foot and a separate weighted striking crown.
The openwork of the vanara court and the blackened iron fittings of Lanka share a grip.
"""
from action import *
from couture import open_sheet
from armour import arc
from jewels import signet
import math
def turn(g,mat,profile,n=48,flute=None):
 ts=np.arange(n)*2*pi/n
 def path(y,r):
  return [[(r if not flute else flute(y,r,t))*sin(t),y,(r if not flute else flute(y,r,t))*cos(t)]for t in ts]
 surf=np.array([path(y,r)for y,r in profile])
 g.grid(mat,surf,norm(np.cross(np.roll(surf,-1,axis=1)-np.roll(surf,1,axis=1),np.gradient(surf,axis=0))))
def rim(g,mat,y,r,w,n=52):
 g.wire(mat,[[r*sin(t),y,r*cos(t)]for t in np.linspace(0,2*pi,n)],w,8)
def mace(M,g,r,mats):
 old,gold,gleam,red,hide,shade=mats
 name=r['name'];holy=name in ['Hanuman','Vali','Sugriva','Angada']
 giant=name in ['Kumbhakarna','Viradha']
 iron=M.material('Forge | iron',tint('563b33' if giant else '343143'),.78,.263)
 dark=M.material('Forge | patina',tint('542623' if holy else '1f1a23'),.68,.421)
 pat=M.material('Forge | ribs',tint('d29b44' if holy else '905433'),.749,.362)
 strip=M.material('Forge | strap',tint('521d19' if holy else '371c1a'),0,.568)
 bright=M.material('Forge | pale',tint('f6ce73' if holy else 'a38972'),.87,.328)
 metal=pat if holy else iron
 accent=bright if holy else pat
 # The taper to the narrower grip is flanked by the guards for the fingers.
 foot=-.334 if holy else -.683 if giant else -.421
 y0=.55 if giant else .511
 turn(g,metal,[(foot-.056,.001),(foot-.049,.021),(foot-.024,.041),(foot,.044),(foot+.031,.028),(foot+.071,.024),(-.124,.02),(-.1,.026),(-.091,.018 if holy else .018),(.09,.018 if holy else .018),(.114,.026),(.173,.022),(y0-.162,.027),(y0-.133,.04),(y0-.071,.039),(y0,.076)])
 for y,rad in [(foot-.031,.038),(foot-.015,.044),(foot,.045),(foot+.027,.033),(foot+.052,.029),(-.127,.023),(-.107,.029),(.102,.025),(.114,.031),(.128,.029),(.172,.026),(y0-.178,.031),(y0-.16,.033),(y0-.115,.043),(y0-.098,.046)]:
  rim(g,accent,y,rad,.0038)
 for i in range(9):
  t=i*2*pi/9
  for a,b,ra,rb in [(foot+.056,-.133,.027,.02),(.173,y0-.18,.022,.028)]:
   arc(g,bright,[[sin(t)*(ra*(1-u)+rb*u),a*(1-u)+b*u,cos(t)*(ra*(1-u)+rb*u)]for u in np.linspace(0,1,6)],[.002,.0016],6,10)
  g.oval(red,[.045*sin(t),foot-.008,.045*cos(t)],.0051,8,5)
 for i in range(2):
  u=np.linspace(0,1,173);k=u*20*pi+pi*i
  rr=.0197 if holy else .0184
  wrap=.006
  if getattr(M,'fighter',False):
   rr=.01785
   wrap=.00173
  g.wire(strip if i==0 else (dark if holy else hide),np.stack([rr*np.cos(k),-.092+.186*u,rr*np.sin(k)],axis=-1),wrap,7)
 # A ring of inward-pointing petals cups the collar at the base.
 for i in range(12):
  t=pi*i/6
  arc(g,accent,[[.037*sin(t),y0-.109,.037*cos(t)],[.043*sin(t),y0-.05,.043*cos(t)],[.083*sin(t),y0-.012,.083*cos(t)],[.101*sin(t),y0+.022,.101*cos(t)]],[.004,.011,.009,.001])
 radius=.171 if giant else .143 if holy else .118
 height=radius*(2.03 if holy else 1.96 if giant else 2.33)
 count=12 if holy else 9 if giant else 10
 def surface(t,v,h=0.):
  z=v**1.16
  w=radius*(.308*(1-v)+.145*v+.767*max(0,sin(pi*z))**.711)
  w*=.944+.051*cos(count*t)*sin(pi*v)
  return np.array([(w+h)*sin(t),y0+v*height,(w+h)*cos(t)])
 ts=np.arange(120)*2*pi/120
 q=np.array([[surface(t,v)for t in ts]for v in np.linspace(0,1,41)])
 g.grid(dark,q,norm(np.cross(np.roll(q,-1,axis=1)-q,np.gradient(q,axis=0))))
 for i in range(count):
  t=i*2*pi/count
  # Quatrefoil facets are convex and framed by a nib of gold on each side.
  def leaf(x,v):
   f=sin(pi*v)**.76
   phi=t+.963*x*pi/count
   return surface(phi,v,.005+f*(1.-x*x)*(.017 if holy else .039 if giant else .027))
  open_sheet(g,metal,[[leaf(x,v) for x in np.linspace(-1.,1.,11)]for v in np.linspace(.042,.998,24)])
  for side in (-1,1):
   g.wire(accent,[leaf(.89*side,v) for v in np.linspace(.065,.92,23)],.0023,6)
   for a,b in [(.066,.467),(.948,.655)]:
    arc(g,accent,[leaf(side*.56*sin(u*pi),a+(b-a)*u)for u in np.linspace(0,1,9)],[.0021,.0031,.0026,.00087],6,16)
  for u in [.159,.765,.903]:
   g.oval(bright,leaf(0.,u),.0034,8,5)
  tip=leaf(0.,.566)
  g.oval(accent,tip,.013,13,9)
  vector=np.array([sin(t),0,cos(t)])
  if holy:
   g.oval(red,tip+vector*.008,.008,13,9)
   g.oval(gleam,tip+vector*.013+[0,.002,0],.0024)
  else:
   arc(g,iron,[tip,tip+vector*.02,tip+vector*(.068 if giant else .051)+[0,.011,0]],[.017,.013,.0001],12,14)
   g.oval(pat,tip+vector*.006,.014)
 for v in [.04,.068,.926,.973]:
  g.wire(accent,[surface(t,v,.009) for t in np.linspace(0,pi*2,88)],.005)
 y=y0+height
 turn(g,metal,[(y-.026,.017),(y-.009,.059),(y+.004,.051),(y+.016,.036),(y+.034,.024),(y+.051,.029),(y+.071,.018),(y+.111,.001)])
 for h,d in [(.002,.054),(.015,.04),(.025,.029),(.044,.029)]:rim(g,accent,y+h,d,.004)
 if holy:g.oval(red,[0,y+.056,0],[.021,.021,.021],18,11)
