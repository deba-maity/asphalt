"""Bake the seven families at the ford, in Mithila and at the wedding.
Input takes are captured by movement.gd on the two Chapter 1 rigs.
Requires fast-simplification 0.2.0 and the surface.py tools.
"""
from surface import ACTORS, CACHE, Source, Surface, Tracer, np, PIVOT, parts, smooth, unit, dot
from portrait import expression_delta
from scan import Motion
from drape_scan import connected
from visitor_finery import ornaments, waistband
from scipy.spatial import cKDTree
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import connected_components
import fast_simplification
import struct
from pathlib import Path
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'figure'))
from guest_forms import refit
from guest_cuffs import bracelets
from handwork import take_hold, handwork, fingers, fall, soles

NAMES = ('kaikeyi','bharata','dasharatha','sita','lakshmana','vishvamitra','sita')
# Triangles per part, after eliminating the royal regalia.
BUDGET = dict(Face=(3300,957),Skin=(4860,1224),Hair=(830,242),Choli=(2060,719),
              Drape=(2378,966),Sash=(1580,961),JourneyBrocade=(727,192))
TONES = ((.636,.371,.238),(.486,.286,.192),(.557,.339,.236),(.645,.395,.271),
         (.618,.367,.222),(.542,.328,.228),(.672,.417,.284))
TINT = ((1.,.975,.97),(.948,.938,.945),(.963,.952,.907),(.848,.798,.768),
        (.884,.888,.921),(.937,.963,.965),(1.,.989,.962))


def portrait(kind, motion, seq):
    s=Source(ACTORS/(NAMES[kind]+'-head.glb'))
    pr=next(parts(s))[1]
    g=Surface.read(s,pr)
    targets=s.doc['meshes'][0]['extras']['targetNames']
    def shape(key):
        return expression_delta(s,pr['targets'][targets.index(key)]['POSITION'])
    welcome=(.29,.145,.22,.31,.248,.12,.341)[kind]
    g.p=g.p+PIVOT+.06*shape('Breath')+welcome*shape('Welcome')+.29*shape('Smile')
    refit(kind,g)
    neck=motion.matrices(seq,['Head'])[:,0]
    transform=np.broadcast_to(neck[:,None],(4,len(g.p),3,4))
    blink=shape('Blink')@neck[:,:,:3].mean(0).T
    return g,transform,blink


def dress(kind, motion, seq):
    src=Source(ACTORS/(NAMES[kind]+'.glb'))
    names=[src.doc['nodes'][n]['name'] for n in src.doc['skins'][0]['joints']]
    poses=motion.matrices(seq,['pelvis' if n.startswith('TravelHem') else n for n in names])
    take_hold(kind,poses,names)
    for k,pr in parts(src):
        if k not in BUDGET or (k=='Hair' and kind in (1,2)) or k=='JourneyBrocade':continue
        g=Surface.read(src,pr)
        refit(kind,g)
        if k=='Skin' and kind in (0,3,6):
            x,y,z=g.p.T
            throat=(1.-smooth(y,1.515,1.558))*smooth(y,1.433,1.462)*(1.-smooth(abs(x),.074,.117))
            g.p+=np.stack([x*.12*throat,-.023*throat,z*.049*throat],1)
        if k=='Choli':
            x,y,z=g.p.T
            # Overlap the skin by a narrow allowance at the V neck and cuffs.
            distance=np.sqrt(x*x+(.73*z)**2)
            neckline=(1.-smooth(distance,.064,.128))*smooth(y,1.418,1.494)
            cuff=smooth(abs(x),.278,.348)
            g.p+=np.stack([np.sign(x)*cuff*.029-x*neckline*.19,.017*neckline,-z*neckline*.096],1)
            g.p+=g.n*(.0016+.0081*cuff[:,None])
        if kind==1 and k=='Drape':
            # The traveller's bare ankle stops above the daily length of this
            # wrap. Carry its full border down to meet his heel, as a long dhoti.
            g.p[:,1]-=.159*(1.-smooth(g.p[:,1],.285,.928))
        a=pr['attributes']
        j=src.array(a['JOINTS_0']).astype(int)
        w=src.array(a['WEIGHTS_0'])
        m=np.einsum('bnkij,nk->bnij',poses[:,j],w)
        if k in ('Skin','Choli'):
            g,m=weld(g,m)
        if k in ('Choli','Drape'):
            islands=connected(g)
            for island in np.unique(islands):
                mask=(islands==island)
                if mask.sum()<20:continue
                select=g.tri[mask[g.tri[:,0]]]
                idx,faces=np.unique(select,return_inverse=True)
                name='Sash' if k=='Drape' and g.p[idx,1].max()>1.18 else k
                piece=Surface(g.p[idx],g.n[idx],g.uv[idx],faces.reshape(-1,3).astype('i'))
                yield name,piece,m[:,idx],np.zeros_like(piece.p)
        else:
            yield k,g,m,np.zeros_like(g.p)
    yield 'Face',*portrait(kind,motion,seq)


