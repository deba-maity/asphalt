"""Trace the visible cornea through a complete blink, including shifted gaze."""
from surface import *
from portrait import expression_delta
from eyes import groups
from argparse import ArgumentParser


def watch(path,step=.145):
    src=Source(path)
    pr=next(parts(src))[1]
    g=Surface.read(src,pr)
    delta={k:expression_delta(src,t['POSITION']) for k,t in zip(src.doc['meshes'][0]['extras']['targetNames'],pr['targets'])}
    base=g.tri[g.uv[g.tri,0].min(1)>=0]
    l,r=groups(g.p,base)
    skin=base[~(l|r)[base].any(1)]
    globe=base[(l|r)[base].all(1)]
    x,y=np.meshgrid(np.r_[np.arange(-44.,-12.,step),np.arange(12.,44.,step)],np.arange(70.,99.,step))
    p=np.column_stack([x.ravel(),y.ravel(),np.full(x.size,145.)])*.001
    forward=np.tile([.0,.0,-1.],(len(p),1))
    def trace(v,tri):
        return Tracer(v[tri]).first(p,forward,.122)
    for m in [.0,.34,.64,.82,.95,1.]:
        posed=g.p+delta['Blink']*m
        cover=trace(posed,skin)
        rows=[]
        for key in ['LookLeft','LookRight','LookUp','LookDown','neutral']:
            d=delta.get(key,.0)
            diff=(cover-trace(posed+.78*d,globe))*1000.
            active=diff>0.
            rows.append(round(active.sum()*step**2,1))
            if m==1. and active.sum()>0:
                print(' ',key,'exposed bounds',np.round(np.stack([p[active].min(0),p[active].max(0)])[:,:2]*1000.,1).tolist(),'depth',np.round(diff.max(),2))
        print('blink',m,'cornea mm2',np.round(rows,1))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('name')
    args=cli.parse_args()
    watch(CACHE/(args.name+'-sita-portrait.glb'))