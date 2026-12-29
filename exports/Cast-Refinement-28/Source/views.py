from catalogue import *
from fittings import tool_for
def shots(r):
 name=r['name'];v=r['var'];kind=r['kind']
 night=r['book'] in (7,9) or r.get('crest') in ['thorn','war','night','storm','iron','boar','tiger','flame','militia'] or name in ['Khara','Shurpanakha','Viradha','Kabandha','Tataka','Trishira','Dushana','Kumbhakarna','Simhika']
 if name in ('Agni','Indra'):night=True
 court=not night and (v%4==1 or r['book']==2)
 samples=[]
 for i,opt in enumerate(rooms['Ravana' if night else ('Sita' if court else 'Rama')]):
  view=opt.copy();view.pop('modelling',None);view.pop('key_side',None);view.pop("continuous_light",None);side=1 if v%2 else -1
  if i==0:view.update(time=.436,yaw=side*10,lift=.018,fov=18,dist=1.589,x=.017*side,y=.048,tilt=0.)
  if i==1:view.update(time=2.55,yaw=-side*32,lift=.067,fov=20,dist=2.888,x=-.081 if kind=='person' and tool_for(r) else .038*side,y=-.152,tilt=0.)
  if i==2:view.update(time=4.69,yaw=side*13,lift=.078,fov=25,dist=4.97,x=-.042,y=.983,tilt=0.)
  if kind=='person':
   top=r['crest'] in ['war','sun','regent','tiger','queen','thorn','iron','storm','flame','boar'] or name in ['Tataka','Trishira','Dushana','Khara','Kumbhakarna','Indrajit','Brahma']
   if r['body']=='vishvamitra' and i==0:view.update(dist=1.921,y=.080)
   if top and not i:view.update(dist=1.964,y=.081)
   if i==2 and (tool_for(r) in ['Lance','Spear','Trident','Sky','Fire','Mountain','Sea'] or top):view.update(y=1.052,dist=5.378)
   if name=='Tataka' and i<2:view.update(dist=2.53 if not i else 3.763,y=.091 if not i else -.139)
   if i==0 and tool_for(r) in ['Mace','Thunder','Colossus','Axe','Sword','Trident']:view.update(yaw=-17,x=-.014)
  if kind in ('person','ape') and i==2 and r['gear'] in ['Mace','Thunder','Colossus','Wind','Ox','Strike','Axe','Lion','Trident','Sky','Lance','Sea','Fire']:view.update(y=1.067,dist=5.559)
  if name in ('Vishvamitra','Gautama','Visitor','Sharabhanga','Valmiki','Atri','Sutikshna','Agastya','Vasishtha','WeddingPriest','Bharadvaja','Father','Guest06','Parashurama','WaterPriest'):
   side2=1 if v%2 else -1
   view.update(yaw=[side2*(9.+v%9),-21 if tool_for(r) else (21.+v%9)*side2,side2*14][i],y=[.08,-.084,1.029][i],x=[-.019*side2,-.041 if tool_for(r) else .009,-.023][i],dist=[2.047 if name not in ('Valmiki','Vishvamitra') else 2.234,3.43,5.21][i],time=[1.74,2.296,4.63][i],lift=[.048,.105,.092][i],room='court',turn=41+v%31,hallx=-4.7,hallz=1.)
   if tool_for(r)=='Staff':
    view.update(x=[.013,-.078,-.043][i])
    if i==2:view.update(dist=5.44,y=1.021)
   if name in ('WeddingPriest','Bharadvaja'):view.update(room='night',turn=16,hallx=0.,hallz=0.)
   if name=='Vishvamitra' and i==0:view.update(dist=1.928,y=.081,yaw=18)
   if name=='Gautama' and i==1:view.update(yaw=21.,x=-.011)
   if name in ('Valmiki','Vasishtha','Sutikshna','Agastya','WaterPriest','Bharadvaja','WeddingPriest','Father'):
    if i==0:view.update(dist=1.88 if name!='Valmiki' else 2.055,y=.105 if name=='Valmiki' else .068)
    if i==1:view.update(dist=3.114 if name!='Father' else 2.684,y=-.121 if name!='Father' else -.064)
    if i==2:view.update(dist=5.178,y=.941)
   if name=='Visitor' and i==1:view.update(yaw=18,x=-.024,y=-.132,dist=3.31)
   if name=='Visitor' and i==2:view.update(yaw=24,x=-.072)
   if name=='Parashurama':view.update(lift=[-.065,-.098,-.063][i],dist=[1.861,3.618,5.36][i])
  if name in ('Ascetic','HanumanAscetic'):
   view.update(y=[.094,-.181,.997][i],dist=[1.783,3.531,5.124][i],x=[.009,-.053,-.052][i],yaw=[-12,17,12][i],time=[1.858,2.61,4.59][i])
  if name=='Kumbhakarna':
   view.update(time=[1.97,2.131,4.651][i],lift=[-.248,-.231,-.146][i],yaw=[-7.,-9.7,16.][i],y=[.069,-.007,1.048][i],x=[.015,-.034,-.026][i],dist=[1.805,4.82,5.412][i],tilt=[1.36,1.69,.85][i],turn=[38,31,61][i],pillars=[-6,16,-6][i],blur=[1.45,1.23,1.1][i])
  if name=='Indrajit':
   view.update(time=[.513,2.217,4.058][i],lift=[-.016,.054,-.149][i],yaw=[11,31,-13][i],y=[.073,-.071,1.039][i],x=[.021,.081,-.015][i],dist=[1.786,2.628,5.317][i])
  if name=='Atikaya':
   view.update(time=[.615,2.81,4.427][i],lift=[.038,.061,-.105][i],yaw=[12,-24,-9][i],y=[.089,-.079,1.044][i],x=[.0,.288,.011][i],dist=[2.028,3.561,5.391][i])
  if name=='Jambumali' and i==1:
   view.update(time=2.17,yaw=-14.,x=.217,y=-.086,dist=3.311,lift=.057)
  if i==0:
   from archers import CHARACTERS
   if name in CHARACTERS and name!='Indrajit':
    view.update(time=.704+.08*(v%3))
   if name=='Guest02':view.update(dist=1.782,y=.082)
   if name=='Jambumali':view.update(dist=1.719,y=.064)
   if name=='Sarpasya':view.update(dist=1.864,y=.082)
  if i==1:
   # Follow the point of the arrow. A court bow stays lowered, so allow
   # more room below the bow hand than in the Lanka battle studies.
   draws={
    'EarlierPrince':(2.33,18.,.156,-.227,3.64,.087),
    'RivalPrince':(2.73,30.,.085,-.161,3.369,.022),
    'Prince':(2.79,-13.,.27,-.164,3.524,.032),
    'Guest02':(2.84,15.,.237,-.201,3.75,.061),
    'Attendant03':(2.88,-19.,.286,-.211,3.703,.05),
    'Sarpasya':(2.15,-23.8,.264,-.118,3.62,.044),
    'Durjaya':(2.43,-17.5,.245,-.122,3.72,.04),
    'RakshasaArcher':(2.69,-22.,.257,-.077,3.576,.034)}
   if name in draws:
    t,yaw,x,y,d,lift=draws[name]
    view.update(time=t,yaw=yaw,x=x,y=y,dist=d,lift=lift)
  if name=='Trishira' and not i:view.update(yaw=6.,dist=2.331)
  if name=='Lankini' and i==1:view.update(yaw=-18.,time=1.56)
  if kind=='ape':
   if i==0:view.update(dist=2.021,y=.081,yaw=-19)
   if i==1:view.update(dist=3.36,yaw=31)
   if i==2:view.update(dist=5.445,y=1.059)
  if kind=='ape':
   view.update(warmth=.136,sunlight=.39,side=.21)
   if 'action' in r:
    gesture=r['action']
    k=r['var']
    spin=-1 if k%2 else 1
    if i==0:view.update(yaw=spin*(6.+k%11),dist=1.783+.009*(k%13),y=.069,lift=.013 if k%2 else -.02)
    if i==1:view.update(yaw=spin*(19.+k%12),dist=3.52,y=-.128,lift=.186 if gesture=='map' else .012, time=2.9)
    if i==2:view.update(yaw=7*(-1 if gesture=='watch' else 1),dist=5.325)
   if name!='Hanuman':
    view.update(continuous_light=True,modelling=.647 if i<2 else .439,side=.197,sunlight=.384)
    if 'action' in r and r['action']!='counsel':
     if not i:view.update(lift=.038,dist=1.609,y=.072,tilt=-.55*side,modelling=.781)
     if i==1:view.update(dist=3.027 if r['action'] not in ('club','rise','call') else 3.485,tilt=.86*side)
     if i==2:view.update(dist=5.087 if r['action']!='club' else 5.462,lift=.027)
    if name=='VanaraWarrior':view.update(yaw=[-46,-29,-22][i],x=[-.023,-.078,.008][i])
    if name=='Shatabali' and i==1:view.update(yaw=18.)
    if name=='PramathiVanara' and i==1:view.update(yaw=18.,lift=-.051,dist=2.972)
    if name=='VanaraWorker' and not i:view.update(yaw=16.,lift=.004,time=1.783)
    if name=='Vinata' and i==1:view.update(yaw=7.,dist=3.186)
    if name=='Vinata' and not i:view.update(yaw=21.,lift=.024)
    if name=='Rishabha' and i>0:view.update(yaw=33 if i==1 else 9.,y=-.067 if i==1 else 1.015)
    if name=='VanaraScout' and i==1:view.update(yaw=21)
    if 'action' in r:
     from search_party import framing
     framing(r,i,view)
   if name=='Jambavan':view.update(yaw=[-3.,26.,12.][i],y=[.059,-.101,1.039][i],dist=[2.124,3.633,5.52][i])
   if name=='Vali':view.update(yaw=[-7.,29.,11.][i],lift=[-.048,-.068,.059][i],x=[0.,-.013,-.031][i],dist=[1.975,3.612,5.436][i])
   if name=='Tara':view.update(yaw=[-16.,31.,-13.][i],lift=[.027,.013,.058][i],dist=[1.743,3.163,5.283][i],y=[.074,-.136,.97][i])
  if kind=='person' and r['sex']=='F' and name not in ('Tataka','Lankini','GroveGuard'):
   looks={'Kaikeyi':[-29.,17.,-14.],'Kausalya':[-9.,29.,9.],'Sumitra':[21.,-24.,-9.],'Manthara':[2.,42.,26.],'Mandodari':[3.,-34.,-16.],'Shurpanakha':[12.,-27.,18.]}
   view.update(continuous_light=True,modelling=[.735,.717,.431][i],key_side=1,side=.166,sunlight=.327,sunset=.337)
   view.update(yaw=looks.get(name,[18.*side,-26.*side,12.*side])[i],lift=[.062,.027,.064][i],tilt=[1.17*side,-.93*side,.0][i])
   if i==0:view.update(dist=1.827 if top else 1.762,y=.08,x=.009*side,turn=37)
   if i==1:view.update(dist=3.092 if name=='Manthara' else 2.856,y=-.159,x=.011*side)
   if i==2:view.update(dist=5.083 if top else 4.892,y=.986,x=.0)
  if name=='Hanuman':
   view.update(time=[1.806,2.517,.127][i],yaw=[-8,29,9][i],lift=[-.021,-.073,.021][i],x=[.012,-.061,-.035][i],dist=[1.374,4.017,5.084][i],y=[.076,-.104,1.012][i],warmth=.183,sunlight=.39,exposure=1.016,side=.28,continuous_light=True,modelling=.82)
   if i==1:view.update(room='night',hallx=-5.13,turn=20,pillars=-13,blur=1.319,sunlight=.131,exposure=1.114)
   if i==2:view.update(room='court',time=4.81,yaw=34,lift=.038,x=-.018,dist=5.139,y=.976,turn=62,hallx=-4.173,blur=1.016,modelling=.657)
  if kind=='bird':
   view.update(yaw=[27,-39,4][i],lift=[.028,.16,.124][i],dist=[2.72,5.91,6.947][i],x=[.023,-.032,.0][i],y=[.08,-.176,1.338][i],z=.115)
   elder=name=='Jatayu'
   ash=name=='Sampati'
   view.update(room='court',turn=[49,31,44][i],hallx=-4.7,hallz=1.0,yaw=([36,-35.,-11.] if elder else [-26.,45.,-16.] if ash else [22.,-25.,-7.])[i],dist=[2.501 if not name=='Garuda' else 3.419,4.389 if ash else 4.981,6.445 if ash else 8.469][i],fov=[16.54,21.87,25.07][i],y=[.067 if name!='Garuda' else .157,-.14,(.964 if ash else 1.483 if elder else 1.57)][i],x=[.023,-.014,.0][i],lift=[.067,.117,.102][i],z=.164,time=[1.39,2.829,2.51][i],side=.79,sunlight=.449,blur=[1.184,1.22,.636][i],continuous_light=True)
   view.update(modelling=.49,key_side=1 if ash else -1,side=.39)
   if i==1:
    view.update(dist=4.077 if ash else 4.264,y=-.102,lift=-.063 if elder else .027,
                time=3.047 if ash else 2.271 if elder else 1.61,turn=36,yaw=38 if ash else -32 if elder else -27)
   if i==2:
    view.update(dist=5.827 if ash else 7.614 if elder else 8.071,
                y=1.208 if ash else 1.516 if elder else 1.691,
                yaw=-21. if ash else 11. if elder else -8.,lift=.071,time=1.032 if ash else 1.794 if elder else 1.98)
   if i==0 and ash:view.update(yaw=-39.)
  if kind=='deer':
   view.update(time=[.67,1.65,3.45][i],yaw=[36,-49,61][i],fixed=True,dist=[3.67,5.36,6.032][i],x=[-.06,.053,0][i],center=[.52,.189,0][i],y=[1.643,1.211,1.065][i],lift=.069)
   young=name=='Fawn';buck=name in ['Maricha','Stag']
   view.update(room='gate',turn=[53,84,65][i],hallx=-.832,hallz=-.979,lamps=False,lift=[.018,.031,.089][i],dist=([1.904,3.232,3.664] if young else [2.202,4.053,4.228] if not buck else [2.837,5.119,5.197])[i],center=[.618 if not young else .539,.289,.052][i],y=([1.284,.956,.749] if young else [1.711,1.343,1.058]if buck else [1.517,1.169,.873])[i],yaw=[-28 if young else 41,-52,63][i],x=[.031,.021,-.01][i],sunlight=.434,side=.824,blur=[1.127,1.042,.812][i],continuous_light=True)
   if i==0:view.update(y=1.242 if young else 1.622 if buck else 1.415,dist=2.227 if young else 2.139 if not buck else 2.92,center=.567, yaw=-17. if name=='Maricha' else 34. if young else -32. if name=='Doe' else 44.)
   if name=='Doe' and i==2:view.update(lift=.092)
   if i==1:view.update(y=1.025 if young else 1.337 if buck else 1.136,dist=3.604 if young else 4.324 if not buck else 5.142,yaw=-33 if young else 26 if name=='Maricha' else -53.,x=-.064 if name=='Maricha' else .01)
   if i==2:
    view.update(clip='Bound_loop' if name=='Maricha' else 'Tread_loop' if not young else 'WheelLeft',time=.282 if name=='Maricha' else .801 if not young else .218,y=.765 if young else 1.194 if name=='Maricha' else 1.033 if buck else .867,dist=4.05 if young else 5.874 if name=='Maricha' else 5.447 if buck else 4.516,yaw=49 if not young else 27.,center=-.063,lift=.047)
   if name=='Doe' and i==2:view.update(yaw=73.,time=.329,lift=.065)
   view.update(hally=.017,continuous_light=True,blur=[1.243,.932,.845][i],turn=[64.,49.,82.][i])
   if i==0:view.update(time={'Maricha':2.218,'Fawn':.336,'Doe':2.24,'Stag':.348}[name],yaw={'Maricha':29.,'Fawn':32.,'Doe':-33.,'Stag':35.}[name])
   if name=='Maricha':
    view.update(exposure=.921,sunlight=.268)
    if i==2:view.update(yaw=62.,time=.394,lift=.027,y=1.118,dist=5.353)
   if i==2 and name=='Stag':view.update(yaw=-55.,time=.277,y=1.009)
   if i==2 and name=='Fawn':view.update(yaw=37.,time=.432,lift=.061)
   if i==1 and name=='Doe':view.update(clip='BrowseAndListen',time=2.316,dist=5.36,y=.743,center=.111,yaw=-37.,turn=74.)
   if i==1 and name=='Stag':view.update(time=2.415,yaw=-43.,y=1.022,dist=6.769,turn=68.)
   if i==1 and name=='Maricha':view.update(yaw=-45.,time=2.053,turn=22.,y=1.01,dist=6.618)
   if i==1 and name=='Fawn':view.update(clip='BrowseAndListen',time=1.963,y=.571,dist=4.051,center=.031,yaw=-62.,turn=84.)
   if i==1:view.update(fov=19.2)
   if i==2 and name=='Stag':view.update(time=.338,yaw=64.,dist=5.295)
   if i==0 and name=='Maricha':view.update(y=1.596,yaw=13.,time=2.755)
  if kind in ('horse','elephant','bovine','sea','longarms','serpent','smallbird'):
   positions={
    'horse':[(38,1.964,1.643,3.51),(-56,1.615,1.114,4.52),(61,1.128,.229,6.592)],
    'elephant':[(32,2.328,1.811,5.94),(-41,2.044,.843,9.57),(47,2.47,.46,12.7)],
    'bovine':[(38,1.337,1.281,3.24),(-61,1.227,.521,4.37),(57,.904,.18,4.772)],
    'longarms':[(5,2.632,1.178,9.83),(-24,2.22,.34,14.88),(8,2.49,.65,30.4)],
    'sea':[(16,3.38,1.68,11.33),(-37,3.213,.28,16.72),(11,3.03,.151,16.63)],
    'serpent':[(28,.951,.09,1.54),(-25,.61,.014,2.847),(41,.493,0.,2.894)],
    'smallbird':[(36,.713,.27,1.38),(-49,.448,.07,2.48),(62,.337,.01,2.045)]}
   yaw,y,z,dist=positions[kind][i]
   if name=='Waterbird':
    y+=[.491,.391,.282][i]
    dist*=[1.21,1.38,1.75][i]
   view.update(fixed=True,x=.0,center=z,yaw=yaw,y=y,lift=[.063,.029,.179][i],dist=dist)
   if name in ('Simhika','Surasa','Kabandha'):view.update(lift=[.015,.046,.115][i],yaw=[14,-31,6][i],room='night',blur=1.36,tilt=0.)
   if kind=='elephant' and i>0:view.update(dist=6.622,fov=43.8 if i==2 else 32.1,yaw=31 if i==2 else -39,lift=.084,room='court',turn=32,hallx=-4.7,hallz=1.)
   if kind=='smallbird' and i==0:view.update(y=.374+y*.405,z=z-.024)
   if name=='Waterbird' and i==0:view.update(y=1.207)
   if kind=='serpent':
    view.update(x=[-.232,-.134,-.084][i],y=[1.013,.765,.523][i],center=[-.019,-.05,0.][i],yaw=[52,-32,24][i],dist=[1.361,2.842,3.261][i],time=[.154,2.23,4.29][i])
    view.update(hally=.017 if view.get("room")=="gate" else .006,pad_x=.191,pad_z=.129,pad_rear=-.162,pad_radius=.236)
    if i==0:view.update(dist=1.032,x=-.289,fov=17.4,yaw=51.,time=.08)
    if i==1:view.update(dist=2.434,x=-.181,y=.795,time=2.106,lift=.053)
    if i==2:view.update(yaw=-16.,x=-.064,lift=.152,time=3.674)
  if name=='Mainaka':
   view.update(yaw=[17,-22,8][i],lift=[.019,.042,.062][i],dist=[2.249,4.992,6.576][i],y=[.096,.128,1.278][i],x=.0)
  if name in ['Brahma','Indra','Agni','Ocean']:
   line={'Agni':[-4.,7.,-24.],'Brahma':[.9,-9.,15.],'Indra':[13.,-18.,29.],'Ocean':[-6.,13.,-28.]}[name]
   view.update(yaw=line[i],time=[.516,2.442,4.63][i],lift=[.011,-.086,-.071][i],dist=[2.231,3.923,5.449][i],y=[.082,-.061,1.12][i],x=[.0,-.091,-.036][i])
   if name=='Brahma':view.update(dist=[2.651,4.141,5.713][i],x=[.008,-.034,-.026][i],y=[.086,-.034,1.158][i])
   if name=='Indra':view.update(x=[.0,-.172,-.108][i],dist=[2.376,4.352,5.744][i],y=[.113,-.051,1.156][i],pillars=[8,28,36][i])
   if name=='Agni':view.update(time=[.771,2.438,4.534][i],y=[.087,-.037,1.126][i],pillars=[35,27,48][i])
   if name=='Ocean':
    if i==1:view.update(y=.035,lift=-.03)
    if i==2:view.update(y=1.11,lift=-.075,yaw=-11.,dist=5.994,x=-.082)
   if name=='Agni' and i==2:view.update(y=1.083,dist=5.561,pillars=22)
  if name=='Matali':
   view.update(yaw=[18.,-19.,7.][i],lift=[.0,-.037,.016][i],dist=[1.882,3.273,5.226][i],x=[.026,-.045,-.058][i],y=[.074,-.155,1.004][i])
  if name=='Tumburu':
   view.update(time=[2.346,.218,4.642][i],yaw=[17.,-25.,8.][i],lift=[.0,.214,.085][i],dist=[1.986,3.79,5.204][i],x=[.034,.021,.056][i],y=[.087,-.192,1.013][i])
  if name=='MithilaDove':
   view.update(y=[.571,.698,.497][i],yaw=[28,-38,43][i],dist=[1.583,3.78,3.79][i],time=[.271,.076,.217][i],center=[.128,.028,-.074][i])
  if name=='CourtyardPigeon':
   view.update(y=[.546,.352,.353][i],dist=[1.57,2.831,3.297][i],yaw=[35,-59,61][i],center=[.232,.054,-.009][i])
  if name=='Kingfisher' and i==2:view.update(dist=2.39,y=.401)
  if name in ['Surasa','Simhika']:
   view.update(yaw=[31,-28,3][i] if name=='Surasa' else [16,-39,13][i],lift=[.157,.033,.123][i],dist=[15.984,18.524,19.12][i],colonnade=1.58,lamps=False,y=[3.28,3.016,2.517][i] if name=='Surasa' else [3.589,3.134,3.041][i],time=[.144,1.837,4.091][i],blur=2.71)
   if name=='Simhika':
    view.update(yaw=[-2.,36.,-19.][i],time=[.448,2.556,3.791][i],dist=[17.992,19.363,17.812][i],y=[3.721,3.327,3.17][i],lift=[.104,.164,.066][i])
   else:
    view.update(yaw=[28.,-39.,-2.][i],time=[.803,2.003,3.837][i],dist=[16.493,18.018,17.616][i],y=[3.09,2.893,2.731][i],lift=[.139,.181,.069][i])
  if name=='Kabandha':
   # Lean in on the first view, lower the eye line on the reaching arm.
   view.update(colonnade=2.827,lamps=False,blur=2.51,yaw=[19,-34,2][i],lift=[-.089,.113,.152][i],time=[1.615,4.063,.111][i],dist=[12.65,16.714,18.33][i],y=[2.56,2.313,2.371][i])
   if i==0:view.update(yaw=16.,time=2.819,dist=13.884,y=2.416,lift=.042)
   if i==1:view.update(yaw=-39.,time=1.086,dist=17.812,y=2.161,lift=.057)
   if i==2:view.update(fov=41.9,dist=14.31,yaw=8.,lift=.094,time=4.81,y=2.217,center=1.25,x=.418)
  if name in ['SitaQueen','RamaKing']:
   king=name=='RamaKing'
   view.update(yaw=[-9 if king else 14,28 if king else -34,-9 if king else 11][i],dist=([2.274,3.462,5.473]if king else [1.872,3.224,5.268])[i],y=([.101,-.074,1.086]if king else [.079,-.141,1.013])[i],x=.0,room='gate')
  if kind=='horse':
   from ashva import STANCE,feet
   lift=STANCE[r['gear']][0]
   view.update(y=view['y']+lift*(.5 if i==2 else 1.),lamps=False,hally=.017 if view.get('room')=='gate' else .006,hooves=feet(r),blur=[1.157,.893,.964][i])
   ivory=r['gear']=='Ivory'
   dark=r['gear']=='Bronze'
   view.update(continuous_light=True,lanterns=0)
   if i==0:
    view.update(turn=74. if dark else 43.,yaw=-31. if dark else 39. if ivory else 36.,time=2.3 if dark else 4.31 if ivory else .56)
   if i==1:
    view.update(yaw=54. if dark else -59. if ivory else -45.,turn=41.,time=4.18 if dark else 2.54 if ivory else .163,dist=4.726)
   if i==2:
    view.update(turn=31.,hallx=.0,hallz=.0,lift=.068,dist=6.833,center=.18,yaw=-49. if dark else 63. if ivory else 51.,time=3.751 if ivory else 1.93 if dark else 2.88)
   if ivory:
    view.update(exposure=.927,sunlight=.32,time=[4.31,2.54,4.68][i])
    if i>0:view.update(room='gate',hally=.017,turn=63.)
    if i==2:view.update(yaw=51.)
   if dark:view.update(exposure=1.126,side=1.1,sunset=.577,sunlight=.463,pillars=31,room='court',hally=.006)
   if dark and i==1:view.update(y=1.714,dist=4.894)
  if kind=='elephant':
   war=name=='WarElephant'
   view.update(hally=.01178,pad_x=.437*r['w'],pad_z=.913*r['w']**.5,pad_rear=-.955*r['w']**.5,pad_radius=.231*r['w']**.5)
   view.update(room='court',hallx=-4.7,hallz=1.,turn=[28,34,38][i],center=[1.768,1.081,.152][i],yaw=[34 if not war else -32,-28 if not war else 29,48 if not war else -63][i],y=[2.159,2.831,2.306][i],lift=[.042,.182,.116][i],dist=[4.753,5.617,7.723][i],fov=[24.48,24.52,41.53][i],lamps=False,blur=[1.337,1.108,.522][i],continuous_light=True)
   if i==0:view.update(lift=-.056,yaw=-37. if war else 31.,time=2.365 if war else 4.172,y=2.13,center=1.991,dist=4.32 if war else 4.14,exposure=1.11)
   if i==1:view.update(lift=.146,dist=5.204 if war else 5.028,y=2.902,yaw=42. if war else -33.,time=.217 if war else 2.092)
   if i==2:view.update(yaw=-31. if war else -34.,turn=91. if war else 45.,lift=.096 if war else .081,center=.287,time=3.32 if war else 1.561,blur=1.044)
  if kind=='bovine':
   from gomukha import marks
   view.update(hally=.017,hooves=marks(r))
   calf=name=='Calf'
   view.update(room='gate',turn=[64,47,88][i],lamps=False,hallx=-.431,hallz=-.776,yaw=([26,-66,49] if calf else [29,-32,57])[i],dist=([2.46,4.026,4.251] if calf else [3.251,4.468,4.784])[i],fov=[17.53,20.61,25.722][i],x=[-.008,.012,.043][i],center=[1.147 if calf else 1.213,.654,.139][i],y=([1.228,1.038,.772] if calf else [1.334,1.177,.929])[i],time=[1.767,3.912,.336][i],sunlight=.442,continuous_light=True)
   view.update(time=([2.317,3.916,.511] if calf else [1.743,3.12,.215])[i])
   if i==1 and calf:view.update(yaw=-41.,center=.627,y=1.077,dist=3.658)
   if i==0 and not calf:view.update(yaw=37.,time=1.238,dist=3.145,lift=.074)
   if i==2:view.update(dist=4.641 if calf else 5.061,y=.716 if calf else .867,lift=.062)
  if kind=='smallbird':
   from aviary import MARKS
   h,hy,hz=MARKS[r['gear']][:3]
   flying=name=='MithilaDove'
   crane=name=='Waterbird'
   fisher=name=='Kingfisher'
   mid=h+hy
   if not flying:view.update(hally=.0171,stance=1.)
   view.update(room='gate',turn=[67,83,42][i],hallx=-.3,hallz=-.64,lamps=False,sunlight=.383,side=.83,continuous_light=True,blur=[1.156,.973,.845][i])
   if i==0:view.update(time=1.435,yaw=(38 if fisher else 28 if crane else 35),lift=.039,y=mid-.004,x=.052 if fisher or crane else .028,center=hz+.051,dist=1.533 if fisher else 1.37 if crane or name=='Crow' else 1.34 if name=='MarshBird' else 1.016)
   if i==1:view.update(time=2.463 if flying else 2.54,yaw=-25. if flying else -55. if fisher else -46.,dist=4.132 if crane else 3.56 if flying else 2.254 if fisher else 2.697,center=.041 if fisher else .017 if crane else -.046,y=.647 if crane else .575 if flying else .258 if fisher else mid*.555,lift=.034)
   if i==2:view.update(yaw=71. if not flying else 17.,time=.031 if flying else 4.73,dist=3.333 if crane else 3.512 if flying else 1.653 if fisher else 2.231,y=.664 if crane else .627 if flying else mid*.564,lift=.106,center=.0 if fisher else -.044)
   if i==0 and name=='Crow':view.update(turn=98.,time=1.84,exposure=1.198,yaw=57.)
   if i==0 and crane:view.update(time=2.93,yaw=61.,center=.319,x=.012,dist=1.51)
   if i==0 and name=='CourtyardPigeon':view.update(time=.982,yaw=69.,dist=1.011)
   if i==2 and name=='CourtyardPigeon':view.update(time=3.62,yaw=51.,y=.296)
   if i==1 and fisher:view.update(time=2.78,yaw=-59.)
   if i==2 and crane:view.update(turn=74.,time=4.381,yaw=53.,y=.66,center=.109)
   if i==1 and crane:view.update(y=.635,dist=4.369)
   if i==1 and name=='MarshBird':view.update(time=4.14,yaw=-33.)
   if i==1 and name=='Crow':view.update(time=2.55,yaw=-41.,exposure=1.195,turn=98.)
   if i==1 and flying:view.update(yaw=-39.,time=2.42)
   if i==2 and name=='MarshBird':view.update(yaw=43.,time=3.828)
   if i==0 and flying:view.update(y=mid-.043)
   if i==2 and flying:view.update(time=.368,dist=3.662,y=.719,yaw=37.,lift=-.017)
   if i==2 and fisher:view.update(turn=88.,yaw=54.,time=.517,lift=.049,y=.244)
   if i==2 and name=='Crow':view.update(turn=65.,time=3.463,yaw=54.,exposure=1.216)
  if i==2 and name in ('BharataRegent','Shatrughna','Bharata','Vibhishana','Suparshva'):
   view.update(y=view['y']-.074)
  if i==2 and name in ('Hanuman','Vali','Sugriva','Angada'):
   # The marble base sits below zero. The rug under the princes adds 6 mm.
   view.update(hally=.012 if name=='Hanuman' else .006)
  from battle import FIGHTERS
  if name in FIGHTERS:
   from battle import frame_fighter
   frame_fighter(view,r,i)
  from village import VILLAGE,frame as village_frame
  if name in VILLAGE:village_frame(view,r,i)
  samples.append(view)
 return samples
