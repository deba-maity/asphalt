"""Model and animate Maricha's chital form. Metres, Y up and muzzle toward +Z."""
from math import sin, cos, pi, atan2, acos, exp, sqrt
from pathlib import Path
import random
import numpy as np
from PIL import Image
from compile_performance_assets import Builder, ROOT

DEST = ROOT/"ramayana/actors"
TAU = 2*pi

def unit(v):
    v=np.array(v,dtype=float)
    return v/max(np.linalg.norm(v),1.e-9)

def quat(axis,angle):
    return np.r_[unit(axis)*sin(angle*.5),cos(angle*.5)]

def mix(a,b,t):
    return np.array(a)*(1-t)+np.array(b)*t

class Stag:
    def __init__(self):
        self.build=Builder()
        self.build.doc.update(nodes=[],meshes=[],skins=[],animations=[],scene=0,scenes=[{"nodes":[0]}])
        self.build.doc["nodes"].append({"name":"Chital","children":[]})
        self.joints={}
        self.parent={}
        self.coords={}
        self.surfaces={}
        self.legs={}
        self.define("Spine",None,(0,.91,0))
        self.define("Withers","Spine",(0,1.005,.26))
        self.define("Neck","Withers",(0,1.09,.36))
        self.define("Poll","Neck",(0,1.515,.568))
        self.define("Jaw","Poll",(0,1.475,.634))
        self.define("Tail","Spine",(0,.97,-.526))
        for side,sign in [("L",1),("R",-1)]:
            self.define("Ear"+side,"Poll",(.085*sign,1.55,.562))
            self.define("Lid"+side,"Poll",(.102*sign,1.540,.635))
            for axis,torso in [("Fore","Withers"),("Hind","Spine")]:
                stem=axis+side
                pos=([(sign*.133,.946,.295),(sign*.139,.618,.202),(sign*.133,.142,.269),(sign*.135,.044,.315)]
                     if axis=="Fore" else
                     [(sign*.144,.949,-.382),(sign*.148,.626,-.21),(sign*.138,.385,-.459),(sign*.139,.089,-.37),(sign*.139,.035,-.325)])
                labels=[stem+str(i) for i in range(len(pos))]
                for i,p in enumerate(pos): self.define(labels[i],torso if i==0 else labels[i-1],p)
                self.legs[stem]=(pos,labels)
        self.model()

    def define(self,name,parent,co):
        self.parent[name]=parent
        self.coords[name]=np.array(co,dtype=float)
        idx=len(self.build.doc["nodes"])
        self.joints[name]=idx
        translation=self.coords[name]-(self.coords[parent] if parent else np.zeros(3))
        self.build.doc["nodes"].append({"name":name,"translation":translation.tolist(),"children":[]})
        self.build.doc["nodes"][self.joints[parent] if parent else 0]["children"].append(idx)

    def mesh(self,material):
        return self.surfaces.setdefault(material,{"v":[],"n":[],"uv":[],"j":[],"w":[],"i":[]})

    def patch(self,rows,material,bind):
        s=self.mesh(material)
        pts=np.array(rows)
        h,w=pts.shape[:2]
        base=len(s["v"])
        for r,row in enumerate(pts):
            for c,p in enumerate(row):
                side=pts[r,1 if c==w-1 else c+1]-pts[r,w-2 if c==0 else c-1]
                along=pts[min(r+1,h-1),c]-pts[max(r-1,0),c]
                n=unit(np.cross(side,along))
                radial=p-np.mean(row[:-1],axis=0)
                if n@radial<0: n=-n
                weights=bind(p,r/(h-1),c/(w-1)) if callable(bind) else {bind:1}
                names=list(weights)
                s["v"].append(p);s["n"].append(n)
                s["uv"].append((c/(w-1),r/(h-1)))
                s["j"].append(([self.joints[k]-1 for k in names]+[0]*4)[:4])
                s["w"].append(([weights[k] for k in names]+[0]*4)[:4])
        for r in range(h-1):
            for c in range(w-1):
                a=base+r*w+c
                for tri in [(a,a+1,a+w),(a+1,a+w+1,a+w)]:
                    i,j,k=tri
                    n=np.cross(np.array(s["v"][j])-s["v"][i],np.array(s["v"][k])-s["v"][i])
                    s["i"].extend(tri if n@np.array(s["n"][i])>=0 else reversed(tri))

    def strand(self,points,radii,mat,bind,steps=12):
        path=np.array(points)
        prev=np.array([1.,0,0])
        rows=[]
        for i,(p,rad) in enumerate(zip(path,radii)):
            d=unit(path[min(i+1,len(path)-1)]-path[max(i-1,0)])
            if abs(d@prev)>.94: prev=np.array([0.,0.,1.])
            prev=unit(prev-d*(d@prev))
            b=unit(np.cross(d,prev))
            rx,ry=rad if isinstance(rad,(list,tuple)) else (rad,rad)
            rows.append([p+rx*prev*cos(a)+ry*b*sin(a) for a in np.linspace(0,TAU,steps+1)])
        self.patch(rows,mat,bind)

    def volume(self,points,mat,bind,steps=44,center_x=0.):
        if mat in ("Coat","Face"):
            control=np.asarray(points,dtype=float)
            z=control[:,0]
            rates=np.gradient(control[:,1:],z,axis=0)
            smooth=[]
            for i,span in enumerate(np.diff(z)):
                a,b=control[i,1:],control[i+1,1:]
                for t in (0.,.25,.50,.75):
                    offset=(2*t**3-3*t**2+1)*a+(t**3-2*t**2+t)*span*rates[i]
                    offset+=(-2*t**3+3*t**2)*b+(t**3-t**2)*span*rates[i+1]
                    smooth.append([z[i]+t*span,*np.maximum(offset,.0001)])
            points=[*smooth,control[-1]]
        # Cross sections in x/y along the animal's spine. The final anatomical
        # outline comes from independent dorsal and ventral profiles.
        rows=[]
        for z,y,width,above,below in points:
            rows.append([[center_x+width*sin(a),y+(above if cos(a)>0 else below)*cos(a),z] for a in np.linspace(0,TAU,steps+1)])
        self.patch(rows,mat,bind)

    def ellipse(self,center,radii,mat,bind):
        x,y,z=center
        rx,ry,rz=radii
        self.volume([(z+rz*sin(t),y,max(.0001,rx*cos(t)),max(.0001,ry*cos(t)),max(.0001,ry*cos(t))) for t in np.linspace(-pi*.499,pi*.499,15)],mat,bind,24,x)

    def horn(self,centres,radius,sides):
        nodes=np.array(centres)
        tangent=np.gradient(nodes,axis=0)
        path=[];width=[]
        for i in range(len(nodes)-1):
            for t in (0.,.25,.5,.75):
                p=nodes[i]*(2*t**3-3*t*t+1)+nodes[i+1]*(-2*t**3+3*t*t)
                p+=tangent[i]*(t**3-2*t*t+t)+tangent[i+1]*(t**3-t*t)
                path.append(p);width.append(radius[i]*(1.-t)+radius[i+1]*t)
        self.strand([*path,nodes[-1]],[*width,radius[-1]],"Antler","Poll",sides)

    def model(self):
        def chest(p,*_):
            t=max(0,min(1,(p[2]-.10)/.26))
            return {"Spine":1-t,"Withers":t}
        self.volume([(-.585,.914,.022,.036,.055),(-.555,.931,.113,.109,.133),(-.47,.932,.17,.164,.174),
                     (-.34,.928,.196,.192,.208),(-.19,.925,.18,.175,.17),(-.045,.919,.168,.18,.160),
                     (.085,.921,.185,.185,.211),(.19,.924,.199,.214,.253),(.295,.935,.167,.212,.256)],"Coat",chest)
        # Continue the exact shoulder ring into the brisket and throat. The first
        # rings share the torso's skin weights even with the head fully lowered.
        rings=[(.935,.295,.167,.212,.256,0.),(.954,.343,.157,.203,.223,.28),(1.000,.370,.148,.195,.186,.64),
               (1.074,.386,.138,.167,.158,.91),(1.164,.409,.119,.139,.131,1.08),(1.269,.447,.100,.120,.106,1.08),
               (1.375,.494,.087,.104,.088,1.10),(1.483,.551,.074,.085,.080,1.05),(1.51,.570,.062,.073,.071,1.05)]
        rows=[]
        for y,z,width,top,bottom,angle in rings:
            row=[]
            for a in np.linspace(0,TAU,45):
                r=(top if cos(a)>0 else bottom)*cos(a)
                row.append([width*sin(a),y+r*cos(angle),z-r*sin(angle)])
            rows.append(row)
        def throat(p,t,u):
            follow=np.clip((t-.18)/.59,0,1);follow=follow*follow*(3-2*follow)
            base=(1.-follow)*max(0.,1.-t*5)*.25
            return {"Spine":base,"Withers":1.-follow-base,"Neck":follow}
        self.patch(rows,"NeckFur",throat)
        self.volume([(.495,1.51,.035,.045,.052),(.52,1.522,.084,.083,.09),(.566,1.531,.103,.091,.108),
                     (.617,1.523,.102,.089,.105),(.667,1.498,.083,.075,.084),(.73,1.469,.062,.059,.065),
                     (.79,1.443,.045,.043,.044),(.819,1.442,.039,.031,.03)],"Face",
                    lambda p,t,u:{"Jaw":.53*max(0,-cos(TAU*u))*min(1.,t*2),"Poll":1.-.53*max(0,-cos(TAU*u))*min(1.,t*2)})
        self.ellipse((0,1.447,.812),(.040,.027,.024),"Nose","Poll")
        self.strand([(0,.989,-.52),(0,.951,-.587),(0,.875,-.615),(0,.82,-.625)],[.034,.042,.03,.005],"Belly","Tail")
        for side,sign in [("L",1),("R",-1)]:
            self.ellipse((sign*.097,1.540,.635),(.009,.014,.024),"Eyes","Poll")
            row=[]
            for depth in np.linspace(0,1,6):
                ridge=[]
                for z in np.linspace(-1,1,19):
                    shape=sqrt(max(0.,1.-z*z))
                    ridge.append([sign*(.097+.0122*shape*(.48+.52*depth)),1.540+.0196*shape*(1.-.48*depth),.635+.026*z])
                row.append(ridge)
            self.patch(row,"Tearline",lambda p,t,u:{"Poll":1-t,"Lid"+side:t})
            root=self.coords["Ear"+side]
            self.strand([root,root+[sign*.078,.048,-.022],root+[sign*.153,.083,-.045],root+[sign*.204,.110,-.055]],
                        [(.020,.029),(.042,.034),(.034,.022),(.001,.002)],"EarInner","Ear"+side,20)
            self.strand([root+[sign*.032,.026,.015],root+[sign*.10,.068,.003],root+[sign*.17,.096,-.030]],
                        [.009,.018,.001],"EarInner","Ear"+side,14)
            # Chital's compact three-tined antlers have beaded burrs, a forward brow tine
            # and swept-back main beams. Tips become thin enough to catch the rim light.
            beam=np.array([[.062,1.598,.579],[.081,1.675,.578],[.113,1.775,.53],[.158,1.896,.45],[.192,1.99,.405],[.20,2.03,.397]])
            beam[:,0]*=sign
            self.horn(beam,[.027,.024,.019,.014,.008,.001],14)
            self.ellipse(beam[0],(.034,.016,.031),"Antler","Poll")
            for points,radii in [([[.082,1.673,.575],[.099,1.741,.65],[.115,1.825,.674]],[.019,.010,.001]),
                                 ([[.145,1.86,.467],[.188,1.913,.52],[.222,1.97,.545]],[.015,.009,.001])]:
                points=np.array(points);points[:,0]*=sign
                self.horn(points,radii,12)
        for stem,(positions,labels) in self.legs.items():
            fore=stem.startswith("Fore")
            # The entire limb is one skinned sleeve. A softened knee and fetlock
            # carry weight through a single silhouette across the gait cycle.
            joints=np.array(positions)
            radii=[.092,.041,.018,.021] if fore else [.116,.062,.034,.018,.021]
            rows=[];rr=[]
            for i in range(len(labels)-1):
                for t in np.linspace(0.,1.,10,endpoint=False):
                    a,b=joints[i],joints[i+1]
                    guide=mix(a,b,t)
                    guide[2]+=(.012 if fore else .019)*sin(pi*t)
                    r=radii[i]*(1-t)+radii[i+1]*t
                    if i==0:
                        # The muscle tapers inside the body at its origin. A full-width
                        # open ring here would slice straight across the photographed flank.
                        inward=(1.-t)**2
                        guide[0]-=np.sign(guide[0])*(.054 if fore else .066)*inward
                        guide[1]+=.077*inward
                        gain=np.clip(t/.67,0.,1.)
                        r=(r+.023*sin(pi*t))*(.24+.76*gain*gain*(3.-2.*gain))
                    rows.append(guide);rr.append((r*.70,r))
            rows.append(joints[-1]);rr.append((.016,.023))
            def limb(p,t,u):
                link=t*(len(labels)-1)
                i=min(len(labels)-2,int(link));phase=link-i
                # The rotating bone acts between this joint and the next one.
                # Blend the final quarter of the sleeve into the following joint.
                blend=max(0,min(1,(phase-.67)/.33))*.62
                if phase<.28 and i>0:
                    f=.38*(1-phase/.28)
                    return {labels[i-1]:f,labels[i]:1-f}
                return {labels[i]:1-blend,labels[i+1]:blend}
            self.strand(rows,rr,"Limbs",limb,18)
            foot=np.array(positions[-1])
            for split in [-1,1]: self.ellipse(foot+[split*.016,-.014,.018],(.021,.024,.045),"Hoof",labels[-1])

    def motion(self,label,period,loop,frame):
        b=self.build
        times=np.linspace(0,period,round(period*30)+1)
        poses=[frame(t/period) for t in times]
        samplers=[];channels=[]
        time_id=b.array(times,"SCALAR")
        for bone,prop in sorted(set().union(*(p.keys() for p in poses))):
            values=np.array([p[(bone,prop)] for p in poses])
            output=b.array(values,"VEC4" if prop=="rotation" else "VEC3")
            channels.append({"sampler":len(samplers),"target":{"node":self.joints[bone],"path":prop}})
            samplers.append({"input":time_id,"output":output,"interpolation":"LINEAR"})
        b.doc["animations"].append({"name":label,"samplers":samplers,"channels":channels})

    def gait(self,p,bound):
        phases=({"ForeL":.39,"ForeR":.27,"HindL":.88,"HindR":.74} if bound else
                {"ForeL":.04,"ForeR":.54,"HindL":.26,"HindR":.76})
        duty=.37 if bound else .64
        stride=2.75 if bound else .98
        body_y=(.09*(-cos(TAU*(p-.07)))+.08 if bound else .014*sin(2*TAU*p))
        pose={("Spine","translation"):self.coords["Spine"]+[0,body_y,0],
              ("Neck","rotation"):quat((1,0,0),(.08 if bound else .025)*sin(TAU*p)),
              ("Poll","rotation"):quat((1,0,0),(.105 if bound else .035)*-sin(TAU*p)),
              ("Tail","rotation"):quat((1,0,0),-.39+.22*sin(TAU*p))}
        for stem,(pts,labels) in self.legs.items():
            pts=np.array(pts);rest=pts[:,1:]
            phase=(p+phases[stem])%1
            if phase<duty:
                forward=stride*(duty*.5-phase);lift=0.
            else:
                swing=(phase-duty)/(1-duty)
                forward=stride*duty*(-.5+.5*(1-cos(pi*swing)))
                lift=(.30 if bound else .11)*sin(pi*swing)**1.45
            hock=.48*sin(pi*(phase-duty)/(1-duty)) if phase>=duty else 0.
            self.plant(pose,stem,rest,labels,body_y,forward,lift,hock)
        return pose

    def plant(self,pose,stem,rest,labels,body_y,forward,lift,hock):
        # Planar linkage, with an animated hock on the hind legs. During stance
        # the desired hoof moves backward at ground speed while the trunk bobs.
        offset=np.array([lift-body_y,forward])
        tip=rest[-1]+offset
        fetlock=tip-rest[-1]+rest[-2]
        end_index=len(rest)-2
        if stem.startswith("Hind"):
            lower=rest[-3]-rest[-2]
            angle=hock
            cs,sn=cos(angle),sin(angle)
            heel=fetlock+np.array([cs*lower[0]-sn*lower[1],sn*lower[0]+cs*lower[1]])
            target=heel
        else: target=fetlock
        delta=target-rest[0]
        a=np.linalg.norm(rest[1]-rest[0]);b=np.linalg.norm(rest[2]-rest[1])
        dist=np.clip(np.linalg.norm(delta),abs(a-b)+.001,a+b-.0003)
        d=unit(delta);ortho=np.array([-d[1],d[0]])
        proj=(a*a-b*b+dist*dist)/(2*dist)
        side=np.sign((rest[1]-rest[0])@np.array([-(rest[2]-rest[0])[1],(rest[2]-rest[0])[0]]))
        knee=rest[0]+d*proj+side*ortho*sqrt(max(0,a*a-proj*proj))
        desired=[rest[0],knee,target]
        if stem.startswith("Hind"): desired.append(fetlock)
        desired.append(tip)
        prev=0.
        for i in range(len(rest)-1):
            u=rest[i+1]-rest[i];v=desired[i+1]-desired[i]
            angle=atan2(u[0]*v[1]-u[1]*v[0],u@v)
            pose[(labels[i],"rotation")]=quat((1,0,0),angle-prev)
            prev=angle
        pose[(labels[-1],"rotation")]=quat((1,0,0),-prev)

    def startle(self,p):
        def ramp(a,b):
            w=float(np.clip((p-a)/(b-a),0,1))
            return w*w*(3.-2.*w)
        compress=ramp(.14,.76)*(1.-ramp(.78,1.))
        reach=ramp(.0,.27)*(1.-.67*ramp(.36,.90))
        y=-.103*compress
        z=-.052*compress
        pose={("Spine","translation"):self.coords["Spine"]+[0,y,z],
              ("Neck","rotation"):quat((0,1,0),-.57*reach),
              ("Poll","rotation"):quat((1,0,0),-.19*reach+.16*compress),
              ("EarL","rotation"):quat((0,1,0),.58*ramp(.0,.22)-.37*ramp(.50,.77)),
              ("EarR","rotation"):quat((0,1,0),-.53*ramp(.09,.32)+.29*ramp(.49,.81)),
              ("Tail","rotation"):quat((1,0,0),-.74*ramp(.10,.53)+.30*ramp(.74,1.))}
        for stem,(points,labels) in self.legs.items():
            self.plant(pose,stem,np.asarray(points)[:,1:],labels,y,-z,0.,.18*compress)
        return pose

    def fold(self,p):
        t=np.clip(p,0,1);phase=t*t*(3-2*t)
        pose={("Spine","translation"):self.coords["Spine"]+[0,-.68*phase,-.025*phase],
              ("Spine","rotation"):quat((0,0,1),-.40*phase),
              ("Withers","rotation"):quat((1,0,0),.15*phase),
              ("Neck","rotation"):quat((1,0,0),.60*phase),
              ("Poll","rotation"):quat((0,1,0),-.52*phase),
              ("Tail","rotation"):quat((1,0,0),.30*phase)}
        for stem,(pts,labels) in self.legs.items():
            fore=stem.startswith("Fore");delay=.04 if stem.endswith("R") else 0.
            a=np.clip((t-delay)/(.90-delay),0,1);a=a*a*(3-2*a)
            angles=[-.90,2.03,-1.25,.12] if fore else [.89,-1.65,2.02,-1.17,-.1]
            for i,name in enumerate(labels):pose[(name,"rotation")]=quat((1,0,0),angles[i]*a)
        return pose

    def idle(self,p):
        return {("Neck","rotation"):quat((0,1,0),.20*sin(TAU*p)+.045*sin(2*TAU*p)),
                ("Poll","rotation"):quat((1,0,0),-.08+.06*cos(TAU*p)),
                ("EarL","rotation"):quat((0,1,0),.38*exp(-((p-.31)/.047)**2)),
                ("EarR","rotation"):quat((0,1,0),-.31*exp(-((p-.64)/.065)**2)),
                ("Withers","rotation"):quat((1,0,0),.014*sin(TAU*p)),
                ("Tail","rotation"):quat((0,0,1),.29*sin(TAU*p))}

    def save(self):
        b=self.build
        colors={"Coat":(1,1,1),"NeckFur":(.50,.238,.055),"Belly":(.94,.775,.48),
                "Nose":(.055,.033,.023),"Eyes":(.023,.011,.005),"Antler":(.47,.31,.14),
                "EarInner":(.46,.279,.145),"Hoof":(.091,.059,.031),"Face":(.89,.77,.59),
                "Limbs":(.85,.72,.55),"Tearline":(.46,.30,.18),"Ankles":(.30,.165,.064)}
        from register_chital_pelt import colour_map
        colour_map(self.surfaces)
        from register_chital_flank import flank
        flank(self.surfaces)
        b.doc["images"]=[{"uri":"chital-"+k+".webp"} for k in ["antler","portrait","summer"]]
        b.doc["textures"]=[{"source":i} for i in range(len(b.doc["images"]))]
        primitives=[]
        for key,s in self.surfaces.items():
            m={"baseColorFactor":[*colors[key],1],"roughnessFactor":.24 if key=="Eyes" else .84,"metallicFactor":.0}
            tex={"Coat":2,"NeckFur":2,"Face":1,"Eyes":1,"Tearline":1,"Nose":1,"EarInner":1,"Limbs":2,"Antler":0}.get(key)
            if tex is not None:
                m["baseColorTexture"]={"index":tex}
                if key in ["NeckFur","Antler"]:m["baseColorFactor"]=[.86,.77,.62,1.]
                if tex in [1,2]:m["baseColorFactor"]=[.95,.925,.855,1.]
            i=len(b.doc["materials"]);b.doc["materials"].append({"name":key,"pbrMetallicRoughness":m,"doubleSided":True})
            attrs={a:b.array(s[k],typ,5123 if k=="j" else 5126) for a,k,typ in
                   [("POSITION","v","VEC3"),("NORMAL","n","VEC3"),("TEXCOORD_0","uv","VEC2"),("JOINTS_0","j","VEC4"),("WEIGHTS_0","w","VEC4")]}
            primitives.append({"attributes":attrs,"indices":b.array(s["i"],"SCALAR",5123),"material":i})
        b.doc["meshes"].append({"name":"GoldenChital","primitives":primitives})
        ib=[]
        for name,co in self.coords.items():
            mat=np.eye(4);mat[:3,3]=-co;ib.append(mat.T.flatten())
        b.doc["skins"].append({"inverseBindMatrices":b.array(ib,"MAT4"),"joints":list(self.joints.values()),"skeleton":self.joints["Spine"]})
        b.doc["nodes"][0]["children"].append(len(b.doc["nodes"]))
        b.doc["nodes"].append({"name":"GoldenChital","mesh":0,"skin":0})
        self.motion("Watch_loop",3.8,True,self.idle)
        self.motion("Tread_loop",.94,True,lambda p:self.gait(p,False))
        self.motion("Bound_loop",.64,True,lambda p:self.gait(p,True))
        self.motion("Startle",.48,False,self.startle)
        self.motion("Fold",.94,False,self.fold)
        from animate_chital_turn import frame
        self.motion("WheelLeft",.72,False,lambda p:frame(self,p,1.))
        self.motion("WheelRight",.72,False,lambda p:frame(self,p,-1.))
        self.motion("BrowseAndListen",5.95,False,self.browse)
        b.write(DEST/"maricha.glb")

    def browse(self,p):
        from animate_chital_turn import product,smooth
        t=p*5.95
        reach=1.-smooth(1.61,2.78,t)
        listen=smooth(1.25,2.35,t)
        chew=.5-.5*cos(2*pi*t*1.8)
        body_y=-.034*reach-.019*sin(pi*smooth(2.82,4.08,t))
        pose={("Spine","translation"):self.coords["Spine"]+[0,body_y,0],
              ("Neck","rotation"):product(quat((0,1,0),-.17*reach+.24*listen),quat((1,0,0),1.18*reach+.027*sin(t*1.11))),
              ("Poll","rotation"):product(quat((0,1,0),-.055*reach+.36*listen),quat((1,0,0),.39*reach-.12*listen+.018*chew)),
              ("Jaw","rotation"):quat((1,0,0),.063*chew*(1.-.66*listen)),
              ("Tail","rotation"):quat((0,0,1),.36*sin(t*2.12)*(.42+.58*listen))}
        for side,sign in [("L",1.),("R",-1.)]:
            alert=smooth(1.25 if side=="L" else 1.43,1.66 if side=="L" else 1.91,t)
            pose[("Ear"+side,"rotation")]=product(quat((0,1,0),sign*(-.21+.52*alert)),quat((0,0,1),sign*(.15*reach-.09*listen)))
        for stem,(pts,names) in self.legs.items():
            before,after=(2.78,3.46) if stem=="ForeR" else ((3.35,4.02) if stem=="HindR" else (5.2,5.9))
            step=smooth(before,after,t) if stem.endswith("R") else 0.
            self.plant(pose,stem,np.array(pts)[:,1:],names,body_y,.165*step,.116*sin(pi*step),.13*sin(pi*step))
        return pose

def antler():
    h,w=512,384
    v,u=np.mgrid[:h,:w];u=u/w;v=v/h
    ridges=.5+.5*np.cos(TAU*u*13+.74*np.sin(v*19)+.61*np.sin(TAU*u*4+v*13))
    shafts=.5+.5*np.sin(TAU*(u*47+.17*np.sin(11*v)))
    polish=np.clip((v-.54)/.45,0.,1.)
    burr=np.exp(-((v-.025)/.034)**2)
    light=.19+.24*ridges+.115*shafts+.43*polish+.13*burr
    grain=np.random.default_rng(152).normal(0.,3.4,(h,w,1))
    pigment=np.array([78,58,38])+light[:,:,None]*np.array([146,128,100])+grain
    Image.fromarray(np.uint8(np.clip(pigment,0,255))).save(DEST/"chital-antler.webp",quality=94)

if __name__=="__main__":
    DEST.mkdir(parents=True,exist_ok=True)
    antler()
    Stag().save()
