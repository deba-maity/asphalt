"""Wind an ascending coil with a supported lower turn and an untwisted hood."""
import numpy as np
from atelier import norm
from locks import sample


def smooth(y,sigma):
    n=int(np.ceil(4*sigma))
    w=np.exp(-.5*(np.arange(-n,n+1)/sigma)**2)
    return np.convolve(np.pad(y,n,mode='edge'),w/w.sum(),mode='valid')


def stack():
    t=np.linspace(.0,1.,413)
    q=5.64*np.pi*t-.411*np.pi
    end=1.-.361*t
    radius=.07148*np.minimum(.043+6.181*t,1.)*(1.+.056*np.sin(np.pi*t))
    radius=smooth(radius,3.71)
    xz=np.column_stack([.463*end*np.sin(q),.352*end*np.cos(q)])
    # On the second and third turns the ventral side rests against the
    # outside of its previous turn. Include the taper when finding height.
    height=radius.copy()
    for i in range(61,len(t)):
        dist=np.sum((xz[:i-56]-xz[i])**2,axis=1)
        support=(radius[:i-56]+radius[i]+.00037)**2-dist
        ok=support>0.
        if np.any(ok):
            h=height[:i-56][ok]+np.sqrt(support[ok])
            height[i]=max(height[i],h.max())
    height=smooth(height,6.9)
    # Lift gently clear before the turn into the neck.
    height+=.062*np.clip((np.arange(len(t))-366.)/46.,0.,1.)**2.53
    for i in range(61,len(t)):
        dist=np.sum((xz[:i-56]-xz[i])**2,axis=1)
        support=(radius[:i-56]+radius[i]+.00021)**2-dist
        ok=support>0.
        if np.any(ok):
            h=height[:i-56][ok]+np.sqrt(support[ok])
            height[i]=max(height[i],h.max())
    height=np.maximum(height,radius)
    spine=np.column_stack([xz[:,0],height,xz[:,1]])
    return spine,radius


def binding():
    # A second route for the same rings of scales. The upper turn ends
    # under the original hood, leaving its bones and tongue untouched.
    t=np.linspace(.0,1.,413)
    a=2.*np.pi*(3.79*(t-1.)+.09)
    width=.625-.089*t
    radius=.07148*np.minimum(.043+6.181*t,1.)
    return np.column_stack([width*np.cos(a), .304+.254*np.sin(a), 2.075*t-1.09]),radius


def wind(bound=False):
    spine,radius=binding() if bound else stack()
    pivot=spine[-1].copy()
    trail=np.column_stack([spine-pivot,radius,radius])
    knots=np.array([trail[-9],trail[-1],[-.063,.054,.034,.071,.067],
                    [-.104,.135,.038,.068,.061],[-.149,.232,.012,.071,.061],
                    [-.164,.323,.002,.094,.065],[-.161,.414,.009,.164,.064],
                    [-.142,.492,.031,.213,.059],[-.124,.552,.054,.19,.055],
                    [-.117,.61,.096,.077,.05],[-.112,.646,.151,.029,.027]])
    line=np.concatenate([trail,sample(knots,np.linspace(.1,.9,121)[1:])])
    center=line[:,:3]
    for i in range(3):
        center[385:527,i]=smooth(center[366:,i],5.1)[19:161]
    tangent=norm(np.gradient(center,axis=0))
    u=np.zeros_like(center)
    prev=np.array([1,0,0.])
    for j in reversed(range(len(line))):
        vec=prev-np.dot(prev,tangent[j])*tangent[j]
        prev=vec/np.linalg.norm(vec)
        u[j]=prev
    v=norm(np.cross(tangent,u))
    angle=2*np.pi*np.arange(84)[None,:,None]/84.
    offset=u[:,None,:]*np.cos(angle)*line[:,None,3:4]+v[:,None,:]*np.sin(angle)*line[:,None,4:]
    p=center[:,None,:]+offset
    hood=np.clip((center[:,1,None]-.291)/.17,0.,1.)
    curve=hood*np.clip(abs(offset[:,:,0])/.163,0.,1.)**2
    p[:,:,2]+=curve*.025
    p[:,:,1]+=curve*.014
    # A small flat contact band along the lower turn.
    p[:,:,1]=np.maximum(.0,p[:,:,1]+pivot[1]-.0016)-pivot[1]
    return pivot,center,p,offset


def check(samples=105):
    from atelier import Model, models
    from clipcheck import table
    m=Model(models/'Serpent.glb')
    mesh=m.j['nodes'][m.nameid('Serpent mantle')]
    prim=m.j['meshes'][mesh['mesh']]['primitives'][0]
    a=prim['attributes']
    joints=m.arr(a['JOINTS_0'])
    wt=m.arr(a['WEIGHTS_0'])
    v=m.arr(a['POSITION'])
    sk=m.j['skins'][mesh['skin']]
    inv=m.arr(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    w=table(m,np.linspace(.0,5.2,samples),world_space=True)
    if np.any((joints[:,:2]!=[0,1])&(wt[:,:2]>0)) or np.any(wt[:,2:]!=0):
        raise ValueError('Unexpected hood influences')
    j0,j1=sk['joints']
    base,neck=w[j0]@inv[0],w[j1]@inv[1]
    bind=np.column_stack([v,np.ones(len(v))])
    for i in range(samples):
        posed=(bind@base[i,:3].T)*wt[:,:1]+(bind@neck[i,:3].T)*wt[:,1:2]
        p=posed.reshape(-1,85,3)[:,:84]
        if i==0:
            pad=np.abs(p[:,:,1])<.00001
            rest=p[pad]
        if not len(rest) or p[:,:,1].min()<-.00001 or np.max(abs(p[pad]-rest))>.00001:
            raise ValueError(('Sole',i))
        du=np.gradient(p,axis=0)
        dv=np.roll(p,-1,axis=1)-np.roll(p,1,axis=1)
        if np.min(np.sum(np.cross(dv,du)*(p-p.mean(1,keepdims=True)),axis=2))<=0.:
            raise ValueError(('Inward fold',i))
    print(samples,'samples,',len(rest),'planted, no inward section folds')


if __name__=='__main__':
    check()
