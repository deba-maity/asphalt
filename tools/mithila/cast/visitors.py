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
from guest_forms import refit, fall_of_cloth, warp
from guest_cuffs import bracelets
from handwork import take_hold, handwork, fingers, fall, soles

NAMES = ('kaikeyi','bharata','dasharatha','sita','lakshmana','vishvamitra','sita')
# Triangles per part, after eliminating the royal regalia.
BUDGET = dict(Face=(3300,957),Skin=(6410,1480),Hair=(830,242),Choli=(2060,719),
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



def pleated_wrap(kind,lod):
    """A continuous, calf-length fall for the five long guest costumes.

    The four work poses share a tucked waist. The movement shader takes
    care of the two walking phases, so both detail levels need the same
    outline, hem height and left/right mask.
    """
    male = kind in (1,2)
    columns,rows = (40,12) if lod else (80,17)
    u,h = np.meshgrid(np.linspace(0.,1.,columns+1), np.linspace(0.,1.,rows))
    # Keep the texture seam behind the calves. Tight folds in front and
    # longer, shallower flutes behind are a single connected surface.
    a = (u-.5)*2.*np.pi
    edge = .039+.011*np.cos(3*a+.4*kind)+.013*np.cos(a)
    if not male:
        # The vendor has a long, crossed edge. The woman carrying an
        # offering has one foot clear and the caller has a shorter wrap.
        rise,tilt={0:(.065,.009),3:(.087,-.021),6:(.115,.013)}[kind]
        edge=rise+.022*np.cos(a)+tilt*np.sin(a)+.006*np.cos(5.*a+kind)
    y = edge+(.946-edge)*h
    width = np.interp(h,[0.,.18,.42,.64,.81,.92,1.],
                      [.252,.237,.217,.215,.217,.201,.169] if male else
                      {0:[.216,.207,.202,.207,.212,.191,.164],
                       3:[.206,.186,.198,.209,.208,.193,.164],
                       6:[.211,.201,.188,.196,.206,.188,.164]}[kind])
    depth = np.interp(h,[0.,.16,.34,.59,.77,.92,1.],
                      [.222,.209,.182,.176,.179,.165,.142])
    if not male:
        depth-=np.interp(h,[0.,.15,.40,.61,.85],[.044,.041,.033,.012,0.])
    theta = a+.135*(1.-h)**2*np.cos(a+kind)
    pinch = np.exp(-(a/.47)**2)
    t = 16*theta+.7*np.sin(4*h+kind)+.31*np.sin(5*a)
    rib = (.0078+.006*pinch)*np.sin(t)+.0031*np.cos(9*theta-2.8*h)
    if not male:
        sign=1. if kind==3 else -1.
        fold=theta-.14*sign*(1.-h)
        rib+=.0071*pinch*np.sin(24.*fold+1.23*h)
        radial=np.exp(-((a-1.13*sign)/.77)**2-((h-.63)/.23)**2)
        rib+=.0064*radial*np.cos(30.*h-6.*sign*a)
    rib *= .85+.23*(1.-h)
    x = (width+rib)*np.sin(a)
    z = (depth+rib)*np.cos(a) - .013 + .013*pinch
    pos = np.stack((x,y,z),2)
    dv,du = np.gradient(pos,axis=(0,1))
    du[:,0] = du[:,-1] = pos[:,1]-pos[:,-2]
    normal = unit(np.cross(du,dv))
    indices = np.arange(pos.size//3).reshape(rows,columns+1)
    base = indices[:-1,:-1].ravel()
    next_row = base+columns+1
    tri = np.stack((base,base+1,next_row,base+1,next_row+1,next_row),1).reshape(-1,3)
    uv = np.stack((u,h),2)
    return pos.reshape(-1,3), normal.reshape(-1,3), uv.reshape(-1,2), tri


def round_joints(k,rest,p,n,tri):
    # Smooth in posed space. Restrict the relaxation to the shoulders,
    # sleeves and elbows, keeping fingertips on their measured grips.
    x,y,z = rest.T
    arm = smooth(abs(x),.108,.22)*(1.-smooth(abs(x),.531,.663))*smooth(y,1.17,1.34)
    joint = (np.exp(-((abs(x)-.252)/.113)**2)+.74*np.exp(-((abs(x)-.497)/.075)**2))*arm
    edges = np.concatenate((tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]))
    pairs = np.concatenate((edges,edges[:,::-1]))
    edges,count = np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
    joint[np.unique(edges[count==1])] *= .25
    i,j = pairs.T
    graph = csr_matrix((1./np.bincount(i,minlength=len(x))[i],(i,j)),shape=(len(x),len(x)))
    for q,axis in zip(p,n):
        for _ in range(5):
            q += .398*joint[:,None]*(graph@q-q)
        # Retain the volume of the outer deltoid after the contact solve.
        q += axis*joint[:,None]*(.0036 if k=='Skin' else .0024)
        a,b,c = q[tri].transpose(1,0,2)
        side = np.cross(b-a,c-a)
        local = np.zeros_like(q)
        for col in tri.T:
            np.add.at(local,col,side)
        local = unit(local)
        local[dot(local,axis)<0.] *= -1.
        axis[:] = unit(axis+1.7*joint[:,None]*local)


def shoulder_silk(kind,lod,rest,p,tri,tags):
    """Lay a strip of pleated cloth over each of the four posed torsos."""
    from scipy.interpolate import PchipInterpolator
    from scipy.ndimage import gaussian_filter, maximum_filter
    from visitor_finery import lattice
    rows, width = (38,8) if lod else (63,14)
    v,t = np.meshgrid(np.linspace(0.,1.,width),np.linspace(0.,1.,rows))
    broad = kind in (1,2,4,5)
    # The strip passes through the waistband, over the clavicle, then
    # down to the opposite side of the same tuck. Unwrap across the fold.
    along = [0.,.08,.21,.335,.417,.5,.583,.665,.79,.92,1.]
    profile = PchipInterpolator(along,[
        (-.096,.925,.084),(-.086,1.042,.109),(.018,1.22,.139),
        (.104,1.363,.129),(.148,1.426,.087),(.153,1.477,-.006),
        (.138,1.419,-.101),(.093,1.34,-.124),(.014,1.20,-.128),
        (-.089,1.052,-.131),(-.107,.931,-.118)])
    base = profile(t)
    crown = np.exp(-((t-.5)/.115)**2)
    offset = (v-.5)*(.126 if broad else .139)*(1.-.278*crown)
    base[:,:,0] += offset-.012*crown
    base[:,:,1] -= .026*crown*smooth(v,.38,1.)
    base[:,:,1] -= .47*offset*np.sin(t*2.*np.pi)**2
    theta = PchipInterpolator([0.,.333,.414,.5,.581,.67,1.],
                               [0.,.0,.38,np.pi*.5,np.pi-.38,np.pi,np.pi])(t)
    direction = np.stack((np.zeros_like(t),np.sin(theta),np.cos(theta)),2)
    torso = (abs(rest[:,0])<.369)&(rest[:,1]>.762)&(rest[:,1]<1.574)
    # Braids and the necklace lie over the cloth. Keep them out of the
    # surface traced for the underlying shoulder.
    torso &= np.isin(tags,[0.,6/8])
    body = tri[torso[tri].all(1)]
    normals,poses = [],[]
    for actor in p:
        q = base.copy()
        # Follow the lean and translation of the body before projecting
        # along the changing normal. Arms, heads and props stay separate.
        sample = actor[torso & (rest[:,1]>1.318) & (abs(rest[:,0])<.172)]
        sway = np.clip(.5*(sample[:,0].min()+sample[:,0].max()),-.057,.057)
        q[:,:,0] += sway*smooth(q[:,:,1],.952,1.392)
        origin = q+.133*direction
        depth = Tracer(actor[body]).first(origin.reshape(-1,3),-direction.reshape(-1,3),.232)
        shift = .133-depth.reshape(t.shape)
        shift = np.where(shift<-.082,-.014,shift)
        shift = np.clip(shift,-.043,.111)
        smooth_shift = gaussian_filter(maximum_filter(shift,size=(3,3)),(.97,1.03))
        pleat = .0031*np.sin(21*v+1.55*np.sin(8*t)) + .0017*np.cos(35*v+4*t)
        outer = np.maximum(shift+.006, smooth_shift+.007+pleat)
        outer += .019*np.exp(-((t-.378)/.087)**2)
        if kind in (0,3,6):
            outer += .011*np.exp(-((t-.302)/.073)**2)+.006*crown
        outer -= .006*crown*smooth(v,.52,1.)
        outer -= .017*(1.-smooth(np.minimum(t,1.-t),.0,.072))
        q += direction*outer[:,:,None]
        q[:,:,1] -= crown*.009*smooth(v,.5,1.)
        q = gaussian_filter(q,(.59,.58,0.))
        axis = unit(np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)))
        poses.append(q.reshape(-1,3))
        normals.append(axis.reshape(-1,3))
    uv = np.stack((t,v),2).reshape(-1,2)
    return np.asarray(poses),np.asarray(normals),lattice(rows,width,False),uv


