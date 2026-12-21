"""Attach shade-bearing shoots to actual branch forks on the two Godot trees.

Preserve the original trunk, roots, collision and lightmap. Each crown is
one indexed surface. The two detail levels share their primary boughs.
"""
import struct
from botany import Model, np, Path, v, spiral, frame, unit, X, Y, Z, pi, tau, sin, cos, random
from surface import Source, ART
from sky_bake import CACHE

class Garden:
    def __init__(self):
        self.p=[]
        self.t=[]
        self.uv=[]
        self.dye=[]
        self.n=[]

    def grid(self,rows,n,kind,dye,sway,contact=.0):
        a=np.array(rows)
        h,w=a.shape[:2]
        idx=np.arange(h*w).reshape(h,w)+len(self.p)
        j,i=np.mgrid[0:h,0:w]
        u=i/(w-1)
        t=j/(h-1)
        self.p.extend(a.reshape(-1,3))
        self.n.extend(np.broadcast_to(n,a.shape).reshape(-1,3))
        self.uv.extend(np.stack((u,1.-t),axis=2).reshape(-1,2))
        self.dye.extend(np.stack((np.full_like(u,dye),1.-contact*(1.-t),
                        np.broadcast_to(sway,(h,w)),np.full_like(u,kind/255.)),axis=2).reshape(-1,4))
        for j in range(h-1):
            for i in range(w-1):
                k=int(idx[j,i])
                self.t.extend([[k,k+1,k+w],[k+1,k+w+1,k+w]])

    def twig(self,base,end,r):
        x,y,z=frame(end-base)
        side=np.linspace(0.,tau,4)
        section=np.cos(side)[:,None]*x+np.sin(side)[:,None]*z
        self.grid([base+section*r,end+section*r*.28],section,29,.77,np.array([[0.],[.079]]))

    def leaf(self,a,axis,w,x,tile,gain,reach=.86,dense=True,drop=.0,contact=.25):
        # A folded shoot bows along its length. Nest its base just inside
        # the supporting fork so wind motion can't reveal a cut stem.
        bend=unit(np.cross(x,axis))
        h=3 if dense else 2
        t=np.linspace(0,1,h)[:,None,None]
        s=np.array([-.5,.5])[None,:,None]
        p=a+t*axis+s*x*w*(.864+.181*t)
        p+=t*(1.-t)*(.389*w*bend+Y*drop)
        n=unit(bend+.41*Y+.38*unit(axis))
        self.grid(p,n,tile,gain,(t[:,:,0]**1.67)*reach+.061,contact)

    def data(self,tree=False):
        points=np.array(self.p)
        c=np.array(self.dye)
        normals=np.array(self.n)
        if tree:
            # Integrate the density above each point in the crown. The
            # footprint expands as it rises. Thin twigs preserve some sky.
            group=points[:126*6].reshape(-1,6,3).mean(1)
            for a in range(0,len(points),256):
                sl=slice(a,a+256)
                d=group[None,:,:]-points[sl,None,:]
                h=d[:,:,1]
                r=.40+.32*np.clip(h,0.,4.)
                sun=d-h[:,:,None]*np.array([-.49,1.,.756])
                depth=(sun[:,:,0]**2+sun[:,:,2]**2)/(r*r)
                above=(d[:,:,0]**2+d[:,:,2]**2)/(r*r)
                dist=np.clip((h+.081)/.513,0.,1.)/(1.+.627*h*h)
                thickness=(.64*np.exp(-above)+.36*np.exp(-depth))*dist
                c[sl,1]*=.092+.908*np.exp(-.36*thickness.sum(1))
            # Smooth the light along the growth direction, avoiding
            # unrelated normals on adjacent sides of an alpha-cut branch.
            origin=points.copy()
            origin[:,1]-=2.63
            normals=unit(normals*.38+unit(origin)*.73+Y*.37)
        a=np.column_stack((points,normals,self.uv,np.clip(c,0.,1.))).astype('<f4')
        t=np.array(self.t,dtype='<i4')
        assert np.all(np.isfinite(a))
        return a,t

