"""Fit the court and wedding saris. All dimensions use the shared rest rig."""
from hip_silk import *
from scan import Skinned
from scipy.interpolate import CubicSpline,LinearNDInterpolator
from scipy.ndimage import gaussian_filter1d
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from princess import normals as shared_normals


def join(*layers):
    fields={key:np.concatenate([f[key] for f,t in layers]) for key in layers[0][0]}
    triangles=[]
    top=0
    for data,tri in layers:
        triangles.append(tri+top)
        top+=len(data['POSITION'])
    assert top<65536
    return fields,np.vstack(triangles)


def selected(fields,tri,keep):
    idx,ix=np.unique(tri[keep],return_inverse=True)
    return {k:v[idx] for k,v in fields.items()},ix.reshape(-1,3)


def write(builder,name,layer):
    fields,tri=layer
    target=dict(parts(reader(builder)))[name]
    for key,data in fields.items():
        assert np.isfinite(data).all(),key
        if key=='NORMAL':assert np.linalg.norm(data,axis=1).min()>.9
        if key=='WEIGHTS_0':assert np.allclose(data.sum(1),1.,atol=1.e-4)
        target['attributes'][key]=builder.array(data,component=5123 if key=='JOINTS_0' else 5126)
    target['indices']=builder.array(tri.ravel(),component=5123)
    print(name,len(fields['POSITION']),'points',len(tri),'triangles')


def pair_edges(fields,tri,epsilon=.000129):
    # Edges cut by the original neckline die include multiple UV copies.
    p=fields['POSITION']
    a,b=cKDTree(p).query_pairs(epsilon,output_type='ndarray').T
    pairs=coo_matrix((np.ones(len(a)),(a,b)),shape=(len(p),len(p)))
    count,weld=connected_components(pairs,directed=False)
    mass=np.bincount(weld)
    def average(v):
        q=np.zeros((count,v.shape[-1]))
        np.add.at(q,weld,v)
        return q/mass[:,None]
    w=dense(fields['JOINTS_0'],fields['WEIGHTS_0'])
    joints,weights=channels(average(w))
    fields['JOINTS_0']=joints[weld]
    fields['WEIGHTS_0']=weights[weld]
    fields['POSITION']=average(p)[weld]
    n=average(fields['NORMAL'])[weld]
    fields['NORMAL']=np.where((np.linalg.norm(n,axis=1)>.31)[:,None],unit(n),fields['NORMAL'])
    keep=np.diff(np.sort(weld[tri],axis=1),axis=1).min(1)>0
    return selected(fields,tri,keep)


def blouse(src):
    f,g=source_layer(src,'Choli')
    f,tri=pair_edges(f,g.tri)
    p=f['POSITION'].copy()
    x,y,z=p.T
    a=abs(x)
    # A turned allowance inside each sleeve. The two surfaces are
    # buried beneath the matching cuffs up to their albedo seam.
    axis=np.column_stack([a*0.,y-1.443,z+.014])
    d=np.linalg.norm(axis,axis=1)
    sleeve=smooth(a,.195,.259)*smooth(y,1.338,1.396)
    roll=.0023*np.cos(a*171.+y*63.+z*41.)+.0013*np.cos(a*264.-y*76.)
    roll*=smooth(a,.221,.258)*(1.-smooth(a,.313,.346))
    tuck=smooth(a,.322,.355)
    radius=(1.-tuck)*(.0025+roll)+tuck*(.0425-d)
    p+=unit(axis)*(radius*sleeve)[:,None]
    f['POSITION']=p
    f['NORMAL']=shared_normals(p,tri,f['NORMAL'],.337)
    from sleevecap import fitted
    return fitted((f,tri),len(src.doc["skins"][0]["joints"])+16)

def cuffs(src,side):
    # Roll one unbroken edge from the inner blouse to the arm. Keep the
    # section slightly oval in the same frame as the humerus.
    skin=Skinned(src,'Skin')
    axis=skin.names.index('upperarm_'+('l' if side>0 else 'r'))
    t,u=grid(14,41)
    h=np.array([.318,.321,.325,.327,.331,.334,.339,.346,.352,.358,.363,.366,.368,.367])[...,None]
    h=.348+(h-.348)*.73
    phi=TAU*u
    vector=np.stack([.0*t,np.sin(phi),np.cos(phi)],axis=-1)
    endpoint=h-.0028*np.cos(phi+.75)
    core=np.stack([side*endpoint,1.443+.0009*np.sin(t),-.014-.0013*t],axis=-1)
    trace=Tracer(skin.mesh.cloud())
    radius=.077-trace.first((core+.077*vector).reshape(-1,3),-vector.reshape(-1,3),.082).reshape(t.shape)
    radius=np.maximum(radius,.037)
    radius=.37*radius+.63*gaussian_filter(radius,(.89,.97),mode=('nearest','wrap'))
    lift=np.array([-.0075,-.0021,.0012,.0032,.0038,.0031,.0027,.0028,.0031,.0032,.0036,.0032,.001,-.0022])
    edge=.0428+.002*np.cos(2.*phi)+.0012*np.cos(phi)-.0019*t
    radius=np.maximum(radius,edge)+lift[:,None]
    pos=core+radius[:,:,None]*vector
    weights=np.zeros((*t.shape,94))
    weights[:,:,axis]=1.
    uv=pattern(2.*u,t)
    f,tri=panel(pos,uv,weights,vector)
    f['COLOR_0'][:,:3]*=.82+.18*np.sin(np.pi*t).reshape(-1,1)**.4
    return f,tri


def SourceLayer(patch):
    f,tri=patch
    return Surface(f['POSITION'],f['NORMAL'],f['TEXCOORD_0'],tri)


def edges(src):
    fields,g=source_layer(src,'WovenBorder')
    sash=171 if len(g.p)==1763 else 172
    hem=sash+165
    basic=(g.tri.min(1)>=hem+74)&(abs(g.p[g.tri,0]).max(1)<.314)
    first=selected(fields,g.tri,basic)
    return join(first,cuffs(src,-1.),cuffs(src,1.))


def build(base,out,correction='cap5'):
    from tailorfit import corrected
    plain=Source(CACHE/(base+'-promise-videha.glb'))
    for name in ['videha','bride']:
        tail='-promise-'+name+'.glb'
        src=Source(CACHE/(base+tail))
        b=copy_scene(src)
        b.doc['images'][2]['uri']='sita-sari.webp'
        b.doc['images'][5]['uri']='sita-choli.webp'
        top=blouse(plain)
        if correction:
            top=corrected(top,correction,'Choli')
            from sleevecap import grain
            top=grain(top)
        f=top[0]
        j=f['JOINTS_0']
        support=len(plain.doc['skins'][0]['joints'])
        j[j>=support+16]+=len(src.doc['skins'][0]['joints'])-support
        write(b,'Choli',top)
        write(b,'WovenBorder',edges(src))
        from sari import cut
        lower=cut(src,b,SourceLayer(top))
        from sleevecap import supports
        supports(src,b)
        from pallu import drape
        upper=drape(top,lower)
        write(b,'Drape',join(lower,upper))
        save(b,CACHE/(out+tail))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('base')
    cli.add_argument('out')
    cli.add_argument('--fitting-blank',action='store_true',help='Before recording movement and running tailorfit.py')
    cli.add_argument('--correction',default='cap5')
    a=cli.parse_args()
    build(a.base,a.out,None if a.fitting_blank else a.correction)
