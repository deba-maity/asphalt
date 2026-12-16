"""A single moving neckline for Sita's court and wedding dresses."""
from hip_silk import *
from princess import normals
import neck
from scipy.ndimage import gaussian_filter1d
from scipy.interpolate import CubicSpline
from scipy.spatial import cKDTree
from scipy.sparse.csgraph import connected_components
from scipy.sparse import coo_matrix


def join_cuffs(fields,tri):
    # The original sleeves were cut with a plane. Tiny slivers between
    # sub-pixel copies of each cut were stretching under arm rotation.
    # Share bind position and bone influence, preserving the UV islands.
    p=fields['POSITION']
    i,j=cKDTree(p).query_pairs(.000035,output_type='ndarray').T
    seam=(abs(p[i,0])>.317)&(abs(p[i,0])<.418)&(p[i,1]>1.323)
    graph=coo_matrix((np.ones(seam.sum()),(i[seam],j[seam])),shape=(len(p),len(p)))
    _,weld=connected_components(graph,directed=False)
    _,first=np.unique(weld,return_index=True)
    for key in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']:
        data=fields[key]
        data[:]=data[first[weld]]
    clean=np.diff(np.sort(weld[tri],axis=1),axis=1).min(1)>0
    print('eliminated',np.sum(~clean),'collapsed skin triangles')
    return tri[clean]

START=.852


def underbody(src,name):
    fields,g=source_layer(src,'Skin')
    p=g.p.astype(float)
    x,y,z=p.T
    # The imported throat continues behind the portrait. Remove it up to
    # the first uninterrupted contour between collar and earlobes.
    keep=~((y>1.590)&(np.abs(x)<.12))[g.tri].any(1)
    tri=g.tri[keep]
    rim=neck.border(p,tri,lambda e:(e[:,:,1].min(1)>1.562)&(abs(e[:,:,0]).max(1)<.103))
    assert len(rim)==17
    bones=[src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
    upper=np.load(CACHE/(name+'-sita-neck.npz'))
    top=upper['p']
    normal=upper['n']
    lp=p[rim]
    ln=g.n[rim]
    w=dense(fields['JOINTS_0'],fields['WEIGHTS_0'])
    lw=w[rim]
    # Begin both cylindrical charts under the braid.
    lo=np.argmin(lp[:,2]+.19*abs(lp[:,0]))
    hi=np.argmin(top[:,2]+.19*abs(top[:,0]))
    lp,ln,lw=[np.roll(a,-lo,axis=0) for a in [lp,ln,lw]]
    top,normal=[np.roll(a,-hi,axis=0) for a in [top,normal]]
    lower_arc=neck.path_length(lp)
    upper_arc=neck.path_length(top)
    rows={k:[] for k in fields}
    lookup,faces=np.unique(tri,return_inverse=True)
    for key,value in fields.items():
        data=value[lookup].copy()
        if key=='TEXCOORD_0':data[:,1]*=START
        rows[key].append(data)
    facelist=[faces.reshape(-1,3)]
    cursor=len(lookup)
    old=None
    # Cubic curvature in the transverse direction, then controlled
    # feathering between the head and the rig's neck and shoulder joints.
    def cyclic(arc,a,u,blur):
        b=gaussian_filter1d(a,blur,axis=0,mode="wrap")
        return CubicSpline(arc,np.vstack([b,b[:1]]),bc_type='periodic')(u)
    neck_joint=bones.index('neck_01')
    head=bones.index('Head')
    for row in range(7):
        t=row/6.
        u=lower_arc if row==0 else upper_arc if row==6 else np.linspace(0.,1.,42)
        l=neck.interp_loop(u,lower_arc,lp)
        up=neck.interp_loop(u,upper_arc,top)
        if 0<row<6:
            l=.24*l+.76*cyclic(lower_arc,lp,u,.57)
            up=.42*up+.58*cyclic(upper_arc,top,u,.43)
        point=l+(up-l)*t
        # Ease the sides inward. The paired tendons slope down towards
        # the collarbones. Neither ridge is printed on the skin texture.
        axis=point-[0.,0.,-.009]
        axis[:,1]=0.
        radial=unit(axis)
        angle=np.arctan2(axis[:,0],axis[:,2])
        gap=np.abs(angle)-(.59+.61*t)
        ridge=np.exp(-(gap/.216)**2)
        point+=np.sin(np.pi*t)*(-.0029+.00215*ridge)[:,None]*radial
        a=neck.interp_loop(u,lower_arc,ln)
        b=neck.interp_loop(u,upper_arc,normal)
        n=unit(mix(unit(mix(a,b,t)),radial,.34*np.sin(np.pi*t)))
        guide=neck.interp_loop(u,lower_arc,lw)
        guide=guide*(1.-t)
        guide[:,neck_joint]+=.393*t*(1.-t)
        guide[:,head]+=t-.393*t*(1.-t)
        j,weight=channels(guide)
        tex=np.column_stack([.009+.982*u,np.full_like(u,.864+.127*t)])
        values=dict(POSITION=point,NORMAL=n,TEXCOORD_0=tex,JOINTS_0=j,WEIGHTS_0=weight,
                    COLOR_0=np.ones((len(n),3)))
        for key,field in values.items():rows[key].append(field)
        ids=np.arange(cursor,cursor+len(u))
        if old is not None:
            facelist.append(neck.stitch(old,ids,rows))
        cursor+=len(u)
        old=ids
    out={key:np.vstack(values) for key,values in rows.items()}
    assembled=np.vstack(facelist)
    active=np.arange(len(out['POSITION']))>=len(lookup)
    mid=active&(out['TEXCOORD_0'][:,1]>.866)&(out['TEXCOORD_0'][:,1]<.989)
    refined=normals(out['POSITION'],assembled,out['NORMAL'],.76)
    out['NORMAL'][mid]=refined[mid]
    return out,join_cuffs(out,assembled)


def build(costume,portrait,out):
    base=Source(CACHE/('court-start-promise-'+costume+'.glb'))
    fields,tri=underbody(base,portrait)
    b=copy_scene(base)
    label='videha' if costume=='sita' else costume
    b.doc['images'][0]['uri']='sita-complexion.webp'
    b.doc['images'][1]['uri']='sita-relief.webp'
    pr=dict(parts(reader(b)))['Skin']
    for key,data in fields.items():
        pr['attributes'][key]=b.array(data,component=5123 if key=='JOINTS_0' else 5126)
    pr['indices']=b.array(tri.ravel(),component=5123)
    save(b,CACHE/(out+'-promise-'+label+'.glb'))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('portrait')
    cli.add_argument('output')
    a=cli.parse_args()
    for costume in ['sita','bride']:build(costume,a.portrait,a.output)