def weld(g,m):
    # The guest skin and blouse have no baked UV albedo, so UV cuts can be
    # joined before simplifying. Each shared point gets identical bone weights.
    size=len(g.p)
    pairs=cKDTree(g.p).query_pairs(.00019,output_type='ndarray')
    graph=csr_matrix((np.ones(len(pairs)),pairs.T),shape=(size,size))
    count,idx=connected_components(graph,directed=False)
    first=np.full(count,size)
    np.minimum.at(first,idx,np.arange(size))
    faces=idx[g.tri]
    keep=(faces!=np.roll(faces,1,axis=1)).all(1)
    normal=np.zeros((count,3))
    np.add.at(normal,idx,g.n)
    mesh=Surface(g.p[first],unit(normal),g.uv[first],faces[keep].astype('i'))
    return mesh,m[:,first]


def reduce_mesh(g, total):
    if total>=len(g.tri):
        idx=np.arange(len(g.p))[:,None]
        return g.p,g.tri,idx,np.ones_like(idx,dtype='f')
    pos,tri=fast_simplification.simplify(g.p.astype('d'),g.tri.copy(),target_count=total)
    # Recover skinning transforms in rest space using the closest triangle on
    # the same island. Do this once for all four samples to preserve continuity.
    q=cKDTree(g.p[g.tri].mean(1)).query(pos,k=16)[1]
    a,b,c=(g.p[g.tri[q,i]] for i in range(3))
    l,r=b-a,c-a
    d=pos[:,None]-a
    ll,rr,lr=dot(l,l),dot(r,r),dot(l,r)
    dl,dr=dot(d,l),dot(d,r)
    denom=np.maximum(ll*rr-lr*lr,1e-22)
    s=(dl*rr-dr*lr)/denom
    t=(dr*ll-dl*lr)/denom
    w=np.maximum(np.stack((1-s-t,s,t),2),0.)
    w/=w.sum(2,keepdims=True)
    residual=d-w[:,:,1:2]*l-w[:,:,2:3]*r
    i=np.arange(len(pos)),dot(residual,residual).argmin(1)
    return pos,tri,g.tri[q[i]],w[i]


def pigment(k,kind):
    return {
        'Skin':(np.array(TONES[kind])*TINT[kind],0),
        'Face':(TINT[kind],1),
        'Hair':((.216,.176,.143) if kind in [2,5] else (.081,.045,.035),2),
        'Sash':((1.,.97,.95),5),
        'Choli':((.869,.862,.851),6),
        'Drape':((1.,.966,.948),7),
        'JourneyBrocade':((.813,.778,.729),6)
    }[k]


def gesture(kind,rest,pose):
    # Preserve elbow and upper-arm placement while opening the wrist slightly
    # for a heavier garment. Both render distances share these corrections.
    x=rest[:,0]
    right=smooth(-x,.427,.654)
    fingers(kind,rest,pose)
    if kind==3:
        # Palms come together at the midline. Splay the wrists and roll the
        # inward pointing thumb pad up to the other hand without crossing it.
        # Start the greeting in front of the ribcage so intermediate
        # frames cannot cut diagonally through the shoulder wrap.
        pose[0,:,2]+=.122*smooth(abs(x),.25,.661)
        pose[1:,:,2]+=.033*smooth(abs(x),.31,.616)[None,:]
        for k in (1,2,3):
            side=np.sign(x)
            gap=side*pose[k,:,0]
            pressure=smooth(abs(x),.601,.695)
            inward=np.minimum(gap,0.)
            pose[k,:,2]+=.42*inward*pressure
            contact=.5*(gap+np.sqrt(gap*gap+.000019))+.00063
            pose[k,:,0]+=side*pressure*(contact-gap)
    if kind==4:
        pose[:,:,0]+=.014*smooth(x,.427,.654)
    if kind==5:
        pose[:,:,0]-=.014*right



