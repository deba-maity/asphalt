"""Cuff, waist, and hem inspection in local character space during the walk."""
from scan import *
from argparse import ArgumentParser

def hem(src,take,step):
    cloth=Skinned(src,'Drape')
    skin=Skinned(src,'Skin')
    g=cloth.mesh
    q=skin.mesh
    ids=np.flatnonzero(q.p[:,1]<.293)
    xids=g.tri[g.tri.max(1)<161*42]
    bottom=xids[xids.max(1)<161*14]
    seq=np.arange(0,len(take.samples),step)
    gap=[]
    bottom_zone=np.arange(161*14)
    for j in range(0,len(seq),24):
        frames=seq[j:j+24]
        feet=skin.pose(take,frames,ids,False)
        lower=cloth.pose(take,frames,bottom_zone,False)
        for foot,panel in zip(feet,lower):
            aim=foot-panel[:160].mean(0)
            aim[:,1]=.0
            n=unit(aim)
            d=Tracer(panel[bottom]).first(foot+.46*n,-n,.73)
            # At an open hem, a ray passing below the near edge can
            # still hit the distant side. Stop at the ring's centerline.
            near=(d<.7299)&(d<=.46+np.linalg.norm(aim,axis=1))
            distance=np.where(near,.46-d,.50)*1000.
            above=distance[(foot[:,1]-foot[:,1].min())>.147]
            delta=panel[:161,1]-foot[:,1].min()
            gap.append([distance.min(),np.sum(distance<0.),above.min() if len(above) else 1.e3,
                        delta.min()*1000.,delta.max()*1000.])
    gap=np.asarray(gap)
    names=np.array([take.samples[i][1] for i in seq])
    for name in np.unique(names):
        a=gap[names==name]
        worst=np.flatnonzero(names==name)[a[:,0].argmin()]
        print(name,len(a),'overlap',np.sum(a[:,0]<0.),'gap min',round(float(a[:,0].min()),2),
              'over 147mm',round(float(a[:,2].min()),2),'hem range',np.round([a[:,3].min(),a[:,4].max()],1),
              'worst',int(seq[worst]),round(take.samples[seq[worst]][2],3))
    return gap


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('src')
    cli.add_argument('motion')
    cli.add_argument('--stride',type=int,default=15)
    a=cli.parse_args()
    hem(Source(CACHE/(a.src+'-promise-videha.glb')),Motion(a.motion),a.stride)
