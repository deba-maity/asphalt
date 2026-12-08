"""Transfer the painted Rama's features and build his tied, swept hair as skinned geometry."""
from copy import deepcopy
from functools import lru_cache
from pathlib import Path
import math
import numpy as np
from PIL import Image

from compile_performance_assets import Builder, DTYPES, ROOT, Source
from bake_ramayana_court_fit import compact_body
from forge_trial_costumes import Part

ART = ROOT / "ramayana/mithila/space/art"
TAU = math.tau
PIVOT = np.array([0., 1.64, -.01])


def smooth(x, a, b):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def face_shape(points):
    """Recede the scanned pompadour and model the bridge, brow, cheek and jaw in profile."""
    p = np.asarray(points, dtype=float).copy()
    x,y,z = p.T.copy()
    front = smooth(z, .023, .085)
    angle = np.arctan2(x, z+.002)
    line = .047 + .102*((1.+np.cos(angle))*.5)**1.9
    hair = smooth(y, line-.009, line+.035)
    p[:,0] *= 1.-.235*hair
    p[:,1] -= hair*(.023 + .13*np.maximum(0., y-.15))
    p[:,2] -= hair*(.023*np.cos(angle)+.012)
    nose = np.exp(-(x/.020)**2-((y-.081)/.034)**2)
    brow = np.exp(-((abs(x)-.036)/.024)**2-((y-.108)/.013)**2)
    cheek = np.exp(-((abs(x)-.056)/.022)**2-((y-.071)/.024)**2)
    chin = np.exp(-(x/.033)**2-((y+.004)/.020)**2)
    p[:,2] += front*(.009*nose+.004*brow+.003*cheek+.006*chin)
    p[:,0] += np.sign(x)*front*(.0028*cheek-.0035*chin)
    # The scanned neck has an irregular cut edge. Tuck it inside the continuous skinned neck.
    tuck=(1.-smooth(y,-.094,-.045))
    p[:,0]*=1.-.62*tuck
    p[:,2]=.018+(p[:,2]-.018)*(1.-.64*tuck)
    p[:,0]+=np.sign(x)*.0035*np.exp(-((abs(x)-.052)/.020)**2-((y-.010)/.028)**2)
    return p


def update_normals(fn, points, normals):
    eps = .00015
    jac = np.stack([(fn(points+eps*ax)-fn(points-eps*ax))/(2*eps) for ax in np.eye(3)],axis=2)
    result = np.linalg.solve(jac.transpose(0,2,1),normals[:,:,None])[:,:,0]
    return result/np.maximum(1e-8,np.linalg.norm(result,axis=1,keepdims=True))


@lru_cache(maxsize=1)
def profile_paint():
    image=Image.open(Path(__file__).with_name("reference")/"rama-profile.webp").convert("RGBA")
    return np.asarray(image.resize((365,459),Image.Resampling.LANCZOS),float)


def sample_paint(picture,x,y):
    x=np.clip(x,0,picture.shape[1]-1.01)
    y=np.clip(y,0,picture.shape[0]-1.01)
    left,top=x.astype(int),y.astype(int)
    fx,fy=(x-left)[:,None],(y-top)[:,None]
    return (1.-fy)*((1.-fx)*picture[top,left]+fx*picture[top,left+1])+fy*((1.-fx)*picture[top+1,left]+fx*picture[top+1,left+1])