def canopy(source,kind,far):
    fig=kind=='Fig'
    rng=random.Random(4234 if fig else 5564)
    u=rng.uniform
    herb=Garden()
    pr=next(m for m in source.doc['meshes'] if m['name']==kind)['primitives'][1]
    a=pr['attributes']
    pos=source.array(a['POSITION'])
    tri=source.array(pr['indices']).reshape(-1,12)
    station=pos[tri[:,[0,1,5,2,11,8]]].reshape(-1,3,2,3)
    assert len(station)==126
    for k,rows in enumerate(station):
        foot,middle,tip=rows.mean(1)
        side=rows[1,1]-rows[1,0]
        axis=tip-foot
        # Preserve fold and inclination but reduce the original triangular
        # pinch at the inside end. A broader fork fills the shaded layer.
        edge=rows-rows.mean(1)[:,None,:]
        edge[0]=.72*edge[1]+.28*edge[0]
        pts=rows.mean(1)[:,None,:]+edge*1.05
        n=unit(np.cross(side,axis))
        if n[1]<.0:n=-n
        herb.grid(pts,n,16 if k%4 else 17,u(.68,.998),np.array([[.035],[.24],[.91]]))
    for k,rows in enumerate(station):
        base,mid,end=rows.mean(1)
        axis=unit(end-base)
        side=unit(rows[1,1]-rows[1,0])
        l=np.linalg.norm(end-base)
        w=np.linalg.norm(rows[1,1]-rows[1,0])
        bright=u(.762,1.)
        rim=k>=90
        delta=Y*u(-.24,.41)+axis
        first=mid*.79+base*.21
        second=end+l*.211*delta
        if not far:
            herb.twig(base,mid,.016)
            # Keep the narrow end under the base of the flower spray.
            # Extending it to the outer tip leaves a bare rod when the
            # branch is viewed from below.
            if k%2==1:herb.twig(mid,mid+.537*(end-mid),.008)
            # A second layer crosses the first on edge. Its normal differs
            # from the silhouette normal even at a grazing camera angle.
            roll=unit(side*.31+unit(np.cross(side,axis))*.954)
            herb.leaf(base,mid-base+.306*(end-mid),w*.83,roll,16,bright,.68,False)
        t=rng.random()
        if not far or k%3==1 or rim:
            length=np.clip(l*.798,.64,1.33)
            fork=unit(delta*.82+side*.232+Y*.31)
            if not far:
                herb.leaf(first,fork*length,w*.757,unit(side+Y*.48),17,bright,.83,True,.32)
            if t<.614 or rim:
                # Flowers grow on upward-facing branch ends. On another
                # species this shoot becomes a spray of new copper leaves.
                lead=unit(.52*axis+.51*Y+.37*side)
                width=.795 if far else .638
                size=np.clip(w*width,.561,1.06)
                herb.leaf(.37*mid+.63*end-.079*lead,lead*size,size*1.073,unit(side-.32*Y),18,bright,.93,not far,.16)
                if not far:
                    herb.leaf(.53*mid+.47*end,unit(.64*Y-.31*side+.72*axis)*size*.866,
                              size*.945,unit(np.cross(lead,side)+.65*side),18,bright*.92,.962,False)
        if rim and k%2 or k<90 and k%7==2:
            # Long hanging shoots on the limber branches. Never hang
            # into the playable camera path on a short, low crown.
            length=np.clip(end[1]-2.17,.14,.88)*(.89+.12*sin(k*8.))
            if length>.27:
                foot=mid*.28+end*.72
                herb.leaf(foot,axis*.17-Y*length,.79*length,side,19,bright,.97,not far,.047)
    return herb.data(True)

