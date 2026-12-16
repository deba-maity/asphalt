"""Gather and wrap the free end of Sita's sari over her left shoulder."""
from hip_silk import *
from sleevecap import FRAMES
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter1d


def drape(top,lower):
    from dresswork import join
    f,tri=join(top,lower)
    w=dense(f['JOINTS_0'],f['WEIGHTS_0'])
    reference=np.tile(np.eye(3,4),(w.shape[1],1,1))
    reference[[32,72]]=FRAMES[-1]
    reference[[8,69]]=FRAMES[1]
    def matrix(weights):
        return np.einsum('...n,nij->...ij',weights,reference[:weights.shape[-1]])
    matrix0=matrix(w)
    p=np.einsum('nij,nj->ni',matrix0[:,:,:3],f['POSITION'])+matrix0[:,:,3]
    # Along the bias, x / y / z, transverse span, tilt, direction.
    guide=np.array([
        [0,-91,1045,15,61,-13,0],
        [54,-76,1096,23,66,-32,0],
        [117,-54,1155,34,71,-38,0],
        [219,-14,1252,37,71,-38,0],
        [306,24,1333,33,66,-32,0],
        [389,56,1405,19,57,-21,0],
        [427,77,1437,9,53,-15,0],
        [466,102,1452,5,50,-8,11],
        [509,122,1458,2,48,-3,39],
        [574,138,1461,-3,46,0,87],
        [628,132,1458,-3,46,2,133],
        [673,108,1445,-1,47,2,171],
        [709,79,1422,1,46,-6,180],
        [754,57,1389,9,49,-12,180],
        [819,37,1327,21,60,-19,180],
        [904,8,1248,24,69,-23,180],
        [992,-29,1163,21,70,-24,180],
        [1060,-50,1096,13,65,-23,180],
        [1135,-80,1031,5,62,-11,180]
    ],float)
    s,t=grid(119,35)
    distance=s*guide[-1,0]
    centre=CubicSpline(guide[:,0],guide[:,1:-1])(distance)*.001
    angle=PchipInterpolator(guide[:,0],guide[:,-1])(distance)*np.pi/180.
    q=(t-.5)*2.
    x,y,z,width,slope=np.moveaxis(centre,-1,0)
    axis=np.stack([angle*0.,np.sin(angle),np.cos(angle)],axis=-1)
    base=np.stack([x+width*q,y+slope*q,z],axis=-1)
    origin=base+.255*axis
    tr=Tracer(p[tri])
    o=np.ascontiguousarray(origin.reshape(-1,3),dtype='f')
    r=np.ascontiguousarray(-axis.reshape(-1,3),dtype='f')
    face=tr.scene.run(o,r,query='INTERSECT')
    radius=(.255-tr.first(o,r,.253)).reshape(s.shape)
    bad=(face<0).reshape(s.shape)|(radius<.009)
    if bad.any():
        i,j=np.where(bad)
        print('miss',len(i),'rows',i.min(),i.max(),'cross',j.min(),j.max())
        nearest=distance_transform_edt(bad,return_distances=False,return_indices=True)
        radius=radius[tuple(nearest)]
        face=face.reshape(s.shape)[tuple(nearest)].ravel()
    hits=base+radius[...,None]*axis
    idx=tri[face]
    a,b,c=p[idx].transpose(1,0,2)
    n=np.cross(b-a,c-a)
    h=hits.reshape(-1,3)
    def span(i,j):
        return dot(np.cross(i-h,j-h),n)/np.maximum(dot(n,n),1.e-15)
    bary=np.stack((span(b,c),span(c,a),span(a,b)),axis=1).clip(0.,1.)
    bary/=np.maximum(.00001,bary.sum(1,keepdims=True))
    weights=np.einsum('ik,ikj->ij',bary,w[idx]).reshape(*s.shape,-1)
    weights=gaussian_filter(weights,(1.44,1.51,.0),mode='nearest')
    # Carry the fabric in one soft arc across the shoulder. Lined edges
    # maintain their section at the top, while the centre compresses.
    soft=gaussian_filter(hits,(2.72,1.73,.0),mode='nearest')
    dist=dot(hits-soft,axis)
    outer=gaussian_filter(np.maximum(.0,dist),(1.24,1.36))
    smoothable=soft+np.maximum(dist*.81,outer)[...,None]*axis
    pulse=smooth(s,.015,.144)*(1.-smooth(s,.897,.987))
    folds=t+.053*np.sin(s*8.45+q*.7)*np.sin(np.pi*t)
    folds+=.012*np.sin(s*14.5-1.9*q+.15)
    roll=.0039*np.cos(3.79*TAU*folds+.57)+.00175*np.cos(6.86*TAU*folds+1.81*s)
    roll+=.0018*np.exp(-((t-.049)/.056)**2)+.0022*np.exp(-((t-.955)/.046)**2)
    fold=.0098+roll*(.57+.43*pulse)
    # The wrap returns into the waist on both sides below the line of the belt.
    fold-=.019*(1.-smooth(s,.012,.048)+smooth(s,.953,.988))
    target=smoothable+fold[...,None]*axis
    target=gaussian_filter1d(target,.69,axis=0,mode='nearest')
    fields,tri=panel(target,pattern(s,.66+.332*t),weights,axis)
    mat=matrix(dense(fields['JOINTS_0'],fields['WEIGHTS_0']))
    fields['POSITION']=np.linalg.solve(mat[:,:,:3],(fields['POSITION']-mat[:,:,3])[...,None])[...,0]
    fields['NORMAL']=unit(np.linalg.solve(mat[:,:,:3],fields['NORMAL'][...,None])[...,0])
    return fields,tri
