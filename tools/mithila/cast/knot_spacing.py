"""Even out the garland across the moving shoulders during all vows."""
import argparse
from scipy.optimize import minimize
from scipy.ndimage import gaussian_filter1d
from wreath_fit import Wreath
from scan import Motion
from surface import CACHE,ART,Source,np,dot,unit


def fit(role,motion,source,stride=11):
    wreath=Wreath(source)
    data=dict(np.load(CACHE/(role+'-wreath.npz')))
    anchor=data['p']*1000.
    count=len(anchor)
    seq=data['seq']
    # Let a sharp change of influence extend across neighbouring flowers.
    mass=np.zeros((count,len(wreath.source.names)),float)
    ids=np.arange(count)
    np.add.at(mass,(ids[:,None],data['j']),data['w'])
    filtered=gaussian_filter1d(mass,1.23,axis=0,mode='wrap')
    target=.81*filtered+.19*mass
    j=np.argsort(-target,axis=1)[:,:4]
    w=np.take_along_axis(target,j,axis=1)
    w/=w.sum(1,keepdims=True)
    names,lookup=np.unique(j,return_inverse=True)
    path=motion.matrices(seq,[wreath.source.names[i] for i in names])
    path[:,:,:,3]*=1000.
    # Keep the true extremes of both shoulder arcs in the constraint set.
    base=wreath.lifts(motion,seq)
    initial=np.einsum('bnij,nj->bni',base[:,:,:,:3],anchor)+base[:,:,:,3]*1000.
    length=lambda q:np.linalg.norm(np.roll(q,-1,axis=1)-q,axis=2)
    original=length(initial)
    select=np.unique(np.r_[np.arange(0,len(seq),stride),original.argmax(0),original.argmin(0)])
    mats=path[select][:,lookup].astype(float)
    axis=unit(np.einsum('bnij,nj->bni',base[select,:,:,:3],wreath.ray))
    low=np.clip(data['depth'][select]+data['delta'][None],2.,36.)
    low=np.nan_to_num(low,nan=11.)
    clearance=np.clip(low-7.,.5,9.)
    # The lower loop sits nearer the sternum than the shoulder peaks.
    target_length=np.mean(original)
    def unpack(v):
        u=v.reshape(count,7)
        p=anchor+u[:,:3]
        raw=w+u[:,3:]/23.
        s=np.maximum(.1,raw.sum(1,keepdims=True))
        return p,raw/s,s
    def evaluate(v):
        p,t,s=unpack(v)
        merged=np.einsum('bnkij,nk->bnij',mats,t)
        q=np.einsum('bnij,nj->bni',merged[:,:,:,:3],p)+merged[:,:,:,3]
        a=np.roll(q,-1,axis=1)-q
        lengths=np.maximum(.001,np.linalg.norm(a,axis=2))
        residual=lengths-target_length
        apart=np.maximum(.0,residual-2.07)
        close=np.minimum(.0,residual+2.46)
        e=apart+close
        denom=np.maximum(.00001,np.sqrt((e**4).sum(0)))
        stress=e*(1.58*e**2/denom+2./len(q))
        objective=np.sum(stress*e)+1.3*np.sum(residual**2)/len(q)
        along=(stress+1.3*residual/len(q))[:,:,None]*(a/lengths[:,:,None])
        dx=np.roll(along,1,axis=1)-along
        change=q-initial[select]
        contact=np.minimum(0.,dot(change,axis)+clearance)
        cost=.13/len(q)
        objective+=cost*np.sum(change**2)+16.*np.sum(contact**2)/len(q)
        dx+=cost*change+16./len(q)*contact[:,:,None]*axis
        dp=np.einsum('bnij,bni->nj',merged[:,:,:,:3],dx)
        position=np.einsum('bnkij,nj->bnki',mats[:,:,:,:,:3],p)+mats[:,:,:,:,3]
        dw=np.einsum('bnki,bni->nk',position,dx)
        delta=p-anchor
        scope=float(len(p))
        objective+=.029*np.sum(delta**2)+32.*np.sum((t-w)**2)
        dp+=.029*delta
        dw+=32.*(t-w)
        curva=np.roll(p,1,0)+np.roll(p,-1,0)-2.*p
        objective+=.096*np.sum(curva**2)
        dp+=.096*(np.roll(curva,1,0)+np.roll(curva,-1,0)-2.*curva)
        dw=(dw-np.sum(dw*t,axis=1,keepdims=True))/s
        return .5*objective,np.column_stack([dp,dw/23.]).ravel()
    length_limit=np.full_like(anchor,8.)
    lower=np.column_stack((-length_limit,-23.*np.minimum(w,.188)))
    upper=np.column_stack((length_limit,23.*np.minimum(1.-w,.188)))
    upper[:,3:][w==0]=0.
    v=minimize(evaluate,np.zeros(count*7),method='L-BFGS-B',jac=True,
               bounds=list(zip(lower.ravel(),upper.ravel())),options={'maxiter':380,'ftol':3.e-9})
    p,w,_=unpack(v.x)
    wreath.j=j
    wreath.w=w
    mats=wreath.lifts(motion,seq)
    posed=np.einsum('bnij,nj->bni',mats[:,:,:,:3],p)+mats[:,:,:,3]*1000.
    print('Frames',len(seq),'extreme samples',len(select),'iterations',v.nit)
    print('Spacing before',np.percentile(original,[0,1,50,99,100]).round(1))
    print('Spacing after',np.percentile(length(posed),[0,1,50,99,100]).round(1))
    data.update(p=p*.001,w=w,j=j)
    np.savez(CACHE/(role+'-even.npz'),**data)


if __name__=='__main__':
    cli=argparse.ArgumentParser()
    cli.add_argument('motion')
    cli.add_argument('--role',default='rama')
    args=cli.parse_args()
    src=Source(CACHE/'fit-cord1.glb' if args.role=='rama' else ART/'promise-bride.glb')
    fit(args.role,Motion(args.motion),src)
