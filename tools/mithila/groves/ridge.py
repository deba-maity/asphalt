"""Fractured stone groups for the foothills and unwalkable river margins.

Cut a slanting bed of sandstone with oblique joints. Every surface has a
coarse silty stratum, tension fractures and a baked ambient term. Adjacent
rocks in a group share a bed angle even when their tops have broken away.
"""
from botany import np, v, random, unit
from surface import Tracer

def box(n):
    # Weld the face grids along the edges of the block.
    u=np.linspace(-1.,1.,n+1)
    a,b=np.meshgrid(u,u)
    idx=np.arange(a.size).reshape(a.shape)[:-1,:-1].ravel()
    t1=np.stack((idx,idx+1,idx+n+1),axis=1)
    t2=np.stack((idx+1,idx+n+2,idx+n+1),axis=1)
    tri=np.concatenate((t1,t2))
    p,t=[],[]
    for k in range(3):
        for sign in [1.,-1.]:
            p.append(np.roll(np.column_stack((a.ravel(),b.ravel(),np.full(a.size,sign))),k,axis=1))
            t.append((tri if sign>0 else tri[:,::-1])+a.size*len(t))
    pos,remap=np.unique(np.vstack(p),axis=0,return_inverse=True)
    return pos,remap.ravel()[np.vstack(t)]

def basis(theta):
    s,c=np.sin(theta),np.cos(theta)
    return np.array([[c,0.,s],[0.,1.,0.],[-s,0.,c]])

def chunk(rng,n,centre,extent,dip,grain):
    r=rng.uniform
    p,t=box(n)
    u=unit(p)
    p=.62*p+.38*u
    # Intersect the principal mass with a fan of joint planes.
    normals=unit(rng.normal(size=(12,3)))
    norms=r(.78,1.32,len(normals))
    bound=np.maximum(1.,np.max((p@normals.T)/norms,axis=1))
    p/=bound[:,None]
    p[:,0]+=p[:,1]*r(-.18,.17)
    p[:,2]+=p[:,1]*r(-.14,.16)
    p=(p*extent)@basis(r(-.46,.46))+centre
    x,y,z=p.T
    bed=y+dip[0]*x+dip[1]*z
    ripple=.021*np.sin(8.2*x+3.1*y+6.25*z)+.012*np.sin(7.3*y-11.*x+z*4.)
    flake=(bed+ripple)*grain
    shoulder=np.cos(flake)
    undercut=np.exp(-np.square(shoulder)*5.)
    ledge=np.sin(flake)*.021-.067*undercut
    erosion=ledge+.014*np.cos(7.*x+19.*z)+rng.normal(0.,.013,len(y))
    p[:,[0,2]]+=u[:,[0,2]]*erosion[:,None]*np.array(extent)[[0,2]]
    p[:,1]+=ripple-.02*np.sin(flake*1.1)+rng.normal(0.,.006,len(y))
    p[:,1]-=p[:,0]*dip[0]+p[:,2]*dip[1]
    return p,t,undercut

def ridge(seed,small=False):
    rng=np.random.default_rng(seed)
    r=rng.uniform
    dip=r(-.249,.249,2)
    grain=r(9.8,18.3)
    blocks=[]
    coarse=[]
    ids=[]
    def add(n,p,size):
        n=n+n%2
        original=chunk(rng,n,np.array(p),np.array(size),dip,grain)
        lookup={tuple(np.rint(row*n)):k for k,row in enumerate(box(n)[0])}
        samples,tri=box(n//2)
        ids.extend(sum(len(b[0]) for b in blocks)+np.array([lookup[tuple(np.rint(row*n))] for row in samples]))
        coarse.append(tri+len(ids)-len(samples))
        blocks.append(original)
    if small:
        add(6,[0.,.401,.0],[.861,.824,1.29])
        add(3,[-.06,.254,.74],[.61,.498,.543])
    else:
        add(10,[.0,.387,.03],[.85,.878,1.17])
        add(8,[r(-.54,.54),.744,r(-.69,.69)],[.555,r(.819,1.494),.753])
        add(8,[r(-.26,.26),.53,.955],[.65,r(.661,1.07),.7])
        add(7,[.647,.296,-.593],[.672,.677,.823])
        add(7,[-.81,.282,-.252],[.583,.746,1.186])
        for i in range(9):
            theta=i*2.4
            size=r(.212,.458)
            add(4,[1.234*np.cos(theta),.207,1.523*np.sin(theta)],
                [size,r(.241,.576),1.36*size])
    offset=0
    p,t,flute=[],[],[]
    for part,indices,cuts in blocks:
        p.append(part)
        t.append(offset+indices)
        offset+=len(part)
        flute.append(cuts)
    p,t,flute=np.vstack(p),np.vstack(t),np.concatenate(flute)
    a,b,c=p[t].transpose(1,0,2)
    normals=np.cross(b-a,c-a)
    normal=np.zeros_like(p)
    for i in range(3):np.add.at(normal,t[:,i],normals)
    normal=unit(normal)
    scene=Tracer(p[t])
    sky=np.zeros(len(p))
    for i in range(6):
        directions=unit(normal[:,None,:]+unit(rng.normal(size=(len(p),12,3))))
        h=scene.first(np.repeat(p+.006*normal,12,axis=0),directions.reshape(-1,3),1.09)
        sky+=np.sqrt(h.reshape(-1,12)/1.09).mean(1)/6.
    lum=(.54+.46*sky)*(1.-.118*flute)
    colour=np.stack((lum,sky,flute,np.ones(len(p))),axis=1)
    vertices=np.column_stack((p,normal,p[:,[0,2]],colour)).astype('<f4')
    assert np.isfinite(vertices).all()
    # Godot expects clockwise front faces.
    return (vertices,t[:,::-1].astype('<i4')),(vertices[ids],np.vstack(coarse)[:,::-1].astype('<i4'))

def collection():
    output={}
    for i,k in enumerate(['Rock','Spur','Scarp','Crag']):
        output[k],output[k+'Far']=ridge(675+31*i,i==0)
    return output