def trim_sleeves(kind,lod,batches,rest,base,data):
    """Roll the two sleeve edges around the same arm that holds the prop."""
    from visitor_finery import lattice
    source = next((row for row in data if row[0]=='Choli' and len(row[1].p)>400),None)
    if source is None:
        return base
    _,shirt,matrices,_ = source
    steps = 15 if lod else 26
    for s in (-1,1):
        transforms = matrices[:,np.argmax(shirt.p[:,0]*s)]
        ring,normals = [],[]
        for frame,tm in enumerate(transforms):
            centre = tm@np.array((s*.369,1.445,-.01,1.))
            axis = unit(s*tm[:,0])
            up = unit(tm[:,1])
            across = unit(np.cross(axis,up))
            for original,(p,n,uv,palette,blink,tri) in zip(rest,batches):
                tag=round(palette[0,3]*8.)
                if tag not in (0,6):
                    continue
                reach=original[:,0]*s
                w=smooth(reach,.292,.354)*(1.-smooth(reach,.415,.476))
                mask=w>0.
                if not np.any(mask):
                    continue
                v=p[frame,mask]-centre
                projection=v@axis
                radial=unit(v-projection[:,None]*axis)
                if tag==6:
                    radius=.057+.009*(1.-smooth(reach[mask],.315,.384))
                    projection=np.clip(projection,-.12,.018)
                else:
                    radius=np.clip(np.linalg.norm(v-projection[:,None]*axis,axis=1),.043,.051)
                target=centre+projection[:,None]*axis+radius[:,None]*radial
                p[frame,mask]+=(target-p[frame,mask])*w[mask,None]
                n[frame,mask]=unit(n[frame,mask]+radial*w[mask,None])
            a=np.linspace(.0,2.*np.pi,steps+1)[:,None]
            radial=up*np.cos(a)+across*np.sin(a)
            profile=[(-.017,.062),(-.013,.066),(-.008,.065),(.009,.063),(.015,.065),(.019,.062),(.019,.039)]
            band=np.stack([centre+axis*h+radial*r for h,r in profile])
            ring.append(band.reshape(-1,3))
            normal=unit(np.cross(np.gradient(band,axis=1),np.gradient(band,axis=0)))
            normals.append(normal.reshape(-1,3))
        rgb=np.repeat(np.asarray([(.69,.33,.081),(.99,.74,.31),(.83,.45,.109),
                                 (.86,.47,.128),(.99,.76,.283),(.74,.358,.089),(.49,.221,.07)]),steps+1,0)
        colour=np.column_stack((rgb,np.full(len(rgb),.5)))
        tri=lattice(len(profile),steps+1,False)
        rest.append(ring[0])
        batches.append((np.asarray(ring),np.asarray(normals),np.zeros((len(rgb),2)),
                        colour,np.zeros_like(ring[0]),tri+base))
        base+=len(rgb)
    return base


