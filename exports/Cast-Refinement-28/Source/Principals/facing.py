"""Anchor the shoulder jewel to the upper row of gold braid."""
from atelier import *


def clasp(M):
 # Match the shoulder border rather than the head. Follow the folded
 # metal across the shoulder and tuck the fastening into the pallu.
 from mallika import bind,petal
 from collections import defaultdict
 rim=next(e['attributes']for e in M.j['meshes'][0]['primitives']if M.j['materials'][e['material']]['name']=='WovenBorder')
 p=M.arr(rim['POSITION'])
 ix=np.argmin(np.linalg.norm(p-[.072,1.559,.048],axis=1))
 ids=M.arr(rim['JOINTS_0'])[ix]
 weights=M.arr(rim['WEIGHTS_0'])[ix]
 formal=M.edition in ('SitaQueen','SitaCourtyard')
 g=Metalwork(M)
 gold=M.material('Forge | shoulder pin',tint('d99841' if formal else 'bd7832'),.72,.314)
 rim=M.material('Forge | edge',tint('ffd67d'),.661,.297)
 jewel=M.material('Enamel',tint('047761' if M.edition=='SitaCourtyard' else '8f183a'),.114,.193)
 nacre=M.material('Seed pearls',tint('ffedc3'),.27,.296)
 shadow=M.material('Bronze backing',tint('80401b'),.526,.42)
 mid=np.array([.072,1.559,.056])
 n=norm(np.array([-.156,.651,.787]))
 a=norm(np.cross([0,1,0],n));b=np.cross(n,a)
 def ring(t,r,h):return mid+r*(a*cos(t)+b*sin(t))+n*h
 scale=1. if formal else .731
 g.oval(shadow,mid,[.013*scale,.009*scale,.012*scale],17,12)
 for width,hue in [(.014,shadow),(.0137,gold),(.0096,rim)]:
  g.wire(hue,[ring(t,width*scale,.006*scale)for t in np.linspace(0,pi*2,37)],.00161*scale,7)
 for j in range(9):
  t=j*pi*2/9.
  petal(g,gold,mid+n*.006*scale,n,.015*scale,t,.121,.041)
  g.oval(nacre if formal else rim,ring(t,.012*scale,.011*scale),.00242*scale,10,7)
 g.oval(rim,mid+n*.010*scale,[.0081*scale,.0084*scale,.0064*scale],20,11)
 g.oval(jewel,mid+n*.013*scale,.0059*scale,20,12)
 tracks=defaultdict(list)
 for mat,parts in g.geometry.items():
  for v,normal,tri in parts:tracks[mat].append((np.tile(ids,(len(v),1)),np.tile(weights,(len(v),1))))
 bind(M,g,tracks)