def painted_face(source, primitive):
    """Bake a landmark-aligned frontal painting into the existing expression rig's UVs."""
    attr = primitive["attributes"]
    positions = source.array(attr["POSITION"])
    uv = source.array(attr["TEXCOORD_0"])
    albedo = np.array(Image.open(ROOT/"ramayana/actors/portrait-skin.webp").convert("RGB"),float)
    sprite = np.array(Image.open(ROOT/"ramayana/mithila/art/travel/walk-rama-body.webp").convert("RGB"),float)
    height,width = albedo.shape[:2]
    # Keep the source sculpt's eyelid edges and moving mouth interior through blinks and speech.
    for ids in source.array(primitive["indices"]).reshape(-1,3):
        corners = uv[ids]*[width,height]-.5
        xmin,ymin = np.maximum([0,0],np.floor(corners.min(0)).astype(int))
        xmax,ymax = np.minimum([width,height],np.ceil(corners.max(0)).astype(int)+1)
        if xmax<=xmin or ymax<=ymin: continue
        matrix = (corners[1:]-corners[0]).T
        if abs(np.linalg.det(matrix))<1e-7: continue
        yy,xx = np.mgrid[ymin:ymax,xmin:xmax]
        weights = (np.stack([xx,yy],axis=-1)-corners[0])@np.linalg.inv(matrix).T
        inside = (weights.min(-1)>=-.002)&(weights.sum(-1)<=1.002)
        if not inside.any(): continue
        x,y,z = (positions[ids[0]]+weights[inside]@(positions[ids[1:]]-positions[ids[0]])).T
        # Physical coordinates of the jaw, lip closure, nostrils, eyes, brows and hairline in neutral.
        sy = np.interp(y,[-.080,-.019,.0,.026,.052,.091,.107,.154,.194],[225,179,171,155,142,117,106,81,56])
        sx = 114.4 + x*643.
        sx,sy = sx+1290,sy+15
        ix,iy = sx.astype(int),sy.astype(int)
        fx,fy = (sx-ix)[:,None],(sy-iy)[:,None]
        paint = ((1-fy)*((1-fx)*sprite[iy,ix]+fx*sprite[iy,ix+1])
                  +fy*((1-fx)*sprite[iy+1,ix]+fx*sprite[iy+1,ix+1]))
        coverage = smooth(z,.040,.078)*(1.-smooth(abs(x),.055,.090))*smooth(y,-.055,-.014)*(1.-smooth(y,.145,.162))
        eyes = np.exp(-((abs(x)-.031)/.020)**4-((y-.091)/.0072)**4)
        mouth = np.exp(-(x/.029)**4-((y-.026)/.0045)**4)
        opacity = (.82*coverage*(1.-.97*eyes)*(1.-.94*mouth))[:,None]
        old = albedo[yy[inside],xx[inside]]
        # The neck and ears retain the photographic detail but share the painting's ochre skin.
        old = old*[1.075,.997,.896]+[2.,1.,0.]
        color=old*(1.-opacity)+paint*opacity
        # On the sides, register the artist's cheekbone and temples to the same neutral sculpt.
        py=np.interp(y,[-.090,-.044,-.019,.0,.026,.052,.091,.107,.148,.172],[409,365,337,324,296,278,227,207,150,130])
        px=201.+1040.*z
        side=sample_paint(profile_paint(),px,py)
        skin=(side[:,0]>side[:,2]*1.52)&(side[:,1]>side[:,2]*1.16)
        blend=.79*smooth(abs(x),.025,.067)*smooth(z,.010,.049)*smooth(y,-.08,-.025)*(1.-smooth(y,.142,.160))
        blend*=skin*(1.-eyes)*(1.-mouth)
        color+=blend[:,None]*(side[:,:3]-color)
        # Paint the three horizontal forehead strokes over the frontal atlas's vertical mark.
        centre=smooth(y,.104,.114)*(1.-smooth(y,.148,.156))*(1.-smooth(abs(x),.022,.036))*smooth(z,.073,.095)
        color+=centre[:,None]*(old-color)
        forehead=smooth(y,.117,.123)*(1.-smooth(y,.15,.155))*(1.-smooth(abs(x),.024,.039))*smooth(z,.073,.095)
        base=np.stack((np.full_like(x,182),np.full_like(x,117),np.full_like(x,74)),axis=1)+(color.mean(1)-137.)[:,None]*.24
        color+=forehead[:,None]*(base-color)
        stripes=np.zeros_like(x)
        for level in [.125,.134,.143]:
            stripes=np.maximum(stripes,1.-smooth(abs(y-level+.52*x*x),.0014,.0028))
        color+=((stripes*forehead*.90)[:,None])*([238.,202.,148.]-color)
        albedo[yy[inside],xx[inside]] = color*[.983,.982,.978]
    Image.fromarray(np.uint8(np.clip(albedo,0,255))).save(ART/"rama-painted-face.webp",quality=94,method=5)


def expression_delta(source, index):
    accessor=source.doc["accessors"][index]
    result=source.array(index) if "bufferView" in accessor else np.zeros((accessor["count"],3),np.float32)
    if "sparse" in accessor:
        sparse=accessor["sparse"]
        def read(field,dtype,width):
            block=sparse[field]
            view=source.doc["bufferViews"][block["bufferView"]]
            offset=view.get("byteOffset",0)+block.get("byteOffset",0)
            return np.frombuffer(source.buffers[view["buffer"]],dtype,count=sparse["count"]*width,offset=offset)
        indices=read("indices",DTYPES[sparse["indices"]["componentType"]],1)
        result[indices]=read("values","<f4",3).reshape(-1,3)
    return result


def portrait():
    source=Source(ROOT/"ramayana/actors/rama-head.glb")
    b=Builder(); b.doc=deepcopy(source.doc); b.binary=bytearray(source.buffers[0])
    pr=b.doc["meshes"][0]["primitives"][0]
    a=pr["attributes"]; p=source.array(a["POSITION"])
    neutral=face_shape(p)
    a["POSITION"]=b.array(neutral)
    a["NORMAL"]=b.array(update_normals(face_shape,p,source.array(a["NORMAL"])))
    for target in pr["targets"]:
        delta=expression_delta(source,target["POSITION"])
        target["POSITION"]=b.array(face_shape(p+delta)-neutral)
    compact_body(b)
    b.write(ART/"rama-mithila-head.glb")
    painted_face(source,source.doc["meshes"][0]["primitives"][0])