def arrange(kind,data,lod):
    batches=[]
    rest=[]
    base=0
    for k,g,m,blink in data:
        count=BUDGET[k][lod]
        if k=='Sash' or (k=='Choli' and len(g.p)<100):
            continue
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
        if k=='Hair' and kind in (0,3,6):
            p[:,:,2]-=.035*(1.-smooth(pos[:,1],1.342,1.591))
        if k=='Face':head=matrices[:,0]
        n=unit(np.einsum('bnij,nj->bni',matrices[:,:,:,:3],nn))
        if k=='Skin':soles(kind,pos,nn,p,n)
        if k in ('Skin','Choli'):
            round_joints(k,pos,p,n,tri)
        if k=='Drape' and kind not in (4,5):
            pos,nn,uv,tri = pleated_wrap(kind,lod)
            p = np.repeat(pos[None],4,axis=0)
            n = np.repeat(nn[None],4,axis=0)
            eyelid = np.zeros_like(pos)
        elif k=='Drape':
            p[:,:,1]-=.042*smooth(p[:,:,1],.828,.984)
            tuck=smooth(p[:,:,1],.857,.971)
            p[:,:,0]*=1.-.129*tuck
            p[:,:,2]*=1.-.187*tuck
            fall(kind,p,n)
        if k=='Choli':
            p[:,:,1]-=.027*(1.-smooth(pos[:,1],.977,1.154))
        color,tag=pigment(k,kind)
        palette=np.tile([*color,tag/8],(len(pos),1))
        rest.append(pos)
        batches.append((p,n,uv,palette,eyelid,tri+base))
        base+=len(pos)
    base=trim_sleeves(kind,lod,batches,rest,base,data)
    support=(np.concatenate(rest),np.concatenate([b[0] for b in batches],1),np.concatenate([b[-1] for b in batches]))
    p,n,tri,uv = shoulder_silk(kind,lod,*support,np.concatenate([piece[3][:,3] for piece in batches]))
    color,tag = pigment('Sash',kind)
    palette=np.tile([*color,tag/8],(len(uv),1))
    rest.append(p[0])
    batches.append((p,n,uv,palette,np.zeros_like(p[0]),tri+base))
    base+=len(uv)
    support=(np.concatenate(rest),np.concatenate([b[0] for b in batches],1),np.concatenate([b[-1] for b in batches]))
    surface_tags=np.concatenate([piece[3][:,3] for piece in batches])
    p,n,tri,uv,rgb=waistband(kind,lod,*support)
    p[:,:,2]*=1.01
    p[:,:,0]*=1.008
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
    for frame in range(len(p)):
        p[frame], n[frame] = warp(lambda mm: fall_of_cloth(mm, kind), p[frame], n[frame])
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
