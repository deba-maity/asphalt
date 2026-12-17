"""Locate a crossing on the undeformed garment or the arm, in millimetres."""
from argparse import ArgumentParser
from contact import Part, Motion, ART, WORK, Source, np
from surface import Tracer

def locate(a,b,motion,i):
    x=a.pose(motion,np.array([i]))[0]
    y=b.pose(motion,np.array([i]))[0]
    u,v=a.edges
    hits=Tracer(y[b.tri]).first(x[u],x[v]-x[u],1.)
    select=(hits>.00001)&(hits<.99999)
    points=a.obj.mesh.p[a.ids[u[select]]]
    if not len(points):return
    def mm(p):
        return np.round(p*1000).astype(int).tolist()
    print(i,motion.samples[i][1],round(motion.times[i],3),len(points),mm(points.min(0)),mm(points.max(0)),
          'xyz',mm(x[u[select]].mean(0)))

def table(label,take,source):
    data=np.load(WORK/(label+'-contacts.npz'))
    src=Source(source)
    m=Motion(take)
    for j,name in enumerate(data['names']):
        if not data['counts'][:,j].max():continue
        print(name)
        if j==0:
            tag='Skin'
            side=1
            region=lambda x,y,z:x>.608
        else:
            part,lr=name.rsplit('_',1)
            tag='Skin' if part=='skin' else part
            side=1 if lr=='r' else -1
            region=lambda x,y,z:(abs(x)<(.197 if part=='skin' else .333))&(y>(.79 if part=='skin' else .586))
        a=Part(src,'Skin',lambda x,y,z:-side*x>.608)
        b=Part(src,tag,region)
        clips={}
        for k,count in enumerate(data['counts'][:,j]):
            if not count:continue
            i=data['seq'][k]
            clip=m.samples[i][1]
            if clip not in clips or clips[clip][0]<count:clips[clip]=(count,i)
        for _,i in clips.values():locate(a,b,m,i)

if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('label')
    p.add_argument('--take')
    p.add_argument('--costume',default='rama')
    args=p.parse_args()
    table(args.label,args.take or 'fig-set-'+args.label, ART/('promise-'+args.costume+'.glb'))
