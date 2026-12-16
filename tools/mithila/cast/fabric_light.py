"""Multi-pose light reaching the embroidery, straps and loose folds.

One RGB vertex attribute covers road, courtyard and pavilion, so no light
maps or draw calls are added at run time.
"""
from surface import Source, ART, CACHE, Surface, copy_scene, parts, save, unit, np
from body_light import assembly
from time import monotonic
import json,argparse

DEFAULT=['RoadIndigo','RoadSaffron','RoadJourneyBrocade','BraidedBindings','Leather']


def collect(role,portrait,surfaces,rays,source=None,limit=0):
    source=Source(ART/(source or 'promise-'+role+'.glb'))
    head=Source(ART/portrait)
    wedding=Source(ART/'promise-bride.glb') if role=='sita' else source
    poses=json.loads((CACHE/(role+'-poses.json')).read_text())
    start=monotonic()
    readings={}
    for i,pose in enumerate(poses[:limit or len(poses)]):
        models,tracer=assembly(wedding if pose['scene']=='wedding' else source,head,pose)
        phase=readings.setdefault(pose['scene'],{})
        selected=[k for k in surfaces if k in models]
        p=np.vstack([models[k].p for k in selected])
        n=np.vstack([models[k].n for k in selected])
        data=tracer.irradiance(p,n,rays,reach=.18,seed=11307+i,lift=.00073)
        vis=.78*data[:,0]+.22*data[:,4]
        start_idx=0
        for k in selected:
            end=start_idx+len(models[k].p)
            phase.setdefault(k,[]).append(vis[start_idx:end])
            start_idx=end
        if i%5==0:print(i+1,pose['scene'],round(monotonic()-start,1),'s',flush=True)
    channels={}
    for label in surfaces:
        layers={}
        for scene,poses in readings.items():
            if label not in poses:continue
            table=np.asarray(poses[label])
            mean=table.mean(0)
            high=np.quantile(table,.78,axis=0)
            layers[scene]=np.clip(.38*mean+.62*high,.07,1.)
        if not layers:continue
        first=next(iter(layers.values()))
        colors=np.stack([layers.get(k,first) for k in ['road','janaka','wedding']],axis=1)
        channels[label]=colors
        print(label,'median access',np.median(colors,0).round(3),flush=True)
    np.savez(CACHE/(role+'-fabric.npz'),**channels)


def apply(role,source=None):
    path=ART/(source or 'promise-'+role+'.glb')
    src=Source(path)
    b=copy_scene(src)
    data=np.load(CACHE/(role+'-fabric.npz'))
    view=object.__new__(Source)
    view.doc=b.doc
    view.buffers=[b.binary]
    for name,part in parts(view):
        if name not in data:continue
        a=part['attributes']
        n=len(src.array(a['POSITION']))
        light=data[name]
        if len(light)!=n:raise ValueError('Rebuild contact on '+name)
        a['COLOR_0']=b.array(np.column_stack((light,np.ones(n))))
    save(b,path)


if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('--role',default='rama')
    args.add_argument('--portrait',default='road-rama-head.glb')
    args.add_argument('--source')
    args.add_argument('--rays',type=int,default=384)
    args.add_argument('--limit',type=int,default=0)
    args.add_argument('--labels',default=','.join(DEFAULT))
    args.add_argument('--apply-only',action='store_true')
    args.add_argument('--measure-only',action='store_true')
    p=args.parse_args()
    if not p.apply_only:
        collect(p.role,p.portrait,p.labels.split(','),p.rays,p.source,p.limit)
    if not p.measure_only:apply(p.role,p.source)
