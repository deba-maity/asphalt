"""Character-specific bony and soft-tissue profiles. Adapt the beard with the same deformation."""
from action import *
from coif import Curl
# bizygomatic width, jaw, brow relief, orbital angle, nose projection, alar width, lip spread, jaw drop
profiles={
 'ThirdClaimant':(-1.51,-1.34,1.32,.84,5.71,-1.77,-2.08,4.51),
 'HermitageLancer':(-1.9,-2.61,4.21,.36,3.81,-1.3,-1.98,3.74),
 'HermitageSlinger':(3.71,2.87,3.03,-.38,-2.7,2.88,2.27,-1.92),
 'HermitageShield':(1.68,4.92,3.47,-.963,-1.7,2.1,3.34,2.3),
 'BannerBearer':(1.17,-2.94,1.34,.78,1.71,-1.69,.92,1.71),
 'GateSentry':(-1.58,-.73,.94,.73,4.89,.54,-1.19,4.19),
 'Footman01':(1.74,2.53,3.41,-.44,.0,2.46,1.54,-.9),
 'Footman02':(-1.31,-2.41,1.27,.519,-1.34,-1.21,-1.11,.44),
 'Footman03':(-1.19,1.07,.91,.34,4.19,-.75,1.73,3.74),
 'ChariotGuard':(1.69,5.7,3.38,-.56,4.1,.31,2.07,3.71),
 'Watchman':(-2.37,-2.06,2.14,.78,-2.54,-2.07,-1.09,2.37),
 'Guard':(5.07,4.82,4.68,.88,-1.76,3.76,2.75,-1.62),
 'Herald':(2.74,1.47,2.61,-.68,4.13,1.13,3.71,3.09),
 'Attendant01':(-1.11,.81,2.64,.64,3.39,-1.65,-1.74,3.44),
 'Attendant02':(2.48,3.74,.34,-.94,-1.1,2.74,.68,1.96),
 'Attendant04':(1.17,-1.01,1.07,-.53,-2.73,-.63,1.76,-1.81),
 'SpearGuard':(-1.09,3.7,4.63,.64,2.36,1.11,-1.76,5.62),
 'Shyenagami':(-1.16,-2.5,3.67,-.61,6.3,-2.1,-.67,4.1),
 'Prithugriva':(3.12,6.79,5.15,.782,-2.36,1.43,3.3,1.16),
 'Yajnashatru':(-1.89,-2.03,3.77,-.48,5.41,.21,-1.24,4.36),
 'Vihangama':(6.13,3.1,4.88,1.19,-1.91,2.59,3.68,-1.65),
 'Karaviraksha':(3.01,7.33,5.47,1.33,-1.68,3.61,-1.62,2.77),
 'Parusha':(-.73,.68,3.69,-.422,3.61,-1.19,2.08,5.21),
 'Kalakarmuka':(3.22,-1.11,4.81,1.49,3.38,-1.31,.96,3.73),
 'Hemamali':(-2.15,-3.21,1.71,.788,1.17,-2.78,-2.13,1.64),
 'Mahamali':(2.41,4.89,3.52,.633,-2.38,1.69,4.16,2.53),
 'Rudhiraksha':(5.29,3.66,5.86,1.18,1.07,3.2,1.72,2.7),
 'Mahakapala':(4.33,2.73,6.67,-.581,2.09,2.71,-1.93,4.24),
 'Sthulaksha':(4.32,5.92,2.17,.532,-3.81,2.7,3.61,2.32),
 'Pramathi':(-1.18,-1.31,5.78,.742,-2.34,1.57,1.59,3.41),
 'EarlierPrince':(2.,3.4,1.4,.53,2.7,1.42,-1.,2.3),'RivalPrince':(-2.4,-1.8,2.6,.86,-1.7,-1.2,1.37,3.74),
 'Attendant03':(2.87,3.67,.79,-.4,1.81,.39,1.1,-1.46),'Prince':(-1.31,-2.,1.7,.57,-1.61,-1.13,-1.87,1.5),
 'Sarpasya':(-1.64,1.76,4.02,1.19,3.13,-1.14,-1.42,4.71),'RakshasaArcher':(4.37,6.13,3.95,-.61,-4.28,3.36,2.12,2.42),
 'Guest02':(2.16,3.71,1.,-.41,2.72,2.11,1.8,3.54),'Jambumali':(4.35,4.73,4.95,.79,-1.14,2.19,2.81,3.11),
 'Bharata':(1,1,2.,0.,2.,-1.,2.,3.),'Shatrughna':(-1.,2.,1.,.5,-3.,1.,1.,-1.),
 'Dasharatha':(2.1,4.,2.,-.6,4.,2.,0.,4.),'Janaka':(1.,-2.,1.5,.0,-3.,-1.,1.,1.6),
 'Vibhishana':(-2.8,-2.,1.8,.6,1.,-2.,-2.,3.),'Suparshva':(1.4,5.,2.,-.5,2.,3.,2.,4.),
 'Sumantra':(3.,2.,.5,-.6,3.,2.,2.,-1.),'Guha':(4.,6.,2.5,-.2,-2.,3.,3.,2.),
 'Ketu':(-1.,0.,1.,.5,-3.,1.,0.,-1.),'Charioteer':(3.,4.,1.,-.4,1.,-1.,2.,3.),
 'Warden':(3.,5.,3.,-1.,1.,3.,2.,4.),'PalaceGuard':(1.,4.,2.,-.4,-3.,1.,3.,1.),
 'Indrajit':(3.,1.,4.,1.21,-1.3,-1.4,.8,2.6),'Aksha':(-2.6,-3.8,1.41,.43,2.26,-2.47,-1.36,.07),
 'MarichaHost':(5.,4.,5.,1.34,-6.,3.,3.,4.),'Subahu':(1.4,7.7,6.6,-1.16,5.,2.04,5.2,6.1),
 'Kumbhakarna':(8.,9.,8.,.61,-4.,4.,6.,5.),'Prahasta':(2.,2.5,3.,.71,3.,-.2,1.5,3.),
 'Atikaya':(-1.,2.,5.,1.11,-1.,2.,1.5,5.),'Narantaka':(3.92,.41,3.41,1.25,-4.26,2.51,1.36,5.23),
 'Devantaka':(5.29,7.5,6.73,.57,-2.97,2.28,-1.21,2.),'Mahodara':(6.,8.,4.,-.1,3.,3.,3.,2.),
 'Mahaparshva':(-1.2,1.35,3.98,-.36,4.1,-1.61,-.973,4.42),
 'Khara':(5.2,6.8,5.,.88,3.,4.,4.,4.),'Dushana':(4.61,8.,6.,.75,-7.,4.,3.,2.),
 'Trishira':(-.9,3.5,4.,1.11,-2.,-1.,1.,3.1),'Viradha':(6.,9.,7.,.73,-6.5,4.,6.,5.),
 'Parashurama':(2.6,5.,3.5,.36,1.,-1.,3.,3.1),'Vishvamitra':(-.7,1.,2.,.22,2.,-2.,1.,4.),
 'Indra':(-1.,3.7,2.3,.48,-3.5,-1.,1.,2.),'Brahma':(3.,4.,2.,-.1,.0,2.,3.,2.),
 'Agni':(1.6,2.,3.4,.77,-1.,1.,1.,4.),'Ocean':(3.,5.,2.6,.3,-1.,1.3,3.,2.),
 'Valmiki':(2.87,3.3,.088,-.86,-1.4,1.3,-1.53,4.06),'Gautama':(-1.4,2.76,2.7,-.38,3.47,1.2,1.1,3.4),
 'Atri':(-2.1,1.83,1.42,.28,2.2,.63,-1.64,1.2),'Agastya':(5.23,6.31,2.8,.56,-3.16,3.29,5.,1.7),
 'Vasishtha':(1.61,-1.46,1.41,-.58,2.96,2.32,1.5,4.67),'Guest06':(-2.,-3.31,.63,.54,-3.61,-2.74,1.45,3.1),
 'HanumanAscetic':(3.,2.6,2.5,.75,-4.,3.,3.,1.64)}
