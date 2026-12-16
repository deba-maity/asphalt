"""Ease the fabric around the upper arm through a held flute, a walk and a call."""
from scan import *
from deformation import Fit
from surface import save,copy_scene
from dresswork import write,source_layer
from argparse import ArgumentParser

def adapt(src,take,piece,prefix,passes,step):
    part=Skinned(src,piece)
    d=np.load(CACHE/(take.header['tag']+'-'+piece+'.npz'))
    q=d['q'].min(0)
    tri=part.mesh.tri
    bad=d['indices'][q<.003]
    fields,outer=source_layer(src,piece)
    data={k:v.copy() for k,v in fields.items()}
    if not len(bad):return data,outer.tri
    seq=np.unique(np.r_[np.arange(0,len(take.samples),step),d['seq'][d['q'][:,q<.003].argmin(0)]])
    ring=tri[np.isin(tri,tri[bad]).any(1)]
    mask=np.zeros(len(part.mesh.p),bool)
    mask[np.unique(ring)]=True
    job=Fit(part,take,'silk',seq,mask)
    job.part=piece
    job.delta=4.91 if piece=='Choli' else .89
    job.change=.145 if piece=='Choli' else .033
    result=job.train(passes)
    job.save(result,prefix)
    file=np.load(CACHE/(prefix+'-malini-'+piece+'.npz'))
    ids=file['indices']
    for key,field in [('POSITION','points'),('WEIGHTS_0','weights'),('JOINTS_0','joints')]:
        data[key][ids]=file[field]
    return data,outer.tri

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('out')
    cli.add_argument('--passes',type=int,default=7)
    cli.add_argument('--step',type=int,default=11)
    cli.add_argument('--source')
    cli.add_argument('--pieces',nargs='+',default=['Choli','WovenBorder'])
    a=cli.parse_args()
    src=Source(CACHE/(a.source+'-promise-malini.glb') if a.source else ART/'promise-malini.glb')
    b=copy_scene(src)
    m=Motion(a.label)
    m.header['tag']=a.label
    for part in a.pieces:
        write(b,part,adapt(src,m,part,a.out,a.passes,a.step))
    save(b,CACHE/(a.out+'-promise-malini.glb'))
