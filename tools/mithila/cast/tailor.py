"""Close the turned edge of Rama's sash where it passes over the shoulder."""
import argparse
from surface import *
from anatomy import smooth_normals


def corrected(source,measurement,pull):
    mesh=Surface.read(source,dict(parts(source))['RoadIndigo'])
    ids=measurement['ids']
    take=(mesh.uv[ids,1]>.33)
    gap=np.nanpercentile(measurement['gap'],.1,axis=0)
    weight=smooth(mesh.uv[ids,1],.38,.958)*smooth(mesh.p[ids,1],1.435,1.493)
    amount=np.maximum(.0,np.minimum(gap-1.57,13.))*weight*pull
    amount=np.nan_to_num(amount)
    # Spread the contact over the width of the turn to preserve the fluting.
    delta=np.zeros_like(mesh.p)
    delta[ids]=amount[:,None]*mesh.n[ids]
    area=delta[:2147].reshape(19,113,3)
    a=gaussian_filter(area[:,:112],(.59,.43,.0),mode=['nearest','wrap','nearest'])
    area[:,:112]=a
    area[:,-1]=area[:,0]
    # Accommodate the scapula on the rear fold. Its longest chords
    # cross the shoulder before either endpoint reaches the skin.
    u=mesh.uv[:,0]
    room=np.where(u>2.,smooth(u,3.784,3.882),1.)
    room*=1.-.146*np.exp(-((u-.079)/.053)**4)
    delta*=room[:,None]
    area[:,-1]=area[:,0]
    changed=mesh.p-delta*.001
    active=np.linalg.norm(delta,axis=1)>.001
    n=smooth_normals(changed,mesh.tri,mesh.n,active)
    print('settled',np.sum(active),'anchors',np.max(np.linalg.norm(delta,axis=1)).round(3),'mm')
    return changed,unit(mix(mesh.n,n,.78))


def turn(b,src,g,p,n,enabled):
    pr=dict(parts(reader(b)))['RoadIndigo']
    attrs=pr['attributes']
    fields={k:src.array(a) for k,a in attrs.items()}
    fields['POSITION']=p
    fields['NORMAL']=n
    first=len(p)
    faces=g.tri
    if enabled:
        last=np.arange(18*113,19*113)
        direction=unit(p[last]-p[last-113])
        up=n[last]
        direction=unit(direction-dot(up,direction)[:,None]*up)
        edge=p[last]
        curves=[]
        angles=np.array([.82,1.57,2.43,3.10])
        reach=.00072
        for angle in angles:
            normal=up*np.cos(angle)+direction*np.sin(angle)
            point=edge+reach*(normal-up)
            uv=g.uv[last]-np.array([.0,reach*angle/.118])
            curves.append(dict(POSITION=point,NORMAL=normal,TEXCOORD_0=uv))
        for key,arr in fields.items():
            path=[arr]
            for i,els in enumerate(curves):
                x=els.get(key,arr[last])
                if key=='COLOR_0':x=x*np.array([.96-.135*i]*3+[1.])
                path.append(x)
            fields[key]=np.vstack(path)
        tri=[]
        ring=last
        for i in range(len(curves)):
            nxt=first+i*113+np.arange(113)
            tri.append(np.stack([ring[:-1],nxt[:-1],nxt[1:],nxt[1:],ring[1:],ring[:-1]],1).reshape(-1,3))
            ring=nxt
        tri=np.vstack(tri)
        a,b_,c=fields['POSITION'][tri].transpose(1,0,2)
        if np.median(dot(np.cross(b_-a,c-a),fields['NORMAL'][tri[:,0]]))<0:tri=tri[:,::-1]
        faces=np.vstack([faces,tri])
    for k,v in fields.items():
        attrs[k]=b.array(v,component=5123 if k=='JOINTS_0' else 5126)
    pr['indices']=b.array(faces.flatten(),component=5123)


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('src')
    parser.add_argument('statistics')
    parser.add_argument('out')
    parser.add_argument('--pull',default=.94,type=float)
    parser.add_argument('--turn',action='store_true')
    args=parser.parse_args()
    src=Source(CACHE/(args.src+'-promise-rama.glb'))
    state=np.load(CACHE/(args.statistics+'.npz'))
    geo=Surface.read(src,dict(parts(src))['RoadIndigo'])
    p,n=corrected(src,state,args.pull)
    scene=copy_scene(src)
    turn(scene,src,geo,p,n,args.turn)
    save(scene,CACHE/(args.out+'-promise-rama.glb'))
