"""Repair the remaining small folds after the movement and costume are final.
Use the actual performed poses. Expand the affected neighbourhood by one
ring, propagating all changes across welded vertices at material seams.
"""
from scan import *
from deformation import Fit
from surface import copy_scene,save
from argparse import ArgumentParser
from pathlib import Path

def fit(label,prefix,source=None,passes=6,limit=.009,step=9):
    motion=Motion(label)
    role=motion.name
    src=Source(source or ART/('promise-'+role+'.glb'))
    data=np.load(CACHE/(label+'-scan.npz'))
    order=data['indices']
    q=data['q'].min(0)
    faces=order[q<limit]
    print('candidate triangles',len(faces),'minimum',q.min(),flush=True)
    skin=Skinned(src,'Skin')
    p=skin.mesh.p
    tri=skin.mesh.tri
    b=copy_scene(src)
    a=dict(parts(src))['Skin']['attributes']
    changed={key:src.array(a[key]).copy() for key in ('POSITION','JOINTS_0','WEIGHTS_0')}
    if len(faces):
        seen=np.zeros(len(p),dtype=bool)
        x,y,z=p[tri[faces]].mean(1).T
        u=abs(x)
        zones={'shoulder':(u<=.384)&(y>1.162),'elbow':(u>.384)&(u<.64),'hand':(u>=.64),'arch':(y<.143)}
        seq=np.unique(np.r_[np.arange(0,len(motion.samples),step),data['seq'][data['q'][:,q<limit].argmin(0)]])
        for tag,select in zones.items():
            for side in ('L','R'):
                mask=select&((x>.0)==(side=='L'))
                if not mask.any():continue
                region=tri[faces[mask]]
                ids=np.unique(region)
                one_more=np.unique(tri[np.isin(tri,ids).any(1)])
                free=np.zeros(len(p),bool)
                free[one_more]=True
                job=Fit(skin,motion,tag+side,seq,free)
                # Don't let zero-weight channels introduce remote influences
                # (particularly the world root) when a finger closes.
                dead=job.w<1.e-6
                distant=np.isin(job.bones,[i for i,s in enumerate(skin.names) if s in ['root','pelvis','spine_01']])
                replace=dead&distant
                if replace.any():
                    dominant=job.w.argmax(1)
                    preferred=job.by_id[np.arange(len(dominant)),dominant]
                    job.by_id[replace]=np.broadcast_to(preferred[:,None],replace.shape)[replace]
                    job.bones[replace]=job.unique[job.by_id[replace]]
                job.delta=min(job.delta,2.1)
                job.change=min(job.change,.11)
                result=job.train(passes)
                job.save(result,prefix)
                f=np.load(CACHE/(prefix+'-'+role+'-'+tag+side+'.npz'))
                ids=f['indices']
                if seen[ids].any():raise ValueError('Overlap in '+tag+side)
                seen[ids]=True
                for key,field in [('POSITION','points'),('WEIGHTS_0','weights'),('JOINTS_0','joints')]:
                    changed[key][ids]=f[field]
        for key,v in changed.items():
            info=b.doc['accessors'][a[key]]
            view=b.doc['bufferViews'][info['bufferView']]
            assert 'byteStride' not in view
            start=view.get('byteOffset',0)+info.get('byteOffset',0)
            blob=v.tobytes()
            b.binary[start:start+len(blob)]=blob
        print('modified',int(seen.sum()),'of',len(p))
    save(b,CACHE/(prefix+'-promise-'+role+'.glb'))

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('take')
    cli.add_argument('name')
    cli.add_argument('--source',type=Path)
    cli.add_argument('--passes',type=int,default=6)
    cli.add_argument('--limit',type=float,default=.009)
    cli.add_argument('--step',type=int,default=9)
    a=cli.parse_args()
    fit(a.take,a.name,a.source,a.passes,a.limit,a.step)
