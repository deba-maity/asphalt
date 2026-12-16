"""Sari cut on the bias. The tied waist follows the blouse while the pleats
and selvedge use two rows of supports driven in the final performed pose."""
from hip_silk import *
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d


def supports(src,b):
    skin=b.doc['skins'][0]
    joints=skin['joints']
    nodes=b.doc['nodes']
    names=[nodes[j]['name'] for j in joints]
    bind=src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    hip=names.index('pelvis')
    socket=nodes[joints[hip]]
    frames=list(bind)
    start=len(joints)
    for band,height,width,depth in [('Hem',.131,.264,.214),('Knee',.545,.239,.191)]:
        for i in range(8):
            name='Sari'+band+str(i)
            rest=np.eye(4)
            ang=i*TAU/8.
            rest[:3,3]=[width*np.sin(ang),height,depth*np.cos(ang)-.014]
            matrix=bind[hip]@rest
            socket['children'].append(len(nodes))
            joints.append(len(nodes))
            nodes.append(dict(name=name,matrix=matrix.T.ravel().tolist()))
            frames.append(np.linalg.inv(rest))
    skin['inverseBindMatrices']=b.array(np.array(frames).transpose(0,2,1).reshape(-1,16),'MAT4')
    return start


def cut(src,b,shirt):
    start=supports(src,b)
    v,u=grid(42,161)
    theta=(u-.5)*TAU
    # A straight middle fold and two uneven returns on the front.
    # Keep the two copies of the back seam positionally identical.
    wave=np.sin(np.pi*v)
    a=theta+.038*np.sin(theta*3.0+.63+2.1*v)*wave+.031*np.sin(6.9*v)
    drape=1.-smooth(abs(theta),.32,.91)
    rise=.092+.019*(.5+.5*np.cos(theta*2.))+.004*np.sin(7.*theta)
    rise+=.004*np.cos(12.*a)
    top=1.106-.009*np.cos(theta-.17)+.0014*np.sin(3.*theta)
    h=rise+v*(top-rise)
    def profile(vals):
        return PchipInterpolator([.073,.142,.365,.61,.78,.914,.985,1.041,1.102,1.121],vals)(h)
    width=profile([.278,.271,.257,.235,.224,.223,.211,.184,.157,.149])
    depth=profile([.216,.208,.192,.184,.186,.178,.151,.136,.105,.095])
    centre=profile([-.014,-.014,-.014,-.015,-.014,-.013,-.011,.009,.042,.049])
    direction=np.stack([np.sin(theta),.0*u,np.cos(theta)],axis=-1)
    p=np.stack([width*np.sin(theta),h,centre+depth*np.cos(theta)],axis=-1)
    # Broad ripples are broken up by smaller folds descending from the hip.
    phase=14.*a+.69*np.sin(3.*a+.39*v)+.53*np.sin(5.*a+v*2.4)
    fold=np.sin(phase)*.0086+.0048*np.cos(21.*a-v*1.74)
    fold+=.0032*np.sin(7.*theta+v*2.82)*np.cos(3.*a-.347*v)
    tuck=np.sin(33.*a+.29*np.cos(8.*a+v))*.012+.0047*np.sin(17.*a-.34)
    tuck+=.008+.003*np.cos(14.*a-2.1*v)
    cloth=(fold*(1.-drape)+tuck*drape)*(.82+.18*wave)*(1.-smooth(v,.79,.979))
    p+=direction*cloth[:,:,None]
    # At the waist the upper garment is strongly asymmetric. Shape the
    # last few rows on the actual blouse instead of a nominal cylinder.
    t=smooth(h,.972,1.102)
    origin=p.copy()
    origin[:,:,0]=.0
    origin[:,:,2]=centre
    trace=Tracer(shirt.cloud())
    polar=unit(p-origin)
    rad=.266-trace.first((origin+.266*polar).reshape(-1,3),-polar.reshape(-1,3),.264).reshape(u.shape)
    use=t>.0
    rad=gaussian_filter1d(rad,1.38,axis=1,mode='wrap')
    push=.0132+.006*smooth(h,1.002,1.057)-.0096*smooth(h,1.068,1.109)
    # A rolled, finished upper edge and a slight gather beneath it.
    push+=.004*np.exp(-((v-.937)/.048)**2)*np.cos(13.*theta-v*1.46)
    push+=.0039*np.exp(-((v-.978)/.014)**2)
    fitted=origin+polar*(rad+push)[:,:,None]
    p=mix(p,fitted,t)
    p[:,-1]=p[:,0]
    # Two adjacent angles per row, four weights at most. Avoid independent
    # twists of the ankles or toe joints at the bottom of the garment.
    weights=np.zeros((*v.shape,start+16))
    angle=theta*8./TAU
    preceding=np.floor(angle).astype(int)
    fraction=angle-preceding
    cross=smooth(h,.122,.577)
    hip=smooth(h,.546,1.008)
    for i in range(8):
        f=(preceding%8==i)*(1.-fraction)+((preceding+1)%8==i)*fraction
        weights[:,:,start+i]=(1.-cross)*(1.-hip)*f
        weights[:,:,start+8+i]=cross*(1.-hip)*f
    spine=.496*smooth(h,.972,1.117)
    weights[:,:,1]=hip*(1.-spine)
    weights[:,:,2]=hip*spine
    fields,tri=panel(p,pattern(u,.008+.63*v),weights,direction)
    n=fields['NORMAL'].reshape(*v.shape,3)
    n[:,0]=n[:,-1]=unit(n[:,0]+n[:,-1])
    return fields,tri
