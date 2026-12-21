"""Rebuild the brothers' travel arrows and bind the lip of their quiver.

Run after shoulder_fit.py on the two archers. Sample each individual shaft
and the five original quiver rings in rest space. The new pieces travel
with the existing animated bones and use the existing plumage material.
"""
from pathlib import Path
from argparse import ArgumentParser
import sys

if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import Source, Surface, parts, copy_scene, unit, np, save, dot

TAU=2.*np.pi


class Vanes:
    def __init__(self,src,case):
        self.src=src
        self.bones=[src.doc['nodes'][k]['name'] for k in src.doc['skins'][0]['joints']]
        self.body=Surface.read(src,case)
        a=case['attributes']
        weights=src.array(a['WEIGHTS_0'])
        self.joints=src.array(a['JOINTS_0'])[np.arange(len(weights)),weights.argmax(1)]
        self.stream=[]
        self.tris=[]
        self.count=0

    def grid(self,p,n,tex,color,bone):
        rows,cols,_=p.shape
        assert np.isfinite(p).all() and np.isfinite(n).all()
        ids=np.arange(rows*cols).reshape(rows,cols)[:-1,:-1].reshape(-1,1)
        tri=np.r_[ids+[0,1,cols],ids+[cols,1,cols+1]]
        a,b,c=p.reshape(-1,3)[tri].transpose(1,0,2)
        front=dot(np.cross(b-a,c-a),n.reshape(-1,3)[tri].mean(1))
        assert (np.abs(front)>1e-11).all()
        tri[front<0]=tri[front<0,::-1]
        self.tris.append(tri+self.count)
        self.count+=rows*cols
        colour=np.ones((rows,cols,4))
        colour[:,:,:3]=np.clip(color,.01,1.)
        self.stream.append(dict(POSITION=p,NORMAL=unit(n),COLOR_0=colour,
            TEXCOORD_0=tex,JOINTS_0=np.tile([bone,0,0,0],(rows,cols,1)),
            WEIGHTS_0=np.tile([1.,0.,0.,0.],(rows,cols,1))))

    def wrap(self,tip,x,y,axis,offset,bone,dye):
        t=np.linspace(0,TAU,10)
        r=x*np.cos(t[:,None])+y*np.sin(t[:,None])
        # The binding disappears into the wood at both ends.
        depth=np.array([.0,.0015,.0042,.0075,.009])[:,None,None]
        radius=np.array([.0033,.0052,.0054,.0052,.0033])[:,None,None]
        p=tip+r[None]*radius+(depth+offset)*axis
        n=r[None]-axis*np.array([.86,.52,.0,-.52,-.86])[:,None,None]
        uv=np.empty((5,10,2))
        uv[:,:,0]=t/TAU
        uv[:,:,1]=.038+.04*np.arange(5)[:,None]
        shade=np.array([.34,.76,.99,.83,.39])[:,None,None]
        self.grid(p,n,uv,dye*shade,bone)

    def arrow(self,i,warm):
        bone=self.bones.index('TravelReed'+str(i))
        points=self.body.p[self.joints==bone].astype(float)
        hi=points[:,1]>points[:,1].mean()
        # Use the unique centres of the two shaft rings. The texture seam
        # repeats the last vertex, and the shafts have a slight individual splay.
        tip,foot=[np.unique(points[m].round(6),axis=0).mean(0) for m in [hi,~hi]]
        axis=unit(tip-foot)
        x=unit(np.cross(axis,[.0,.0,1.]))
        y=unit(np.cross(axis,x))
        dye=np.array([.84,.16,.079] if warm else [.065,.67,.61])
        for k in range(3):
            angle=TAU*k/3.+i*1.628+.28
            d=x*np.cos(angle)+y*np.sin(angle)
            side=np.cross(axis,d)
            # A low, swept shoulder at the foot and a cut-out by the nock.
            t=np.array([0.,.17,.34,.58,.72,.81,.89,.96,1.])[:,None,None]
            width=np.array([.0008,.004,.0073,.0115,.013,.014,.0138,.009,.001])[:,None,None]
            u=np.array([.0,.37,1.])[None,:,None]
            length=.083+.004*(i%2)
            bend=(t-.4)*.19
            radial=d*np.cos(bend)+side*np.sin(bend)
            tangent=side*np.cos(bend)-d*np.sin(bend)
            p=tip+axis*(-.023-(1.-t)*length+.004*u)
            p=p+radial*(.0031+u*width)+tangent*(.28*width*u**2)
            n=tangent-.56*u*radial
            tex=np.empty((*p.shape[:2],2))
            tex[:,:,0]=.89*u[...,0]
            tex[:,:,1]=.03+.93*t[...,0]-.081*u[...,0]
            tone=(dye if k==1 else np.array([1.,.962,.91]))*(.53+.47*u)
            self.grid(p,n,tex,tone,bone)
        self.wrap(tip,x,y,axis,-.115,bone,[.97,.59,.25])
        self.wrap(tip,x,y,axis,-.025,bone,dye)
        self.wrap(tip,x,y,axis,-.0155,bone,[1.,.80,.53])

    def lip(self):
        # Reuse the actual rim shape: the shoulder harness inclines the
        # mouth slightly, so a plain cylinder won't lie against the leather.
        uv=self.body.uv
        bone=self.bones.index('TravelQuiver')
        mouth=(uv[:,0]>.5)&(uv[:,1]>.995)
        shoulder=(uv[:,0]>.5)&(np.abs(uv[:,1]-.92)<.001)
        p=self.body.p[mouth][:33]
        n=unit(self.body.n[mouth][:33])
        a=self.body.p[shoulder]
        b=unit(self.body.n[shoulder])
        assert np.all(self.joints[mouth]==bone)
        for level,height,thickness,colour in [
                (.014,.0027,.0023,[.93,.64,.25]),
                (.125,.0015,.0015,[.96,.66,.28]),
                (.267,.0024,.0020,[.92,.54,.21]),
                (.502,.0016,.0012,[1.,.73,.35])]:
            down=unit(a-p)
            path=p+level*(a-p)
            out=unit(n+level*(b-n))
            angle=np.linspace(0,np.pi,6)[:,None,None]
            turn=down*np.cos(angle)+out[None]*np.sin(angle)
            pos=path+down*np.cos(angle)*height+out*(thickness*np.sin(angle)-.00018)
            shade=(.41+.58*np.sin(angle))*(.8+.2*np.cos(33*TAU*uv[mouth][:33,0,None]))
            tex=np.zeros((6,len(path),2))
            tex[:,:,0]=np.linspace(.0,7.,len(path))
            tex[:,:,1]=.036+.15*np.sin(angle[:,:,0])
            self.grid(pos,turn,tex,shade*colour,bone)

    def bake(self,b,pr):
        tri=np.vstack(self.tris)
        assert self.count==tri.max()+1 and self.count<65536
        assert set(pr['attributes'])==set(self.stream[0])
        for key in pr['attributes']:
            arr=np.vstack([s[key].reshape(-1,s[key].shape[-1]) for s in self.stream])
            assert np.isfinite(arr).all() and len(arr)==self.count
            pr['attributes'][key]=b.array(arr,component=5123 if key=='JOINTS_0' else 5126)
        pr['indices']=b.array(tri.ravel(),component=5123)
        print('Quiver',self.count,'vertices,',len(tri),'triangles.')


def finish(role,source,destination):
    src=Source(source)
    b=copy_scene(src)
    pieces=dict(parts(b))
    feathers=Vanes(src,pieces['Leather'])
    for i in range(4):
        feathers.arrow(i,role=='lakshmana')
    feathers.lip()
    feathers.bake(b,pieces['Fletching'])
    save(b,destination)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    args.output.mkdir(exist_ok=True,parents=True)
    for role in ('rama','lakshmana'):
        file=f'promise-{role}.glb'
        finish(role,args.source/file,args.output/file)