faces={
 'Subahu':'ketu','LankaDriver':'ketu','Prahasta':'vishvamitra','Mahodara':'janaka',
 'WaterBearer':'lakshmana','Venu':'lakshmana','Trijata':'vishvamitra','Sumantra':'janaka','Pilot':'janaka','Boatman':'dasharatha','Miller':'janaka','Charioteer':'lakshmana',
 'ThirdClaimant':'janaka','Sthulaksha':'ketu','Rudhiraksha':'vishvamitra','RivalPrince':'ketu','Warden':'janaka','Gavaya':'ape','Pramathi':'janaka','Narantaka':'ketu',
 'Yajnashatru':'vishvamitra','Karaviraksha':'janaka','Sarpasya':'lakshmana','Mahakapala':'dasharatha','Footman03':'janaka','Herald':'lakshmana','Guest02':'dasharatha',
 'Mahaparshva':'janaka','Prince':'lakshmana','Mahout':'janaka','Guest05':'lakshmana','Footman01':'janaka','Watchman':'janaka','Jambumali':'vishvamitra'}
def determine(spec):
 from armour import FANGED
 name=spec['name']
 if name=='BharataRegent':name='Bharata'
 p=profiles.get(name)
 if not p:
  rng=np.random.default_rng(spec['var']*521)
  p=rng.uniform(-1,1,8)*[3.84,5.16,1.99,.81,3.81,2.72,2.92,3.4]
  if name in FANGED:p+=[2.,3.4,3.5,.48,-1.,1.3,2.,1.26]
 return p
