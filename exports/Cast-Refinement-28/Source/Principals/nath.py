"""A rigid gold hoop with pearl settings. Move the entire fitting on one alar anchor."""
from atelier import *
def hoop(M):
 g=Metalwork(M)
 # Local millimetres. Return the wire into the crease and through
 # the concealed side of the nostril. Keep a free circular front arc.
 axial=norm([.908,.096,.382])
 normal=norm(np.cross(axial,[0.,1.,-.087]))
 vertical=norm(np.cross(normal,axial))
 origin=np.array([12.64,54.87,115.43])
 def place(t,r=9.44,h=0.):
  bend=max(0,min(1,(-cos(t)-.17)/.83))
  sink=5.97*bend**1.27
  return (origin+axial*r*cos(t)+vertical*r*sin(t)+normal*(h-sink))*.001
 ts=np.linspace(-pi,pi,109)
 g.wire(0,[place(t) for t in ts],.00053+.00005*np.cos(2.*ts),13)
 # Rolled edge and fine knots between the graduated drops.
 g.wire(0,[place(t,9.957)for t in np.linspace(-1.811,.172,34)],.000271,8)
 for t in np.arange(-1.72,.25,.144):
  g.oval(0,place(t,10.08),.00049,8,5)
 for t,r in [(-1.827,.975),(-1.512,1.22),(-1.137,1.411),(-.681,1.537),(-.236,1.372),(.153,1.124),(.437,.887)]:
  g.oval(0,place(t,9.82),.001*(r+.16),13,7)
  g.oval(1,place(t,9.82,.649),r*.001,16,10)
 t=-.684
 g.wire(0,[place(t,r)for r in [9.035,11.2,12.84]],.00046,8)
 g.oval(0,place(t,12.953),.00155,15,9)
 g.oval(2,place(t,12.953,.674),.00119,12,8)
 g.oval(0,place(1.862),.00114,12,8)
 g.oval(2,place(1.997,9.47,.655),.000821,11,7)
 return g.geometry
