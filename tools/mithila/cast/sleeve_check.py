"""Inspect the fitted cuff, shoulder opening and skin on recorded poses."""
from scan import *
from argparse import ArgumentParser

def check(label,step):
    src=Source(ART/'promise-videha.glb')
    take=Motion(label)
    for part in ('Choli','Skin'):
        body=Skinned(src,part)
        mesh=body.mesh
        keep=np.ones(len(mesh.tri),bool)
        if part=='Skin':
            centre=mesh.p[mesh.tri].mean(1)
            keep=(centre[:,0]>.117)&(centre[:,0]<.713)&(centre[:,1]>1.) # moving arm
        info=orientation(body,take,keep,np.arange(0,len(take.samples),step))
        print(label,part,info['samples'],info['peak'],info['worst'],flush=True)

if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('labels',nargs='+')
    parser.add_argument('--step',type=int,default=1)
    args=parser.parse_args()
    for name in args.labels:check(name,args.step)