def garden_bed(kind):
    herb=Garden()
    rng=random.Random(2999+len(kind))
    u=rng.uniform
    # Real scale in metres. Variants in one draw use the seed of their
    # world position for colouring. The bottom edge dips into the soil.
    if kind=='Grass':
        for j in range(4):
            mid=spiral(j*2.4)*u(.13,.527)
            size=[.161,.264,.322,.213][j]
            for i in range(3):
                direction=spiral(j*7.22+i*pi*.351)
                herb.leaf(mid-Y*.043,Y*size+direction*.089,size*1.92,
                          unit(np.cross(direction,Y)),23 if i+j<4 else 24,u(.681,.99),.59,False,.0,.66)
    elif kind=='Urn':
        for i in range(11):
            d=spiral(i*2.4)
            base=d*.131+Y*.786
            herb.leaf(base,(d*.61+Y)*u(.418,.632),u(.49,.678),unit(np.cross(d,Y)),
                      21 if i<8 else 22,u(.778,.996),.45,True,.31,.62)
    elif kind=='Bed':
        for k in range(6):
            axis=spiral(2.4*k)
            base=axis*.39-Y*.074
            for j in range(4):
                d=spiral(2.4*k+1.7*j)
                size=u(.604,1.144)*(1.02 if k%3==2 else .758)
                herb.leaf(base,(Y*.92+d*.47)*size,size*1.123,unit(np.cross(d,Y)),
                          21 if j<2 else 22,u(.834,1.),.689,True,.19,.633)
    elif kind=='Verge':
        for j in range(18):
            length=u(.14,.47)
            x=u(-1.67,1.67)
            base=v(x,-.057,u(-.62,.62))
            for i in range(2):
                d=spiral(i*1.76+2.4*j)
                herb.leaf(base,length*Y+.09*d,length*1.72,unit(np.cross(d,Y)),
                          24 if j%6==1 else 23,u(.731,1.),.463,False,.0,.688)
    elif kind=='Hedge':
        # Irregular shrubs behind the trunks and along the rocky skyline.
        for j in range(19):
            base=v(u(-2.734,2.734),-.18,u(-.62,.62))
            for i in range(3):
                d=spiral(i*2.472+j*1.684)
                span=u(1.114,2.267)
                herb.leaf(base,d*u(.42,.983)+Y*span,span*u(.96,1.44),
                          unit(np.cross(d,Y)),26 if i and j%7 else (22 if j%5 else 27),
                          u(.683,.896),.67,False,.047,.633)
    elif kind=='Thicket':
        for j in range(11):
            base=v(u(-1.7,1.7),-.063,u(-.9,.9))
            for i in range(3):
                d=spiral(i*2.45+2.4*j)
                h=u(.48,.96)
                herb.leaf(base,h*Y+d*.23,h*1.49,unit(np.cross(d,Y)),
                          22 if j%3 else 21,u(.783,1.),.56,True,.267,.644)
    return herb.data()

def bower(arch):
    # A woody strand draped over a parapet. Strands bow out from the
    # façade. Long drops are confined to corners away from the central
    # arch, the door lintel and the traffic below.
    herb=Garden()
    rng=random.Random(372 if arch else 646)
    u=rng.uniform
    for k in range(13 if arch else 7):
        a=(k/12.-.5)*6.837 if arch else -.638+k*.211
        drop=.34+.808*abs(a/3.44)**2 if arch else 1.7
        if arch and -1.7<a<1.8 and k!=4:continue
        if not arch and k%3==1:drop*=.369
        height=u(.781,1.224)*drop
        shoulder=v(a,.016,u(.018,.144))
        prev=v(a,-.021,-.164)
        def cord(t):
            return shoulder+v(.098*sin(t*5.78+k),-t*height,.049*cos(t*7.4-k)+.07*t)
        n=int(3+height*5.)
        for i in range(n+1):
            t=i/n
            p=cord(t)
            herb.twig(prev,p,.012)
            prev=p
            sign=(-1)**i
            d=unit(v(sign*u(.273,.641),-u(.21,.697),u(.126,.386)))
            width=u(.33,.523)*(1.-.262*t)
            herb.leaf(p,d*width,width,unit(np.cross(d,Z)+.47*Z),26,u(.58,.926),.36+.352*t,True,.12)
            if i%3==0:
                bunch=27 if not arch or k%3 else 28
                shoot=unit(v(sign*.24,-.46,.38))
                herb.leaf(p,shoot*u(.384,.652),u(.321,.527),X,bunch,u(.757,.994),.47+.322*t,True,.097)
            if i==0:
                herb.leaf(p,-.341*X+Y*.27,.573,unit(X+Y),26,.926,.613,True,.065)
                herb.leaf(p,.387*X+Y*.23,.433,unit(X-Y),26,.956,.513,True,.065)
    return herb.data()

