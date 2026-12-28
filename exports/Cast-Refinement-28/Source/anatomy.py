"""A set of hand-fit facial landmarks. Values are offsets in millimetres in rest space."""
from atelier import *
# mandibular angle • cheeks • canthus • nasal bridge • alae • mental fold • mouth width • lip corners • forehead
FEMALE={
'Malini':(-1,3,1,2,-1,-1,-2,1,2),'Ahalya':(-2,1,1,-2,0,1,1,1,0),
'Tataka':(7,5,-2,-2,5,3,5,-3,-4),'Guest01':(3,4,1,-3,2,0,2,1,1),
'Guest04':(-3,-2,-1,0,0,3,-2,0,2),'Guest07':(5,3,2,-3,-1,-1,1,2,-2),
'GarlandMaker':(1,3,-1,-1,2,1,1,0,2),'StallKeeper':(5,6,-2,2,2,0,3,3,-1),
'Kaikeyi':(-3,0,2,3,-2,2,-1,-1,-2),'Kausalya':(4,5,-2,-3,1,0,2,1,4),
'Sumitra':(0,-2,1,1,1,2,0,1,0),'Manthara':(3,-3,-3,6,2,4,-1,-4,-3),
'Dipika':(-3,1,1,-4,-2,0,-2,2,3),'Potter':(1,4,2,1,4,0,1,2,2),
'Dyer':(-2,1,1,-1,3,1,2,0,-1),'Mother':(3,-1,-2,-1,0,1,3,-2,1),
'Refugee':(-1,-1,0,3,0,2,0,-2,-2),'Anasuya':(-2,2,-1,3,-2,3,0,1,-1),
'Mala':(-3,0,2,0,0,1,0,2,0),'Shurpanakha':(-3,4,3,1,-2,3,3,1,-4),
'Shabari':(4,6,-2,-2,3,-1,3,2,3),'Ruma':(-2,3,1,-3,-1,0,-1,2,1),
'Swayamprabha':(0,-1,0,4,-2,3,-2,0,-2),'Lankini':(6,5,2,4,2,3,1,-3,-3),
'Mandodari':(-2,3,1,0,-1,3,1,-1,1),'TrijataLanka':(5,0,-1,3,3,0,0,-1,2),
'GroveGuard':(3,1,2,-2,1,-1,0,0,-1),'IslandDyer':(-1,5,-1,1,2,1,0,1,2),
'Resident':(1,-2,-1,-3,1,-1,1,1,0),'LankaMother':(4,5,0,-2,3,-1,2,-1,1),
'Mourner':(-2,2,-2,3,2,2,1,-3,2)
}
def female(q,original,r):
 if r['name'] not in FEMALE:return q
 jaw,cheek,tilt,bridge,ala,chin,mouth,smile,temple=FEMALE[r['name']]
 x,y,z=(1000*original).T;u=abs(x);s=np.tanh(x/12)
 front=np.clip((z-38)/41,0,1)
 def mark(X,Y,U,V):
  return np.exp(-((u-X)/U)**2-((y-Y)/V)**2)*front
 jawline=mark(46,21,27,29)
 convex=mark(42,65,23,24)
 cheekbone=mark(47,72,19,17)
 tip=mark(0,59,14,14)
 nose=mark(11,55,8,9)
 corners=mark(22,34,12,11)
 middle=mark(11,34,14,9)
 eye=mark(31,95,22,14)
 brow=mark(29,111,24,10)
 head=mark(53,123,25,26)
 mental=mark(1,8,32,18)
 age=r['grey'];i=r['var'];asym=sin(i)*np.sign(x)
 lower=mark(46,44,20,19)
 deltaX=s*(jaw*jawline+.93*cheek*convex+temple*head+ala*nose+.84*mouth*corners)
 deltaX+=s*(age*1.6*lower-1.33*jawline)+.55*cos(i)*tip
 deltaY=.087*tilt*(u-29)*eye+.16*tilt*(u-32)*brow
 deltaY+=(-chin*mental+(smile+.61*asym)*corners+.61*asym*brow+.31*cheek*cheekbone)
 # Softer, less stamped lips. Each shape follows the original mobile socket.
 deltaY-=(.11+.21*age)*(y-34.)*middle
 deltaY+=(-2.2*lower-3.9*corners-2.3*cheekbone-1.74*nose-1.28*eye)*age
 deltaZ=(bridge*tip+(.39*bridge+.74)*mark(1,77,9,23)+.36*cheek*cheekbone+.83*cheek*lower)
 deltaZ+=.81*ala*nose+.54*chin*mental+.64*asym*corners-.72*middle
 deltaZ+=(-1.66*eye+1.16*brow+1.07*mark(31,80,23,5)-.65*mark(31,83,21,3)+.74*lower)*age
 deltaZ+=1.5*mark(21,50,15,11)-1.28*mark(26,47,5,13)
 if r['face']=='kaikeyi':
  deltaY+=.81*tip+.98*convex-.082*(y-94)*eye
  deltaZ+=1.76*convex-1.34*corners+1.21*mental+1.85*mark(31,82,23,6)-.46*eye
  deltaX-=s*.73*mark(14,57,14,8)
 if r['name'] in ['Tataka','Lankini']:
  rage=1. if r['name']=='Tataka' else .09
  deltaY+=rage*(.313*(u-34)*brow+2.4*nose+.151*(u-30.)*eye+.374*(y-95)*eye+2.31*corners)
  deltaZ+=rage*(5.*brow+4.*cheekbone-2.6*eye-3.4*lower+1.8*middle+2.*nose)
  deltaX+=rage*(1.94*jawline+3.85*corners-1.81*eye)*s
 delta=np.stack([deltaX,deltaY,deltaZ],1)*.001
 if r['face']=='sita':
  delta*=np.array([.48,.44,.167])
 return q+delta
