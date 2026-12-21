"""Pack a second UV set for actual occlusion inside an arch or market stall."""
import numpy as np
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'cache/cast16/xatlas311'))
import xatlas

def unfold(file):
    raw=np.load(file)
    p,t=raw['pos'],raw['faces']
    scale=int(raw['span'])
    _,original,inv=np.unique(p.round(5),axis=0,return_index=True,return_inverse=True)
    # Do not combine opposing faces from the cloth canopies. Keep the
    # position seams on overlapping faces that run in opposite directions.
    tri=inv.ravel()[t].astype(np.uint32)
    atlas=xatlas.Atlas()
    atlas.add_mesh(p[original].astype('f'),tri)
    packing=xatlas.PackOptions()
    packing.resolution=scale
    packing.padding=3 if scale<900 else 5
    packing.bilinear=True
    charts=xatlas.ChartOptions()
    charts.max_iterations=2
    charts.normal_deviation_weight=2.96
    atlas.generate(chart_options=charts,pack_options=packing)
    m,i,u=atlas[0]
    assert atlas.atlas_count==1 and np.all(m[i]==tri)
    data,vertices=np.unique(np.column_stack((t.ravel(),i.ravel())),axis=0,return_inverse=True)
    uv=u[data[:,1]]
    print(file.stem,atlas.chart_count,'charts',atlas.width,atlas.height,'vertices',len(uv),flush=True)
    np.savez(file.with_suffix('.uv.npz'),original=data[:,0],faces=vertices.reshape(-1,3),uv=uv)

if __name__=='__main__':
    for file in sys.argv[1:]:
        unfold(Path(file))