def arrange(kind,data,lod):
    batches=[]
    rest=[]
    base=0
    for k,g,m,blink in data:
        count=BUDGET[k][lod]
        if k=='Drape' and kind in (4,5):
            count=round(count*len(g.tri)/4631)
        if not count:continue
        pos,tri,ix,w=reduce_mesh(g,count)
        nn=unit(np.einsum('ikj,ik->ij',g.n[ix],w))
        uv=np.einsum('ikj,ik->ij',g.uv[ix],w)
        eyelid=np.einsum('ikj,ik->ij',blink[ix],w)
        matrices=np.einsum('bikjl,ik->bijl',m[:,ix],w)
        p=np.einsum('bnij,nj->bni',matrices[:,:,:,:3],pos)+matrices[:,:,:,3]
        if k=='Skin':gesture(kind,pos,p)
        if k=='Face':head=matrices[:,0]
        n=unit(np.einsum('bnij,nj->bni',matrices[:,:,:,:3],nn))
        if k=='Skin':soles(kind,pos,nn,p,n)
        if k=='Sash':
            # Leave air between the shoulder sash and the fitted upper layer.
            swell=unit(pos-np.array([.0,1.368,-.006]))
            p+=swell*(.005+.009*lod)
            p[:,:,2]+=.009*np.sign(pos[:,2])*smooth(abs(pos[:,2]),.025,.092)
            n=np.where(dot(n,swell)[...,None]<0.,-n,n)
        if k=='Drape':
            p[:,:,1]-=.042*smooth(p[:,:,1],.828,.984)
            tuck=smooth(p[:,:,1],.857,.971)
            p[:,:,0]*=1.-.129*tuck
            p[:,:,2]*=1.-.187*tuck
        if k=='Drape':
            fall(kind,p,n)
        if k=='Choli':
            p[:,:,1]-=.027*(1.-smooth(pos[:,1],.977,1.154))
        color,tag=pigment(k,kind)
        palette=np.tile([*color,tag/8],(len(pos),1))
        rest.append(pos)
        batches.append((p,n,uv,palette,eyelid,tri+base))
        base+=len(pos)
    support=(np.concatenate(rest),np.concatenate([b[0] for b in batches],1),np.concatenate([b[-1] for b in batches]))
    surface_tags=np.concatenate([piece[3][:,3] for piece in batches])
    p,n,tri,uv,rgb=waistband(kind,lod,*support)
    p[:,:,2]*=.955-.077*smooth(-p[:,:,2],.0,.168)
    p[:,:,0]*=.974
    palette=np.column_stack((rgb,np.full(len(rgb),1.)))
    rest.append(p[0])
    batches.append((p,n,uv,palette,np.zeros_like(p[0]),tri+base))
    base+=len(rgb)
    portrait=None
    if kind in (4,6):
        face=surface_tags==1/8
        portrait=Tracer(support[0][support[2][face[support[2]].all(1)]])
    details=list(ornaments(kind,lod,head,*support,portrait))
    if not lod:
        details.extend(bracelets(kind,*support,surface_tags))
    details.extend(handwork(kind,lod))
    for pos,p,n,tri,color,tag in details:
        uv=np.zeros((len(pos),2))
        if tag==8:uv[:]=(.431,.527)
        palette=np.full((len(pos),4),tag/8)
        palette[:,:3]=color
        rest.append(pos)
        batches.append((p,n,uv,palette,np.zeros_like(pos),tri+base))
        base+=len(pos)
    result=[np.concatenate(arr,axis=int(i<2)) for i,arr in enumerate(zip(*batches))]
    return np.concatenate(rest),*result


