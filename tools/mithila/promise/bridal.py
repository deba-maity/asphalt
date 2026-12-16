"""Fitted pleats and joint-bound metalwork for the Mithila wedding performance."""
from collections import defaultdict
from math import pi, sin, cos
import numpy as np
from scipy.interpolate import LinearNDInterpolator
from scipy.ndimage import gaussian_filter
from dress_rama import Part, ornament

def unit(v):
    return v/np.maximum(1.e-8,np.linalg.norm(v,axis=-1,keepdims=True))

def slim(points):
    t=np.clip(points,0.,1.)
    return t*t*(3.-2.*t)

def pleats(b,s,primitive):
    # There are two independent panels. Retain the shoulder cloth. Retopologise
    # the skirt as a closed periodic surface with matching seam weights. The
    # old simplified hem had T-junctions along the centre when taking a step.
    indices=s.array(primitive['indices']).reshape(-1,3)
    attributes=primitive["attributes"]
    original=next(p for p in s.doc["meshes"][0]["primitives"] if p["material"]==primitive["material"])
    p={k:s.array(v) for k,v in original['attributes'].items()}
    split=544
    assert not np.any((indices.min(1)<split)&(indices.max(1)>=split))
    old_pos=p['POSITION'][:split]
    assert np.max(old_pos[:,1])<1.05
    j=p['JOINTS_0'][:split].astype(np.int32)
    w=p['WEIGHTS_0'][:split]
    influence=np.zeros((split, len(b.doc['skins'][0]['joints'])))
    np.add.at(influence,(np.arange(split)[:,None],j),w)
    uv=p["TEXCOORD_0"][:split].copy()
    uv[:,0]=np.mod(uv[:,0],1.)
    # Weld the two margins before interpolating. Repeat the domain in u to
    # sample either side of the seam without adding a crease.
    points,idx=np.unique(np.round(uv,6),axis=0,return_inverse=True)
    info=np.column_stack((old_pos,p["COLOR_0"][:split],influence))
    averages=np.zeros((len(points),info.shape[1]))
    np.add.at(averages,idx.ravel(),info)
    averages/=np.bincount(idx.ravel())[:,None]
    lookup=LinearNDInterpolator(np.vstack([points+[x,0] for x in (-1,0,1)]),np.tile(averages,(3,1)))
    rows,cols=40,112
    u,v=np.meshgrid(np.arange(cols)/cols,np.linspace(0.,1.,rows))
    samples=lookup(u,v)
    assert np.isfinite(samples).all()
    def blur(t,row,col):
        return gaussian_filter(t,(row,col,0.),mode=('nearest','wrap','nearest'))
    weights=blur(samples[:,:,7:],1.65,2.19)
    weights=np.maximum(weights,0.)
    ids=np.argsort(-weights,axis=2)[:,:,:4]
    weights=np.take_along_axis(weights,ids,2)
    weights/=np.maximum(.001,weights.sum(2,keepdims=True))
    surface=blur(samples[:,:,:3],.59,1.12)
    seam=slim((v-.045)/.102)*slim((.998-v)/.13)
    angle=u*(2.*pi)
    ripple=angle+.024*np.sin(angle*3.22+3.11*v)*np.sin(angle*.5)**2+.023*np.sin(v*7.2+.86)
    folds=np.sin(ripple*23.)*.66+.25*np.cos(18.*angle-v*1.94)+.14*np.sin(9.*angle+v*.61)
    pleat=.0103*folds*seam
    position=surface.copy()
    position[:,:,0]+=pleat*np.sin(angle)
    position[:,:,2]+=pleat*np.cos(angle)
    # Match the existing gold hem and waist. Limit stretching at the hips.
    blend=np.maximum(slim((v-.86)/.15),1.-slim(v/.067))
    position=position*(1.-blend[:,:,None])+samples[:,:,:3]*blend[:,:,None]
    normals=unit(np.cross(np.roll(position,-1,axis=1)-np.roll(position,1,axis=1),np.gradient(position,axis=0)))
    colour=blur(samples[:,:,3:7],.83,.88)
    colour[:,:,:3]=(.21+.79*colour[:,:,:3])*(.918+.074*folds[:,:,None]*seam[:,:,None])
    colour[:,:,3]=1.
    wrap=lambda a:np.concatenate([a,a[:,0:1]],axis=1).reshape(-1,a.shape[2])
    data={'POSITION':wrap(position),'NORMAL':wrap(normals),'COLOR_0':wrap(colour),
          'JOINTS_0':wrap(ids),'WEIGHTS_0':wrap(weights),'TEXCOORD_0':wrap(np.stack([u,v],axis=2))}
    data['TEXCOORD_0'][cols::cols+1,0]=1.
    start=(np.arange(rows-1)[:,None]*(cols+1)+np.arange(cols)[None,:]).ravel()
    quads=np.column_stack((start,start+1,start+cols+1,start+1,start+cols+2,start+cols+1))
    top=indices[indices.min(1)>=split]-split+len(data['POSITION'])
    primitive['indices']=b.array(np.r_[quads.ravel(),top.ravel()],'SCALAR',5123)
    for key in p:
        p[key]=np.concatenate([data[key],p[key][split:]])
        attributes[key]=b.array(p[key],component=5123 if key=='JOINTS_0' else 5126)
    assert np.allclose(wrap(weights).reshape(rows,cols+1,4)[:,0],wrap(weights).reshape(rows,cols+1,4)[:,-1])

