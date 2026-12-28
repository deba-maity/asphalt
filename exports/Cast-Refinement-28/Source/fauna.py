from creatures import beast
from ornament import vanara,mantle,set_jewels
from props import perform
from jewels import guard,colours,signet
from atelier import *

def trim(M,r):
 frame=M.attach()
 key=r['gear']
 g=Metalwork(M)
 gold,pearl,stone,bronze=set_jewels(M,r['gem'])
 tooth=M.material("Old ivory",tint("fcdea6"),.08,.41)
 russet=M.material("Cinnamon",tint(r['sash'])*[.57,.27,.16],0,.72)
 strand=M.material('Grey guard hairs',tint("9b8d71" if key=='Bear' else "ffe9c5"),.02,.562)
 umber=M.material("Ebony",tint("261512"),.0,.64)
 vermilion=M.material("Tilak",tint("bc2e10"),.07,.49)
 if key=='Bear':
  M.j['nodes'][M.nameid('Tail00')]['scale']=[.0005]*3
  g.oval(russet,[0,.102,-.062],[.151,.153,.124],40,26)
  g.oval(strand,[0,.048,.141],[.081,.044,.06],28,21)
  g.oval(umber,[0,.065,.192],[.042,.022,.024],24,20)
  for s in [-1,1]:
   g.oval(umber,[.106*s,.201,-.017],[.047,.049,.026],20,16)
   g.oval(russet,[.106*s,.201,.001],[.029,.033,.014])
   g.wire(umber,[[0,.043,.206],[s*.035,.036,.2],[s*.067,.046,.174]],.0045)
   g.oval(umber,[.022*s,.065,.211],[.009,.007,.008],12,8)
   for i in range(41):
    a=i/40
    g.wire(strand if i%3==0 else umber,[[s*(.034+.089*a+.009*sin(t*pi)),.05+.063*a-t*(.083+.013*sin(i)),.159-.075*a+.017*t] for t in np.linspace(0,1,16)],np.linspace(.008,.0004,16))
 elif key in ['Lion','Strike','Silver','North','Ox','Fire']:
  for s in [-1,1]:
   for i in range(28):
    w=i/27;z=.092-.185*w
    g.wire(strand if key=='Silver' or i%7==0 else russet,[[s*(.096+.025*sin(w*2.3)+.052*t),.113+.051*w-.132*t*t-.015*sin(i)*t,z-.039*t] for t in np.linspace(0,1,13)],np.linspace(.014,.00042,13))
   if key in ['Lion','Strike']:g.wire(tooth,[[.052*s,.009,.161],[.057*s,.027,.175],[.053*s,.061,.188]],[.011,.009,.001])
 if key=='Pearl':
  for s in [-1,1]:
   for j in range(19):
    u=j/18
    g.wire(umber,[[s*(.11+.031*sin(u*pi)-.025*sin(t*5.73)),.192-.334*t-.023*u,-.074+.136*u-.085*t]for t in np.linspace(0,1,22)],np.linspace(.019,.002,22))
   for j in range(3):
    radius=.14+.005*j
    g.wire(pearl,[[radius*sin(t),.145+.011*j-.052*sin(t)**2,.103*cos(t)]for t in np.linspace(0,pi*2,45)],.0026)
 if key in ['Wind','Lion','Prince','Fire','Heir','East','North','Loom']:
  for s in [-1,1]:
   g.wire(pearl,[[s*.013,.172,.111],[s*.009,.148,.117],[s*.003,.142,.116]],.0026)
  g.wire(vermilion,[[0,.146,.118],[0,.166,.114]],[.003,.001])
 if key in ['Pearl','Herb','Silver','Sun','East','Loom','Scout']:
  for s in [-1,1]:
   for j in range(5):
    center=np.array([s*(.114+.026*sin(j*.69)),.147-.043*j,.017-.009*j])
    g.oval(stone,center,.0094)
    for t in np.arange(6)*pi/3:
     g.oval(pearl if key=='Pearl' else gold,center+[.012*sin(t),.012*cos(t),0],.0063,8,6)
 if key=='Lion':
  g.oval(gold,[0,.258,.022],[.034,.041,.022])
  for t in np.arange(14)*pi/7:
   g.wire(gold,[[.032*sin(t),.259+.034*cos(t),.02],[.072*sin(t),.259+.072*cos(t),.02]],[.011,.00024])
  g.oval(stone,[0,.26,.043],[.023,.024,.005])
 g.finish(frame,'Marks of the forest')
 if key in ['Wind','Lion','Fire','Prince','Heir','Strike','Ox','Bear']:
  m=colours(M,r['gem'],r['skirt'])
  for side in ('l','r'):guard(M,m,side,key in ('Wind','Lion'))
 if key in ['Lion','Prince','Pearl','Herb','Bear','Wind']:
  cord=Metalwork(M)
  for i in range(52):
   x=i/51
   center=[(x-.5)*.36,.105-.215*sin(x*pi),.085+.091*sin(pi*x)]
   cord.oval(pearl if key in ['Pearl','Herb'] or i%3 else stone,center,.0086 if key=='Pearl' else .0108)
  if key!='Herb':signet(cord,colours(M,r['gem'],r['skirt']),[0,-.13,.181],.036)
  cord.finish(M.attach('spine_03'),'Necklace')
def king(M,r):
 g=Metalwork(M)
 gold,pearl,stone,bronze=set_jewels(M,r['gem'])
 if r['name']=='Sampati':
  for s in [-1,1]:
   for j in range(13):
    w=j/12
    g.wire(pearl,[[s*(.151-.06*w+.026*sin(t*2.36)),.086+.107*w-.081*t,.049-.206*t-.041*w] for t in np.linspace(0,1,16)],np.linspace(.009,.00041,16))
 if r['name']=='Garuda':
  for j in range(-7,8):
   k=j/7
   start=[.16*k,.181-.044*k*k,.054]
   tip=[.263*k,.429-.157*k*k,-.044]
   g.wire(gold,[start,tip],[.023,.003],12)
   g.oval(stone,np.array(start)*.27+np.array(tip)*.73,[.016,.023,.017])
 g.finish(M.nameid('Gaze'),'Feather corona')
 for mesh in M.j['meshes']:
  for pr in mesh['primitives']:
   a=pr['attributes']
   if 'COLOR_0' in a:
    c=M.arr(a['COLOR_0'])
    if c.dtype!=np.float32:continue
    if r['name']=='Sampati':c[:,:3]*=[.53,.515,.624]
    if r['name']=='Garuda':
     if mesh['name'] in ['Gaze','Mandible']:c[:,:3]=np.clip(c[:,:3]*[1.17,.94,.679],.0,1.)
     elif mesh['name'].startswith(('Cervical','Flight')):c[:,:3]*=[.95,.761,.748]
     else:c[:,:3]=np.minimum(1.,c[:,:3]*[1.982,1.116,.716]+[.035,.014,.0])
    M.set(a['COLOR_0'],c)
def companion(r):
 kind=r['kind']
 if kind=='ape':
  from searchers import formation
  return formation(r)
 M=beast(r)
 if kind=='bird':king(M,r)
 if kind=='deer':
  if r['gear']=='Fallow':
   for mesh in M.j['meshes']:
    mesh['primitives']=[p for p in mesh['primitives'] if M.j['materials'][p['material']]['name']!='Antler']
  from chital import coat
  coat(M,r)
 return M