def assembly(kind,data,lod):
    rest,p,n,uv,palette,blink,tri=arrange(kind,data,lod)
    # Masks for the walking layer. Blend the pleated centre across
    # both knees but keep individual feet and anklets on their own phase.
    sx,sy,sz=p[0].T
    cloth=(palette[:,3]==7/8)
    leg=(sy<1.01)&(cloth|((palette[:,3]==0)&(rest[:,1]<1.06)))
    left=smooth(sx,-.104,.104) if kind not in (4,5) else smooth(sx,-.041,.041)
    left=np.where(cloth,left,rest[:,0]>0.)
    shin=leg*(1.-smooth(sy,.079,.998))
    split=np.where(cloth,.965 if kind in (4,5) else .657,1.)
    arm=(palette[:,3]==0)&(abs(rest[:,0])>.291)
    arm|=(palette[:,3]==4/8)&(abs(rest[:,0])>.595)&(rest[:,1]>1.31)
    free=arm*smooth(abs(rest[:,0]),.367,.726)
    if kind in (0,1,2,4):
        free*=0.
    elif kind==5:
        free*=rest[:,0]<0.
    elif kind==6:
        free*=rest[:,0]>0.
    # The compatibility renderer can drop the fourth custom attribute.
    # Encode two signed masks above the material's ordinary UV range.
    # Exactly one of free and shin can be non-zero for any given vertex.
    assert not np.any(free*shin)
    assert uv.min()>-7.99 and uv.max()<7.99
    uv=uv+16.*np.rint(127.*np.column_stack((left,shin*split-free)))
    occ=np.zeros(len(p[0]))
    for frame in (0,2):
        rays=Tracer(p[frame,tri])
        occ+=.5*rays.irradiance(p[frame],n[frame],36,.131,lift=.0014,cache=False)[:,0]
    palette[:,:3]*=(.56+.44*occ[:,None])
    # Average the centre samples for diffuse response, keeping the original and
    # final normal as endpoints of a quadratic Bezier.
    def oct_encode(v):
        v=v/np.maximum(abs(v).sum(1,keepdims=True),1e-9)
        xy=np.where(v[:,2:]>=0,v[:,:2],(1.-abs(v[:,1::-1]))*np.sign(v[:,:2]+1e-12))
        # Keep normal data in the low 16 bits. WebGL compatibility instancing
        # can supply a constant one for the unused fourth half-float component.
        encoded=np.clip(np.rint(xy*127.+128.),1,255)
        return (encoded[:,0]+256.*encoded[:,1]).astype('<f')
    center=unit(n[1]+n[2]-.5*(n[0]+n[3]))
    normals=np.column_stack((oct_encode(center),oct_encode(n[3])))
    # The two exact 24-bit integers in UV2 also hold the signed local eyelid
    # offset. Allocate seven bits to vertical travel and five to depth.
    bx,by,bz=np.rint(blink.T*np.array([[3450.],[4700.],[2400.]])).astype(int)
    lid=(bx.clip(-8,7)+8)+16*(by.clip(-64,63)+64)+2048*(bz.clip(-16,15)+16)
    normals+=65536.*np.column_stack((lid%256,lid//256))
    x,y,z=(rest-PIVOT).T
    # Blend the old portrait albedo into the tint of this guest's neck.
    # Use the spare components in the three existing motion channels.
    seam=(1.-smooth(y,-.015,.012))*(1.-smooth(z,.054,.085))
    tone=TONES[kind]
    join=np.column_stack([1.-seam,np.full_like(x,tone[0]),np.full_like(x,tone[1])])
    assert np.isfinite(p).all() and np.isfinite(palette).all()
    print(kind,lod,len(p[0]),len(tri),'triangles')
    return b''.join([struct.pack('<II',len(p[0]),tri.size),
        *(a.astype('<f').tobytes() for a in [p[0],n[0],uv,palette]),
        *(np.column_stack((p[i+1]-p[0],join[:,i])).astype('<f2').tobytes() for i in range(3)),
        normals.tobytes(),tri[:,[0,2,1]].astype('<i').tobytes()])


def bake():
    for kind in range(len(NAMES)):
        motion=Motion('company-'+('malini' if kind in (0,3,6) else 'lakshmana'))
        seq=np.flatnonzero([s[1]==str(kind) for s in motion.samples])
        assert len(seq)==4
        data=list(dress(kind,motion,seq))
        (CACHE/f'guest-{kind}.bin').write_bytes(b''.join(assembly(kind,data,lod) for lod in [0,1]))


if __name__=='__main__':bake()
