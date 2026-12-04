"""Turn and paint Sita's earthen pitcher. The body, lip and hollow neck share one surface."""
from math import cos, pi, sin
import numpy as np
from compile_performance_assets import Builder, ROOT

OUT = ROOT / "ramayana/actors"
# Height and radius in metres. The profile turns inward over the rolled rim.
PROFILE = [(0,.003),(.002,.056),(.009,.069),(.018,.075),(.032,.091),(.052,.110),
           (.077,.126),(.105,.139),(.137,.143),(.164,.140),(.190,.131),(.213,.116),
           (.233,.099),(.244,.087),(.253,.079),(.268,.077),(.277,.079),(.282,.083),
           (.286,.085),(.291,.084),(.295,.080),(.297,.074),(.295,.069),(.291,.067),
           (.278,.068),(.256,.069),(.245,.078),(.231,.088),(.215,.103),(.204,.003)]
SEGMENTS = 72

def slip():
    from PIL import Image
    width,height=512,512
    v,u=np.mgrid[:height,:width]
    rng=np.random.default_rng(204)
    grain=rng.normal(0,1.6,(height,width))
    variation=np.asarray(Image.fromarray(rng.integers(0,255,(29,39),dtype=np.uint8)).resize((width,height),Image.Resampling.BICUBIC),dtype=float)/255-.5
    y=(v+.5)/height
    a=2*pi*(u+.5)/width
    tone=grain+9*variation+1.8*np.cos(154*y+.9*np.sin(a*2))+1.1*np.cos(319*y)
    colour=np.array([173.,92.,54.])+tone[:,:,None]*np.array([1.1,.89,.72])
    def stripe(h,half):
        return np.clip((half-np.abs(y-h))/.003,0,1)
    ochre=np.array([218.,169.,103.])
    oxide=np.array([99.,49.,37.])
    for h,half in ((.054,.012),(.097,.005),(.286,.005),(.403,.005),(.427,.009),(.771,.008)):
        amount=stripe(h,half)[:,:,None]
        colour=colour*(1-amount)+(oxide+2.2*variation[:,:,None])*amount
    for h,half in ((.069,.0038),(.300,.004),(.388,.004),(.444,.004)):
        amount=stripe(h,half)[:,:,None]
        colour=colour*(1-amount)+ochre*amount
    # Hand-painted pointed leaves echo the grip around the shoulder of the jar.
    phase=np.mod(a*14/(2*pi),1.)
    leaf=np.clip((.041*np.sin(pi*phase)**1.1-np.abs(y-.342))/.004,0,1)
    veins=np.clip((.0026-np.abs(y-.342+.012*np.sin(phase*2*pi)))/.0015,0,1)
    amount=(leaf*(1-.82*veins))[:,:,None]
    colour=colour*(1-amount)+(ochre+grain[:,:,None])*amount
    Image.fromarray(np.uint8(np.clip(colour,0,255))).save(OUT/"potters-slip.webp",quality=93,method=6)

def turned(builder):
    vertices=[];normals=[];uv=[];indices=[]
    for row,(y,r) in enumerate(PROFILE):
        low=PROFILE[max(0,row-1)];high=PROFILE[min(len(PROFILE)-1,row+1)]
        dr=high[1]-low[1];dy=high[0]-low[0]
        for col in range(SEGMENTS+1):
            a=2*pi*col/SEGMENTS
            radius=r*(1+.007*sin(3*a+7*y)+.0035*cos(5*a-13*y))
            vertices.append([radius*cos(a),y,radius*sin(a)])
            n=np.array([dy*cos(a),-dr,dy*sin(a)])
            normals.append(n/max(.00001,np.linalg.norm(n)))
            uv.append([col/SEGMENTS,1-y/.297])
            if row and col:
                d=len(vertices)-1;c=d-1;b=d-SEGMENTS-1;a0=b-1
                indices.extend([a0,c,b,b,c,d])
    return {"material":0,"attributes":{"POSITION":builder.array(vertices),"NORMAL":builder.array(normals),
            "TEXCOORD_0":builder.array(uv,"VEC2")},"indices":builder.array(indices,"SCALAR",5123)}

def build():
    slip()
    b=Builder()
    bowl=turned(b)
    ring=[[0.,0.,0.]]+[[.066*cos(2*pi*i/SEGMENTS),0.,.066*sin(2*pi*i/SEGMENTS)] for i in range(SEGMENTS)]
    triangles=[j for i in range(SEGMENTS) for j in (0,1+(i+1)%SEGMENTS,1+i)]
    water={"material":1,"attributes":{"POSITION":b.array(ring),"NORMAL":b.array([[0,1,0]]*len(ring))},
           "indices":b.array(triangles,"SCALAR",5123)}
    b.doc.update(nodes=[{"name":"ClayPitcher","mesh":0,"children":[1]},{"name":"SurfaceWater","mesh":1,"translation":[0,.269,0]}],
                 meshes=[{"name":"ThrownClay","primitives":[bowl]},{"name":"WaterAtTheNeck","primitives":[water]}],
                 scenes=[{"nodes":[0]}],scene=0,images=[{"uri":"potters-slip.webp"}],textures=[{"source":0}],
                 materials=[{"name":"OchreSlip","pbrMetallicRoughness":{"baseColorTexture":{"index":0},"roughnessFactor":.67,"metallicFactor":0}},
                            {"name":"DarkWater","pbrMetallicRoughness":{"baseColorFactor":[.058,.115,.104,1.],"roughnessFactor":.22,"metallicFactor":.08}}])
    b.write(OUT/"forest-pitcher.glb")

if __name__=="__main__":
    build()
