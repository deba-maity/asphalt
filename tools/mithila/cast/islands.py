"""Generate a single non-overlapping skin layout, offline with xatlas 0.0.11.

This file can run under the bundled art-tools Python (3.11). Its only
inputs are positions and triangles. Names and animation data stay local
to the primary cooker and don't depend on changes to the chart library.
"""
from pathlib import Path
import sys
import numpy as np

cache=Path(__file__).resolve().parents[2]/'cache/cast16'
sys.path.insert(0,str(cache/'xatlas311'))
import xatlas


def unwrap(source, output):
    data=np.load(source)
    vertices,faces=data['p'],data['tri']
    _,indices,inverse=np.unique(np.round(vertices,6),axis=0,return_index=True,return_inverse=True)
    triangles=inverse.ravel()[faces].astype(np.uint32)
    x=xatlas.Atlas()
    x.add_mesh(vertices[indices].astype('f'),triangles)
    pack=xatlas.PackOptions()
    pack.padding=8
    pack.resolution=1024
    pack.bilinear=True
    chart=xatlas.ChartOptions()
    chart.max_iterations=4
    chart.normal_deviation_weight=2.85
    x.generate(chart_options=chart,pack_options=pack)
    mapping,ix,tex=x[0]
    if x.atlas_count!=1 or not np.all(mapping[ix]==triangles):
        raise ValueError('Must preserve original face order and winding')
    # Retain any original splits with independent joint weights or normals.
    keys=np.column_stack([faces.ravel(),ix.ravel()])
    remap,ids=np.unique(keys,axis=0,return_inverse=True)
    uv=tex[remap[:,1]]
    print('charts',x.chart_count,'utilisation',round(x.utilization,3),'vertices',len(uv),
          'source',len(vertices),'size',x.width,x.height,flush=True)
    np.savez(output,origin=remap[:,0],tri=ids.reshape(-1,3),uv=uv)


if __name__=='__main__':
    unwrap(sys.argv[1],sys.argv[2])