@lru_cache(maxsize=1)
def head_triangles():
    s=Source(ROOT/"ramayana/actors/rama-head.glb")
    prim=s.doc["meshes"][0]["primitives"][0]
    return face_shape(s.array(prim["attributes"]["POSITION"]))[s.array(prim["indices"]).reshape(-1,3)]


def scalp_surface(angles, heights):
    """Intersect horizontal rays with the real head so that the swept hairline meets the temples."""
    tris=head_triangles()
    a=tris[:,0]; e1=tris[:,1]-a; e2=tris[:,2]-a
    points=[]
    for angle,h in zip(angles,heights):
        origin=np.array([0.,h,-.012]); direction=np.array([math.sin(angle),0.,math.cos(angle)])
        cross=np.cross(direction,e2); det=np.einsum("ij,ij->i",e1,cross)
        inv=np.divide(1.,det,out=np.zeros_like(det),where=abs(det)>1e-9)
        eye=origin-a; u=np.einsum("ij,ij->i",eye,cross)*inv
        q=np.cross(eye,e1); v=(q@direction)*inv
        t=np.einsum("ij,ij->i",q,e2)*inv
        hits=t[(u>=-.0001)&(v>=-.0001)&(u+v<=1.0001)&(t>0.)]
        # Above the scanned crown the sculpt closes to the base of the knot.
        radius=hits.max() if len(hits) else .012
        points.append(PIVOT+origin+direction*(radius+.0026))
    return np.asarray(points)


def hair_uv(part,start,locus,index=0):
    # Reuse the colour, light and individual brush strokes from the actual profile painting.
    uv=np.asarray(part.uv[start:])
    u,v=uv.T
    theta=TAU*u
    if locus=="crown":
        side=np.arccos(np.cos(theta))/math.pi
        lower=np.array([[341,140],[309,148],[272,159],[237,182],[207,172],[171,178],[129,174]])
        crest=np.array([[271,96],[259,89],[234,84],[210,79],[179,84],[157,93],[136,109]])
        low=np.stack([np.interp(side,np.linspace(0.,1.,len(lower)),col) for col in lower.T],1)
        high=np.stack([np.interp(side,np.linspace(0.,1.,len(crest)),col) for col in crest.T],1)
        coords=low+(high-low)*v[:,None]
        coords[:,0]+=13.*np.sin(math.pi*v)
        coords[:,1]+=7.*np.sin(math.pi*v+theta)*np.sin(math.pi*v)
    elif locus=="coil":
        lat=-1.49+2.98*v
        x=155.+61.*np.cos(theta+lat*.7)*np.cos(lat)+4.*np.sin(lat)
        y=57.-40.*np.sin(lat)-.30*(x-155.)
        coords=np.column_stack((x,y))
    else:
        # A continuous longitudinal texture can turn through a curl without acquiring
        # the horizontal stripes produced by projecting across several painted clumps.
        shift=.052*math.sin(index*2.4)+.035*np.sin(v*TAU*1.3+index*.63)
        part.uv[start:]=list(np.column_stack((.66+.30*(.15+.69*u+shift),.013+.974*v)))
        return
    part.uv[start:]=list(coords/[365.,459.]*[.625,1.])


def hair_pigment():
    ref=Image.open(Path(__file__).with_name("reference")/"rama-profile.webp").convert("RGB")
    base=np.asarray(ref.resize((640,512),Image.Resampling.LANCZOS),float)
    # Read the underpainting as umber. Gold and skin along a painted edge belong to other surfaces.
    luminance=base@[.24,.62,.14]
    value=np.clip(luminance,11.,81.)
    rgb=np.stack((value*1.10+4.,value*.89+3.,value*.85+3.),axis=-1)
    page=Image.new("RGB",(1024,512))
    page.paste(Image.fromarray(np.uint8(rgb)),(0,0))
    y,x=np.mgrid[0:512,0:384]
    u=x/384.;v=y/512.
    drift=.035*np.sin(v*TAU*1.29+1.9*u)+.016*np.cos(v*TAU*.75-9.*u)
    along=u+drift
    broad=np.cos(TAU*(along*3.2+.10*np.sin(v*TAU)))
    medium=np.sin(TAU*(along*12.7+.34*np.sin(13.*along+2.6*v)))
    strands=np.sin(TAU*(along*64.+.8*np.sin(17.*along+v*7.)))
    fine=np.sin(TAU*(along*119.+.16*np.sin(47.*along+4.*v)))
    # Soft highlights run along the fibres. A broad sheen turns with the existing geometry.
    shade=34.+9.*broad+4.*medium+2.7*strands+1.5*fine+7.*np.maximum(broad,0.)**4
    panel=np.stack((shade*1.13+4.,shade*.91+3.,shade*.88+3.),axis=-1)
    page.paste(Image.fromarray(np.uint8(panel)),(640,0))
    page.save(ART/"rama-hair-pigment.webp",quality=95,method=5)