def shape(q,orig,spec):
 x,y,z=(orig*1000).T
 u=abs(x);s=np.tanh(x/16.)
 malar,jaw,arch,cant,bridge,ala,mouth,chin=determine(spec)
 def zone(X,Y,U,V):
  return np.exp(-((u-X)/U)**2-((y-Y)/V)**2)*np.clip((z-19.)/46.,0,1.)
 cheek=zone(47,65,24,21)
 eye=zone(30,92,24,14)
 brow=zone(24,108,27,11)
 ramus=zone(50,17,29,34)
 lower=zone(10,-3,33,14)
 tip=zone(1,64,16,17)
 wing=zone(13,56,12,8)
 lips=zone(21,25,14,17)
 dx=s*(malar*cheek+jaw*ramus+ala*wing+mouth*lips+.42*malar*eye)
 dy=-chin*lower+cant*(u-30.)*(eye*.1+brow*.11)-arch*.37*brow
 dz=arch*(brow+.18*zone(1,102,12,24))-.38*arch*eye+tip*bridge+.58*jaw*lower+.86*malar*cheek+.21*jaw*lips
 dy+=.567*np.sign(x)*np.sin(spec['var']*.65)*brow+.39*bridge*tip
 dz+=.43*ala*wing+.39*mouth*lips-.31*malar*zone(46,34,14,13)
 if spec['name']=='Kumbhakarna':
  # The heavy brow lowers at the bridge. Bring the deep-set eyes under
  # the arch and let the corners of the mouth fall behind the tusks.
  dx-=1.18*s*zone(20.,102.,15.,14.)
  dy+=1.46*zone(48.,103.,17.,10.)-2.03*zone(17.,105.,14.,10.)-3.31*zone(34.,27.,18.,16.)
  dz+=1.84*zone(24.,111.,27.,15.)+2.18*zone(30.,94.,27.,10.)-1.31*zone(47.,66.,19.,14.)
 elif spec['name']=='Indrajit':
  dx+=s*(2.34*zone(49.,35.,19.,23.)+1.19*zone(19.,101.,16.,17.))
  dy+=.38*zone(46.,106.,18.,11.)+.67*zone(13.,105.,18.,13.)-1.63*zone(34.,27.,17.,15.)
  dz+=1.53*zone(27.,93.,21.,10.)-1.5*zone(44.,59.,18.,18.)+1.31*lower
 elif spec['name']=='Subahu':
  dy+=s*(2.26*brow-.78*lips)-1.84*tip
  dz-=2.4*zone(47,44,19,11)
  dx+=1.72*zone(7,71,14,21)
 elif spec['name']=='Aksha':
  dy+=1.29*brow+.71*lips
  dz+=1.36*zone(37,54,21,17)+1.51*lower
 elif spec['name']=='Narantaka':
  dy+=s*(2.38*zone(41,109,19,14)-.92*zone(27,31,10,13))
  dz+=2.04*zone(41,75,19,13)-2.03*zone(49,41,17,14)
 elif spec['name']=='Dushana':
  dy+=s*(1.9*zone(23,109,23,12)+1.14*lips)
  dz+=2.39*zone(13,103,17,16)
  dx-=1.73*zone(5,73,17,21)
 elif spec['name'] in ('HermitageLancer','ChariotGuard','SpearGuard'):
  lean=1. if spec['name']=='ChariotGuard' else -1.
  dy+=lean*s*(1.9*brow-1.17*lips)
  dx+=lean*1.86*zone(3,69,16,18)
  dz-=2.69*zone(44,46,17,14)
 elif spec['name'] in ('ThirdClaimant','Herald','Watchman'):
  dy+=s*(1.64*zone(37,112,22,12)-1.01*lips)
  dz-=1.71*zone(46,45,17,13)
  dz+=1.29*zone(12,102,17,12)
 elif spec['name'] in ('Attendant02','Footman01','HermitageShield'):
  dy-=1.7*zone(43,47,19,23)
  dz+=1.89*zone(44,34,23,16)+1.4*zone(34,81,21,7)
 return q+np.stack((dx,dy,dz),1)*.001