def bead(part,at,r,stretch=(1.,1.,1.),sides=8):
    center=np.array(at)
    poles=np.linspace(-1.54,1.54,6)
    rings=[]
    for lat in poles:
        rings.append([center+r*np.array([cos(lat)*sin(t),sin(lat),cos(lat)*cos(t)])*stretch
                      for t in np.linspace(0,pi*2,sides+1)])
    part.grid(rings,0,closed=True)

def ring(part,at,axis,radii,width,segments=32):
    # A forged band with a rounded section. Axis 0 is the forearm.
    center=np.array(at)
    def point(u):
        q=np.array([cos(u)*radii[0],sin(u)*radii[1]])
        return center+np.insert(q,axis,0.)
    path=[point(t) for t in np.linspace(0.,2*pi,segments+1)]
    part.tube(path,width,0,sides=6)

def finish(b,collection,bones):
    mesh=b.doc['meshes'][0]
    colours={'WeddingGold':([1.,.615,.126],.89),'Lac':([.54,.014,.023],.35),
             'Pearl':([.98,.881,.68],.24),'Glass':([.011,.30,.198],.53)}
    for key,(tone,shine) in colours.items():
        vertices=[]
        normals=[]
        triangles=[]
        coords=[]
        names=[]
        for (mat,joint),p in collection.items():
            if mat!=key or not p.verts:continue
            triangles.extend(np.array(p.indices)+len(vertices))
            vertices.extend(p.verts)
            normals.extend(p.normals)
            coords.extend(p.uv)
            names.extend([bones[joint]]*len(p.verts))
        if not vertices:continue
        joints=np.zeros((len(vertices),4),np.uint16)
        joints[:,0]=names
        weights=np.zeros((len(vertices),4),np.float32)
        weights[:,0]=1.
        material=ornament(b,b.doc['materials'],key,tone,shine)
        attrs={'POSITION':b.array(vertices),'NORMAL':b.array(normals),'TEXCOORD_0':b.array(coords),
               'JOINTS_0':b.array(joints,component=5123),'WEIGHTS_0':b.array(weights)}
        mesh['primitives'].append(dict(attributes=attrs,material=material,indices=b.array(triangles,'SCALAR',5123)))

