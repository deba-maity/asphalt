"""Compile authored towns and forest paths into the walk's instanced scenery."""
from pathlib import Path
import math
import random
import sys
import json
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE.parent/'promise'))
import modules
from districts import Quarter, MAP, UNIT, CENTRE
from itinerary import journey, flotilla
from modules import ART, np, cv2, Image
from households import distance

VOICE=ART.parents[2]/'voices'
arc=math.pi/2
tracks={
    'guide':[(29,52),(20,43),(6,29),(8,12),(3,3),(-9,-4),(-11,-16),(-19,-27),(-18,-33)],
    'herd':[(28,7),(32,27),(25,42),(11,46),(-8,34),(-23,37),(-33,49),(-33,57)],
    'wagon':[(20,-17),(12,-14),(4,-16),(-7,-26),(-15,-27),(-26,-19),(-34,-21),(-36,-34)],
    'drive':[(0,73),(6,60),(22,51),(28,43),(17,35),(-7,33),(-24,25),(-26,17)],
    'decoy':[(23,-18),(24,-38),(8,-58),(-12,-67),(-32,-57),(-28,-44),(-12,-35),(3,-27),(16,-18)],
    'ford':flotilla['tamasa'],
    'haul':[(-35,48),(-24,46),(-12,47),(2,50),(16,52),(27,49),(32,42),(29,32.6)],
    'lead':[(-30,20),(-25,24),(-10,24),(5,24),(18,22),(26,18),(27,11)],
    'quay':[(-4,-23),(-22,-24),(-22,-48),(-6,-48),(0,-59)],
    'flowers':[(4,-23),(22,-24),(22,-48),(6,-48),(0,-59)]
}


beds=[
    (-20.23,9.49,.0,3),(-18.36,14.45,1.45,6),(-15.28,14.97,.11,3),
    (-11.43,13.87,-.16,1),(-12.74,6.959,1.43,5),(-8.74,7.68,.37,6),
    (-7.09,15.13,.22,3),(-4.47,8.21,-.31,1),(-2.24,16.42,-1.43,6),
    (1.04,9.22,-.16,3),(2.76,18.7,1.55,5),(5.36,11.46,1.44,6),
    (7.14,18.81,-.08,3),(10.93,11.76,.0,5),(13.31,18.78,-.28,1),
    (15.81,11.21,-1.47,6),(17.65,16.63,1.67,3),(20.18,8.69,-.13,1)
]


def marks(key):
    for segment in journey.values():
        if key==segment['map']:
            yield tuple(segment['start'][:2])
            for row in segment['legs']:
                for item in row.get('options',[row]):
                    yield item['x'],item['z']


