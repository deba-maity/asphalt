"""Unequal glances, delayed blinks and the moving profiles of the three-headed warrior."""
from action import *
def regard(r,names,w,side=0):
 from battle import FIGHTERS,challenge
 if r['name'] in FIGHTERS:return challenge(r,names,w,side)
 name=r['name'];seed=(r['var']%9)*.11
 delay=seed*.47+side*.29
 cuts=[1.09+delay,3.51-delay]
 ft=np.unique([.0,.74,1.48,1.882,2.016,2.218,2.692,3.177,3.98,4.11,4.341,4.713,5.2]+[m+dt for m in cuts for dt in [-.129,-.061,.0,.066,.161]])
 v=np.broadcast_to(w,(len(ft),len(w))).copy()
 def value(k,x):
  if k in names:v[:,names.index(k)]=x
 a=2*pi*ft/5.2
 pulse=np.sin(a+.27*side)
 active=.5-.5*np.cos(a)
 gaze=np.interp(ft,[0.,.721,1.73,1.88,2.51,2.62,3.89,4.02,4.45,5.2],[.01,-.012,.033,.187,.184,.151,.087,-.084,-.097,.01])
 gaze*=1 if r['var']%2 else -1
 if side:gaze=side*(.129-.244*active+.096*np.sin(a))
 if name=='Indrajit':gaze=-.06-.111*active
 if name=='Kumbhakarna':gaze=.113-.213*active
 for k,x in [('LookLeft',gaze),('LookRight',-gaze)]:value(k,np.maximum(.0,x))
 value('LookDown',(.139+.183*active) if name=='Kumbhakarna' else .021+.034*active)
 value('Blink',sum(np.exp(-((ft-x)/np.where(ft<x,.051,.076))**2) for x in cuts))
 value('Breath',.069+.061*pulse)
 value('Mouth02',.029+.066*active)
 value('Mouth05',.061+.096*np.clip(pulse,.0,1.))
 if name in ['Khara','Kumbhakarna','Viradha','Prahasta']:
  value('Mouth06',.127+.098*active)
  value('Focus',.227+.171*active)
 if name=='Kumbhakarna':
  # Sight the approaching figure below, then lower the chin into the guard.
  value('LookDown',.24+.193*active+.041*pulse)
  value('Steady',.113+.246*active)
  value('Squint',.083+.158*active)
  value('Mouth02',.093+.093*active)
  value('Mouth06',.15+.221*active)
  value('Breath',.121+.111*pulse)
 if name=='Indrajit':
  value('Steady',.274+.177*active)
  value('Squint',.132+.163*active)
  value('Mouth01',.137+.088*pulse)
 v[-1]=v[0]
 return ft,v
def three(M,mount,spec,side,turn,ft):
 node=M.j['nodes'][mount]
 position=[side*.142,-.002,-.091]
 swing=np.array([mul(euler(.0,np.degrees(turn)-8.9*side,0.),euler(2.1+side*3.7*cos(t*pi/2.6),9.41*side*sin(t*pi/2.6+side*.61),-5.4*side)) for t in ft])
 swing[-1]=swing[0]
 node.update(translation=position,rotation=swing[0].tolist(),scale=[.802]*3)
 M.track(mount,'rotation',ft,swing)
 g=Metalwork(M)
 old=M.material('Forge | black',tint('242d41'),.613,.499)
 gold=M.material('Antique gold',tint('cc9c55'),.58,.368)
 gem=M.material('Side seal',tint(spec['gem']),.384,.34)
 scalp=M.material('Forge | strap',tint('21181a'),0,.54)
 g.oval(scalp,[0,.084,-.062],[.107,.122,.107],38,23)
 for s in [-1,1]:
  for j in range(6):
   d=j*.006
   g.wire(scalp,[[s*.057,.154,.044-d],[s*.081,.114,.041-d],[s*.079,.099,.034-d],[s*.074,.069,.031-d]],[.014,.011,.009,.002])
 g.oval(old,[0,-.035,.019],[.084,.109,.081],30,18)
 for j in range(5):
  g.wire(gold,[[.082*sin(t),-.019-.016*j-.023*cos(t),.018+.082*cos(t)]for t in np.linspace(0,2*pi,36)],.003)
 for s in [-1.,1.]:
  g.wire(gold,[[s*.081+.0138*cos(q),.029+.0147*sin(q),.032] for q in np.linspace(0,2*pi,27)],.00299)
  g.oval(gem,[s*.081,.012,.032],.007)
  g.wire(gold,[[s*.025,.017,.097],[s*.031,.028,.116],[s*.034,.044,.118]],[.005,.003,.0001],10)
 g.finish(mount,'Triple gorget')