def jewellery(b,bones):
    parts=defaultdict(Part)
    gold=parts['WeddingGold','Head']
    pearl=parts['Pearl','Head']
    lac=parts['Lac','Head']
    ruby=parts['Glass','Head']
    # A chain following the parting, individual pearls and a small floral drop.
    centre=(-.0005,1.781,.0945)
    chain=np.array([[.0,1.784,.094],[.0,1.800,.0955],[.0,1.815,.094],
                    [.0,1.824,.0785],[.0,1.832,.058],[.0,1.837,.032],[.0,1.838,.002]])
    gold.tube(chain,.00185,0)
    for i in range(1,5):
        bead(pearl,chain[i],.00283)
        bead(gold,chain[i-1]*.55+chain[i]*.45,.00282)
    ring(gold,centre,2,(.0092,.0117),.00172,22)
    bead(ruby,np.asarray(centre)+[0.,0.,.0023],.0073,(.92,1.28,.43),12)
    for a in np.linspace(.0,pi*2.,15,endpoint=False):
        bead(gold,np.asarray(centre)+[.0096*cos(a),.0116*sin(a),.0016],.0021,sides=6)
    bead(lac,(-.0005,1.766,.095),.0035,(1.,1.18,.65))
    for side,arm in [(1.,'l'),(-1.,'r')]:
        # Each earring hangs from its own lobe. The closed circumference
        # keeps its silhouette from profiles as the bride turns.
        top=np.array([side*.0835,1.681,.0105])
        bead(gold,top,.0098,(.76,1.,1.))
        bead(lac,top+np.array([side*.0062,.0,.0035]),.0056,(.55,.91,.87))
        drop='Bell'+arm.upper()
        d=parts['WeddingGold',drop]
        ring(d,top+[side*.004,-.015,0],0,(.0105,.0105),.00185,18)
        dome=top+np.array([side*.006,-.026,0.])
        bead(d,dome,.0124,(1.,.68,1.),12)
        ring(d,dome+[0,-.003,0],1,(.012,.012),.002,18)
        for a in np.linspace(0.,2.*pi,9,endpoint=False):
            bead(parts['Pearl',drop],dome+[cos(a)*.010,-.006,sin(a)*.010],.00255,sides=6)
        bead(parts['Glass',drop],dome+[0,-.009,0],.0048,(.84,1.32,.84))
        # Wrapped velvet with nested metal edges conceals the old sleeve seam.
        upper='upperarm_'+arm
        mid=np.array([side*.348,1.445,-.012])
        for x,radius,width,kind in [(-.013,.051,.003,'WeddingGold'),(-.006,.050,.008,'Lac'),
                                    (.003,.049,.006,'Lac'),(.010,.048,.0035,'WeddingGold')]:
            ring(parts[kind,upper],mid+[x*side,0.,0.],0,(radius*.90,radius*.893),width*.93)
        lower='lowerarm_'+arm
        for i,x in enumerate([.626,.635,.644,.654,.664,.675,.685,.693]):
            at=np.array([x*side,1.444,-.014])
            radius=.033-max(0.,x-.626)*.088
            kind='Lac' if i in [1,3,4,6] else 'WeddingGold'
            ring(parts[kind,lower],at,0,(radius,radius*1.048),.0043 if kind=='Lac' else .0033,24)
            if i in [2,5]:
                for t in np.linspace(0.,2.*pi,16,endpoint=False):
                    bead(parts['Pearl' if i==2 else 'WeddingGold',lower],
                         at+[0.,cos(t)*(radius+.003),sin(t)*(radius*1.048+.003)],.00285,sides=5)
    # A short pendant resting just above the centre of the garland.
    front=parts["WeddingGold","spine_03"]
    locket=np.array([0.,1.423,.153])
    front.tube([[-.039,1.444,.143],[-.021,1.439,.147],locket.tolist(),
                [.021,1.439,.147],[.039,1.444,.143]],.002,0)
    ring(front,locket,2,(.017,.019),.004,24)
    bead(parts["Glass","spine_03"],locket,.015,(1.,1.09,.36),10)
    for a in np.linspace(0.,pi,11):
        bead(parts['Pearl','spine_03'],locket+[.019*cos(a),-.022*sin(a),.003],.003,sides=6)
    finish(b,parts,bones)

def hinges(b,s,bones):
    skin=b.doc['skins'][0]
    nodes=b.doc['nodes']
    inverse=list(s.array(skin["inverseBindMatrices"]).reshape(-1,4,4).transpose(0,2,1))
    # The swinging jewellery and the two sides of the veil each have a hinge.
    for name,parent,at in [('BellL','Head',[.086,1.678,.010]),('BellR','Head',[-.086,1.678,.010]),
                           ('VeilL','spine_03',[.153,1.465,-.122]),('VeilR','spine_03',[-.153,1.465,-.122])]:
        rest=np.eye(4)
        rest[:3,3]=at
        link=inverse[bones[parent]]@rest
        origin=nodes[skin['joints'][bones[parent]]]
        origin.setdefault('children',[]).append(len(nodes))
        nodes.append(dict(name=name,matrix=link.T.ravel().tolist()))
        bones[name]=len(skin['joints'])
        skin['joints'].append(len(nodes)-1)
        inverse.append(np.linalg.inv(rest))
    skin['inverseBindMatrices']=b.array(np.array(inverse).transpose(0,2,1).reshape(-1,16),'MAT4')

def hang(b,s,primitive,bones):
    a=primitive['attributes']
    pts=s.array(a['POSITION'])
    idx=s.array(a['JOINTS_0'])
    weights=s.array(a['WEIGHTS_0'])
    amount=.71*slim((1.52-pts[:,1])/.51)
    left=slim((pts[:,0]+.16)/.32)
    union=np.column_stack([idx,np.tile([bones['VeilL'],bones['VeilR']],(len(pts),1))])
    mass=np.column_stack([weights*(1.-amount[:,None]),amount*left,amount*(1.-left)])
    rank=np.argsort(-mass,axis=1)[:,:4]
    selected=np.take_along_axis(mass,rank,1)
    a['JOINTS_0']=b.array(np.take_along_axis(union,rank,1),'VEC4',5123)
    a['WEIGHTS_0']=b.array(selected/selected.sum(1,keepdims=True))

def replace_earrings(b,s,primitive):
    p=s.array(primitive['attributes']['POSITION'])
    tri=s.array(primitive["indices"]).reshape(-1,3)
    keep=p[tri][:,:,1].min(1)<1.61
    primitive["indices"]=b.array(tri[keep].ravel(),"SCALAR",5123)
