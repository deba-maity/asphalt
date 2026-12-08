"""Fit the same connected chest and shoulders through Chapter I's actual acted poses."""
from functools import lru_cache
import json
import numpy as np
from compile_performance_assets import ROOT, OUT, Source
from fit_chapter_poses import Reference, matrix_array, solve_fit, deform
from register_chapter_shoulders import cKDTree, normalise
from rama_portrait import smooth


@lru_cache(maxsize=1)
def examples():
    file=ROOT/'tools/cache/rama-likeness/poses.json'
    if not file.exists():
        raise FileNotFoundError("Sample the Chapter I rig with tools/mithila/sample_rama.gd before fitting.")
    poses=[p['bones'] for p in json.loads(file.read_text(encoding='utf8'))]
    ref=Reference(Source(OUT/'rayan.glb'),'male',.79)
    return ref,poses,np.stack([ref.target(pose) for pose in poses])


def upper_body(source, primitive):
    """Fit skin in motion, welding UV seam copies to the very same position and four weights."""
    ref,poses,targets=examples()
    a=primitive['attributes']
    positions=source.array(a['POSITION']).astype(float)
    bones=source.array(a['JOINTS_0']).astype(int)
    weights=source.array(a['WEIGHTS_0']).astype(float)
    names=[source.doc['nodes'][j]['name'] for j in source.doc['skins'][0]['joints']]
    # The wedding rig also has garland bones, which only deform the flowers.
    identity=np.eye(4)[:3].T
    for i,name in enumerate(names):
        if name not in poses[0] and np.any((bones==i)&(weights>0.)):
            raise ValueError(f"Missing sampled skin bone {name}")
    mats=np.stack([matrix_array({**dict.fromkeys(names,identity),**p},names) for p in poses])
    x,y,z=positions.T
    gain=smooth(y,1.09,1.24)*(1.-smooth(y,1.52,1.608))*(1.-smooth(abs(x),.60,.702))
    near,reliable=ref.correspondence(positions,source.array(a['TEXCOORD_0']))
    active=(gain>.001)&reliable
    ids=np.flatnonzero(active)
    joint=bones[ids].copy()
    initial=weights[ids].copy()
    goal=targets[:,near[ids]]
    transform=mats[:,joint]
    before=deform(transform,positions[ids],initial)
    fitted,new_weights=solve_fit(transform,positions[ids],initial,goal)
    points=positions.copy()
    points[ids]+=(fitted-positions[ids])*gain[ids,None]
    weights[ids]+=(new_weights-initial)*gain[ids,None]
    # A change of texture island must never become a split in the flexing deltoid.
    groups=ref.split[near[ids]]
    _,group,count=np.unique(groups,return_inverse=True,return_counts=True)
    sums=np.zeros((len(count),3));np.add.at(sums,group,points[ids])
    points[ids]=(sums/count[:,None])[group]
    mass=np.zeros((len(count),len(names)))
    np.add.at(mass,(group[:,None],bones[ids]),weights[ids])
    chosen=np.argsort(-mass,axis=1,kind='stable')[:,:4]
    normalized=np.take_along_axis(mass,chosen,axis=1)
    normalized/=np.maximum(normalized.sum(1,keepdims=True),1e-8)
    bones[ids]=chosen[group];weights[ids]=normalized[group]
    after=deform(mats[:,bones[ids]],points[ids],weights[ids])
    errors=lambda p: np.round(np.quantile(np.linalg.norm(p-goal,axis=2),[.5,.95])*1000.,2)
    print("Shoulder/chest residual to posed anatomy (median/p95 mm)",errors(before),"->",errors(after),flush=True)
    return points,bones,weights,active