class Country(Quarter):
    def __init__(self,key):
        super().__init__(key)
        self.r=random.Random(2171+list(['kosala','tamasa','ganga','yamuna','ridge','sarayu','vatsa','saket','rain']).index(key))
        self.reserved=list(marks(key))
        self.lines=[]
        self.points=[]
        self.lanes=[]
        self.anchors=[]
        self.cutouts=[]
        self.shoals=[]
        self.extras=[]

    def road(self,points,width=4.4):
        self.lines.append([points,width])
        self.path(points,width)
        self.lanes.extend((a,b,c,d,width*.5) for (a,b),(c,d) in zip(points,points[1:]))

    def sign(self,x,z,words):
        self.points.append([x,z,words])

    def open(self,x,z,pad=.0):
        if abs(x)>50.6 or abs(z)>80:return False
        if any(a-pad-.7<z<b+pad+.7 for a,b in self.fords):return False
        if any(abs(x-u)<w*.5+.49+pad and abs(z-v)<h*.5+.49+pad for u,v,w,h,_ in self.solids):return False
        if any((x-u)**2+(z-v)**2 < (pad+2.65)**2 for u,v in self.reserved):return False
        if any(abs(x-a)<r+pad and math.hypot(x-a,z-b)<r+pad for a,b,r in self.anchors):return False
        return True

    def block(self,what,x,z,w,h,yaw=0,sz=1,high=4):
        self.add(what,x,z,yaw,sz)
        self.wall(x,z,w,h,high)

    def hamlet(self):
        # Cottages have their own meshes, but share navigation, contact
        # and sun occlusion with the avenues in the main district kit.
        for i,(x,z,yaw) in enumerate([
            (-29,2,.99),(-21,-1,.044),(-14,1,-.531),(-30,12,2.15),(-19,17,-2.63),
            (-44,-39,1.47),(-29,-43,-1.031),(-45,-31,1.467),(-20,-44,-.673),
            (-43,15,1.738),(-38,23,2.287),(-30,27,1.071),
            (30,17,-1.693),(38,22,-1.527),(46,-34,-.823),(44,-25,-1.625),
            (17,42,-1.745),(21,33,-2.18),(40,33,-1.883)]):
            size=1.+.087*math.sin(i*2.366)
            name='clay_home' if i%3 else 'lime_home'
            self.extras.append([name,x,z,yaw,size,.0])
            self.wall(x,z,4.31*size,4.31*size,3.34*size)
            self.add('Bed',x+math.sin(yaw)*2.21+math.cos(yaw)*1.64,z+math.cos(yaw)*2.21-math.sin(yaw)*1.64,yaw,.69)
        self.extras.append(['kiln',-25.35,2.58,.494,1.,.0])
        self.wall(-25.35,2.58,2.21,2.21,2.)
        for x in [-36.,34.]:
            self.extras.append(['river_steps',x,-49.75,0.,1.,.0])
            for dx in (-4.487,4.487):self.wall(x+dx,-49.75,.326,2.627,1.14)
        self.plots=[]
        for x,z,nx,nz in [(32,33,2,4),(-44,36,3,2),(-16,40,2,4),(40,-9,2,4),
                          (5,-31,2,2),(-10,-14,2,1),(-45,-17,2,3),(-21,-34,3,1)]:
            for i in range(nx):
                for j in range(nz):
                    a,b=round(x+6.31*i,2),z+6.*j
                    if not self.open(a,b,3.13):continue
                    if any(distance(a,b,s,t,u,v)<d+4.2 for s,t,u,v,d in self.lanes):continue
                    self.plots.append([a,b])
                    self.extras.append(['furrows',a,b,0.,1.,.0])
                    self.path([(a-1,b),(a+1,b)],4.043)
        self.anchors.extend((a,b,4.39) for a,b in self.plots)
        self.road([(-32,-46),(-32,-38),(-40,-29),(-40,-18)],2.31)

    def stamp(self,name,angle,size,near=False):
        if name not in ('clay_home','lime_home','kiln'):
            return super().stamp(name,angle,size,near)
        result=np.zeros((320,320),np.uint8)
        profile=[(.0,2.36),(.25,2.21),(2.267,2.761),(4.32,.175)]
        if name=='kiln':profile=[(0,1.23),(1.11,1.03),(2.05,.308)]
        for y,r in profile:
            if near and y>=.95:continue
            x=160+y*UNIT*.49 if not near else 160
            z=160-y*UNIT*.76 if not near else 160
            cv2.circle(result,(round(x),round(z)),round(r*UNIT),255,-1)
        return result

    def market(self):
        # The axial street leads to the lion gate. Open terraces to the
        # west face the Sarayu. An archery ground occupies the central court.
        r=self.r
        self.avenues()
        for x in [-33,-11,11,33]:
            for z in [-60,-36,-12,12,36,60]:
                side=1 if x>0 else -1
                if abs(x)==11 and z==12:continue
                if x==-33 and z in [-12,12]:
                    self.block('Basin',x,z,14.1,14.1,0,1,.46)
                    for k in (-1,1):
                        self.block('Ghat',x+8.32*k,z,.84,.84)
                        self.add('Bed',x,z+k*8.54,0,1.55)
                elif z in [-60,60] or (x==33 and z==-36):
                    self.block('Tower',x,z,10.54,10.54,arc*side,1.92,10.)
                    for k in [-1,1]:
                        self.tree(x+6*k,z+k*6,False,1.17)
                        self.add('Flag',x+2,z+7.1*k)
                elif (x,z) in [(11,36),(-33,36),(33,12)]:
                    self.block('Dome',x,z,7.55,7.55,arc*side,.92,5.)
                    for k in [-1,1]:self.tree(x+5.72*k,z,True,1.26)
                else:
                    for dx in [-3.58,3.58]:
                        for dz in [-3.84,3.84]:
                            self.add(r.choice(['House','Manor']),x+dx,z+dz,arc*r.randint(0,3))
                    self.wall(x,z,14.45,15.57,6.8)
                if x==33 or z==36:
                    for k in [-1,1]:
                        self.block(r.choice(['Pots','Silks','Sweets']),x,z+k*9.,3.88,2.29,0 if k>0 else math.pi,1,2.7)
                if z==-60 or abs(x)==33:
                    self.add('Urn',x-4.7,z+8.58)
                    self.add('Urn',x+4.7,z+8.58)
        for z in [59,38,-19,-35,-55]:self.portal(0,z)
        for x in [-44,-22,22,44]:
            for z in [-66,32,57]:
                self.gate(x,z,.84)
        for x,z in [(0,48),(44,0),(-44,0),(0,-66),(-44,-48),(44,-24),(0,71)]:
            self.add('Ring',x,z)
        for x,z,key in [(-44,0,'River'),(44,0,'Lotus'),(-44,-48,'Leaf'),(44,-24,'Sun'),(0,-66,'Sun'),(0,48,'Lotus')]:
            self.block(key,x+2.64,z-2.,.29,.29,0,1.03)
        for x in (-4.1,4.1):
            self.block('Ghat',x,-63,.75,.75,0,1.25)
            self.block('Ghat',x,-73,.75,.75,0,1.25)
        self.anchors.extend([(0,12,14),(0,-68,6),(0,65,4)])
        self.lines.extend([[[(x,-81),(x,81)],6.] for x in (-44,-22,0,22,44)])
        self.lines.extend([[[(-52,z),(52,z)],6.] for z in (-72,-48,-24,0,24,48,72)])
        for x,z,words in [(-32,-58,'Queen’s court'),(30,-26,'Sita’s rooms'),(0,-73,'Royal palace'),
                          (-38,2,'River steps'),(33,2,'Flower lane'),(-22,28,'Armoury'),
                          (5,14,'Bow field'),(0,68,'South gate')]:
            self.sign(x,z,words)
        # Carts in the potters' lane, flower market and on the quay.
        self.wall(-2.91,47.7,1.46,2.36,2.27)
        for x in [-46.53,46.53]:self.wall(x,.0,1.45,2.14,2.27)
        self.people(134,[(x,z) for x in (-44,-22,0,22,44) for z in range(-70,72,4)])

    def people(self,count,streets):
        r=self.r
        lanes=[]
        r.shuffle(streets)
        for x,z in streets:
            if len(self.crowd)>=count:break
            sign=r.choice([-1.,1.])
            x+=sign*r.uniform(2.23,2.66)
            z+=r.uniform(-.63,.63)
            if not self.open(x,z,.06):continue
            if any(distance(x,z,*seg)<1.35 for seg in lanes):continue
            if self.name=='kosala' and any(distance(x,z,*a,*b)<1.65 for k in ['quay','flowers'] for a,b in zip(tracks[k],tracks[k][1:])):continue
            a=round(x,2)
            b=round(z,2)
            kind=r.randrange(7)
            yaw=round(-sign*arc,3)
            person=[a,b,yaw,kind]
            if kind!=4 and r.random()<.79:
                direction=r.choice([.43,-.43])
                for n in range(1,r.randint(10,20)):
                    v=round(b+n*direction,2)
                    if not self.open(a,v) or any(distance(a,v,*seg)<1.28 for seg in lanes): break
                    if self.name=='kosala' and any(distance(a,v,*p,*q)<1.65 for k in ['quay','flowers'] for p,q in zip(tracks[k],tracks[k][1:])):break
                    z=v
                if abs(b-z)>2.:person.extend([a,z,yaw+.35])
            self.crowd.append(person)
            lanes.append((a,b,a,person[5] if len(person)>4 else b))

    def river(self):
        key=self.name
        r=self.r
        self.fords={'ganga':[[-29,29]],'yamuna':[[-27,27]],'tamasa':[[-5,5]],'ridge':[[42,62]],'sarayu':[[-27,-10]],'vatsa':[[-82,-58]],'saket':[[-81,-50]],'rain':[[-79,-36]]}[key]
        a,b=self.fords[0]
        # The active craft and stones own the only passage through the water.
        self.wall(0,(a+b)/2,110,b-a,0.15)
        if key=='sarayu':
            self.road([(0,79),(0,63),(-7,40),(-19,15),(-19,-6)],5)
            self.road([(-19,-6),(0,3),(28,12)],4.)
            self.road(tracks['herd'],6.8)
            self.anchors.extend([(-19,-5,6),(-18,-33,8),(0,65,5.3),(-34,58,6)])
            self.anchors.extend([(u,v,9.) for u,v in tracks['herd']])
            self.anchors.extend([(19,37,11),(7,31,9),(-33,41,11),(26,16,12),(-24,-49,17)])
            # Paths between the fifth gate, the pastures and the river.
            self.portal(0,69)
            for x in (-13,13):
                self.block('Tower',x,72,10.54,10.54,0,1.92,10.)
            for x in (-41,-30,29,42):
                self.block('Dome',x,73,6.51,6.51,0,.81)
            self.sign(0,67,'Fifth gate')
            self.sign(-24,-13,'Sarayu')
            self.sign(28,7,'Herd')
            self.sign(-33,52,'West gate')
            self.sign(1,-48,'Far meadow')
        if key=='tamasa':
            self.road(tracks['drive'],8.3)
            self.road(tracks['decoy'],8.4)
            self.road([(-26,17),(-13,9),(11,16),(24,11),(27,8)],3.4)
            self.road(tracks["lead"],6.6)
            self.road([(25,-5),(23,-18),(11,-19)],7.8)
            self.road([(27,14),(27,5)],6.3)
            self.road([(25,-6),(21,-15),(23,-18)])
            self.sign(19,55,'King’s road')
            self.sign(-21,18,'Camp')
            self.sign(-16,-59,'North trail')
            self.sign(33,10,'Ford')
            for x,z in flotilla[key][1:-1]:
                for side in [-1,1]:
                    self.add('Rock',x+5.1*side,z,0,.87,-.782)
                    self.add('Shoal',x+5.1*side,z,.49,.68,-.086)
            self.anchors.extend([(-25,13,7),(22,-15,10),(26,11,9),(16,-18,7)])
            # Travellers asleep on both sides of the trail. Their bedding
            # leaves the winding path open, and is included in the map.
            for j,(x,z,yaw,kind) in enumerate(beds):
                self.anchors.append((x,z,2.23))
                self.wall(x,z,1.22 if abs(yaw)<.45 else 2.15,2.16 if abs(yaw)<.45 else 1.13,.44)
        if key=='ganga':
            self.road([(4,77),(-8,64),(-31,62),(-35,56),(-23,51),(-33,36),(-23,31)])
            self.road([(-23,51),(6,52),(30,67),(40,55),(34,39),(34,34)])
            self.road([(-34,36),(-6,40),(18,35),(34,34)])
            self.road([(31,-30),(22,-42),(31,-53),(-1,-54),(-18,-61),(-26,-76)])
            self.anchors.extend([(-34,56,5),(-23,50,7),(30,67,4),(-23,31,6),(34,34,3)])
            # The brothers return to this tree, and approach from the east.
            self.tree(-19.33,41.31,True,1.973)
            self.road([(46,74),(27,70),(11,66),(4,62),(-8,64)],5.81)
            self.anchors.extend((x,z,6.44) for x in (7,16,25,34,43) for z in (65,74))
            self.sign(-26,55,'Guha’s camp')
            self.sign(28,66,'Horse pasture')
            self.sign(31,36,'Bluff')
            self.sign(-9,2,'Ganga')
            self.sign(-17,-65,'To Vatsa')
            for x,z in [(-43,65),(-12,71),(-41,44)]:self.block('Dome',x,z,6.43,6.43,0,.78)
        if key=='vatsa':
            self.road([(-31,76),(-13,67),(-6,53)],3.12)
            self.road([(-35,27),(-29,42),(-6,53),(23,44),(34,24)],2.35)
            self.road([(-35,27),(-25,9),(-22,-4),(-9,-9),(21,2),(34,24)],2.6)
            self.road([(-9,-9),(-23,-19),(-34,-26),(-37,-44),(-18,-50),(0,-41),(18,-48),(39,-54)],2.91)
            self.anchors.extend([(-9,-10,10.),(-6,53,6.),(-35,27,8.),(34,24,8.),(-37,-44,6.),(39,-54,9.)])
            self.anchors.extend([(-35,12,12.8),(-38,2,9.),(-24,5,9.),(34,18,9.),(26,10,6.),(-26,-50,9.)])
            # The game trail is broken by beds of fern. Leave the line of
            # sight into the meadow clear above the tips of the fronds.
            for x,z in [(-41,21),(-32,21),(-29,14),(-37,17),(-41,9),(-27,9)]:
                self.add('Bed',x,z,r.uniform(.12,2.24),.76)
            for x,z in [(-9,-13),(34,21),(26,12)]:
                scale=2.57 if x<0 else 1.51
                self.add('Fig',x,z,r.uniform(-.5,.7),scale)
                self.wall(x,z,.82*scale,.82*scale,3.)
            self.sign(-8,54,'Fork')
            self.sign(-36,19,'Deer trail')
            self.sign(33,22,'Fig grove')
            self.sign(-9,-10,'Night camp')
            self.sign(-31,-67,'Yamuna')
            self.sign(22,-67,'Ganga')
            self.sign(37,-54,'To the sage')
        if key=='yamuna':
            self.road([(-31,76),(-16,66),(7,66),(27,64),(36,53),(29,32)])
            self.road(tracks['haul'],8.9)
            self.road([(-35,48),(-39,64),(-31,76)])
            self.road([(-33,-29),(-33,-41),(-20,-55),(-1,-44),(14,-58)])
            self.road([(42,-76),(14,-58),(-12,-69),(-33,-76)])
            self.tree(-37,-42,True,2.46)
            # Keep the chamber under the tree clear for Sita's prayer.
            self.items=[a for a in self.items if a[0]!='Bed' or abs(a[1]+37)>2.1 or abs(a[2]+42)>2.1]
            self.anchors.append((-35,-42,6.1))
            self.sign(29,64,'Hermitage')
            self.sign(-27,43,'Dry grove')
            self.sign(-3,2,'Yamuna')
            self.sign(-32,-41,'Shyama')
            self.sign(9,-66,'Hill paths')
            self.anchors.extend([(-35,48,7),(7,66,5),(29,31,9),(27,64,6)])
        if key=='ridge':
            self.road([(-37,37),(-28,17),(-32,-21),(-26,-39),(-37,-55),(-35,-61)])
            self.road([(-28,17),(-7,12),(0,-17),(6,-38),(33,-52)])
            self.road([(42,38),(33,33),(31,18),(37,-22),(3,-19),(-32,-21)])
            self.road([(-37,37),(5,40),(31,18),(-7,12)])
            self.road([(-35,-61),(0,-60),(33,-52)])
            # Keep a line of sight along the northern ridge. The army
            # arrives on the road through the foothills behind the pass.
            self.road([(-37,-77),(-18,-75),(12,-74),(35,-73),(47,-72)],6.48)
            self.anchors.extend((x,z,6.88) for x in range(-34,45,8) for z in (-70,-76))
            self.anchors.extend([(31,18,9.),(33,32,6.),(-28,-15,4.),(19,-36,8.),(33,-46,6.)])
            self.road([(26,-62),(33,-52),(33,-46),(21,-37),(4,-24),(0,-20)],3.22)
            self.road([(-23,33),(-4,23),(1,7)],2.713)
            self.road([(-18,40),(-18,32),(-9,25)],2.45)
            self.wall(-4.,17.6,4.16,3.21,3.346)
            self.sign(-4,22,'Valmiki')
            self.sign(27,-37,'Bark markers')
            self.wall(-35.96,-62.253,1.42,1.29,4.6)
            for x,z in [(31.81,-46.44),(25.12,-38.72),(15.16,-34.74),(8.93,-25.52)]:
                self.add('Mango',x,z,.257,1.37)
                self.wall(x,z,.991,.991,3.)
            self.sign(-30,-58,'Lookout')
            self.sign(28,-54,'North pass')
            self.sign(0,-21,'Leaf cottage')
            self.sign(17,26,'Reed bed')
            self.sign(1,54,'Mandakini')
            self.anchors.extend([(-4.,21.,6.4),(-18.,40.,5.4),(0.,-25.,5.32),(-37.,-55.,4.8)])
            self.anchors.extend((32,z,8.76) for z in range(-10,16,4))
            self.anchors.extend([(0,-19,9),(-35,-61,7),(-37,-55,6),(5,40,5),(33,-52,6)])

        if key=='rain':
            self.road([(36,73),(25,62),(-5,53),(-23,39),(-37,22),(-37,-2),(-34,-17)],3.761)
            self.road([(-34,-17),(-32,-25),(-18,-33)],3.077)
            self.road(tracks['guide'],3.41)
            self.road([(-33,47),(-23,39),(-7,31),(11,28),(27,11),(47,9)],2.81)
            self.road([(-44,-32),(-18,-33),(-7,-32),(13,-28),(37,-30)],2.28)
            self.wall(29,47,5.32,4.11,3.69)
            self.anchors.extend([(34.,68.,8.),(-34.,-17.,6.),(-18.,-32.,7.),(29.,49.,8.)])
            self.anchors.extend((x,z,4.856) for x,z in tracks['guide'])
            for j in range(6):
                self.anchors.append((-34.+j*3.2,-17.-3.673*j,3.993))
            self.tree(40,70,True,2.16)
            self.tree(22.618,46.731,True,1.85)
            self.tree(33.818,49.922,False,1.492)
            self.tree(-29.55,-12.639,True,1.784)
            self.tree(-23.71,-26.034,False,1.146)
            for j in range(23):
                x=-35.63+j*1.227
                z=-34.91+1.742*math.cos(j*1.878)
                if abs(x+18.)>3.11:
                    self.add('Rushes',x,z,2.615*j,1.634+.307*math.sin(2.469*j))
            self.sign(-3,-59,'Sarayu')
            self.sign(-21,-34,'Reed bank')
            self.sign(-34,-17,'Hunting stand')
            self.sign(31,49,'Hermitage')
            self.sign(35,69,'Forest road')
        if key=='saket':
            # Along the field road to Nandigrama. Court, potter's houses,
            # pasture and two routes carrying milk to the same families.
            self.portal(0,76)
            for x in (-14,14):
                self.block('Tower',x,76,10.54,10.54,0,1.92,10.)
            for x in (-42,-28,28,42):
                self.block('Dome',x,76,7.25,7.25,0,.933,5.)
            self.road([(0,82),(0,59),(4,49),(-2,36),(0,19),(0,10)],6.44)
            self.road([(0,11),(-11,18),(-22,6),(-14,-6),(-1,-8),(16,-3),(26,-25)],3.66)
            self.road([(-22,6),(-36,-1),(-35,-32),(-36,-46)],4.12)
            self.road([(26,-25),(33,-37),(34,-50)],4.9)
            self.road([(26,-25),(20,-17)],4.71)
            self.road(tracks['wagon'],8.71)
            self.road([(0,16),(14,21),(24,6),(20,-17)],3.56)
            self.road([(-34,-40),(-18,-39),(6,-38),(33,-37)],2.72)
            self.tree(-6.117,9.376,True,2.11)
            self.tree(5.241,6.854,True,1.98)
            self.hamlet()
            for x,z in [(32,7),(13,29),(-28,53),(-14,26)]:
                self.block('Dome',x,z,6.52,6.52,-arc if x>0 else arc,.739,4.)
                self.add('Bed',x-4.39,z+2,arc,.82)
            for x,z,words in [(0,69,'Ayodhya'),(-4,9,'Nandigrama'),(-24,3,'Potters'),(29,-27,'Pasture'),
                               (30,-45,'East landing'),(-35,-43,'River steps'),(13,-17,'Field road'),(-4,-64,'Sarayu')]:
                self.sign(x,z,words)
            self.anchors.extend([(0,12,8.),(-22,6,4.),(27,-28,10.),(0,57,17.),(34,-46,7.),(-36,-43,5.)])
            self.anchors.extend((x,z,9.3) for x,z in tracks['wagon'])
            self.people(57,[(x,z) for x in (-20,17,0,24) for z in range(21,57,3)]
                        +[(x,z) for x in (-33,-28,-19) for z in range(2,21,3)]
                        +[(x,z) for x in (-45,-24,-17) for z in range(-43,-33,2)])
            self.anchors.extend([(-22,6,6.),(-36,-43,8.)])
        if key in ('ganga','yamuna','saket'):
            course=flotilla[key]
            for i in range(100):
                x,z=r.uniform(-49,49),r.uniform(a+4,b-4)
                radius=r.uniform(.85,2.25)
                if any(distance(x,z,*p,*q)<radius+3.38 for p,q in zip(course,course[1:])):continue
                if any(math.hypot(x-p,z-q)<radius+sz+4. for p,q,sz in self.shoals):continue
                self.shoals.append([round(x,2),round(z,2),round(radius,2)])
                self.add('Rock',x,z,r.random()*6.,radius,-radius*.99)
                self.add('Shoal',x+.19,z+.57,r.random()*6.,.56*radius,-.08)
        for edge,side in [(a,-1),(b,1)]:
            for i in range(30):
                x=-53+3.64*i+r.uniform(-.38,.38)
                if key in flotilla and min((abs(x-t[0]) for t in flotilla[key] if abs(t[1]-edge)<5),default=100)<5.:continue
                if key=='ridge' and abs(x-5)<5:continue
                self.add('Shoal',x,edge+.12*side,r.uniform(-.32,.32),r.uniform(.56,1.15))
                self.add('Rushes',x,edge+.27*side,r.uniform(-.63,.63),r.uniform(.48,1.26))
                if i%2==0:self.add('Pad',x,edge-side*2.68,r.uniform(-.52,.52),.82,-.175)
        for i in range(190):
            x,z=r.uniform(-51,51),r.uniform(-81,81)
            size=r.uniform(.87,1.72)
            if not self.open(x,z,1.0):continue
            if any(distance(x,z,u,v,s,t)<w+1.53 for u,v,s,t,w in self.lanes):continue
            if i%3==0:
                self.block('Rock',x,z,2.11*size,1.63*size,r.random()*6,size,1.75*size)
                self.items[-1][5]=round(-.74*size,2)
            else:self.tree(x,z,i%2==0,size)
        for i in range(1360):
            x,z=r.uniform(-52,52),r.uniform(-81,81)
            if key=='rain' and (abs(x-29.)<2.67 and 44.83<z<49.32 or abs(x+18.)<3.17 and z<-32.456):continue
            if key=='ridge' and (abs(x)<3.2 and -28.6<z<-23.64 or abs(x+4)<2.51 and 15.6<z<19.64):continue
            if key=='saket' and (any(abs(x-u)<3.31 and abs(z-v)<3.1 for u,v in self.plots) or
                    any(abs(x-u)<d for u,d in [(-36,4.7),(34,4.7)]) and z<-47.41):continue
            if key=='vatsa' and any(math.hypot(x-u,z-v)<d for u,v,d in [(-9,-10,3.8),(34,23,2.1),(-6,53,3.4)]):continue
            if key=='yamuna' and math.hypot(x+35.,z+42.)<3.4:continue
            if a-.71<z<b+.71 or self.roads[int(z*UNIT+CENTRE),int(x*UNIT+CENTRE)]>110:continue
            self.add('Bed' if i%16==0 else 'Grass',x,z,r.random()*6,r.uniform(.72,1.37))
        for i in [-1,1]:
            for k in range(-14,15):
                z=5.9*k
                if a<z<b:continue
                self.add('Rock',i*55,z,arc*r.random(),r.uniform(2.41,4.32),-1.4)
                self.add('Fig',i*60,z,r.random()*math.tau,r.uniform(1.6,2.71))
            edge_rng=random.Random(774+i*29+len(key))
            for k in range(-9,10):
                size=r.uniform(1.55,2.34)
                x=k*5.8+edge_rng.uniform(-1.58,1.58)
                z=i*edge_rng.uniform(84.23,91.)
                self.add('Mango' if edge_rng.random()<.58 else 'Fig',x,z,edge_rng.random()*6.,size*edge_rng.uniform(.76,1.29))
                if key in ('vatsa','ridge','ganga','yamuna'):
                    for j in range(3):
                        px=x+edge_rng.uniform(-3.,3.)
                        pz=i*edge_rng.uniform(82.21,88.)
                        if edge_rng.random()<.36:self.add('Rock',px,pz,j*1.219,edge_rng.uniform(1.8,4.71),-.86)
                        else:self.add('Bed',px,pz,j*2.417,edge_rng.uniform(1.81,3.41))
        if key=='ganga':
            self.items=[item for item in self.items if item[0] not in ('Bed','Grass') or math.hypot(item[1]+20.46,item[2]-46.36)>3.29]
            self.people(16,[(x,z) for x in (-41,-31,-15,7) for z in range(37,73,4)])

    def compile(self):
        if self.name=='kosala':
            self.boundary()
            self.market()
        else:
            self.river()
        for x,z in self.reserved:
            for a,b,w,h,_ in self.solids:
                if abs(x-a)<w*.5+.4 and abs(z-b)<h*.5+.4:
                    raise ValueError(('obstruction',self.name,x,z,a,b,w,h))
        output=dict(items=self.items,solids=self.solids,crowd=self.crowd,lamps=self.lamps,
                    water=self.fords,steps=self.steps,points=self.points,lanes=self.lines,
                    shoals=self.shoals,course=flotilla.get(self.name,[]))
        if self.name=='tamasa':output['beds']=beds
        if self.extras:output['craft']=self.extras
        if '--no-bake' not in sys.argv:
            length=len(self.items)
            self.items.extend(row for row in self.extras if row[0] in ('clay_home','lime_home','kiln'))
            self.bake('kosala-'+self.name)
            del self.items[length:]
        print(self.name,len(self.items),'objects',len(self.crowd),'people',len(self.shoals),'shoals')
        return output


def generate():
    if '--no-bake' not in sys.argv:
        # Populate the same single prototypes used by the renderer. The
        # pre-existing architectural library must never be re-exported here.
        modules.s.save=lambda name:None
        modules.pieces()
    maps={key:Country(key).compile() for key in dict.fromkeys(s['map'] for s in journey.values())}
    out=dict(areas=journey,maps=maps,tracks=tracks)
    (VOICE/'kosala-ways.json').write_bytes((json.dumps(out,separators=(',',':'))+'\n').encode())

if __name__=='__main__':
    generate()
