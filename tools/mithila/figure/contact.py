"""Compare hands, forearms, clothing, quiver and garlands during performance."""
from argparse import ArgumentParser
from pathlib import Path
from time import monotonic
from collections import Counter
from study import ART, WORK, Source, np, original, body_name, parts
from scan import Motion, Skinned
from hands_sita import edges, touch


class Part:
    def __init__(self, src, label, region):
        self.obj = Skinned(src, label)
        keep = region(*self.obj.mesh.p.T)
        tri = self.obj.mesh.tri
        tri = tri[keep[tri].all(1)]
        self.ids,self.tri = np.unique(tri,return_inverse=True)
        self.tri = self.tri.reshape(-1,3)
        self.edges = edges(self.tri)

    def pose(self, motion, frames):
        return self.obj.pose(motion, frames, self.ids, False)


def inspect(source,m,label,stride,only=None,wardrobe=None):
    seq = np.arange(len(m.samples))
    if wardrobe:
        seq = seq[(m.areas=='wedding')==(wardrobe=='bride')]
    if only:
        seq = seq[np.array([any(x in m.samples[t][1] for x in only.split(',')) for t in seq])]
    seq = seq[::stride]
    labels = set(dict(parts(source)))
    body = Part(source,'Skin',lambda x,y,z:(abs(x)<.197)&(y>.79))
    hands = [Part(source,'Skin',lambda x,y,z: x*side>.608) for side in [-1.,1.]]
    checks = [('skin',body)]
    for name in ('RoadIndigo','RoadJourneyBrocade','Choli','Drape','WovenBorder','TiedFlowers',
                 'Rudraksha','CourtSilk','RoadSaffron','Leather'):
        if name not in labels:
            continue
        checks.append((name,Part(source,name,lambda x,y,z:(y>.586)&(abs(x)<.333))))
    names = ['hands']+[key+side for key,k in checks for side in ['_r','_l']]
    counts = np.zeros((len(seq),len(names)), np.int32)
    start = monotonic()
    for base in range(0,len(seq),16):
        batch = seq[base:base+16]
        arm = [h.pose(m,batch) for h in hands]
        for i in range(len(batch)):
            counts[base+i,0] = touch(arm[0][i],arm[1][i],hands[0].edges,hands[1].tri)
        for k,(name,part) in enumerate(checks):
            skip = ((m.areas[batch]!='wedding') if name=='TiedFlowers' else
                    (m.areas[batch]!='road') if name=='Leather' else np.zeros(len(batch),bool))
            if np.all(skip):
                continue
            points = part.pose(m,batch)
            for j in range(2):
                for n in np.flatnonzero(~skip):
                    counts[base+n,1+k*2+j] = touch(arm[j][n],points[n],hands[j].edges,part.tri)
    print('samples',len(seq),'duration',round(monotonic()-start,1),'seconds')
    for k,name in enumerate(names):
        values = counts[:,k]
        if not values.any(): continue
        hits = seq[values>0]
        common = Counter(m.samples[i][1] for i in hits).most_common(6)
        print(name,len(hits),'worst',values.max(),m.samples[seq[values.argmax()]][:3],common)
    np.savez_compressed(WORK/(label+'-contacts.npz'),counts=counts,names=names,seq=seq)


if __name__ == '__main__':
    parser=ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('label')
    parser.add_argument('--source',type=Path)
    parser.add_argument('--stride',type=int,default=33)
    parser.add_argument('--only')
    parser.add_argument('--before',action='store_true')
    parser.add_argument('--costume')
    args=parser.parse_args()
    m=Motion(args.motion)
    name=body_name(args.costume or m.name)
    file=original(name) if args.before else (args.source or ART/name)
    inspect(Source(file),m,args.label,args.stride,args.only,args.costume)