def smooth_normals(points,tri,old,active):
    _,groups=np.unique(np.round(points,5),axis=0,return_inverse=True)
    a,b,c=points[tri].transpose(1,0,2)
    cross=np.cross(b-a,c-a)
    accum=np.zeros((groups.max()+1,3))
    for corner in tri.T: np.add.at(accum,groups[corner],cross)
    geo=normalise(accum[groups])
    sign=1. if np.median(np.sum(geo[active]*old[active],axis=1))>0. else -1.
    valid=active&(np.linalg.norm(geo,axis=1)>.5)
    result=old.copy();result[valid]=geo[valid]*sign
    return result


def carry_fit(points,original,corrected,tree):
    dist,idx=tree.query(points,k=5)
    influence=1./np.maximum(.002,dist)**2
    influence/=influence.sum(1,keepdims=True)
    falloff=(1.-smooth(dist[:,0],.025,.085))*smooth(points[:,1],1.09,1.24)
    return points+falloff[:,None]*np.sum(influence[:,:,None]*(corrected-original)[idx],axis=1)



def join_neck(builder, body, source, original, points, normals, colors, joints, weights, names):
    """Extend the body's open neckline into the jaw. The first row is the moving skin itself."""
    a=body["attributes"]
    uv=source.array(a["TEXCOORD_0"])
    tri=source.array(body["indices"]).reshape(-1,3)
    _,group=np.unique(np.round(original,5),axis=0,return_inverse=True)
    directed=np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    edge=group[directed]
    _,first,count=np.unique(np.sort(edge,axis=1),axis=0,return_index=True,return_counts=True)
    border=directed[first[count==1]]
    border=border[(original[border,1].min(1)>1.53)&(abs(original[border,0]).max(1)<.16)]
    if len(border)<16:
        raise ValueError("Could not identify the body's open neckline")
    roots,indices=np.unique(border,return_inverse=True)
    edges=indices.reshape(-1,2)
    ring=points[roots]
    direction=ring[:,[0,2]]-[0.,-.010]
    direction/=np.maximum(np.linalg.norm(direction,axis=1,keepdims=True),1e-8)
    end=np.column_stack((.048*direction[:,0],np.full(len(ring),1.678),.006+.056*direction[:,1]))
    radial=np.column_stack((direction[:,0],np.zeros(len(ring)),direction[:,1]))
    base=np.zeros((len(ring),len(names)))
    np.add.at(base,(np.arange(len(ring))[:,None],joints[roots]),weights[roots])
    ps=[points];ns=[normals];js=[joints];ws=[weights];uvs=[uv];cs=[colors];faces=[tri]
    last=roots
    for row,t in enumerate(np.linspace(.125,1.,8)):
        positions=ring+(end-ring)*t
        positions[:,[0,2]]+=direction*(.003*np.sin(np.pi*t))
        n=normals[roots]*(1.-t)+radial*t
        n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-8)
        gains=base*(1.-t)
        gains[:,names["neck_01"]]+=t*(1.-t)
        gains[:,names["Head"]]+=t*t
        joint=np.argsort(-gains,axis=1,kind="stable")[:,:4]
        weight=np.take_along_axis(gains,joint,axis=1)
        weight/=np.maximum(weight.sum(1,keepdims=True),1e-8)
        curr=len(points)+len(roots)*row+np.arange(len(roots))
        start,finish=edges.T
        faces.extend((np.stack([last[finish],last[start],curr[start]],1),
                      np.stack([last[finish],curr[start],curr[finish]],1)))
        ps.append(positions);ns.append(n);js.append(joint);ws.append(weight)
        uvs.append(uv[roots]);cs.append(colors[roots]);last=curr
    for key,rows in [("POSITION",ps),("NORMAL",ns),("TEXCOORD_0",uvs),("COLOR_0",cs),("WEIGHTS_0",ws)]:
        a[key]=builder.array(np.concatenate(rows))
    a["JOINTS_0"]=builder.array(np.concatenate(js),"VEC4",5123)
    body["indices"]=builder.array(np.concatenate(faces).ravel(),"SCALAR",5123)