rooms=json.loads(read(src/'Ensemble-rooms.json'))
leads=json.loads(read(src/'Principals.json'))
def part(r):
 name=r['name']
 if r['kind']=='principal':
  angles=[dict(v) for v in leads[name]]
  if name=='Rama':
   angles[1].update(time=4.32,tilt=.0,y=-.071,blur=1.32,yaw=27.,lift=.051,x=.148,gx=-.067,gy=.006,dist=2.647,sunlight=.62,fov=16.35)
   angles[2].update(tilt=.12,yaw=-19.,lift=.027,time=6.444,x=.128,y=.931,dist=4.76,turn=22,lanterns=-35,blur=.75,sunlight=.5,gx=-.047)
  if name=='Sita':
   angles[1].update(time=4.52,tilt=.0,y=1.34,fixed=True,center=.0,blur=1.18,yaw=-24.,lift=.17,x=.0,dist=2.84,sunlight=.62,fov=17.3)
 elif r.get('lead'):
  from wardrobe_views import frame
  angles=frame(name,leads[r['lead']])
 else:
  angles=shots(r)
 if r['kind'] in ('person','principal','ape'):
  support(angles[2],r)
 return angles


def support(view,r):
 """Align the full view to the surface under the feet, in studio metres."""
 name=r['name']
 room=view.get('room','court')
 if room=='night':return
 if room=='gate':
  height=.017
 else:
  # The current court marks group at radii 0.97 to 1.89 on the inlay
  # and 4.79 to 4.81 on marble. The two surfaces differ by 6 mm.
  x,z=view.get('hallx',-4.7),view.get('hallz',1.)
  height=.006 if x*x+z*z<2.25**2 else .012
 if r.get('lead'):
  height-=.0011
 elif name in ('Rama','Sita','Lakshmana'):
  height-=.0032 if name=='Sita' else .0028
 elif name in ('Dasharatha','Janaka','Prince','Guest02','BharataRegent'):
  height-=.0014
 elif name=='Jambavan':
  height+=.00034
 elif r['sex']=='F' and name!='Tara' and room=='court':
  height-=.0023
 elif r['kind']=='ape' and name not in ('Hanuman','Vali','Sugriva','Angada','Tara'):
  height-=.00036
 view['hally']=round(height,6)

if __name__=='__main__':
 people=catalogue()
 frames={r['name']:part(r) for r in people}
 (out/'Shots.json').write_text(json.dumps(frames,indent=1),encoding='utf8')
 (out/'Cast.json').write_text(json.dumps(people,indent=1,ensure_ascii=False),encoding='utf8')
