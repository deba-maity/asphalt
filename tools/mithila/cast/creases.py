"""Transport the neutral portraits' authored normals through each blend shape.

An area-weighted mean alone can be overwhelmed by the closing mouth or the
narrow triangles at the lid. Use corner angles of the rest mesh and the
directions of corresponding faces in the two poses. Keep the open edges
under the neck and the iris dome independent. All lengths in metres.
"""
from surface import ART,CACHE,Source,Surface,copy_scene,parts,save,unit,np,dot,smooth,mix
from portrait import expression_delta
from argparse import ArgumentParser
from pathlib import Path

def directions(p,t):
    a,b,c=p[t].transpose(1,0,2)
    return unit(np.cross(b-a,c-a))


class Motion:
    def __init__(self,g):
        self.pos=g.p.astype(float)
        self.n=g.n.astype(float)
        self.t=g.tri
        self.g=g
        tag=np.c_[np.round(self.pos*1e6),np.round(self.n*20)]
        self.index=np.unique(tag,axis=0,return_inverse=True)[1].ravel()
        self.angle=[]
        for k in range(3):
            a,b,c=self.pos[np.roll(self.t,-k,axis=1)].transpose(1,0,2)
            theta=np.arccos(np.clip(dot(unit(b-a),unit(c-a)),-1.,1.))
            area=np.linalg.norm(np.cross(b-a,c-a),axis=1)
            self.angle.append(theta*smooth(area,2e-10,3e-8))
        self.rest=directions(self.pos,self.t)
        self.ref=self.scatter(self.rest)

    def scatter(self,f):
        v=np.zeros((self.index.max()+1,3))
        for k in range(3):
            np.add.at(v,self.index[self.t[:,k]],f*self.angle[k][:,None])
        return unit(v[self.index])

    def transfer(self,displacement,amount,diagnose=False):
        n=self.n
        delta=directions(self.pos+displacement,self.t)
        # Limit highly distorted folds at the lips and lower lash margin.
        fold=dot(delta,self.rest)
        delta=mix(self.rest,delta,.1+.9*smooth(fold,-.61,.29))
        target=self.scatter(delta)
        v=np.cross(self.ref,target)
        c=np.clip(dot(self.ref,target),-.8,1.)
        w=np.cross(v,n)
        dest=unit(n+w+np.cross(v,w)/(1.+c[:,None]))
        angle=np.arccos(np.clip(dot(unit(n),dest),-1.,1.))
        x,y,z=self.pos.T
        eye=(abs(self.g.uv[:,0]-.26355)<.05641)&(abs(self.g.uv[:,1]-.9324)<.05753)
        influence=smooth(z,.033,.061)*smooth(y,-.016,.004)
        influence*=np.where(eye|(self.g.uv[:,0]<-.1),0.,1.)
        influence*=amount*np.minimum(1.,.78/np.maximum(.00001,angle))
        dn=unit(mix(n,dest,influence))-n
        dn[np.linalg.norm(dn,axis=1)<.00027]=0.
        dn[influence<=0.]=0.
        if diagnose:
            change=np.linalg.norm(dn,axis=1)
            print(np.sum(change>0.),'of',len(n),'moved, degrees',np.around(np.rad2deg(np.quantile(2*np.arcsin(change*.5),[0,.9,.95,.99,1.])),3))
        return dn

def build(source,destination,strength):
    src=Source(source)
    b=copy_scene(src)
    shape=next(parts(src))[1]
    out=b.doc['meshes'][0]['primitives'][0]
    method=Motion(Surface.read(src,shape))
    for name,read,write in zip(src.doc['meshes'][0]['extras']['targetNames'],shape['targets'],out['targets']):
        dp=expression_delta(src,read['POSITION'])
        diagnose=name in ('Blink','Mouth04','Welcome','Focus')
        if diagnose:print(name,end=' ')
        dn=method.transfer(dp,strength,diagnose)
        write['NORMAL']=b.array(dn)
    save(b,destination)
    print(destination.name,destination.stat().st_size)

if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('name')
    parser.add_argument('roles',nargs='+')
    parser.add_argument('--strength',type=float,default=.83)
    parser.add_argument('--from-folder',type=Path,default=ART)
    args=parser.parse_args()
    for role in args.roles:
        filename='road-rama-head.glb' if role=='rama' else role+'-portrait.glb'
        build(args.from_folder/filename,CACHE/(args.name+'-'+filename),args.strength)
