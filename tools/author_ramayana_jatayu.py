"""Build the old vulture king for the Panchavati flight insert. Metres, flight axis +Z."""
import math
import numpy as np
from author_ramayana_stag import Stag, TAU, quat, unit, mix
from compile_performance_assets import Builder, ROOT

class Raptor(Stag):
    def __init__(self):
        self.build=Builder()
        self.build.doc.update(nodes=[{"name":"Jatayu","children":[]}],meshes=[],skins=[],animations=[],scene=0,scenes=[{"nodes":[0]}])
        self.joints={};self.coords={};self.parent={};self.surfaces={}
        self.define("Breast",None,(0,0,0))
        self.define("Neck","Breast",(0,.070,.24))
        self.define("Skull","Neck",(0,.150,.454))
        self.define("LowerBeak","Skull",(0,.120,.565))
        self.define("Fan","Breast",(0,.055,-.36))
        for side,s in (("L",1),("R",-1)):
            self.define("Shoulder"+side,"Breast",(s*.117,.095,.20))
            self.define("Elbow"+side,"Shoulder"+side,(s*.60,.135,-.02))
            self.define("Carpal"+side,"Elbow"+side,(s*1.08,.174,.19))
            self.define("Tarsus"+side,"Breast",(s*.106,-.085,-.12))
        self.model()

    def feather(self,root,tip,width,cell,bone,lift=.016,curl=0.):
        a=np.asarray(root);b=np.asarray(tip);axis=unit(b-a)
        side=unit(np.cross([0.,1.,0.],axis))
        normal=unit(np.cross(axis,side))
        surface=self.mesh("Feathers");start=len(surface["v"])
        rows=9;columns=5
        for k,t in enumerate(np.linspace(0,1,rows)):
            centre=mix(a,b,t)+np.array([0,lift*math.sin(math.pi*t)+curl*t*t,0])
            for u in np.linspace(-1,1,columns):
                p=centre+side*(u*width)+normal*(1-u*u)*.010*math.sin(math.pi*t)
                surface["v"].append(p);surface["n"].append(normal)
                surface["uv"].append(((cell%2+.019+(.5+.5*u)*.962)*.5,(cell//2+.019+(1-t)*.962)*.5))
                binding=bone(p) if callable(bone) else {bone:1.}
                names=list(binding)
                surface["j"].append(([self.joints[n]-1 for n in names]+[0]*4)[:4])
                surface["w"].append(([binding[n] for n in names]+[0]*4)[:4])
            if k==0:continue
            for j in range(columns-1):
                i=start+(k-1)*columns+j
                surface["i"].extend((i,i+columns,i+1,i+1,i+columns,i+columns+1))

    def model(self):
        self.volume([(-.54,.026,.026,.036,.032),(-.45,.040,.116,.095,.097),(-.32,.043,.178,.137,.146),
                     (-.13,.047,.202,.165,.203),(.06,.054,.204,.174,.211),(.21,.065,.172,.143,.181),
                     (.295,.09,.117,.102,.131),(.35,.11,.064,.065,.075)],"Back","Breast",40)
        def throat(point,t,u):
            breast=max(0.,1.-t*3.1)*.64
            skull=np.clip((t-.46)*1.73,0.,.91)
            return {"Breast":breast,"Neck":1.-breast-skull,"Skull":skull}
        self.strand([(0,.086,.212),(0,.111,.281),(0,.142,.323),(0,.152,.365),(0,.169,.411),(0,.181,.465)],
                    [.140,.144,.126,.113,.087,.064],"Ruff",throat,30)
        self.volume([(.374,.175,.019,.038,.034),(.391,.178,.057,.067,.059),(.414,.182,.079,.083,.077),(.459,.187,.095,.089,.087),
                     (.509,.195,.098,.081,.079),(.563,.185,.078,.062,.066),(.595,.177,.060,.044,.049)],
                    "Head","Skull",32)
        self.volume([(.558,.177,.055,.042,.029),(.590,.177,.064,.039,.035),(.638,.16,.054,.040,.024),
                     (.679,.138,.034,.034,.021),(.698,.110,.020,.025,.030),(.704,.092,.007,.014,.025)],
                    "Horn","Skull",24)
        self.volume([(.553,.120,.047,.016,.018),(.609,.116,.052,.014,.012),(.662,.119,.028,.014,.010),
                     (.683,.119,.012,.012,.009)],"Bill","LowerBeak",20)
        self.ellipse((0,.137,.613),(.038,.009,.057),"Gape","Skull")
        for side,s in (("L",1),("R",-1)):
            self.ellipse((s*.086,.212,.527),(.014,.022,.024),"Lid","Skull")
            self.ellipse((s*.095,.210,.531),(.011,.016,.019),"Iris","Skull")
            self.ellipse((s*.103,.211,.535),(.006,.009,.010),"Lid","Skull")
            self.ellipse((s*.108,.215,.537),(.002,.003,.003),"Ivory","Skull")
            self.ellipse((s*.054,.184,.615),(.004,.006,.010),"Lid","Skull")
            self.strand([(s*.084,.210,.510),(s*.096,.226,.524),(s*.091,.227,.542),(s*.082,.216,.557)],
                        [.002,.005,.004,.0015],"Horn","Skull",10)
            thigh="Tarsus"+side
            p=np.array([s*.105,-.105,-.128])
            self.strand([p,p+[0,-.075,-.090],p+[s*.014,-.084,-.188]],[.040,.029,.019],"Horn",thigh,12)
            foot=p+[s*.014,-.084,-.188]
            for j in range(4):
                dx=(j-1)*.028 if j<3 else 0.
                dz=-.105 if j<3 else .054
                toe=[foot,foot+[dx*.56,-.015,dz*.51],foot+[dx,-.010,dz],foot+[dx,.012,dz*1.15]]
                self.strand(toe,[.013,.011,.009,.002],"Bill",thigh,8)
            def binding(p,side=side):
                xx=abs(p[0])
                if xx<.66:
                    t=float(np.clip((xx-.41)/.25,0,1));return {"Shoulder"+side:1-t,"Elbow"+side:t}
                t=float(np.clip((xx-.88)/.34,0,1));return {"Elbow"+side:1-t,"Carpal"+side:t}
            # The elbow folds behind the wing, while the outer hand carries the long fingers.
            span=[(.12,.11,.22,-.28),(.38,.15,.16,-.38),(.61,.15,.035,-.44),(.85,.17,.15,-.39),
                  (1.08,.18,.235,-.30),(1.27,.17,.22,-.22),(1.44,.15,.155,-.13)]
            strip=self.mesh("Cover");base=len(strip["v"])
            for x,y,front,rear in span:
                for t in np.linspace(0,1,5):
                    point=np.array([s*x,y+.026*math.sin(math.pi*t),front+(rear-front)*t])
                    strip["v"].append(point);strip["n"].append((0,1,0));strip["uv"].append((x*.66,t))
                    b=binding(point);strip["j"].append(([self.joints[n]-1 for n in b]+[0]*4)[:4])
                    strip["w"].append((list(b.values())+[0]*4)[:4])
            for k in range(len(span)-1):
                for j in range(4):
                    q=base+k*5+j;strip["i"].extend((q,q+5,q+1,q+1,q+5,q+6))
            for k in range(14):
                t=k/13;x=.18+.92*t;h=.132+.045*t;z=.115+.068*math.sin(2.7*t)
                self.feather((s*x,h,z),(s*(x+.14+.15*t),h-.026,-.535+.10*t),.086,1,binding,.019,-.025)
                self.feather((s*x,h+.018,z+.008),(s*(x+.088),h+.008,-.246+.10*t),.077,2,binding,.022,-.012)
            for k in range(10):
                t=k/9
                self.feather((s*(.98+.355*t),.17+.006*t,.084+.106*t),
                             (s*(1.41+.65*t+.077*math.sin(math.pi*t)),.113+.054*t,-.482+.61*t),
                             .080-.027*t,0,"Carpal"+side,.034,-.016)
            for k in range(6):
                t=k/5
                self.feather((s*(.075+.06*t),.168,.252-.20*t),(s*(.18+.17*t),.105,-.175-.26*t),.078,2,"Shoulder"+side,.043)
        for j in range(12):
            t=(j-5.5)/5.5
            self.feather((t*.103,.064,-.31),(t*.269,.06-.032*t*t,-.931+.13*t*t),.073,3,"Fan",.018,-.013)

    def flight(self,p,cross):
        wave=TAU*p
        stroke=math.sin(wave-.28)
        bank=(.48*math.sin(math.pi*p)**2 if cross else .078*math.sin(wave))
        pose={("Breast","translation"):[0,.073*math.sin(wave-.58),0],
              ("Breast","rotation"):quat((0,0,1),bank),
              ("Neck","rotation"):quat((1,0,0),.059*math.sin(wave+.32)-(.08 if cross else 0.)),
              ("Skull","rotation"):quat((0,1,0),-.22 if cross else .092*math.sin(wave*.0+wave)),
              ("Fan","rotation"):quat((1,0,0),.115*math.sin(wave-.70)),
              ("LowerBeak","rotation"):quat((1,0,0),0.)}
        for side,s in (("L",1),("R",-1)):
            pose["Shoulder"+side,"rotation"]=quat((0,0,1),s*(.13+.42*stroke))
            pose["Elbow"+side,"rotation"]=quat((0,1,0),s*(.06+.20*(.5+.5*math.sin(wave-1.06))))
            pose["Carpal"+side,"rotation"]=quat((0,0,1),s*(-.06+.24*math.sin(wave-1.04)))
            pose["Tarsus"+side,"rotation"]=quat((1,0,0),-.15-(.95*math.sin(math.pi*p)**2 if cross else .03*stroke))
        return pose

    def testimony(self,p):
        """The breast stays on the bank. Two breaths and one deliberate look carry the line."""
        t=p*6.8
        def beat(start,end):
            u=float(np.clip((t-start)/(end-start),0,1))
            return u*u*(3-2*u)
        def turn(pitch,yaw,roll=0.):
            def mul(a,b):
                return np.r_[a[3]*b[:3]+b[3]*a[:3]+np.cross(a[:3],b[:3]),a[3]*b[3]-a[:3]@b[:3]]
            return mul(quat((0,1,0),yaw),mul(quat((0,0,1),roll),quat((1,0,0),pitch)))
        breath=.95*beat(.03,.58)*(1.-beat(.64,1.42))+.78*beat(1.96,2.55)*(1.-beat(2.59,3.46))+.38*beat(4.68,5.12)*(1.-beat(5.15,5.96))
        lift=beat(.09,.91)*(1.-.77*beat(4.82,6.19))
        indicate=beat(3.53,4.26)*(1.-.61*beat(4.88,6.12))
        pose={("Breast","translation"):[0,.0035*breath,0],
              ("Breast","rotation"):turn(-.027*breath,0.,-.048),
              ("Neck","rotation"):turn(.23-.75*lift-.09*breath,-.43*lift+.60*indicate,.06),
              ("Skull","rotation"):turn(.08+.22*lift-.10*indicate,-.24*lift+.33*indicate,-.05*lift),
              ("Fan","rotation"):turn(-.095-.035*breath, .12,0.),
              ("LowerBeak","rotation"):quat((1,0,0),0.)}
        for side,s in (("L",1),("R",-1)):
            folded=side=="R"
            pose["Shoulder"+side,"rotation"]=turn(.11,s*(.91 if folded else .34),s*((.26 if folded else -.15)+.032*breath))
            pose["Elbow"+side,"rotation"]=turn(-.045,s*(-1.40 if folded else -.57),s*(-.32 if folded else -.05))
            pose["Carpal"+side,"rotation"]=turn(.061,s*(1.56 if folded else .65),s*(-.32 if folded else .08))
            pose["Tarsus"+side,"rotation"]=turn(-.19 if folded else -.40,s*.20,s*.07)
        return pose

    def save(self):
        b=self.build
        b.doc["images"]=[{"uri":"jatayu-body.webp"},{"uri":"jatayu-feathers.webp"}]
        b.doc["textures"]=[{"source":0},{"source":1}]
        colours={"Horn":(.34,.27,.15),"Bill":(.16,.12,.075),"Gape":(.096,.036,.031),"Lid":(.019,.015,.012),"Iris":(.66,.35,.072),"Ivory":(.89,.84,.72)}
        cells={"Back":0,"Ruff":1,"Head":2,"Cover":3}
        prim=[]
        for name,part in self.surfaces.items():
            mat={"name":name,"doubleSided":True,"pbrMetallicRoughness":{"metallicFactor":0,"roughnessFactor":.78}}
            m=mat["pbrMetallicRoughness"];uv=np.array(part["uv"])
            if name in cells:
                cell=cells[name];m["baseColorTexture"]={"index":0}
                uv=(np.clip(uv,.008,.992)+[cell%2,cell//2])*.5
            elif name=="Feathers":
                m["baseColorTexture"]={"index":1};mat.update(alphaMode="MASK",alphaCutoff=.37)
            else:m["baseColorFactor"]=[*colours[name],1.]
            mat_id=len(b.doc["materials"]);b.doc["materials"].append(mat)
            att={}
            for key,data,kind,component in [("POSITION",part["v"],"VEC3",5126),("NORMAL",part["n"],"VEC3",5126),("TEXCOORD_0",uv,"VEC2",5126),
                                          ("JOINTS_0",part["j"],"VEC4",5123),("WEIGHTS_0",part["w"],"VEC4",5126)]:
                att[key]=b.array(data,kind,component)
            prim.append({"attributes":att,"indices":b.array(part["i"],"SCALAR",5123),"material":mat_id})
        b.doc["meshes"].append({"name":"FeatheredKing","primitives":prim})
        ib=[]
        for co in self.coords.values():
            m=np.eye(4);m[:3,3]=-co;ib.append(m.T.flatten())
        b.doc["skins"].append({"inverseBindMatrices":b.array(ib,"MAT4"),"joints":list(self.joints.values()),"skeleton":self.joints["Breast"]})
        b.doc["nodes"][0]["children"].append(len(b.doc["nodes"]))
        b.doc["nodes"].append({"name":"FeatheredKing","mesh":0,"skin":0})
        self.motion("Survey",2.16,True,lambda p:self.flight(p,False))
        self.motion("Interpose",1.62,True,lambda p:self.flight(p,True))
        self.motion("Testimony",6.8,False,self.testimony)
        b.write(ROOT/"ramayana/actors/jatayu.glb")

if __name__=="__main__":Raptor().save()
