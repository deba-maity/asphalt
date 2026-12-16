"""Check hand overlap and measure exposure of the fabric under the king's stole."""
from hands_sita import *
from collections import defaultdict

def test(take,stem=None,stride=21,prefix=None,hands_only=False):
    m=Motion(take)
    path='promise-'+m.name+'.glb'
    src=Source(CACHE/(stem+'-'+path) if stem else ART/path)
    seq=np.arange(0,len(m.samples),stride)
    def part(name,limit):
        item=Skinned(src,name)
        keep=limit(*item.mesh.p.T)
        tri=item.mesh.tri[keep[item.mesh.tri].all(1)]
        v,t=np.unique(tri,return_inverse=True)
        t=t.reshape(-1,3)
        return item,v,t,edges(t)
    hands=[part('Skin',lambda x,y,z:x*s>.653) for s in (-1.,1.)]
    cloak=part('CourtSilk',lambda x,y,z:y>.501)
    parts=[cloak,
           part('RoadIndigo',lambda x,y,z:y>.725),
           part('RoadJourneyBrocade',lambda x,y,z:y>.75),
           part('Skin',lambda x,y,z:(y>.744)&(abs(x)<.247)),
           part('Rudraksha',lambda x,y,z:(y>1.235)&(abs(x)<.15))]
    outfits=[*hands,*parts]
    counts=np.zeros((len(seq),len(parts)*2+1),int)
    labels=np.array([m.samples[i][1] for i in seq])
    gap=np.zeros((len(seq),len(cloak[1])),dtype='f')
    for start in range(0,len(seq),16):
        samples=seq[start:start+16]
        posed=[item.pose(m,samples,ids,False) for item,ids,tri,edgeset in outfits]
        for k,frame in enumerate(samples):
            loc=start+k
            for i in range(len(parts)):
                for side in (0,1):
                    counts[loc,i*2+side]=touch(posed[side][k],posed[i+2][k],hands[side][3],parts[i][2])
            counts[loc,-1]=touch(posed[0][k],posed[1][k],hands[0][3],hands[1][2])
            if hands_only:continue
            # Back-facing layers may coincide where the front is tucked.
            panel=posed[2][k]
            assert len(panel)==134*61
            grid=panel.reshape(134,61,3)
            n=unit(np.cross(np.gradient(grid,axis=1),np.gradient(grid,axis=0))).reshape(-1,3)
            tracer=Tracer(np.concatenate([posed[i+2][k][part[2]] for i,part in enumerate(parts) if i>0]))
            gap[loc]=(tracer.first(panel+n*.051,-n,.106)-.051)*1000.
    print('hand edge crossings right/left by material, last pair hand/hand')
    for label in np.unique(labels):
        sub=counts[labels==label]
        print(label,len(sub),'max',sub.max(0),'frames',int(np.sum(sub.sum(1)>0)))
    if not hands_only:
        print('minimum gaps mm by rows of 10')
        for i in range(0,134,10):
            values=gap[:,i*61:(i+10)*61]
            print(i,np.percentile(values,[0,1,5,10,25,50]).round(1))
    np.savez(CACHE/((prefix or take)+'-seam.npz'),seq=seq,gap=gap,counts=counts,labels=labels)

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('take')
    cli.add_argument('--source')
    cli.add_argument('--stride',type=int,default=21)
    cli.add_argument('--label')
    cli.add_argument('--hands',action='store_true')
    a=cli.parse_args()
    test(a.take,a.source,a.stride,a.label,a.hands)
