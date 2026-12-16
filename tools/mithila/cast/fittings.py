"""Trace the inner rim of the moving ear drops towards the actor's jaw.
This measures the air gap below the piercing, excluding the fixed ring.
"""
from scan import *
from argparse import ArgumentParser

def distance(label,every):
    take=Motion(label)
    role=take.name
    skin=Skinned(Source(ART/('promise-'+role+'.glb')),'Diadem')
    source=Source(ART/(role+'-portrait.glb'))
    face=Surface.read(source,next(parts(source))[1])
    shell=Tracer(face.cloud(PIVOT))
    p=skin.mesh.p
    seq=np.arange(0,len(take.samples),every)
    for side,j in [(1.,'KundalaL'),(-1.,'KundalaR')]:
        ids=np.flatnonzero((side*p[:,0]>.055)&(p[:,1]<1.688))
        if not len(ids):continue
        gaps=[]
        for chunk in range(0,len(seq),128):
            group=seq[chunk:chunk+128]
            pts=skin.pose(take,group,ids,False)
            parent=take.matrices(group,['Head'])[:,0]
            head=np.einsum('bij,bnj->bni',np.linalg.inv(parent[:,:,:3]),pts-parent[:,None,:,3])
            direction=np.zeros_like(head).reshape(-1,3)
            direction[:,0]=-side
            t=shell.first(head.reshape(-1,3)-.035*direction,direction,.152)
            gaps.extend((t.reshape(len(group),-1)-.035).min(1))
        mm=np.array(gaps)*1000.
        print(j,'samples',len(mm),'negative',int(np.sum(mm<.0)),
              'mm',np.round(np.percentile(mm,[.0,1.,5.,50.,100.]),2),
              take.samples[seq[mm.argmin()]][:3],flush=True)

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('take')
    cli.add_argument('--stride',type=int,default=2)
    a=cli.parse_args()
    distance(a.take,a.stride)
