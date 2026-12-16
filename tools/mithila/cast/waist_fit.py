"""Shape the back of both princes' diagonal silk and tuck the pleats into the belt.

The lower turn of the diagonal crosses the hollows of the spine obliquely.
Spacing the threads in torso coordinates keeps the border even as the body
narrows. Transfer skin weights to the contact surface before adding ease.
"""
from hip_silk import *
from scipy.interpolate import PchipInterpolator as Pchip


def normals(a,ref):
    s,t=np.gradient(a,axis=(0,1))
    n=unit(np.cross(s,t))
    if np.median(dot(n,ref))<0.:n*=-1.
    return n


def layout(ii,jj):
    u=[46,50,54,57,60,64,68,72]
    v=[0,4,8,12,15,18]
    def fit(table):
        along=Pchip(u,table,axis=1)(np.clip(jj[0],46,72))
        return Pchip(v,along,axis=0)(ii[:,0])
    turn=fit([[-115,-92,-67,-53,-45,-40,-37,-34],
              [-125,-101,-73,-53,-39,-32,-28,-25],
              [-134,-110,-78,-56,-34,-22,-17,-13],
              [-140,-118,-83,-55,-28,-12,-6,-3],
              [-146,-124,-84,-52,-24,-4,2,5],
              [-150,-132,-84,-48,-21,3,11,13]])
    height=fit([[1186,1186,1211,1237,1252,1263,1270,1276],
                [1146,1136,1145,1194,1229,1245,1254,1261],
                [1110,1086,1090,1142,1195,1224,1239,1250],
                [1084,1044,1038,1086,1156,1210,1232,1240],
                [1067,1021,1015,1051,1120,1192,1220,1228],
                [1053,1009,1009,1016,1086,1177,1208,1216]])
    return np.radians(turn),height*.001


def redrape(source,rim):
    skin,body=source_layer(source,'Skin')
    fields,g=source_layer(source,'RoadIndigo')
    shape=(19,113)
    ids=np.arange(2147).reshape(shape)
    p=g.p[ids].copy()
    i,j=np.indices(shape)
    blend=smooth(j,47.,53.)*(1.-smooth(j,62.,71.))
    angle,y=layout(i,j)
    d=unit(np.stack([np.sin(angle)/.68,i*.0,-np.cos(angle)],axis=2))
    centre=np.stack([i*.0,y,i*.0+.036],axis=2)
    # Cast from outside to include the shallow groove above the iliac crest.
    scene=Tracer(body.p[body.tri])
    limit=.244
    dist=scene.first((centre+limit*d).reshape(-1,3),-d.reshape(-1,3),.246)
    radius=limit-dist.reshape(shape)
    if np.any((radius<.025)&(blend>0.)):
        raise ValueError('Open seam in waist surface')
    base=centre+d*radius[:,:,None]
    # Pin the top of the fold to the torso and roll a narrow ridge along the hem.
    w=dense(skin['JOINTS_0'],skin['WEIGHTS_0'])
    dist,t=cKDTree(body.p).query(base,k=13)
    mixw=np.exp(-(dist/.020)**2)
    mixw/=np.maximum(1e-12,mixw.sum(2,keepdims=True))
    anchored=np.einsum('ijk,ijkl->ijl',mixw,w[t])
    old=dense(fields['JOINTS_0'],fields['WEIGHTS_0'])[ids]
    anchored=gaussian_filter(anchored,(1.06,.886,0.),mode='nearest')
    bound=mix(old,anchored,.947*blend)
    nj,nw=channels(bound.reshape(2147,-1))
    ease=.0065+.0017*np.cos(i*1.43+.102*j)+.004*np.exp(-(i/5.)**2)
    ease+=.002*np.exp(-((18-i)/1.35)**2)
    ease+=.0025*np.exp(-((j-61.)/2.6)**2)-.0145*(1.-smooth(y,1.021,1.057))
    ease+=.0037*np.exp(-((j-56.)/2.65)**2-((i-11.)/5.6)**2)
    ease+=.0024*np.exp(-((j-59.)/1.85)**2-((i-16.)/4.)**2)
    base+=d*ease[:,:,None]
    sewn=mix(p,base,blend)
    n=normals(sewn,g.n[ids])
    fields['POSITION'][ids]=sewn
    fields['NORMAL'][ids]=unit(mix(g.n[ids],n,np.minimum(1.,blend*3.)))
    changed=ids[blend>0.]
    fields['JOINTS_0'][changed]=nj[changed]
    fields['WEIGHTS_0'][changed]=nw[changed]
    edge=np.arange(rim,rim+452).reshape(4,113)
    fields['POSITION'][edge]+=sewn[-1]-p[-1]
    cols=np.flatnonzero(blend[-1]>0.)
    fields['JOINTS_0'][edge[:,cols]]=nj[-113:][cols]
    fields['WEIGHTS_0'][edge[:,cols]]=nw[-113:][cols]
    return fields


def lower(source,label):
    fields,g=source_layer(source,label)
    p=g.p.copy()
    x,y,z=p.T.copy()
    centre=np.stack([x,y*0.,z-.012],axis=1)
    outward=unit(centre)
    value=smooth(-x,-.033,.058)*smooth(.07-z,.012,.095)
    if label=='RoadSaffron':
        turn=smooth(y,.877,.962)
        back=smooth(-z,.011,.096)
        grip=turn*(.013*value+back*(.008+.010*smooth(x,.011,.094)))
        p-=outward*grip[:,None]
        # Near the bottom piping the gathered waist travels with the girdle.
        # Thigh motion takes over gradually lower down, clear of the belt.
        belt,part=source_layer(source,'RoadJourneyBrocade')
        rim=part.p[:81]
        dist,near=cKDTree(rim).query(g.p,k=3)
        weight=1./(.000043+dist**2)
        weight/=weight.sum(1,keepdims=True)
        basis=dense(belt['JOINTS_0'][:81],belt['WEIGHTS_0'][:81])
        old=dense(fields['JOINTS_0'],fields['WEIGHTS_0'])
        bind=smooth(y,.899,.978)*back*.89
        w=mix(old,np.einsum('iv,ivk->ik',weight,basis[near]),bind)
        v=bind>0.
        fields['JOINTS_0'][v],fields['WEIGHTS_0'][v]=channels(w[v])
    else:
        lift=.0065*value*(1.-smooth(y,.962,.995))*smooth(-z,.044,.119)
        lift+=.0057*smooth(y,1.009,1.043)*smooth(-x,.021,.062)*smooth(-z,-.002,.043)
        p+=outward*lift[:,None]
        fields['NORMAL']=normals(p.reshape(19,81,3),g.n.reshape(19,81,3)).reshape(-1,3)
    fields['POSITION']=p
    return fields


def tailor(role,source,output):
    suffix='-promise-'+role+'.glb'
    src=Source(CACHE/(source+suffix))
    b=copy_scene(src)
    for label in ['RoadIndigo','RoadJourneyBrocade','RoadSaffron']:
        fields=redrape(src,2147 if role=='lakshmana' else 3137) if label=='RoadIndigo' else lower(src,label)
        pr=dict(parts(reader(b)))[label]
        for k in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']:
            pr['attributes'][k]=b.array(fields[k],component=5123 if k=='JOINTS_0' else 5126)
    save(b,CACHE/(output+suffix))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('prefix')
    a=cli.parse_args()
    for role,source in [('lakshmana','wheat-c'),('rama','dawn-b')]:
        tailor(role,source,a.prefix)
