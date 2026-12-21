"""Check the fitted face and nath against speech mixes captured by sita_portrait.gd.

Read the final mouth, brow, eye and lid weights in their actual channel order.
The nose pin is part of the animated head. All added jewellery is on the head
joint. Trace from the outside back to the cheek and report any penetration.
"""
import sys
from study import ART, Source, Surface, np, parts, head_name, smooth, unit, dot
from scan import Motion
from surface import Tracer
from videha import Setting
from lotus_silk import nath
from lotus_portrait import original_heads
from drape_balance import source_path


def fitted(p):
    # Mirror the pre-lighting sculpture on Sita's portrait, in local metres.
    x,y,z=p.transpose(2,0,1)
    u=abs(x)
    front=smooth(z,.014,.072)
    mid=1.-smooth(u,.012,.037)
    jaw=smooth(y,-.012,.026)*(1.-smooth(y,.033,.069))
    cheek=smooth(y,.026,.054)*(1.-smooth(y,.059,.086))
    bridge=smooth(y,.032,.049)*(1.-smooth(y,.059,.081))
    chin=smooth(y,-.026,-.004)*(1.-smooth(y,-.001,.023))
    brow=smooth(y,.089,.105)*(1.-smooth(y,.105,.134))
    flank=smooth(u,.017,.053)
    q=p.copy()
    q[:,:,0]*=1.+front*(-.011*jaw*flank-.017*cheek*flank)
    q[:,:,1]-=front*chin*.00009
    q[:,:,2]+=front*(mid*bridge*.00031-flank*cheek*.017*.049+mid*chin*.00009*.56)
    inner=smooth(u,0.,.019)
    a=u-.03119
    b=y-.09393
    def patch(x,y):
        return np.exp(-x*x-y*y)
    eyes=patch(a/.032,b/.021)*smooth(z,.049,.084)
    wings=patch(x/.016,(y-.061)/.013)*smooth(z,.089,.108)
    mouth=patch(x/.029,(y-.033)/.013)*smooth(z,.066,.099)
    pad=patch((u-.027)/.016,(y-.032)/.022)*smooth(z,.069,.104)
    q[:,:,0]+=eyes*.037*.34*np.sign(x)*inner*a+x*(-.035*wings+.009*mouth)+x*.004*pad
    q[:,:,1]+=eyes*(.037*b+.004*a*inner)+inner*brow*front*(.004*a*.49+.037*.004)
    q[:,:,1]+=mouth*(.0015+.075*(y-.024))*inner+.00217*mouth*(1.-inner)+.00038*pad
    q[:,:,2]+=eyes*.037*.012+wings*.035*.006-mouth*.009*.01+.00023*mouth+.00093*pad
    cushion=patch(x/.024,(y-.007)/.009)*smooth(z,.058,.092)
    roll=smooth(y,-.013,-.004)*(1.-smooth(y,-.004,.007))
    groove=smooth(y,.008,.014)*(1.-smooth(y,.014,.019))
    q[:,:,2]+=.0047*cushion-mid*front*(.0046*roll+.00053*groove)
    q[:,:,1]+=front*(.00148*roll+.00091*cushion)-.00094*mouth*inner
    q[:,:,0]+=x*(.044*cushion+.032*roll*front)
    return q


def evaluate(label):
    motion=Motion(label)
    src=Source(ART/head_name('sita'))
    base=Source(source_path('videha').parent/head_name('sita'))
    count=len(Surface.read(base,next(parts(base))[1]).p)
    prim=next(parts(src))[1]
    g=Surface.read(src,prim)
    names=src.doc['meshes'][0]['extras']['targetNames']
    assert len(names)==28 and set(names)==set(motion.header['channels'])
    order=[motion.header['channels'].index(name) for name in names]
    mix=np.asarray([sample[-1] for sample in motion.samples],dtype='f')[:,order]
    assert np.isfinite(mix).all() and np.any(mix[:,0]>.55)
    dp=np.array([src.array(a['POSITION']).ravel() for a in prim['targets']])
    dn=np.array([src.array(a['NORMAL']).ravel() for a in prim['targets']])
    setting=Setting()
    nath(setting)
    points=np.array(setting.p)*.001
    directions=unit((points-[0.,.065,.019])*[1.,.34,1.])
    surface=g.tri[(g.uv[g.tri,0]>.0).all(1)]
    zone=(g.p[:,0]>-.012)&(g.p[:,1]<.123)&(g.p[:,1]>-.002)&(g.p[:,2]>.009)
    surface=surface[zone[surface].any(1)]
    new=g.tri[(g.tri>=count).any(1)]
    n_tested, rays, overlaps, folded, smallest, worst=0,0,0,0,1.,1.
    for start in range(0,len(mix),24):
        batch=mix[start:start+24]
        position=fitted(g.p[None]+(batch@dp).reshape(-1,len(g.p),3))
        normal=unit(g.n[None]+(batch@dn).reshape(-1,len(g.p),3))
        a,b,c=position[:,new].transpose(2,0,1,3)
        shape=dot(np.cross(b-a,c-a),normal[:,new].sum(2))
        scale=np.maximum(dot(b-a,b-a)+dot(c-a,c-a),1.e-12)
        folded+=int((shape<0.).sum())
        worst=min(worst,float((shape/scale).min()))
        n_tested+=shape.size
        for i,p in enumerate(position):
            if motion.samples[start+i][0]!='wedding':continue
            dist=Tracer(p[surface]).first(points+.043*directions,-directions,.09)-.043
            smallest=min(smallest,float(dist.min()))
            overlaps+=int((dist<0.).sum())
            rays+=len(points)
        if start%4800==0:
            print(label,start,'of',len(mix),'folds',folded,'overlaps',overlaps,flush=True)
    print(label,len(mix),'frames',n_tested,'new face checks',folded,'folds',worst,
          rays,'ring rays',overlaps,'overlaps','min mm',round(smallest*1000,3) if rays else '-',flush=True)
    return folded==0 and overlaps==0


if __name__=='__main__':
    if not sys.argv[1:]:
        raise SystemExit('Provide one or more capture labels')
    original_heads()
    raise SystemExit(0 if all([evaluate(label) for label in sys.argv[1:]]) else 1)
