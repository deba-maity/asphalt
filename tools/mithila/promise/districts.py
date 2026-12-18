"""Place instanced 3D geometry and bake sun and ground contact into district light maps."""
from modules import ART, s, pieces, Image, np, cv2, random, math, json, TAU
from routes import routes

r=random.Random(6106)
MAP=2048
UNIT=MAP/192.
CENTRE=MAP*.5
HERE=ART.parents[2]/"voices"
arc=TAU/4
class Quarter:
    def __init__(self,name):
        self.name=name
        self.items=[]
        self.solids=[]
        self.crowd=[]
        self.lamps=[]
        self.sites=[]
        self.steps=[]
        self.fords=[]
        self.ground=np.zeros((MAP,MAP,3),np.uint8)
        self.roads=np.zeros((MAP,MAP),np.uint8)
        self.shadow={}
        self.occlusion={}
    def add(self,which,x,z,yaw=0,scale=1,y=0):
        self.items.append([which,round(x,3),round(z,3),round(yaw,4),round(scale,3),round(y,3)])
    def wall(self,x,z,w,h,height=4):
        self.solids.append([round(x,2),round(z,2),round(w,2),round(h,2),round(height,2)])
    def path(self,points,width=5):
        p=np.int32(np.array(points)*UNIT+CENTRE)
        cv2.polylines(self.roads,[p],False,255,int(UNIT*width),cv2.LINE_AA)
    def tree(self,x,z,large=True,sz=1.):
        self.add("Fig" if large else "Mango",x,z,r.random()*TAU,sz)
        self.wall(x,z,.82*sz,.82*sz,3)
        for k in range(2):
            a=r.random()*TAU
            self.add("Bed",x+.95*math.cos(a),z+.95*math.sin(a),a,sz*.9)
    def gate(self,x,z,sz=1.1):
        self.add("Arch",x,z,0,sz)
        for side in (-1,1):
            self.wall(x+side*3.30*sz,z,.78*sz,.78*sz,4.1)
            self.add("Flag",x+side*4*sz,z+.24,math.pi if side<0 else 0,sz)
    def lights(self,x,z):
        self.add("Lamp",x,z)
        self.lamps.append([x,z])
        self.wall(x,z,.42,.42,1.5)
    def portal(self,x,z):
        self.add("Flowers",x,z)
        for ix in [-1,1]:
            self.wall(x+ix*3.55,z,.19,.19,4)
    def boundary(self):
        for ix in (-1,1):
            for j in range(-14,15):
                if self.name!="ford":
                    self.add("Rails",ix*53,j*5.8,arc)
                    if j%2==0:
                        self.add(r.choice(["Tower","Manor","Dome"]),ix*r.uniform(60,68),j*5.8,-arc*ix,r.uniform(1.3,2.5))
                    if j%3==0: self.add("Fig",ix*55,j*5.8,r.random()*TAU,1.57)
                else:
                    self.add("Fig",ix*58,j*5.8,r.random()*TAU,r.uniform(1.35,2.55))
                    self.add("Rock",ix*54,j*5.8,r.random()*TAU,r.uniform(.47,1.41),-.57)
            for j in range(-9,10):
                self.add("Rails",j*5.8,ix*83)
                if j%2==0:
                    self.add("Tower" if ix==-1 else "Mango",j*5.8,ix*89,0,r.uniform(1.4,3.3))
    def river(self):
        self.fords=[[24,40],[-19,5],[-62,-48]]
        # The first ford is braided. Pale stepping stones follow a winding line through the dark ones.
        self.steps=[[33,39.2],[34.1,37.65],[35.35,36.05],[34.18,34.45],[33,32.8],
                    [31.8,31.2],[30.73,29.6],[31.77,28.0],[33.08,26.4],[33,24.80]]
        for x,z in self.steps:
            self.add("Step",x,z,r.random()*TAU,1.21,0)
            for dx in (-3.35,3.35):self.add("Rock",x+dx,z,r.random()*TAU,.91,-.65)
        for z in range(-62,-48):
            self.add("Weir",-22,z+.5)
        for x,z in [(-33,41),(33,41),(-33,23),(33,23),(31,6),(31,-20),(-22,-47),(-22,-63)]:
            for dx in (-2.6,2.6):
                self.add("Flag",x+dx,z,0 if dx>0 else math.pi,.76)
        self.path([(0,84),(0,68),(-34,58),(0,46),(-33,43)],4)
        self.path([(0,46),(33,43)],3)
        self.path([(-33,24),(0,15),(33,24)],4)
        self.path([(-42,12),(0,15),(31,9)],4)
        self.path([(31,-19),(32,-29),(-25,-41),(-22,-48)],5)
        self.path([(-22,-62),(-22,-65),(0,-76),(0,-84)],4)
        self.gate(0,68)
        self.gate(0,-76,1.4)
        self.portal(-22,-65)
        self.tree(-35,56)
        self.tree(-26,-43,False)
        self.add("Stand",-42,9)
        self.wall(-42,9,3.82,3.82)
        self.add("Ghat",33,9)
        self.wall(33,9,.8,.8)
        self.add("River",2,15)
        self.add("Ring",0,46)
        self.add("Ring",31,9)
        self.add("Fig",34,-30)
        self.wall(34,-30,.98,.98)
        self.add("Ferry",17,-9,1.1,1,-.05)
        self.add("Ferry",-19,-8,2.4,1,-.04)
        for a,b in self.fords:
            for k in range(55):
                x=r.uniform(-52,52)
                if min(abs(x-t) for t in (-33,33,31,-22))<4.4: continue
                z=r.choice([a-.28,b+.28])
                self.add("Bed",x,z,r.uniform(-.45,.45),r.uniform(.64,1.25))
                if k%2==0: self.add("Rock",x,z,r.random()*TAU,r.uniform(.33,.78),-.15)
        for i in range(200):
            x,z=r.uniform(-51,51),r.uniform(-81,81)
            if any(a-3<z<b+3 for a,b in self.fords):continue
            if self.roads[int(z*UNIT+CENTRE),int(x*UNIT+CENTRE)] or min(math.hypot(x-v["x"],z-v["z"]) for v in routes["ford"] if "x" in v)<6:continue
            if i%3==0:
                self.tree(x,z,i%2==0,r.uniform(.91,1.74))
            else:
                self.add("Bed",x,z,r.random()*TAU,r.uniform(.63,1.19))
        landscape=random.Random(20471)
        for left,right in self.fords:
            for side in [-1,1]:
                edge=left if side<0 else right
                for i in range(28):
                    x=-53+3.93*i+landscape.uniform(-.56,.64)
                    if min(abs(x-t) for t in (-33,33,31,-22))<4.34:continue
                    self.add("Shoal",x,edge-side*.047,landscape.uniform(-.21,.21),landscape.uniform(.88,1.4))
                    if i%3==1:self.add("Pad",x,edge-side*1.81,landscape.uniform(-.55,.56),.94,-.172)
                    self.add("Grass",x,edge+side*.61,landscape.uniform(-.52,.52),1.33)
        for i in range(1460):
            x,z=landscape.uniform(-52,52),landscape.uniform(-83,83)
            if any(a-1.4<z<b+1.4 for a,b in self.fords): continue
            if self.roads[int(z*UNIT+CENTRE),int(x*UNIT+CENTRE)]>112:continue
            self.add("Grass",x,z,landscape.random()*TAU,landscape.uniform(.72,1.54))
        for x,z in [(-6,76),(8,76),(4,64),(-13,71),(-4,56),(14,47),(-43,45),(23,59),(-39,66),(17,-34),(-17,-69),(-35,-70)]:
            if self.roads[int(z*UNIT+CENTRE),int(x*UNIT+CENTRE)]>90:continue
            self.tree(x,z,True,landscape.uniform(.93,1.49))
        for x,z in [(-28,61),(-29,59),(28,-27),(-15,-70),(-12,-72),(-22,-69),(12,-73)]:
            self.crowd.append([x,z,r.random()*TAU])
    def avenues(self):
        for z in (-72,-48,-24,0,24,48,72):
            self.path([(-54,z),(54,z)],6.1)
        for x in (-44,-22,0,22,44):
            self.path([(x,-84),(x,84)],6.1)
        for sz in (-1,1): self.gate(0,sz*78,1.32)
        self.gate(0,65)
        for z in (-54,-30,-6,18,42,54):
            for x in (-44,-22,0,22,44):
                self.lights(x-3,z)
                self.lights(x+3,z)
    def city(self):
        self.avenues()
        for ix,x in enumerate([-33,-11,11,33]):
            for iz,z in enumerate([-60,-36,-12,12,36,60]):
                if (ix+iz)%4==1 or (ix,iz) in [(2,2),(1,2)]:
                    self.tree(x,z,True,1.54)
                    for dx in [-6,6]:
                        self.add("Dome",x+dx,z,0,1.13)
                        self.wall(x+dx,z,4.24,4.24)
                    for dz in [-6,6]:
                        self.add("Bed",x,z+dz,0,2.35)
                        self.add("Flag",x+2,z+dz)
                else:
                    for dx in [-3.55,3.55]:
                        for dz in [-3.85,3.85]:
                            self.add("House" if r.random()<.63 else "Manor",x+dx,z+dz,r.randrange(4)*arc)
                    self.wall(x,z,14.52,15.65,6.5)
                for dz in (-1,1):
                    if r.random()<.55:
                        self.add(r.choice(["Sweets","Pots","Silks"]),x,z+dz*9.0,0 if dz>0 else math.pi)
                        self.wall(x,z+dz*9.0,3.99,2.32,2.68)
                        self.crowd.append([x+2.58,z+dz*9.56,-arc])
                    else:
                        self.add("Bed",x,z+dz*8.74,0,1.7)
                    self.add("Urn",x+dz*5,z+dz*8.66)
                    self.crowd.append([x-dz*4.5,z+dz*9.95,r.random()*TAU])
        self.add("Fountain",25.7,0)
        self.wall(25.7,0,3.8,3.8)
        for x,z,name in [(-44,48,"Pots"),(44,48,"Silks"),(-44,0,"Leaf"),(44,0,"Leaf"),(44,-24,"Silks"),(-22,-24,"Sweets"),(22,24,"Pots"),(-22,-72,"River")]:
            side=-1 if x<0 else 1
            self.add(name,x+side*2.96,z,-side*arc)
            self.wall(x+side*2.96,z,2.25,3.92,2.66)
        for x,z in [(0,33),(0,-48),(0,72),(-22,0),(22,-48),(22,0)]:
            self.add("Ring",x,z)
        for z in (62,31,4,-24,-42,-68): self.portal(0,z)
        for j in range(16):
            x,z=r.choice([-1,1])*r.uniform(2.81,3.35),r.choice([-1,1])*r.uniform(46,51)
            self.crowd.append([round(x,2),round(z,2),-math.copysign(arc,x)])
    def court(self):
        self.avenues()
        for x in [-33,-11,11,33]:
            for z in [-60,-36,-12,12,36,60]:
                if abs(z)==36 or (abs(x)==11 and abs(z)==12):
                    self.add("Basin",x,z)
                    self.wall(x,z,13.98,13.98,.43)
                else:
                    self.add("Tower",x,z,r.randrange(4)*arc,1.88)
                    self.wall(x,z,10.,10.,8)
                    for dx in (-6.33,6.33):
                        self.tree(x+dx,z+dx,False,1.18)
                for sign in (-1,1):
                    self.add("Bed",x,z+sign*7.84,0,2)
                    self.add("Urn",x+sign*7.81,z+sign*7.73)
        for x,z,key in [(-44,48,"River"),(44,0,"Sun"),(-22,0,"Lotus"),(-44,-48,"Leaf")]:
            self.add("Ring",x,z)
            self.add(key,x,z-2.43,0,1.33)
            self.wall(x,z-2.43,.4,.4)
            self.gate(x,z+3.)
        self.portal(22,-48)
        for ix,key in enumerate(["Sun","Lotus","Leaf","River"]): self.add(key,17+ix*3,-51)
        for z in (-65,-56,-42,-13,11,30,56): self.gate(0,z)
        for x in (-44,22,44):
            for z in (-30,30): self.portal(x,z)
        for j in range(16):
            self.crowd.append([r.choice([-1,1])*3.6,r.randint(-71,-50),r.random()*TAU])
    def populate(self):
        # Keep families in sight of the procession, with a clear aisle for walking.
        local=random.Random(38)
        occupied=self.crowd[:]
        self.crowd=[]
        if self.name=="city":
            for z in [-70,-53,-41,-31,-19,-4,5,21,34,49,57,68]:
                for sign in [-1,1]:
                    for j in range(local.randrange(1,4)):
                        x=sign*local.uniform(2.34,3.42)
                        occupied.append([x,z+j*1.21,-sign*arc+local.uniform(-.36,.36)])
            for x in [-44,-22,22,44]:
                for z in [-48,-24,0,24,48]:
                    side=1 if x<0 else -1
                    for j in range(3):
                        occupied.append([x+side*local.uniform(2.08,2.69),z+(j-1)*1.02,-side*arc])
        elif self.name=="court":
            for z in range(-62,65,16):
                for side in [-1,1]:
                    occupied.append([side*3.89,z,-side*arc])
                    occupied.append([side*4.06,z+.98,-side*arc])
        for x,z,yaw in occupied:
            if any(abs(x-a)<w*.5+.53 and abs(z-b)<h*.5+.52 for a,b,w,h,_ in self.solids):continue
            if any((x-a)**2+(z-b)**2<.88 for a,b,_ in self.crowd):continue
            self.crowd.append([round(x,2),round(z,2),round(yaw,3)])

    def stamp(self,name,angle,size,near=False):
        cache=self.occlusion if near else self.shadow
        key=(name, round(angle/arc)%4)
        if key in cache:return cache[key]
        angle=key[1]*arc
        c,si=math.cos(angle),math.sin(angle)
        img=np.zeros((320,320),np.uint8)
        for mat,(p,n,uv,_) in s.zones[name].items():
            if mat in ["herbs","water"]:continue
            a=np.array(p).reshape(-1,3,3)
            keep=a[:,:,1].max(axis=1)>.07
            if near:keep&=a[:,:,1].min(axis=1)<.95
            a=a[keep]
            x,y,z=a[:,:,0],a[:,:,1],a[:,:,2]
            if near:
                dx,dz=.025,-.025
            else:
                dx,dz=.49,-.76
            tx=(c*x+si*z+dx*y)*UNIT+160
            tz=(-si*x+c*z+dz*y)*UNIT+160
            for tri in np.rint(np.stack((tx,tz),axis=2)).astype(np.int32):
                cv2.fillConvexPoly(img,tri,255 if mat!="leaves" else 146)
        cache[key]=img
        return img
    def bake(self,ident):
        for i in range(2):
            target=np.zeros((MAP,MAP),np.uint8)
            for name,x,z,yaw,size,y in self.items:
                if name in ["Ember","Ring","Bed","Rock","Ferry","Grass","Shoal","Pad"] or abs(z)>86: continue
                if name in ("Mango","Fig"): yaw=round(yaw/arc)*arc
                tile=self.stamp(name,yaw,size,i==1)
                h=int(160*size)
                u,v=round(x*UNIT+CENTRE),round(z*UNIT+CENTRE)
                a,b=max(0,u-h),min(MAP,u+h)
                c,d=max(0,v-h),min(MAP,v+h)
                if b<=a or d<=c:continue
                res=cv2.resize(tile,(2*h,2*h))[c-v+h:d-v+h,a-u+h:b-u+h]
                target[c:d,a:b]=np.maximum(target[c:d,a:b],res)
            # Guest contact and moving silhouettes now come from the instanced
            # ground planes. Keep their old approximate shapes out of this pass.
            self.ground[:,:,i]=cv2.GaussianBlur(target,(0,0),3.2 if i else 1.18)
        self.ground[:,:,2]=cv2.GaussianBlur(self.roads,(0,0),6.8)
        Image.fromarray(self.ground).save(ART/("promise-"+ident+".webp"),lossless=True,method=4)
    def package(self):
        self.boundary()
        {"ford":self.river,"city":self.city,"court":self.court}[self.name]()
        self.populate()
        self.bake(self.name)
        return dict(items=self.items,solids=self.solids,crowd=self.crowd,lamps=self.lamps,steps=self.steps,water=self.fords)

if __name__=="__main__":
    pieces()
    from households import households
    out={k:Quarter(k).package() for k in ("ford","city","court")}
    for name,district in out.items():
        district["crowd"]=households(name,district,routes)
    for name,legs in routes.items():
        district=out["city" if name=="vigil" else name]
        for event in legs:
            for p in event.get("options",[event]):
                for x,z,w,h,_ in district["solids"]:
                    if abs(p["x"]-x)<w*.5+.5 and abs(p["z"]-z)<h*.5+.5:
                        print("overlap",name,p["title"],x,z,w,h)
    assert HERE.name=="voices"
    (HERE/"quarters.json").write_text(json.dumps({"routes":routes,"maps":out},separators=(",",":"))+"\n",encoding="utf8")
    for k,v in out.items():print(k,len(v['items']),len(v['solids']))