def film_sets():
    """Preserve the distinct forks of the film trees, including the river islets."""
    kinds={
        'GardenTrees':[4,5,6,4,5,4],
        'MangoGrove0':[6,0,4], 'MangoGrove1':[0,7,0], 'MangoGrove2':[6,5,0],
        'MangoGrove3':[0],'FarRiverGarden':[0,4,0,6,0,0],
    }
    meshes={}
    for name in ['janakas-courtyard','river-gate']:
        src=Source(ART/(name+'.glb'))
        for m in src.doc['meshes']:
            key=m['name']
            if key not in kinds:continue
            seed=random.Random(314+len(meshes)*67)
            leaves=next(a for a in m['primitives'] if src.doc['materials'][a['material']]['name']=='leaves')
            pos=src.array(leaves['attributes']['POSITION'])
            tri=src.array(leaves['indices']).reshape(-1,12)
            sockets=pos[tri[:,[0,1,5,2,11,8]]].reshape(-1,3,2,3)
            assert len(sockets)==90*len(kinds[key])
            herb=Garden()
            for k,stations in enumerate(sockets):
                species=kinds[key][k//90]
                start,mid,end=stations.mean(1)
                edge=stations[1,1]-stations[1,0]
                side=unit(edge)
                w=np.linalg.norm(edge)
                axis=unit(end-start)
                normal=unit(np.cross(side,axis))
                if normal[1]<0.:normal=-normal
                leaf=3 if species in [4,5] else (2 if k%7==5 else 0)
                shade=seed.uniform(.698,.997)
                herb.leaf(start,end-start+.245*axis,w,side,32+leaf,shade,.76,True,.49,.57)
                herb.leaf(start,.76*(end-start)-.193*Y,.79*w,unit(.19*side+normal),32+leaf,shade*.951,.76,True,.5,.517)
                offshoot=unit(.863*axis+.364*side+.293*Y)
                herb.leaf(mid-.106*axis,w*.621*offshoot,w*.755,unit(.378*normal+side),32+leaf,
                          shade,.86,True,.24,.49)
                if species>0 and seed.random()<.718:
                    length=np.clip(w*.464,.554,1.104)
                    spot=.482*end+.518*mid
                    if species==6:
                        herb.leaf(spot,axis*.16-Y*length*.89,length*.799,side,38,shade,.985,True,.12)
                    else:
                        herb.leaf(spot,offshoot*length,length,side,32+species,shade,.875,True,.185)
                        herb.leaf(spot,unit(axis+Y-.37*side)*length*.737,
                                  length*.787,unit(side+.83*normal),32+species,shade,.842,False)
            meshes[key]=herb.data()
    return meshes

def write(out,entries):
    with open(out,'wb') as dest:
        dest.write(struct.pack('<I',len(entries)))
        for tag,(a,t) in entries.items():
            name=tag.encode('ascii')
            dest.write(struct.pack('<III',len(name),len(a),len(t)))
            dest.write(name)
            dest.write(a.tobytes())
            dest.write(t.tobytes())
            print(tag,len(a),'vertices',len(t),'triangles')

def main():
    CACHE.mkdir(exist_ok=True,parents=True)
    source=Source(ART/'promise-kit.glb')
    entries={}
    for name in ['Fig','Mango']:
        for far in [False,True]:
            entries[name+('Far' if far else '')]=canopy(source,name,far)
    for key in ['Grass','Bed','Urn','Verge','Thicket','Hedge']:
        entries[key]=garden_bed(key)
    # Include the trunk for film sets that stream without the full walk kit.
    wood=next(m for m in source.doc['meshes'] if m['name']=='Mango')['primitives'][0]
    a=wood['attributes']
    stem=np.column_stack([source.array(a[key]) for key in ('POSITION','NORMAL','TEXCOORD_0','COLOR_0')])
    if stem.shape[1]==11:stem=np.column_stack((stem,np.ones(len(stem))))
    assert stem.shape[1]==12
    if stem[:,8:].max()>1.:stem[:,8:]/=255.
    entries['Wood']=stem.astype('<f4'),source.array(wood['indices']).reshape(-1,3)[:,::-1].astype('<i4')
    entries.update(film_sets())
    entries['Climber']=bower(False)
    entries['ArchVine']=bower(True)
    from ridge import collection
    entries.update(collection())
    import pools
    entries.update(pools.collection())
    import pollinators
    entries["Butterfly"]=pollinators.butterfly()
    write(CACHE/'branches.bin',entries)

if __name__=='__main__':
    main()
