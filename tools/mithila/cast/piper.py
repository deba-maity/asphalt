"""Malini's portrait. Transfer the river musician's original landmarks onto
the facial topology that can articulate speech, keeping the throat ring fixed.
"""
from surface import *
from scipy.spatial import cKDTree
from portrait import expression_delta
import princess,tongue,creases
from argparse import ArgumentParser


def scan(actor):
    scene=Source(ACTORS/(actor+'-head.glb'))
    return Surface.read(scene,next(parts(scene))[1])


def features():
    a,b=scan('sita'),scan('kaikeyi')
    d,j=cKDTree(b.uv).query(a.uv)
    p=a.p.astype(float)*1000.
    delta=b.p[j]*1000.-p
    # Ignore samples on the lining of the mouth and behind the visible eye.
    trusted=(d<.0027)&(np.linalg.norm(delta,axis=1)<13.)&(a.uv[:,0]>.32)&(a.uv[:,0]<.68)
    trusted&=(p[:,2]>22.)&(p[:,1]<140.)&(p[:,1]>-7.)
    radius,idx=cKDTree(p[trusted]).query(p,k=23)
    error=d[trusted][idx]
    reliability=np.exp(-(radius/12.)**2-(error/.0015)**2)
    field=(delta[trusted][idx]*reliability[:,:,None]).sum(1)/np.maximum(1.e-6,reliability.sum(1))[:,None]
    x,y,z=p.T
    u=abs(x)
    allow=smooth(z,36.,68.)*smooth(y,-5.,8.)*(1.-smooth(u,52.,71.))*(1.-smooth(y,107.,127.))
    # Eyeballs occupy their original centres. The corner of the mouth and
    # the base of the nose move together when the piper takes a breath.
    protect=smooth(abs(y-83.),7.,17.)
    allow*=1.-smooth(u,8.,19.)*(1.-smooth(u,42.,56.))*(1.-protect)
    scale=np.array([.76,.51,.73])
    field*=allow[:,None]*scale
    return field*.001


def piper():
    transfer=features()
    def shape(points):
        x,y,z=points.T*1000.
        u=abs(x)
        def local(a,b,s,t):
            return np.exp(-((u-a)/s)**2-((y-b)/t)**2)
        side=np.tanh(x/8.)
        weight=smooth(z,21.,72.)*(1.-smooth(u,57.,69.))*smooth(y,-22.,-6.)
        malar=local(46.,60.,18.,17.)
        jaw=local(45.,24.,20.,25.)
        chin=local(0.,4.,22.,15.)
        mouth=local(0.,27.,28.,15.)
        # A long lower face, wider base of the nose, and high prominent
        # cheekbones, with more of a break into the soft part of the jaw.
        dx=side*(2.12*malar+1.49*jaw+1.09*local(12.,51.,9.,11.)+.77*chin)
        dx+=.021*x*mouth-.42*side*local(22.,83.,14.,10.)
        dy=.31*side*local(24.,64.,14.,13.)-1.4*chin
        dy+=2.8*local(13.,98.,13.,11.)-4.28*local(39.,101.,15.,12.)
        dy+=1.75*local(22.,26.,9.,9.)+.71*malar+.55*side*local(41.,100.,18.,12.)
        dz=3.18*malar-1.43*local(44.,32.,16.,14.)-1.29*local(3.,67.,11.,23.)
        dz-=1.03*chin+2.7*local(0.,54.,11.,11.)*smooth(z,99.,116.)
        dz+=.92*local(37.,86.,16.,18.)+.86*local(16.,24.,14.,10.)
        return points+transfer+.001*weight[:,None]*np.stack([dx,dy,dz],axis=1)
    return shape


def face(name):
    princess.build(name,'malini',piper())
    file=CACHE/(name+'-malini-portrait.glb')
    source=Source(file)
    pr=next(parts(source))[1]
    g=Surface.read(source,pr)
    names=source.doc['meshes'][0]['extras']['targetNames']
    motion=np.stack([expression_delta(source,t['POSITION']) for t in pr['targets']])
    adjusted=tongue.articulate(g,names,motion,'malini')
    b=copy_scene(source)
    for tar,v in zip(b.doc['meshes'][0]['primitives'][0]['targets'],adjusted):
        tar['POSITION']=b.array(v)
    save(b,file)
    creases.build(file,ART/'malini-portrait.glb',.803)


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('label')
    face(parser.parse_args().label)
