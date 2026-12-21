"""Bake the path near the player from the same light as the trees.

Dimensions in metres. A short sheet of forest floor wraps in two directions.
Duplicate edge geometry before baking the bounce and direct sun so neither
objects nor their shadows are cut off at the join. The neutral value is .5.
"""
from botany import np, hue, v, unit, Path, pi
from surface import Tracer
import argparse
import time

WORLD=4.413
LIGHT=unit(v(-.364,.561,.743))
HALF=unit(LIGHT+v(z=1.))
ROOT=Path(__file__).resolve().parents[2]/'cache/grove19'

def shapes():
    rng=np.random.default_rng(7861)
    u=rng.uniform
    meshes=[]
    colours=[]
    def patch(verts,ids,dyes):
        nonlocal meshes,colours
        f=np.array(ids)
        meshes.append(verts[:,f].reshape(-1,3,3))
        colours.append(dyes[:,f].reshape(-1,3,3))
    def ground(n):
        # Scattered clusters of gravel on either side of thin bare strips.
        p=u(0.,WORLD,(n,2))
        p[:n*2//3]=rng.choice(u(0.,WORLD,(59,2)),n*2//3)+rng.normal(0.,.151,(n*2//3,2))
        p%=WORLD
        return np.column_stack([p,np.zeros(n)])
    def basis(n):
        yaw=u(.0,pi*2,n)
        x=np.stack([np.cos(yaw),np.sin(yaw),np.zeros(n)],axis=1)
        return x,np.cross([0,0,1],x)
    def stones(n):
        p=ground(n)
        x,y=basis(n)
        size=(.0027+.022*u(0.,1.,n)**5+.033*(u(0.,1.,n)<.047)*u(.18,1.,n))[:,None]
        x=x*size
        y=y*(size*u(.416,1.,(n,1)))
        z=size*v(z=1.)*u(.16,.84,(n,1))
        points=[]
        indices=[]
        pigments=[]
        base=rng.choice([hue(k) for k in ['756453','827267','a29682','898472',
                      '504639','a29684','81766a','7b776f','999382','a48f74']],n)
        for scale,level in ((1.,-.13),(.846,.584),(.414,.917)):
            for i in range(6):
                a=pi/3*i+u(-.19,.19,(n,1))
                plane=x*np.cos(a)+y*np.sin(a)
                points.append(p+plane*scale*u(.816,1.109,(n,1))+z*(level+u(-.094,.094,(n,1))))
                pigments.append(base*u(.88,1.07,(n,1)))
        points.append(p+z);pigments.append(base)
        for i in range(6):
            j=(i+1)%6
            for k in [0,6]:
                indices.extend([[k+i,k+j,k+j+6],[k+i,k+j+6,k+i+6]])
            indices.append([12+i,12+j,18])
        patch(np.stack(points,1),indices,np.stack(pigments,1))
    def leaves(n):
        p=ground(n)
        x,y=basis(n)
        z=v(z=1.)
        length=u(.027,.146,(n,1))
        width=u(.092,.294,(n,1))
        chip=u(.032,.079,(n,1))
        points=[];pigments=[];ids=[]
        base=rng.choice([hue(k) for k in ['8b683c','af7631','cb943f','8d7631',
            '956038','886437','976427','717334','797033','c1ae65']],n)
        tip=u(.55,1.21,(n,1))
        for i in range(7):
            t=i/6.
            curve=.052*np.sin(t*3.572)
            root=p+x*t*length+y*curve*length+z*(.00024+chip*length*(1.-np.sin(pi*t)))
            for side in range(5):
                a=(side-2)*.5
                span=np.sin(pi*t)**.769
                roll=width*a*span
                offset=y*roll+x*u(-.052,.061,(n,1))+z*(abs(a)*chip*span)*u(.76,1.479,(n,1))
                points.append(root+offset*length)
                pigments.append(base*(1.-t+t*tip)*(1.203 if side==2 else 1.)*u(.763,1.092,(n,1)))
                if i and side:
                    k=i*5+side
                    ids.extend([[k-6,k-1,k],[k-6,k,k-5]])
        patch(np.stack(points,1),ids,np.stack(pigments,1))
    def straw(n):
        p=ground(n)
        x,y=basis(n)
        span=u(.012,.153,(n,1))
        width=u(.00063,.00235,(n,1))
        points=[];pigments=[];ids=[]
        tint=rng.choice([hue(k) for k in ['654930','ac914d','917133','574432','8b8448']],n)
        for i in range(3):
            origin=p+span*i*.5*x+v(z=1.)*width*u(.49,1.17,(n,1))
            if i==1:origin+=y*span*u(-.12,.12,(n,1))
            for j in range(3):
                points.append(origin+width*((j-1)*y+v(z=.64 if j==1 else 0)))
                pigments.append(tint*u(.812,1.17,(n,1)))
                if i and j:
                    k=i*3+j
                    ids.extend([[k-4,k-1,k],[k-4,k,k-3]])
        patch(np.stack(points,1),ids,np.stack(pigments,1))
    stones(6720)
    leaves(167)
    straw(537)
    geometry=np.concatenate(meshes)
    diffuse=np.concatenate(colours)
    parts=[geometry];inks=[diffuse]
    lo=geometry.min(1)
    hi=geometry.max(1)
    for i in [-1,0,1]:
        for j in [-1,0,1]:
            if i==j==0:continue
            shift=v(i*WORLD,j*WORLD)
            mask=((lo+shift)[:,:2]<(WORLD+.179)).all(1)&((hi+shift)[:,:2]>-.179).all(1)
            parts.append(geometry[mask]+shift);inks.append(diffuse[mask])
    pts=[[-2,-2,0.],[7,-2,0.],[7,7,0.],[-2,7,0.]]
    parts.append(np.array(pts)[[[0,1,2],[0,2,3]]])
    inks.append(np.full((2,3,3),.5))
    return Tracer(np.concatenate(parts)),np.concatenate(inks).astype('f')

def render(args):
    size=args.size
    t=time.monotonic()
    scene,palette=shapes()
    print('Forest floor',len(palette),'triangles',flush=True)
    output=np.zeros((size*size,4),'f')
    rng=np.random.default_rng(27684001)
    for i in range(args.samples):
        for lo in range(0,len(output),12288):
            ids=np.arange(lo,min(len(output),lo+12288))
            xy=(np.array([ids%size,ids//size]).T+rng.random((len(ids),2)))*WORLD/size
            eye=np.column_stack([xy,np.full(len(xy),.21)]).astype('f')
            down=np.broadcast_to([0.,0.,-1.],eye.shape).astype('f')
            hit=scene.scene.run(eye,down,output=1)
            faces=hit['primID']
            assert faces.min()>=0
            x,y=hit['u'][:,None],hit['v'][:,None]
            colour=(1.-x-y)*palette[faces,0]+x*palette[faces,1]+y*palette[faces,2]
            surface=eye.copy()
            surface[:,2]-=hit['tfar']
            normal=unit(hit['Ng'])
            normal[normal[:,2]<0]*=-1.
            count=args.rays
            start=np.repeat(surface+normal*.000026,count,axis=0)
            sun=unit(LIGHT+rng.normal(.0,.084,start.shape))
            length=scene.first(start,sun,.17).reshape(len(eye),count)
            key=np.mean(length>.169,axis=1)
            half=unit(rng.normal(size=start.shape))
            rays=unit(half.reshape(-1,count,3)+normal[:,None,:]).reshape(-1,3)
            depth=scene.first(start,rays,.092).reshape(len(eye),count)
            sky=np.mean(np.sqrt(depth/.092),axis=1)
            wrap=.078+.567*sky+.478*key*np.maximum(.0,normal@LIGHT)
            sheen=np.maximum(.0,normal@HALF)**49*.023*key
            output[ids,:3]+=colour*colour*wrap[:,None]+sheen[:,None]
        print('Pass',i+1,round(time.monotonic()-t,1),'s',flush=True)
    output[:,:3]=np.sqrt(output[:,:3]/args.samples)
    output[:,3]=1.
    ROOT.mkdir(exist_ok=True,parents=True)
    np.uint8(np.clip(output*255.+.5,.0,255.)).tofile(ROOT/(args.name+'.bin'))

if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--name',default='detritus')
    p.add_argument('--size',type=int,default=1536)
    p.add_argument('--samples',type=int,default=9)
    p.add_argument('--rays',type=int,default=9)
    render(p.parse_args())
