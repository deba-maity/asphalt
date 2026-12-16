"""Follow the fitted loops at both elbows and wrists, including their bone weights.

A rolled edge shields the gap at grazing angles. The prayer beads ride a
smaller red silk thread and share the knot's chased gold shader for stops.
"""
from surface import *
from cast.gold import roll,granule
from types import SimpleNamespace
from math import tau
import argparse


def group():
    return SimpleNamespace(verts=[],normals=[],uv=[],indices=[],finish=[],j=[],w=[])


def write(b,pr,fields,tris):
    pr['attributes']={key:b.array(data,component=5123 if key=='JOINTS_0' else 5126)
                      for key,data in fields.items()}
    pr['indices']=b.array(np.array(tris).ravel(),component=5123)


def append(source,b,name,g,replace=False):
    pr=dict(parts(reader(b)))[name]
    verts=len(g.verts)
    fields=dict(POSITION=g.verts,NORMAL=g.normals,TEXCOORD_0=g.uv,JOINTS_0=g.j,
                WEIGHTS_0=g.w,COLOR_0=np.ones((verts,4)))
    faces=np.array(g.indices).reshape(-1,3)
    if not replace:
        attrs=pr['attributes']
        offset=len(source.array(attrs['POSITION']))
        fields={k:np.vstack([source.array(a),fields[k]]) for k,a in attrs.items()}
        faces=np.vstack([source.array(pr['indices']).reshape(-1,3),offset+faces])
    write(b,pr,fields,faces)
    print(name,'added',verts,'vertices')


def contour(source):
    strip=group()
    pr=dict(parts(source))['BraidedBindings']
    ring=Surface.read(source,pr)
    a=pr['attributes']
    bind=source.array(a['JOINTS_0'])
    wt=source.array(a['WEIGHTS_0'])
    mat=np.zeros((len(bind),bind.max()+1))
    np.add.at(mat,(np.arange(len(wt))[:,None],bind),wt)
    p=ring.p-.0014*ring.n
    level=np.abs(p[:,0])+.16*(p[:,1]-1.445)
    for side in [-1,1]:
        for i,(start,end) in enumerate([(.35,.359),(.3605,.3695),(.663,.6705),(.672,.68)]):
            z=-.015 if i<2 else -.0119
            resolution=64 if i<2 else 40
            count=12 if i<2 else 6
            theta=np.linspace(0,tau,resolution+1)
            def sample(d):
                ids=np.flatnonzero((np.abs(level-d)<.000001)&(p[:,0]*side>0))
                arc=np.arctan2(p[ids,2]-z,p[ids,1]-1.445)
                values=np.column_stack([p[ids],ring.n[ids],mat[ids]])
                return np.stack([np.interp(theta,arc,v,period=tau) for v in values.T],1)
            lower=sample(start)
            upper=sample(end)
            t=np.array([0.,.072,.168,.50,.832,.928,1.])[:,None,None]
            lifts=np.array([-.47,1.50,2.10,2.29,2.10,1.50,-.47])[:,None,None]*.001
            interpolated=lower+(upper-lower)*t
            base=interpolated[:,:,:3]
            normal=unit(interpolated[:,:,3:6])
            point=base+normal*lifts
            axis=unit(upper[:,:3]-lower[:,:3])
            d=np.array([-2.15,-1.27,-.22,0.,.22,1.27,2.15])[:,None,None]
            n=unit(normal-axis*d)
            uvx=theta[None]/tau*count
            uvy=(.046+t[:,:,0]*.908)*.5+.50*(i%2)
            roll(strip,point,n,uvx,uvy)
            w=interpolated[:,:,6:].reshape(-1,mat.shape[1])
            j=np.argsort(-w,axis=1)[:,:4]
            v=np.take_along_axis(w,j,1)
            strip.j.extend(j)
            strip.w.extend(v/v.sum(1,keepdims=True))
    return strip


def jewels(src,b):
    stops=group()
    silk=group()
    pr=dict(parts(reader(b)))['Rudraksha']
    fields={k:src.array(i) for k,i in pr['attributes'].items()}
    drop=np.zeros(len(fields['POSITION']),bool)
    positions=fields['POSITION']
    ids=np.flatnonzero(abs(positions[:,0])>.25).reshape(2,49,40)
    for side in ids:
        for loop,accents in [(side[:31],[2,10,18,26]),(side[31:],[1,7,13])]:
            center=positions[loop].reshape(-1,5,8,3)[:,:,:7].mean((1,2))
            prior=np.roll(center,1,axis=0)
            after=np.roll(center,-1,axis=0)
            line=unit(after-prior)
            radius=np.linalg.norm(after-prior,axis=1)*.245
            outer=unit(np.cross(line,[1.,.0,.0]))
            tangent=unit(np.cross(outer,line))
            phi=np.linspace(0.,tau,7)[None,:,None]
            ring=outer[:,None]*np.sin(phi)+tangent[:,None]*np.cos(phi)
            xyz=center[:,None]+ring*.00134
            close=lambda a: np.concatenate((a,a[:1]),axis=0)
            roll(silk,close(xyz),close(ring),phi[:,:,0]/tau,np.arange(len(loop)+1)[:,None])
            h=close(loop[:,0]).repeat(7)
            silk.j.extend(fields['JOINTS_0'][h])
            silk.w.extend(fields['WEIGHTS_0'][h])
            for k in accents:
                stop=loop[k]
                drop[stop]=True
                start=len(stops.verts)
                granule(stops,center[k],line[k],outer[k],radius[k],.00466,10)
                for attr,key in [(stops.j,'JOINTS_0'),(stops.w,'WEIGHTS_0')]:
                    attr.extend([fields[key][stop[0]]]*(len(stops.verts)-start))
    tri=src.array(pr['indices']).reshape(-1,3)
    keep=~drop[tri].any(1)
    remap=np.cumsum(~drop)-1
    write(b,pr,{k:v[~drop] for k,v in fields.items()},remap[tri[keep]])
    append(src,b,'KnotBinding',stops)
    append(src,b,'MalaThread',silk)


def occlusion(b):
    src=reader(b)
    models={k:Surface.read(src,p) for k,p in parts(src)}
    solid=np.vstack([models[n].cloud() for n in ['MalaThread','Skin','KnotBinding','Rudraksha','BraidedBindings']])
    tracer=Tracer(solid[np.abs(solid[:,:,0]).max(1)>.224])
    for key in ['BraidedBindings','KnotBinding','Rudraksha']:
        pr=dict(parts(reader(b)))[key]
        mesh=models[key]
        selection=abs(mesh.p[:,0])>.25
        a=tracer.irradiance(mesh.p[selection],mesh.n[selection],768,reach=.030,lift=.000097)
        values=np.clip(.15+.57*a[:,0]+.28*a[:,4],.0,1.)
        colors=reader(b).array(pr['attributes']['COLOR_0'])
        colors[selection,0]=values
        colors[selection,2]=values
        if key!='Rudraksha':colors[selection,1]=values
        pr['attributes']['COLOR_0']=b.array(colors)
        print(key,'light',np.percentile(values,[5,50,95]).round(3))


if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('src')
    args.add_argument('out')
    opts=args.parse_args()
    source=Source(CACHE/opts.src)
    b=copy_scene(source)
    append(source,b,'BraidedBindings',contour(source),True)
    jewels(source,b)
    occlusion(b)
    save(b,CACHE/opts.out)
