"""Bake roofs, terraces, window reveals and the two routes through Lanka into static mesh batches."""
from pathlib import Path
import json
import math
import numpy as np
from PIL import Image
from author_ramayana_sets import Set,OUT,ART,ROOT

ROOFS=[
    {"name":"The awning","x":0.,"y":0.,"z":2.6,"w":5.5,"d":7.1,"next":[1]},
    {"name":"Tamarind house","x":-1.9,"y":.52,"z":-5.7,"w":5.1,"d":5.5,"next":[2]},
    {"name":"The bell terrace","x":.6,"y":1.16,"z":-13.35,"w":5.65,"d":5.5,"next":[3,4]},
    {"name":"The dyer's ledge","x":-2.6,"y":2.64,"z":-20.8,"w":3.98,"d":5.0,"next":[5]},
    {"name":"The copper awning","x":3.9,"y":1.41,"z":-20.25,"w":3.63,"d":5.05,"next":[5]},
    {"name":"The blue court","x":.4,"y":.89,"z":-28.16,"w":5.39,"d":5.38,"next":[6]},
    {"name":"The sea wall","x":-.6,"y":1.56,"z":-35.9,"w":5.2,"d":5.05,"next":[]}]
rng=np.random.default_rng(8802)

def roofset():
    a=Set()
    a.material("Stone",(.43,.42,.45),"carved-sandstone.webp")
    a.material("Eaves",(.51,.48,.48),"carved-lotus.webp")
    a.material("Frieze",(.61,.54,.48),"carved-vine.webp")
    a.material("Metal",(.69,.66,.60),"carved-bronze.webp",rough=.48,metallic=.39)
    a.material("Tiles",(.65,.53,.49),"roof-tiles.webp")
    a.material("Wood",(.54,.46,.40),"island_tree_01.webp")
    a.material("Night",(.043,.048,.059))
    a.material("Jali",(.94,.86,.77),"lattice-window.webp")
    a.material("Shutter",(.83,.76,.66),"cedar-shutter.webp")
    a.material("Plaster",(.82,.79,.75),"island-plaster.webp")
    a.material("Cloth",(.87,.65,.56),"dyer-cloth.webp")
    for name,strength in [("Jali",(.25,.125,.061)),("Shutter",(.075,.041,.018))]:
        m=a.b.doc["materials"][a.materials[name]]
        m["emissiveTexture"]=m["pbrMetallicRoughness"]["baseColorTexture"]
        m["emissiveFactor"]=list(strength)
    def panel(group,material,center,width,height,bearing):
        across=np.array([math.cos(bearing),0.,-math.sin(bearing)])*width*.5
        up=np.array([0.,height*.5,0.]);c=np.array(center)
        n=[math.sin(bearing),0.,math.cos(bearing)]
        a.emit(group,material,[c-across-up,c+across-up,c+across+up,c-across+up],[n]*4,[(0,1),(1,1),(1,0),(0,0)],[0,1,2,0,2,3])

    a.material("Sari",(.65,.53,.56),"../actors/brocade.webp")
    a.material("Copper",(.89,.87,.82),"copper-awning.webp",rough=.43,metallic=.22)
    a.material("Lime",(.93,.88,.78),"lime-terrace.webp",rough=.90)
    a.material("Glaze",(.85,.93,.91),"blue-glaze.webp",rough=.45,metallic=.05)
    a.material("Madder",(.93,.87,.83),"madder-border.webp",rough=.94)
    def pavilion(x,y,z,w,d,h):
        # Timber posts leave visible space beneath a stepped hipped canopy.
        for sx in (-1,1):
            for sz in (-1,1):
                px=x+sx*w*.34;pz=z+sz*d*.34
                a.lathe("PavilionPosts","Stone",px,pz,[(y,.11),(y+.09,.14),(y+.17,.084),(y+h-.19,.068),(y+h-.10,.118),(y+h,.135)],12)
        a.box("PavilionBeams","Frieze",(x,y+h,z),(w,.19,d),(1.25,2.5))
        for tier,(fraction,lift) in enumerate([(1.,0.),(.54,.46)]):
            ww,dd=w*fraction,d*fraction
            rows=[]
            for t,dy in [(0.,-.06),(.08,.0),(.17,.04),(.84,.38),(1.,.48)]:
                outer=1.-.68*t
                corners=[[-1,-1],[-1,1],[1,1],[1,-1],[-1,-1]]
                rows.append([[x+sx*ww*.55*outer,y+h+lift+dy,z+sz*dd*.55*outer] for sx,sz in corners])
            a.grid("PavilionCanopies","Copper" if tier else "Tiles",rows)
        a.lathe("PavilionFinials","Metal",x,z,[(y+h+.90,.16),(y+h+1.01,.13),(y+h+1.10,.075),(y+h+1.18,.10),(y+h+1.34,.012)],14)

    def drip_tiles(x,y,z,w,d):
        for side in (-1,1):
            for xx in np.linspace(x-w*.5+.085,x+w*.5-.085,max(5,round(w/.214))):
                pts=[]
                for along in [-.145,-.04,.025,.046]:
                    pts.append([[xx+.089*math.cos(angle),y-.031+.040*math.sin(angle)-max(0.,along)*.28,
                                 z+side*(d*.5+along)] for angle in np.linspace(.03,math.pi-.03,8)])
                a.grid("TerracottaDrips","Tiles",pts)

    def wall(x,y,z,w,d,height,route=False,surface="Tiles"):
        # Walls close below the roofs, with deep black reveals behind the lattice.
        a.box("Masonry","Plaster",(x,y-height*.5-.12,z),(w-.22,height,d-.22),(.58,.54))
        a.box("EaveCarving","Frieze",(x,y-.32,z),(w+.02,.30,d+.02),(.95,2.6))
        a.box("Lip","Eaves",(x,y-.126,z),(w+.15,.16,d+.15),(1.2,4.3))
        for side in [-1,1]:
            for k in range(3):
                wx=x+(k-1)*w*.251;wz=z+side*d*.504
                mat="Shutter" if (abs(round(x*5+z))+k)%3==0 else "Jali"
                panel("Openings",mat,(wx,y-1.44,wz),.91,1.37,0. if side==1 else math.pi)
                if route:
                    a.box("Lintel","Eaves",(wx,y-.72,wz+side*.052),(1.12,.10,.18))
                    a.box("Sills","Wood",(wx,y-2.15,wz+side*.045),(1.04,.10,.17))
                    for edge in [-.48,.48]:
                        a.box("Jambs","Wood",(wx+edge,y-1.44,wz+side*.02),(.075,1.47,.105))
            for offset in [-.235,.235]:
                panel("Openings","Shutter",(x+side*w*.501,y-1.45,z+offset*d),1.18,1.39,side*math.pi*.5)
        xq=np.linspace(x-w*.5,x+w*.5,round(w*3)+1);zq=np.linspace(z-d*.5,z+d*.5,round(d*3)+1)
        zg,xg=np.meshgrid(zq,xq,indexing="ij")
        heightmap=y+0.*xg
        if not route:
            hip=np.minimum(1.-abs(xg-x)/(w*.5),1.-abs(zg-z)/(d*.5))
            heightmap+=(.73+.17*math.sin(x))*np.maximum(0.,hip)
        shade=np.clip(.64+.16*np.sin(xg*.57+zg*.38)+.16*np.cos(.23*zg),.41,.95)
        bowl_side=1 if (next((k for k,r in enumerate(ROOFS) if r["z"]==z),0)%2) else -1
        glow=np.exp(-((xg-(x+bowl_side*(w*.5-.4)))**2+(zg-(z+d*.18))**2)*.84) if route else 0.
        colors=np.stack([np.minimum(1,shade+.39*glow),shade*.91+.11*glow,shade*.89+.015*glow,np.ones_like(shade)],axis=2)
        a.grid("Roofing" if surface=="Tiles" else "Terraces",surface,np.stack([xg,heightmap,zg],axis=2),np.stack([xg*.56,zg*.57],axis=2),colors)
        if route and surface=="Tiles":drip_tiles(x,y,z,w,d)
    emitters=[]
    for i,r in enumerate(ROOFS):
        x,y,z,w,d=(r[k] for k in ["x","y","z","w","d"])
        surface=["Tiles","Tiles","Lime","Tiles","Copper","Glaze","Lime"][i]
        wall(x,y,z,w,d,6.+y,True,surface)
        if i==2:
            # A cast bell hangs from the seaward corner of the terrace.
            bx=x-w*.5-.19;bz=z+.63
            for xx in (bx-.45,bx+.45):
                a.box("BellFrame","Wood",(xx,y+.72,bz),(.095,1.45,.095),(1.,2.))
            a.box("BellFrame","Wood",(bx,y+1.41,bz),(1.06,.11,.14),(1.,2.))
            a.lathe("TempleBell","Metal",bx,bz,[(y+.59,.255),(y+.63,.267),(y+.68,.211),(y+.89,.152),(y+.98,.085),(y+1.07,.038),(y+1.38,.016)],24)
            a.lathe("TempleBell","Metal",bx,bz,[(y+.49,.039),(y+.56,.060),(y+.75,.018)],14)
        if i in [0,6]:
            pavilion(x+(1 if i==0 else -1)*(w*.5+1.3),y-.13,z-.55,1.96,2.24,1.30)
        if i==4:
            for off in np.arange(-w*.5+.22,w*.5,.49):
                a.box("CopperSeams","Copper",(x+off,y+.008,z),(.018,.025,d-.07),(.78,.78))
        for side in [-1,1]:
            for end in [-1,1]:
                xx=x+side*(w*.5-.21);zz=z+end*(d*.5-.20)
                a.lathe("Finials","Metal",xx,zz,[(y,.11),(y+.065,.12),(y+.13,.061),(y+.26,.073),(y+.40,.013)],14)
        side=1 if i%2 else -1
        xx=x+side*(w*.5-.4);zz=z+.18*d
        a.lathe("ClayBowl","Metal",xx,zz,[(y,.17),(y+.085,.19),(y+.19,.14),(y+.37,.27),(y+.40,.25)],18)
        emitters.append([xx,y+.29,zz,1.08])
        emitters.append([x-side*(w*.5-.28),y-.16,z-.32*d,1.36 if i%2 else 1.62])
        # Storefront awnings and shuttered balconies sit outside the traversal strip.
        for k in [-1,1]:
            xx=x+k*(w*.5+.38)
            a.box("Balconies","Wood",(xx,y-1.10,z),(.90,.12,d*.51))
            for off in [-.20,.20]:
                a.box("Supports","Wood",(xx+k*.32,y-.76,z+off*d),(.065,.71,.065))
            a.box("Banisters","Eaves",(xx+k*.32,y-.39,z),(.072,.068,d*.49))
        if i in [1,3,5]:
            for kk in range(4 if i==3 else 2):
                xx=x+side*(w*.5+.07);zz=z+(kk-1)*.50
                pts=[[[xx+side*(.13*math.sin(t*math.pi)+.033*math.sin(u*10+t)),
                       y+.51-.96*t-.038*math.sin(math.pi*u),zz+.49*(u-.5)]
                      for u in np.linspace(0,1,9)] for t in np.linspace(0,1,8)]
                a.grid("DryingSilks","Madder" if kk%2 else "Cloth",pts)
            a.box("DryingRail","Wood",(x+side*(w*.5+.08),y+.54,z+.12),(.051,.05,2.1))
        if i in [1,4,5]:
            for k in range(3):
                xx=x+side*(w*.5-.38);zz=z+(k-1)*.36
                a.lathe("WaterPots","Stone",xx,zz,[(y,.095),(y+.035,.14),(y+.18,.19),(y+.31,.13),(y+.35,.09),(y+.38,.108)],15)
    # The adjacent neighbourhood is low-detail geometry sharing one sky and one light.
    for side in [-1,1]:
        for i in range(23):
            z=10.-i*2.78+rng.uniform(-1.,1.)
            x=side*rng.uniform(7.9,19.5)
            y=rng.uniform(-3.2,1.5);w=float(rng.uniform(3.,6.8));d=float(rng.uniform(3.,5.7))
            wall(x,y,z,w,d,6.2+y)
            if i%4==0:
                pavilion(x+.13,y+.48,z-.17,w*.61,d*.66,.83+.22*(i%3))
            if i%3==0:emitters.append([x,y+.11,z,float(rng.uniform(1.85,2.72))])
    a.save("lanka.glb")
    (OUT/"rooftops.json").write_text(json.dumps({"roofs":ROOFS,"fires":emitters},separators=(",",":")))

if __name__=="__main__":
    from fetch_ramayana_grove import download,metadata,CACHE
    asset="clay_roof_tiles_02"
    manifest=metadata(asset)
    records=[]
    for key,dest in [("Diffuse","roof-tiles"),("nor_gl","roof-tiles-normal")]:
        records.append(download(asset,key+".jpg",manifest[key]["1k"]["jpg"]))
        with Image.open(CACHE/asset/(key+".jpg")) as image:
            image.save(OUT/(dest+".webp"),quality=92)
    (ROOT/"source_assets/ramayana-roof-sources.json").write_text(json.dumps({"publisher":"Poly Haven","license":"CC0 1.0","files":records},indent=2))
    roofset()
