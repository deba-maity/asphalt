"""Check both seated performances on the actual exported meshes."""
import numpy as np
from atelier import Model, models
from clipcheck import table
from tara_check import crossing


def surface(m,i):
    vertices,faces=[],[]
    for p in m.j['meshes'][m.j['nodes'][i]['mesh']]['primitives']:
        faces.append(m.arr(p['indices']).reshape(-1,3)+sum(map(len,vertices)))
        vertices.append(m.arr(p['attributes']['POSITION']))
    return np.column_stack([np.vstack(vertices),np.ones(sum(map(len,vertices)))]),np.vstack(faces)


def inspect(name,samples=209):
    m=Model(models/(name+'.glb'))
    w=table(m,np.linspace(0.,5.2,samples),world_space=True)
    def node(key):
        return w[m.nameid(key)]
    def parts(key):
        return [i for i,x in enumerate(m.j['nodes']) if x['name']==key]
    def rest(i):
        p,f=surface(m,i)
        return p@w[i][0,:3].T,f
    def nearest(data):
        return np.linalg.norm(data,axis=1).max()*1000.
    tread,faces=rest(m.nameid('Slung treads'))
    sole=[rest(i) for i in parts('Bound sandals')]
    if len(sole)!=2 or len(parts('Pinna'))!=2:
        raise ValueError('Missing shoe or ear')
    for d,side in [(-1,'r'),(1,'l')]:
        hand=(node('Bridle grip '+side)@[0.,-.109,0.,1.])[:,:3]
        slip=nearest(hand-node('Rein swivel '+str(d))[:,:3,3])
        shoe,tri=next((p,q) for p,q in sole if d*p[0,0]>0)
        index=m.j['nodes'][m.nameid('Ear '+str(d))]['children'][0]
        ear,ear_tri=surface(m,index)
        # Check the full pinna against the shoe and its hanging tread.
        board=tread[faces]
        board=board[(board[:,:,0]*d).min(1)>.0]
        obstacles=np.concatenate([shoe[tri],board])
        moving=ear@w[index][:,:3,:].transpose(0,2,1)
        zmax=obstacles[:,:,2].max()
        hits=0
        for a in moving:
            if a[:,2].min()>zmax:continue
            near=ear_tri[a[ear_tri,2].min(1)<=zmax]
            hits+=len(crossing(a[near],obstacles))
        seat=board[(board[:,:,1].max(1)-board[:,:,1].min(1)<.00001)&
                   (board[:,:,1].max(1)<shoe[:,1].min()+.001)]
        gap=1000.*(shoe[:,1].min()-seat[:,:,1].max())
        shoe_clip=len(crossing(shoe[tri],board))
        print(name,side,'ring mm',round(slip,4),'sole mm',round(gap,4),
              'shoe hits',shoe_clip,'ear hits',hits,flush=True)
        if slip>.07 or gap<-.02 or gap>.7 or hits or shoe_clip:
            raise ValueError('Check the saddle on '+name)
    trunk(m,w)
    feet=parts('gaja_arm')+parts('gaja_calf')
    if len(feet)!=4 or max(abs(rest(i)[0][:,1].min()) for i in feet)>1.e-5:
        raise ValueError('Elephant foot contact')


def trunk(m,w):
    """Check the bent tube and terminal lobes against each front leg."""
    nd=m.j['nodes'][m.nameid('Flexible trunk')]
    pr=m.j['meshes'][nd['mesh']]['primitives'][0]
    indices=m.arr(pr['indices']).reshape(-1,3)
    pts,weight,joint=[m.arr(pr['attributes'][k]) for k in ('POSITION','WEIGHTS_0','JOINTS_0')]
    skin=m.j['skins'][nd['skin']]
    inv=m.arr(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    frames=np.stack([w[i] for i in skin['joints']],1)@inv
    end=m.nameid('Prehensile lip')
    lip,faces=surface(m,end)
    all_faces=np.vstack([indices,faces+len(pts)])
    legs=[]
    for i,x in enumerate(m.j['nodes']):
        if x['name']!='gaja_arm':continue
        p,f=surface(m,i)
        q=p@w[i][0,:3].T
        legs.append((q.min(0),q.max(0),q[f]))
    rest=np.column_stack([pts,np.ones(len(pts))])
    for i,a in enumerate(frames):
        tube=np.zeros_like(pts,dtype=float)
        for j in range(2):
            tube+=np.einsum('nij,nj->ni',a[joint[:,j],:3,:],rest)*weight[:,j,None]
        total=np.vstack([tube,lip@w[end][i,:3].T])
        for lo,hi,tri in legs:
            if np.any(total.min(0)>hi) or np.any(total.max(0)<lo):continue
            chosen=(total[:,1]<=hi[1]+.12)&(total[:,2]<=hi[2]+.12)
            if not chosen.any():continue
            visible=total[all_faces[chosen[all_faces].any(1)]]
            if crossing(visible,tri).size:
                raise ValueError('Trunk strikes front leg at sample '+str(i))


if __name__=='__main__':
    for role in ('MarchElephant','WarElephant'):
        inspect(role)
