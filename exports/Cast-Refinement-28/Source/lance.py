"""Ribbed steel points, a brazed socket and the forged hooks of the three-pronged staff."""
from armour import arc, badge, KIT
from couture import open_sheet
from action import *

def point(M,g,r,top,key,mats):
 antique,gold,shine,stone,hide,inside=mats
 edge=M.material('Axe | sharpened edge',tint('c6d2dd'),.81,.26)
 metal=M.material('Axe | dark etching',tint('566577'),.755,.33)
 shaft=M.material('Forge | strap',tint(r['sash']),.09,.46)
 triple=key in ('Trident','Sky','Sea')
 scale=.952 if key=='Lance' else 1.15
 token=KIT.get(r['name'],['','','','sun'])[3]
 def rib(x,y,height,w,turn):
  def blade(u,v,d):
   width=.002+w*sin(pi*(.01+v*.988))**.786*(1.36-.791*v)
   return np.array([x+turn*(sin(v*pi*.74)-v**3*.98)+u*width,y+v*height,d*(.001+.32*width*(1-abs(u)**.69))])
  for d in [-1,1]:
   for a,b,mat in [(-1,-.718,edge),(-.718,0.,metal),(0.,.72,metal),(.72,1.,edge)]:
    open_sheet(g,mat,[[blade(u,v,d)for u in np.linspace(a,b,6)]for v in np.linspace(0.,1.,30)])
   for s in [-1,1]:
    g.wire(gold,[blade(s*.651,v,d)for v in np.linspace(.08,.78,23)],.00115,6)
    for j in range(4):
     p=.17+j*.075
     arc(g,antique,[blade(s*t,p+u,d)for t,u in [(.061,.0),(.37,.042),(.61,.026)]],[.001,.002,.00033],6,12)
   g.wire(gold,[blade(0.,v,d)for v in np.linspace(.04,.893,25)],.00184,6)
 name=r['name']
 sun=name=='Aksha'
 fire=name=='Subahu'
 wing=name=='MarichaHost'
 rib(.0,top-.021,.404 if sun else .359 if triple else .329,
     .038 if sun else scale*.046,.026 if fire else 0.)
 if sun:
  # A hollow solar disk surrounds the base of a needle point.
  for d in (-1.,1.):
   for rad,w in [(.082,.0041),(.094,.0061),(.102,.0027)]:
    g.wire(gold if rad!=.094 else antique,
           [[rad*sin(t),top+.103+rad*cos(t),d*.016] for t in np.linspace(0.,2*pi,63)],w,9)
   for k in range(12):
    t=k*pi/6.
    p=np.array([0.,top+.103,d*.016])
    def sunray(u,a=0.):return p+np.array([sin(t+a),cos(t+a),0.])*u
    g.oval(shine,sunray(.094),.0058,10,7)
    if k%6:
     arc(g,gold,[sunray(.099),sunray(.11,.026),sunray(.136,.072)],[.003,.009,.00031],8)
 elif wing:
  for s in (-1.,1.):
   for j in range(4):
    a=.157-j*.018
    b=.298-j*.057
    path=[[0.,top+.069-.021*j,0.],[s*.049,top+.086-.017*j,0.],
          [s*.69*a,top+.51*b,0.],[s*.83*a,top+.76*b,-.021],[s*a,top+b,-.058]]
    arc(g,metal,path,[.018,.021,.013,.008,.0001],10)
    arc(g,gold,[(x,y,z+.015*(1.-i*.225))for i,(x,y,z)in enumerate(path)],[.003,.005,.002,.0004],7)
 elif fire:
  for s in (-1.,1.):
   for j in range(2):
    tip=top+.134+j*.093
    arc(g,antique,[[0.,top-.022,0.],[s*(.083+.022*j),top+.046,0.],
      [s*(.071+.019*j),tip-.014,0.],[s*(.094+.017*j),tip,0.]],
      [.011,.016,.009,.008],10)
    rib(s*(.094+.017*j),tip-.018,.102+.046*j,.023,.027*s)
 elif triple:
  for s in [-1.,1.]:
   pts=[[0,top-.016,0],[s*.068,top,0],[s*.123,top+.067,0],[s*.121,top+.137,0]]
   arc(g,antique,pts,[.024,.017,.012,.01],16)
   for d in [-1.,1.]:
    arc(g,gold,[(x,y,.015*d*(1-.12*i))for i,(x,y,z)in enumerate(pts)],[.003,.004,.0028],8)
   rib(.121*s,top+.103,.171,.022,-.035*s)
   g.oval(gold,pts[-1],[.02,.012,.016])
 for mat,t,bottom,radius in [(gold,.021,-.084,.022),(metal,-.018,-.09,.024),(shaft,-.085,-.196,.019)]:
  g.wire(mat,[[0,top+bottom,0],[0,top+t,0]],radius,19)
 for t in (.029,.018,-.011,-.023,-.071,-.087,-.111,-.181,-.197):
  g.wire(gold if t!=.029 else antique,[[0,top+t-.003,0],[0,top+t+.003,0]],.026 if t>-.09 else .0224,20)
 for d in [-1,1]:
  for k in range(3):
   h=k*.018
   arc(g,gold,[[.005*d,top-.024,.023],[d*(.026+h),top+.02,.014],[d*(.02+h),top+.058-.017*k,.009]],[.0064,.004,.00061])
 badge(g,mats,[0,top-.014,.022],.023,token)
