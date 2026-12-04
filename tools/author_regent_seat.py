"""Build Bharata's forest seat, with a woven cloth and two raised sandal rails."""
from math import pi,cos,sin
from collections import defaultdict
import numpy as np
from PIL import Image
from compile_performance_assets import Builder,ROOT
from forge_trial_costumes import Part
OUT=ROOT/"ramayana/actors"

def maps():
    g=np.random.default_rng(38);w,h=512,256
    fields=[]
    for nx,ny,gain in [(5,7,1),(28,32,.42),(45,63,.27)]:
        noise=Image.fromarray(np.uint8(255*g.random((ny,nx)))).resize((w,h),Image.Resampling.BICUBIC)
        fields.append((np.array(noise)/255-.5)*gain)
    grain=sum(fields);yy,xx=np.mgrid[:h,:w]
    bend=yy*.49+grain*7.8+.41*np.sin(xx*.027)
    knots=np.hypot((xx-330)*.014,(yy-84)*.084)
    ring=(.5+.5*np.sin(2.05*bend+.8*np.sin(knots*5.4)))**7
    pigment=np.array([149,86,45])[None,None,:]+35*grain[:,:,None]-ring[:,:,None]*np.array([23,19,12])
    Image.fromarray(np.uint8(np.clip(pigment,0,255))).save(OUT/"regent-timber.webp",quality=92,method=6)

def contour(w,d,y,r):
    ring=[]
    for x,z,a in [(w-r,d-r,0),(-w+r,d-r,pi*.5),(-w+r,-d+r,pi),(w-r,-d+r,pi*1.5)]:
        for v in np.linspace(a,a+pi*.5,7):ring.append([x+r*cos(v),y,z+r*sin(v)])
    return ring+[ring[0]]
def block(p,w,d,lo,hi,r):
    rims=[contour(w-.003,d-.003,lo,r),contour(w,d,lo+.005,r),contour(w,d,hi-.005,r),contour(w-.003,d-.003,hi,r)]
    p.grid(rims,0,closed=True)
    p.grid([rims[-1],[(x*.002,y+.0001,z*.002) for x,y,z in rims[-1]]],0,closed=True,outward=(0,1,0))

def build():
    maps();parts=[Part(),Part(),Part()]
    wood,cloth,brass=parts
    for sx in [-1,1]:
        for sz in [-1,1]:
            x=sx*.337;z=sz*.165
            levels=[(.008,.032),(.017,.048),(.057,.047),(.079,.032),(.162,.027),(.228,.038),(.253,.041),
                    (.275,.036),(.31,.030),(.41,.043),(.454,.049),(.482,.041),(.553,.038),(.59,.049),(.681,.049)]
            wood.grid([[[x+r*cos(a),y,z+r*sin(a)] for a in np.linspace(0,2*pi,19)] for y,r in levels],0,closed=True)
            brass.grid([[[x+r*cos(a),y,z+r*sin(a)] for a in np.linspace(0,2*pi,19)] for y,r in [(.238,.040),(.241,.042),(.249,.042),(.252,.040)]],0,closed=True)
    block(wood,.403,.225,.620,.710,.022)
    block(wood,.414,.236,.685,.715,.023)
    for side in [-1,1]:
        wood.tube([[side*.34,.23,-.165],[side*.34,.23,.165]],.017,0,sides=8)
        wood.tube([[-.337,.23,side*.165],[.337,.23,side*.165]],.018,0,sides=8)
    # Narrow crosswise battens leave room to withdraw the fingers below the sandals.
    for z in [-.083,.082]:
        rows=[]
        for y,w,d in [(.723,.110,.012),(.736,.103,.013),(.771,.095,.011),(.775,.092,.009)]:
            rows.append([[x,y,zz+z]for x,y,zz in contour(w,d,y,.006)])
        wood.grid(rows,0,closed=True)
        wood.grid([rows[-1],[(x*.003,y,z+(zz-z)*.003) for x,y,zz in rows[-1]]],0,closed=True,outward=(0,1,0))
    xs=np.linspace(-.31,.31,47);zs=[-.221,-.18,-.11,-.04,.04,.13,.19,.221,.232,.239,.242,.238]
    ys=[.718,.719,.722,.721,.722,.720,.722,.726,.717,.68,.627,.586]
    cloth.grid([[[x,y+.002*np.cos(x*43+z),z+.006*np.cos(x*49)*max(0,(.72-y)/.14)] for x in xs] for y,z in zip(ys,zs)],0,outward=(0,1,0))
    for x in np.linspace(-.29,.29,22):
        cloth.tube([[x,.590,.239],[x-.001,.573,.239],[x+.002,.562,.239]],.002,0,sides=4)
    b=Builder();b.doc.update(nodes=[{"name":"NandigramaSeat","mesh":0}],scenes=[{"nodes":[0]}],scene=0,images=[{"uri":"regent-timber.webp"},{"uri":"chapter-ivory-silk.webp"}],textures=[{"source":0},{"source":1}])
    mats=[];prims=[]
    for i,(p,label,tint,metal) in enumerate([(wood,"SalWood",[1,1,1],.035),(cloth,"IvoryHandloom",[1,.79,.53],.0),(brass,"LatheRings",[.57,.33,.095],.53)]):
        surface={"baseColorFactor":[*tint,1.],"roughnessFactor":.73 if i!=2 else .36,"metallicFactor":metal}
        if i<2:surface["baseColorTexture"]={"index":i}
        mats.append({"name":label,"doubleSided":True,"pbrMetallicRoughness":surface})
        prims.append({"material":i,"attributes":{"POSITION":b.array(p.verts),"NORMAL":b.array(p.normals),"TEXCOORD_0":b.array(p.uv,"VEC2")},"indices":b.array(p.indices,"SCALAR",5123)})
    b.doc["materials"]=mats;b.doc["meshes"]=[{"name":"LowSalWoodSeat","primitives":prims}];b.write(OUT/"nandigrama-seat.glb")
if __name__=="__main__":build()
