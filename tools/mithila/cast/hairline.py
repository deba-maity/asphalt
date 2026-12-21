"""Comb the exposed hairline of both brothers into tapered, curved locks.

The strips follow the crown's own rows and head joint. A short, round
fringe bridges the dark swept mass and the temple curls. All highlights
use the same moving strand shader as the rest of the head.
"""
from pathlib import Path
from argparse import ArgumentParser
import sys

if not __package__:
    sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from cast.surface import Source, Surface, parts, copy_scene, unit, np, save, dot
from scipy.ndimage import map_coordinates
from scipy.interpolate import CubicSpline

ROWS, WIDTH=40,193
COUNT=ROWS*WIDTH


def grid_sample(surface,t,u):
    return np.column_stack([
        map_coordinates(component,[t,u],order=3,mode='nearest')
        for component in surface.transpose(2,0,1)])


class Comb:
    def __init__(self,source,pr,seed):
        self.rng=np.random.default_rng(seed)
        self.attrs={k:[source.array(i)] for k,i in pr['attributes'].items()}
        self.tri=[Surface.read(source,pr).tri]
        self.seeds={k:v[0][:COUNT].reshape(ROWS,WIDTH,-1).astype(float)
                    for k,v in self.attrs.items()}
        self.length=len(self.attrs['POSITION'][0])
        self.original=self.length
        self.head=int(self.seeds['JOINTS_0'][1,1,0])
        assert (self.seeds['JOINTS_0'][:,:,0]==self.head).all()
        assert (self.seeds['WEIGHTS_0'][:,:,0]>.999).all()

    def strip(self,p,n,v,u,width,depth,sun):
        grad=unit(np.gradient(p,axis=0))
        x=unit(np.cross(grad,n))
        normal=unit(np.cross(x,grad))
        count=len(p)
        sweep=np.linspace(.0,1.,count)
        phase=self.rng.uniform(.0,6.283)
        # Smoothly narrow to a fine tip. Both ends are inside the main
        # crown so that a short strand cannot detach on a moving head.
        fraction=(.104+.896*np.sin(np.pi*sweep)**.68)*(.974+.05*np.sin(6.67*sweep+phase))
        section=np.array([-.99,.0,.99])
        radius=width*fraction
        path=p[:,None]+x[:,None]*section[None,:,None]*radius[:,None,None]
        path+=normal[:,None]*(1.-section**2)[None,:,None]*depth*fraction[:,None,None]
        normals=unit(normal[:,None]+x[:,None]*(.57*section)[None,:,None])
        across=unit(np.cross(grad[:,None],normals))
        turn=np.ones((len(p),3,1))
        tangent=np.concatenate([across,turn],axis=-1)
        # Use the source chart without interpolating across the wrap at
        # the centre of the brow. Source UVs occupy repeating pigment tiles.
        pick=np.rint(u).astype(int)%192
        height=np.rint(v).astype(int).clip(0,ROWS-1)
        uv=self.seeds['TEXCOORD_0'][height,pick]
        length=np.r_[.0,np.linalg.norm(np.diff(p,axis=0),axis=1).cumsum()]
        along=np.zeros((count,3,2))
        along[:,:,0]=phase+section*width/.068
        along[:,:,1]=length[:,None]/.167+phase*.66
        rgba=np.zeros((count,3,4))
        rgba[:,:,0]=np.clip(.63+.32*fraction[:,None]+sun,.47,1.)
        rgba[:,:,1:3]=[.78,.84]
        rgba[:,:,3]=1.-.142*fraction[:,None]
        # The separate hair shader interpolates world motion along these
        # tangents. No added rig joint, material, or per-frame script.
        attributes={'POSITION':path,'NORMAL':normals,'TANGENT':tangent,
                    'TEXCOORD_0':np.repeat(uv[:,None,:],3,axis=1),
                    'TEXCOORD_1':along,'COLOR_0':rgba,
                    'JOINTS_0':np.tile([self.head,0,0,0],(count,3,1)),
                    'WEIGHTS_0':np.tile([1.,0.,0.,0.],(count,3,1))}
        assert self.attrs.keys()==attributes.keys()
        for key,value in attributes.items():
            self.attrs[key].append(value.reshape(-1,value.shape[-1]))
        cells=np.arange((count-1)*3).reshape(-1,3)[:,:2].ravel()[:,None]
        indices=np.r_[cells+[0,1,3],cells+[3,1,4]]
        self.tri.append(indices+self.length)
        self.length+=3*count

    def trace(self,begin,end,u0,u1,radius,height,seed,wide):
        t=np.linspace(0.,1.,22 if wide else 16)
        v=begin+(end-begin)*t
        # Each lock rolls across the adjacent ridges and back again.
        u=u0+(u1-u0)*(.53*t+.47*(3.-2.*t)*t**2)
        u+=np.sin(t*np.pi)*(.51*np.sin(t*4.8+seed)+.143*np.sin(t*12.9+seed*3.15))
        u=np.mod(u,192.)
        rows=self.seeds['POSITION']
        crown=grid_sample(rows,v,u)
        n=unit(grid_sample(self.seeds['NORMAL'],v,u))
        lift=np.sin(t*np.pi)**.69
        h=height*lift*(.91+.249*np.cos(6.51*t+seed))-.0026*(1.-lift)**3
        p=crown+h[:,None]*n
        self.strip(p,n,v,u,radius,radius*.507,self.rng.uniform(-.057,.066))

    def temple(self,side,variant):
        # Small wavelets brush the ear on the outward face of the long
        # curl. Work in millimetres relative to the same crown sockets.
        roots=self.seeds['POSITION'][1]
        start=roots[(side*27)%192]
        mid=roots[(side*32)%192]
        end=roots[(side*40)%192]
        controls=np.array([start,mid,end,start,start])
        controls[0]+=np.array([-.0022*side,.001,-.003])
        controls[1]+=np.array([.0027*side,-.0073,.0021])
        controls[2]+=np.array([.0064*side,-.0051,.0017])
        controls[3]=roots[(side*40)%192]+np.array([.009*side,.0035,-.008])
        controls[4]=roots[(side*46)%192]+np.array([-.004*side,.009,-.006])
        knots=np.linspace(0.,1.,5)
        t=np.linspace(0.,1.,17)
        p=CubicSpline(knots,controls,axis=0)(t)
        curl=np.sin(np.pi*t)
        p[:,1]+=curl*(variant-1)*.00204
        p[:,0]+=side*curl*(.00174*np.cos(.37+variant*.55+3.92*t))
        p[:,2]+=curl*(variant-1)*.0019
        n=unit(np.c_[side*np.ones(len(t)),.12-.225*curl,.41-.61*t])
        self.strip(p,n,1.+t*3.,np.mod(side*(27.+19.*t),192.),
                   [.00043,.00168,.00061][variant],.00052,.02)

    def build(self):
        for side in [-1,1]:
            for variant in range(3):self.temple(side,variant)
            for k in range(19):
                base=side*(.692+2.28*k+self.rng.uniform(-.66,.672))
                scale=1.+.24*np.sin(k*1.76)
                start=self.rng.uniform(.64,3.88)
                end=start+self.rng.uniform(6.15,13.47)
                arc=self.rng.uniform(-1.76,2.74)*side
                angle=self.rng.uniform(0.,6.28)
                self.trace(start,end,base,base+arc,.00156*scale,.00224*scale,angle,True)
                self.trace(start+.02,end+.30,base+.45,base+.17+arc,.00042*scale,.00345*scale,angle,False)
                if k%3==1:
                    self.trace(start-.31,end+.63,base-.88,base+arc+.413,.00039,.00481,angle+.43,False)

    def pack(self,b,pr):
        attrs={k:np.vstack(v) for k,v in self.attrs.items()}
        tri=np.concatenate(self.tri)
        assert int(tri.min())>=0 and int(tri.max())+1==self.length<65536
        for k,v in attrs.items():
            assert len(v)==self.length and np.isfinite(v).all()
        assert np.allclose(np.linalg.norm(attrs['NORMAL'][self.original:],axis=1),1.)
        assert np.allclose(np.linalg.norm(attrs['TANGENT'][self.original:,:3],axis=1),1.)
        a,bp,c=attrs['POSITION'][np.concatenate(self.tri[1:])].transpose(1,0,2)
        normal=unit(np.cross(bp-a,c-a))
        sign=dot(normal,unit(attrs['NORMAL'][np.concatenate(self.tri[1:])].mean(axis=1)))
        assert np.all(sign>.25), 'Folded or edge-on filament'
        print(self.length-self.original,'new vertices.',len(sign),'facets. Alignment',
              np.percentile(sign,[0,1,50]).round(3),(sign<0).sum(),'folds')
        pr['attributes']={k:b.array(v,component=5123 if k=='JOINTS_0' else 5126)
                          for k,v in attrs.items()}
        pr['indices']=b.array(tri.ravel(),component=5123)


def comb(source,target,role):
    name='promise-'+role+'.glb'
    src=Source(source/name)
    b=copy_scene(src)
    pr=dict(parts(b))['SweptHair']
    surface=Comb(src,pr,71828 if role=='rama' else 19177)
    surface.build()
    surface.pack(b,pr)
    save(b,target/name)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('source',type=Path)
    parser.add_argument('target',type=Path)
    cli=parser.parse_args()
    assert cli.source.resolve()!=cli.target.resolve()
    cli.target.mkdir(parents=True,exist_ok=True)
    for who in ('rama','lakshmana'):
        comb(cli.source,cli.target,who)
