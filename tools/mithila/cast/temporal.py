"""Evaluate subpixel crawl on a stationary performer at 1/8 pixel increments.
Record the 95th / 99th percentile frame-to-frame curvature of encoded luma.
The test also records a 43-degree orbit for inspection of material response.
Compare only matched poses, cameras, sample count and display resolution.
"""
import json
import sys
from surface import CACHE, TOOLS, np, Image

REGIONS={
    "face":(485,155,542,208),"hair":(482,104,550,146),
    "mala":(449,257,489,370),
    "sash":(507,345,529,383),"sash_trim":(468,400,506,433),
    "sash_tail":(399,592,433,690),"brocade":(448,501,580,539),
    "folds":(556,557,606,809),"border":(560,818,635,845),
    "skin":(530,414,572,479)
}


def pan(label,suffix=''):
    folder=TOOLS/'cache/mithila-portraits'/label
    frames=[]
    for i in range(21):
        pixels=np.array(Image.open(folder/f'pan_{i}{suffix}.png').convert('RGB'))
        y=pixels @ np.array([.2126,.7152,.0722],dtype=np.float32)
        frames.append(y)
    stack=np.stack(frames)
    curvature=np.abs(np.diff(stack,n=2,axis=0))
    # Two frames a full pixel apart should agree after a one-pixel shift.
    travel=np.abs(stack[8:,:,:-1]-stack[:-8,:,1:])
    report={}
    for section,(x0,y0,x1,y1) in REGIONS.items():
        f=curvature[:,y0:y1,x0:x1]
        results = [*np.percentile(f,[50.,95.,99.]),np.mean(f>25.),travel[:,y0:y1,x0:x1].mean()]
        report[section]=np.round(results,4).tolist()
        print(section,report[section])
    (CACHE/(label+suffix+'-temporal.json')).write_text(json.dumps(report,indent=2)+'\n')


if __name__=='__main__':
    for suffix in ['', '_2x', '_4x']:
        if (TOOLS/'cache/mithila-portraits'/sys.argv[1]/('pan_20'+suffix+'.png')).exists():
            print('Sample mode',suffix or 'standard')
            pan(sys.argv[1],suffix)
