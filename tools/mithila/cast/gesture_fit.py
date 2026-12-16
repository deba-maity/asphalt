"""Fit the inside of Sita's elbow and the high back of her blouse to the score."""
from scan import *
from surface import copy_scene,save
from deformation import Fit
from argparse import ArgumentParser

def solve(src,take,prefix,passes):
    for piece in ('Choli','Skin'):
        item=Skinned(src,piece)
        x,y,z=item.mesh.p.T
        if piece=='Choli':
            mask=(abs(x-.072)<.019)&(abs(y-1.558)<.025)&(abs(z+.012)<.027)
        else:
            mask=(x>.467)&(x<.553)&(y>1.36)
        job=Fit(item,take,'silk' if piece=='Choli' else 'elbowL',np.arange(0,len(take.samples),5),mask)
        job.part='express-'+piece
        if piece=='Choli':
            job.delta=1.90
            job.change=.08
        out=job.train(passes)
        job.save(out,prefix)

def transfer(src,prefix,label):
    b=copy_scene(src)
    for name,pr in parts(src):
        if name not in ('Skin','Choli'):continue
        data=np.load(CACHE/(prefix+'-sita-express-'+name+'.npz'))
        ids=data['indices']
        for key,field in [('POSITION','points'),('WEIGHTS_0','weights'),('JOINTS_0','joints')]:
            n=pr['attributes'][key]
            info=b.doc['accessors'][n]
            view=b.doc['bufferViews'][info['bufferView']]
            assert 'byteStride' not in view
            start=view.get('byteOffset',0)+info.get('byteOffset',0)
            value=src.array(n).copy()
            if key=='POSITION':assert np.max(abs(value[ids]-data['before']))<.000031
            value[ids]=data[field]
            blob=value.tobytes()
            b.binary[start:start+len(blob)]=blob
    save(b,CACHE/(prefix+'-'+label))

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('take')
    cli.add_argument('--passes',type=int,default=6)
    cli.add_argument('--skip-fit',action='store_true')
    args=cli.parse_args()
    if not args.skip_fit:
        solve(Source(ART/'promise-videha.glb'),Motion(args.take),args.label,args.passes)
    for label in ('promise-videha.glb','promise-bride.glb'):
        transfer(Source(ART/label),args.label,label)
