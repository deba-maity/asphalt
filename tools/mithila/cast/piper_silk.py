"""Wash green drape, hinged leaf earrings, braid with jasmine ties.
Work in the rest space of the procession rig so the sleeve seams remain paired.
"""
from surface import *
from regalia import Gold,EAR,GOLD,JADE,PEARL,AMBER,RED,X,Y,Z,TAU
from dresswork import write,source_layer
from kanthi import Curve
from argparse import ArgumentParser


def leaves(g,bell,ear):
    side=np.sign(ear[0])
    n=unit(np.array([side*.559,.027,.835]))
    u=unit(np.cross(Y,n))
    v=unit(np.cross(n,u))
    frame=np.array([u,v,n])
    g.joint='Head'
    anchor=ear+[side*4.,-4.,1.64]
    g.bead(ear+1.54*n,[4.45,4.68,2.55],GOLD,12,5,frame)
    g.bead(ear+3.84*n,[2.79,3.05,1.15],JADE,10,6,frame)
    g.circle(anchor,u,v,2.49,.83,GOLD,steps=12)
    # The pear-shaped hoop is turned in the plane of the lobe.
    g.joint=bell
    centre=anchor+[5.66*side,-16.25,1.13]
    t=np.linspace(0.,TAU,33)
    xy=centre+np.outer(10.48*np.sin(t)*(1.-.36*np.cos(t)),u)+np.outer(14.36*np.cos(t),v)
    xy+=np.outer(1.08*np.sin(2.*t),n)
    g.path(xy,1.16-.34*np.cos(t),7,GOLD,n,closed=True)
    g.path(np.array([anchor+v*.7,anchor-1.05*v+side*1.7*u,xy[0]]),1.13,7,GOLD,n)
    for idx in [12,14,16,18,20]:
        g.bead(xy[idx]-2.17*v,[1.66,2.1,1.74],PEARL if idx!=16 else RED,7,4,frame)
    g.path(np.array([xy[0],centre+5.*v]),.69,6,GOLD,n)
    g.bead(centre+1.24*v,[3.62,5.83,1.98],GOLD,10,5,frame)
    g.bead(centre+1.24*v+1.18*n,[3.04,4.98,1.51],JADE,10,6,frame)


def blossom(g,centre,radius):
    for k in range(6):
        t=TAU*(k+.17)/6.
        ray=Z*np.cos(t)+X*np.sin(t)
        u=unit(np.cross(Y,ray))
        base=centre+radius*ray
        for j in range(5):
            a=TAU*j/5.
            petal=unit(u*np.sin(a)+Y*np.cos(a))
            g.bead(base+petal*3.6,[2.57,4.78,2.77],PEARL,6,4,np.array([np.cross(ray,petal),petal,ray]))
        g.bead(base+2.5*ray,[2.8,2.5,2.31],AMBER,7,4)


def costume(stem):
    src=Source(ART/'promise-videha.glb')
    b=copy_scene(src)
    names=[src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
    g=Gold(names)
    for joint,ear in EAR.items():leaves(g,joint,ear)
    f,hair=source_layer(src,'Hair')
    # Roll the braid into a tighter, shorter plait on her upper back.
    p=(hair.p-PIVOT)*1000.
    x,y,z=p.T
    weight=smooth(-y,4.,120.)*smooth(-z,53.,92.)
    radius=1.-.147*weight
    p[:,0]=x*radius+weight*(2.74*np.sin(y*.015)-6.55)
    p[:,1]=y*(1.-.113*weight)
    p[:,2]=z*radius-128.*(1.-radius)
    f['POSITION']=p*.001+PIVOT
    write(b,'Hair',(f,hair.tri))
    for i,height in enumerate([-51.,-269.,-331.]):
        pick=np.where(abs(p[:,1]-height)<6.)[0]
        centre=p[pick].mean(0)
        radius=[15.87,10.69,8.95][i]
        # Use the braid's interpolated four-bone weights for every tie.
        weights=np.zeros(len(names))
        np.add.at(weights,f['JOINTS_0'][pick],f['WEIGHTS_0'][pick]/len(pick))
        idx=np.argsort(-weights)[:4]
        g.along=(idx,weights[idx]/weights[idx].sum())
        for o in [-2.,2.]:g.circle(centre+Y*o,X,Z,radius,2.26,RED if i else GOLD,18)
        if i!=1:blossom(g,centre,radius+1.12)
        else:g.circle(centre,X,Z,radius+1.72,1.57,GOLD,18)
    g.along=None
    # Two turns of twisted gold, small green glass beads and a single
    # carnelian at the hollow of her throat. Follow the skin down to
    # the breastbone instead of binding the front to a single joint.
    band=Curve(src,1.581,.047,3.991)
    band.string(g,.83,GOLD)
    band.string(g,.67,GOLD,2.21)
    for i in range(-11,12):
        p,n,u,t,g.along=band.at(7.78*i)
        frame=np.array([t,u,n])
        if i:
            g.bead(p+n*.53+u*.74,[2.32,3.09,2.57],JADE if i%3 else GOLD,7,4,frame)
        else:
            g.bead(p+n*.73-u*1.58,[5.03,6.12,2.12],GOLD,12,6,frame)
            g.bead(p+n*2.23-u*1.58,[3.58,4.92,1.97],RED,10,5,frame)
            g.bead(p+n*1.03-u*9.63,[1.75,2.94,1.75],PEARL,8,5,frame)
    g.along=None
    g.export(b)
    for label in ('Skin','Choli','Drape','WovenBorder'):
        data,geo=source_layer(src,label)
        pt=geo.p.astype(float)
        x,y,z=pt.T
        # A more grounded silhouette across the ribs and hip. Carry the
        # same profile under the sari to keep its fitted edge at the waist.
        waist=smooth(y,.76,.966)*(1.-smooth(y,1.21,1.46))*(1.-smooth(abs(x),.09,.23))
        hem=(1.-smooth(y,.23,.9))*smooth(y,.05,.12)
        side=1.+.096*waist+.024*hem
        depth=1.+.053*waist+.021*hem
        data['POSITION']=np.column_stack([x*side,y,z*depth])
        data['NORMAL']=unit(geo.n/np.column_stack([side,np.ones(len(side)),depth]))
        write(b,label,(data,geo.tri))
    save(b,CACHE/(stem+'-promise-malini.glb'))


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('label')
    costume(parser.parse_args().label)
