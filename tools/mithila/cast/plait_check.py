"""Measure the moving plait against the actual shoulder and drape surfaces."""
from scan import *
from argparse import ArgumentParser


def layers(src,labels):
    rows=[]
    for name in labels:
        target=Skinned(src,name)
        g=target.mesh
        centre=g.p[g.tri].mean(1)
        back=(centre[:,1]>1.098)&(centre[:,2]<.014)&(abs(centre[:,0])<.281)
        if name=='WovenBorder':
            tie=np.isin(target.joints[:,0],[target.names.index('Head'),target.names.index('BraidEnd')])
            back&=~tie[g.tri].any(1)
        ids,tri=np.unique(g.tri[back],return_inverse=True)
        rows.append((target,ids,tri.reshape(-1,3)))
    return rows


def check(src,motion,step):
    hair=Skinned(src,'Hair')
    g=hair.mesh
    ids,tri=np.unique(g.tri[(g.p[g.tri,1].min(1)<1.628)&(g.p[g.tri,2].max(1)<-.078)],return_inverse=True)
    tri=tri.reshape(-1,3)
    levels=(1.64-np.r_[g.p[ids],g.p[ids][tri].mean(1)][:,1])*1.e3
    cover=layers(src,['Drape','Skin','WovenBorder','Choli'])
    seq=np.arange(0,len(motion.samples),step)
    tests=np.zeros((len(seq),len(levels)),dtype='f')
    for j in range(0,len(seq),28):
        f=seq[j:j+28]
        batch=hair.pose(motion,f,ids,False)
        shell=np.concatenate([target.pose(motion,f,i,False)[:,t] for target,i,t in cover],axis=1)
        aim=unit(motion.matrices(f,['spine_03'])[:,0,:,2])
        for i,(v,b,axis) in enumerate(zip(batch,shell,aim)):
            p=np.r_[v,v[tri].mean(1)]
            distance=Tracer(b).first(p-.18*axis,np.tile(axis,(len(p),1)),.40)
            tests[j+i]=1.e3*(distance-.18)
    worst=tests.min(1)
    for k in range(0,400,50):
        band=(levels>k)&(levels<=k+50)
        if not band.any():continue
        print(k,np.percentile(tests[:,band].min(1),[0,5,50,95,100]).round(1))
    print('total',len(seq),'poses with overlap',np.sum(worst<.0),
          'outside mm',np.percentile(worst,[.0,5.,50.,95.,100.]).round(2))
    print('worst',[(int(i),*motion.samples[seq[i]][:3]) for i in np.argsort(worst)[:3]])


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('source')
    cli.add_argument('motion')
    cli.add_argument('--stride',type=int,default=16)
    cfg=cli.parse_args()
    check(Source(CACHE/(cfg.source+'-promise-videha.glb')),Motion(cfg.motion),cfg.stride)