def mood(w,names,r):
 from armour import FANGED
 name=r['name']
 def add(k,x):
  if k in names:w[names.index(k)]+=x
 key=r['var']
 calm=r['mood']
 if name in ('Guest05','BannerBearer','WaterBearer','Venu','Footman01','Ascetic','IslandElder','Charioteer'):
  add('Squint',.271 if name in ('BannerBearer','Ascetic','Venu')else .17)
  add('Steady',.082)
  add('Concern',-.159)
  if name in ('WaterBearer','Venu','Guest05'):add('Welcome',.114)
  if name in ('Footman01','BannerBearer'):add('Focus',.154)
 if name not in ['Shurpanakha','Tataka','Viradha','Kumbhakarna']:
  add('Focus',.05+.108*(1.+sin(key)))
 if name in ('Tataka','Kumbhakarna','Viradha','Khara','Lankini','Indrajit','Subahu','Trishira'):
  add('Focus',.321);add('Steady',.186);add('Concern',-.46);add('Squint',.134)
  if name in ('Tataka','Viradha'):add('Mouth06',.345);add('Mouth02',.132)
  return
 if r['sex']=='M':
  if name in FANGED or r['crest'] in ('war','storm','boar'):
   add('Squint',.237+.096*sin(key))
   add('Steady',.11)
   add('Focus',.142)
   add('Concern',-.16)
  elif r['crest'] in ('sun','regent','ash','sage','prince','youth'):
   add('Steady',.119);add('Squint',.081)
  elif r['mood']>.25:add('Welcome',.156)
  if name in ['Father','Elder','IslandElder']:add('Loss',.38);add('LookDown',.215)
 elif name in ['Manthara','Shabari','TrijataLanka','Mother','LankaMother','Mourner']:
  add('LookDown',.09 if name=='Shabari' else .17)
  add('Squint',.083)
 elif name in ['Kausalya','Sumitra','Malini','Ruma','Ahalya']:
  add('Welcome',.114);add('Squint',.072)
 elif name in ['Kaikeyi','Mandodari']:
  add('Steady',.104);add('Focus',.076)