@lru_cache(maxsize=1)
def coiffure():
    hair, loose, gold = Part(), Part(), Part()
    # Keep a single opaque, mipmapped copy of the reference hair pigment on the runtime mesh.
    hair_pigment()
    angles=np.linspace(0.,TAU,65)
    front=(1.+np.cos(angles))*.5
    line=.049+.105*front**1.8+.013*np.exp(-((np.cos(angles)-.03)/.27)**2)+.0031*np.sin(angles*4.+.5)
    crown=[]
    for t in np.linspace(0.,1.,18):
        h=line+(.202-line)*math.sin(t*math.pi/2)
        row=scalp_surface(angles,h)
        # Fill the back of the crown beneath the coil, where the cropped scan narrows abruptly.
        back=1.-front
        fullness=(.067+.009*back)*np.cos(t*math.pi*.47)
        radius=np.hypot(row[:,0],row[:,2]+.022)
        ridge=np.maximum(0.,fullness-radius)+.0015+.0033*(.5+.5*np.sin(angles*14.+t*5.+.9*np.sin(angles*2.)))**1.5
        row[:,0]+=np.sin(angles)*ridge
        row[:,2]+=np.cos(angles)*ridge-.026*t*t
        crown.append(row)
    hair.grid(crown,0,closed=True)
    hair_uv(hair,0,"crown")
    bun=np.array([0.,1.855,-.067])
    rows=[]
    for lat in np.linspace(-1.55,1.55,15):
        row=[]
        for a in np.linspace(0.,TAU,49):
            r=math.cos(lat)*(1.+.045*math.sin(a*9.+lat*3.5))
            row.append(bun+[.057*r*math.sin(a),.047*math.sin(lat)+.013*r*math.cos(a),.065*r*math.cos(a)+.012*math.sin(lat)])
        rows.append(row)
    start=len(hair.uv)
    hair.grid(rows,0,closed=True)
    hair_uv(hair,start,"coil")
    for j in range(2):
        band=[bun+[.055*math.sin(a),-.020+j*.006+.011*math.cos(a),.060*math.cos(a)+.004] for a in angles]
        gold.tube(band,.0034,0,sides=6)
    for j in range(36):
        a=TAU*j/36
        gold.stud(bun+[.0552*math.sin(a),-.016+.011*math.cos(a),.0605*math.cos(a)+.004],(.0038,.0039,.0038))
    # Each clump sweeps behind the ear, folds over its neighbour and turns inward at the tip.
    # They share an upper root and taper at different heights along the back of the neck.
    for index,ang in enumerate(np.linspace(math.pi*.51,math.pi*1.49,11)):
        behind=(1.-math.cos(ang))*.5
        rows=[]
        for t in np.linspace(0.,1.,26):
            phase=2.*math.pi*t*1.73+index*.56
            wave=math.sin(math.pi*t*.97)
            a=ang+.19*math.sin(phase)*wave+.17*(math.pi-ang)*t
            r=.074+.019*wave+.013*math.sin(phase+.6)*wave
            width=(.020+.010*behind)*(.74+.26*math.sin(math.pi*t))*(1.-.94*t**4.)
            p=np.array([r*math.sin(a),1.797-(.199+.067*behind+.013*math.sin(index*2.2))*t+.015*t**9,
                        -.016+r*math.cos(a)-.061*t+.012*math.sin(phase+.5)*wave+.027*t**8])
            side=np.array([math.cos(a),.13*math.sin(phase),-math.sin(a)])
            out=np.array([math.sin(a),.16*math.cos(phase),math.cos(a)])
            rows.append([p+width*(side*math.cos(v)+.71*out*math.sin(v)) for v in np.linspace(0.,TAU,11)])
        start=len(loose.uv)
        loose.grid(rows,0,closed=True)
        hair_uv(loose,start,"nape",index)
    for sign in (-1.,1.):
        curve=[[sign*(.086+.003*math.cos(a)),1.681+.014*math.sin(a),.027+.010*math.cos(a)] for a in np.linspace(0.,TAU,25)]
        gold.tube(curve,.0031,0,sides=7)
    return hair,loose,gold
