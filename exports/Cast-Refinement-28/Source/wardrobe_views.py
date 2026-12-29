"""Continuity across the eight changes of costume."""
def frame(version,template):
 shots=[dict(view) for view in template]
 for opt in shots:opt['continuous_light']=True
 if version=='SitaCourtyard':
  for i,v in enumerate(shots):
   v.update(room='gate' if i<2 else 'court',time=[1.73,4.13,7.392][i],turn=[63,49,38][i],dist=[1.518,2.342,5.174][i],x=[-.017,-.04,.0][i],y=[.049,-.141,.929][i],gx=[.047,.064,-.048][i],gy=[.011,-.113,.013][i],yaw=[1.9,-32.,-3.][i],lift=[.042,.073,.061][i],fov=[14.03,18.6,22.616][i],sunlight=.526,blur=[1.23,1.1,.85][i])
 if version=='SitaForest':
  for i,v in enumerate(shots):
   v.update(room='gate',time=[1.924,4.175,6.621][i],turn=[79,89,53][i],dist=[1.525,2.891,5.275][i],x=[-.039,.047,.0][i],y=[.051,-.128,.929][i],gx=[.043,-.018,-.036][i],gy=[.007,-.07,.034][i],yaw=[-3.7,34.,11.][i],lift=[.058,.113,.055][i],lamps=False,hallx=-.681,hallz=-1.21,fov=[14.51,17.3,22.731][i],sunlight=.557,side=.819,blur=[1.019,1.18,.63][i])
 if version=='SitaQueen':
  for i,v in enumerate(shots):
   v.update(room='court',time=[7.11,4.123,1.928][i],turn=[57,63,36][i],dist=[1.969,3.027,5.189][i],x=[.026,.021,.0][i],y=[.086,-.099,.979][i],gx=[-.04,.047,.045][i],gy=[.009,-.035,.014][i],yaw=[-10.,-14.,-11.][i],lift=[.018,.145,.037][i],lamps=True,hallx=1.5,hallz=.37,fov=[14.55,17.64,22.718][i],sunset=.453,sunlight=.392,side=.852,blur=[1.376,1.18,.76][i])
 if version=='FalseSita':
  for i,v in enumerate(shots):
   v.update(room='night',time=[1.84,4.66,7.94][i],turn=2,pillars=[34,-3,1][i],dist=[1.647,2.975,5.353][i],x=[-.047,.038,.0][i],y=[.054,-.136,.954][i],gx=[.063,-.052,.018][i],gy=[.052,.007,-.056][i],yaw=[-4.,13.,-24.][i],lift=[-.002,.051,.063][i],lamps=True,hallx=1.,hallz=-1.13,fov=[14.12,17.52,22.678][i],sunset=.847,sunlight=.261,side=.776,exposure=1.019,blur=[1.228,1.161,.72][i])
 if version in ('RamaForest','LakshmanaForest'):
  lak=version=='LakshmanaForest'
  for i,v in enumerate(shots):
   v.update(room='gate',turn=([55,93,79] if lak else [80,68,82])[i],time=([1.67,3.721,6.937] if lak else [7.562,4.694,2.101])[i],yaw=([12.,9.,15.1] if lak else [-18.,39.,16.])[i],dist=[1.575,3.055,5.37][i],x=[-.026,.179,.119][i],y=[.055,-.071,1.034][i],gx=[.024,-.033,.012][i],gy=[.012,.006,-.004][i],lift=[.063,.071,.087][i],lamps=False,hallx=-.681,hallz=-1.21,fov=[15.768,18.3,24.63][i],sunlight=.491,side=.831,blur=[1.159,1.176,.731][i])
 if version in ('RamaGroom','RamaKing'):
  king=version=='RamaKing'
  for i,v in enumerate(shots):
   v.update(room='court',turn=([48,33,39] if king else [17,-24,35])[i],time=([1.18,4.237,7.997] if king else [6.45,3.994,2.65])[i],yaw=([8.,4.,-21.] if king else [-26.,-9.,18.])[i],dist=[1.8,2.877,5.189][i],x=[-.031,-.09 if king else .0,.002][i],y=[.074,-.108,.958][i],gx=[.031,-.014,.014][i],gy=[.012,.002,-.01][i],lift=[.027,.109,.078][i],lamps=True,hallx=1.27,hallz=.51,fov=[15.23,17.45,23.087][i],sunlight=.383,side=.76,sunset=.47,blur=[1.419,1.166,.646][i])
 if version=='RamaKing':
  shots[0].update(y=.101,dist=1.936,x=.003,yaw=5.1)
  shots[1].update(yaw=-9.74,lift=.039,y=-.057)
  shots[2].update(y=.935,dist=5.384,time=3.594,yaw=21.36)
 if version=='RamaGroom':
  shots[1].update(yaw=-21.1,lift=.032,x=-.067)
  shots[2].update(time=5.981,x=.017,yaw=8.31,y=.904,dist=5.198)
 if version=='RamaForest':
  shots[1].update(yaw=25.96,dist=2.914,turn=84,lift=.158,hallx=.016)
  shots[2].update(yaw=-19.,time=1.569,hallz=-.07)
 if version=='LakshmanaForest':
  shots[1].update(yaw=23.32,dist=2.917,turn=88,time=4.15,x=.158)
  shots[2].update(yaw=-9.,time=2.151,turn=66,hallx=.441)
 if version=='SitaCourtyard':
  shots[1].update(yaw=-12.7,dist=2.67,x=.029,y=-.149,turn=61.3)
  shots[2].update(yaw=10.8,dist=5.168,time=6.961,lift=.021)
 if version=='SitaForest':
  shots[1].update(yaw=31.1,time=6.415,dist=2.697,turn=67.4)
 if version=='FalseSita':
  shots[1].update(yaw=24.,time=4.24,dist=2.829)
 return shots
