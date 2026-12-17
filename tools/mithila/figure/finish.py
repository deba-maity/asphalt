"""Fit the collar material, temple curls and solid hoop earrings on a finished actor."""
from argparse import ArgumentParser
from pathlib import Path
from study import ART, Source, copy_scene, reader, save, smooth, parts, np, unit, body_name
from scan import Skinned
from drape_scan import connected


def throat(b, source):
    # Rest height before the skeleton is applied. One on the bare body,
    # zero only at the top edge where the separate talking head is seated.
    a=dict(parts(reader(b)))['Skin']['attributes']
    x,y,z=source.array(a['POSITION']).T
    hood=smooth(y,1.504,1.594)*(1.-smooth(abs(x),.068,.119))
    color=source.array(a['COLOR_0']).copy()
    if color.shape[1]!=4 or np.any(color[:,3]<.999):
        raise ValueError('Vertex alpha unavailable on costume')
    color[:,3]=1.-hood
    a['COLOR_0']=b.array(color)
    print('Blended throat:',(hood>.01).sum(),'vertices')


def bindings(b, source):
    # The inherited bevels have the X component of their normals reversed.
    # Recalculate them in the fitted shape, including across the UV split.
    band=Skinned(source,'BraidedBindings')
    geom=band.mesh
    cells=geom.tri
    a,c,d=geom.p[cells].transpose(1,0,2)
    normal=unit(np.cross(c-a,d-a))
    weld=np.unique(np.rint(geom.p*1.e6),axis=0,return_inverse=True)[1]
    total=np.zeros_like(geom.p)
    for j in range(3):
        np.add.at(total,weld[cells[:,j]],normal)
    n=unit(total[weld])
    if np.min(np.sum(normal*unit(n[cells].mean(1)),axis=1)) < .5:
        raise ValueError('Inconsistent braid surface')
    attrs=dict(parts(reader(b)))['BraidedBindings']['attributes']
    attrs['NORMAL']=b.array(n)
    if 'TANGENT' in attrs:
        frame=source.array(attrs['TANGENT']).copy()
        t=frame[:,:3].copy()
        frame[:,:3]=unit(t-n*np.sum(n*t,axis=1)[:,None])
        attrs['TANGENT']=b.array(frame)
    print('Rebuilt band bevels:',len(n),'normals')


def forged(b, source, role):
    ring=Skinned(source,'KnotBinding')
    final=ring.mesh.p.copy()
    for sign,side in [(-1.,'R'),(1.,'L')]:
        indices=(ring.joints[:,0]==ring.names.index('Kundala'+side)) & (ring.mesh.uv[:,1]>3.99)
        if not np.any(indices):continue
        rows=ring.mesh.p[indices].reshape(-1,17,3)
        row=rows[:,:16].mean(1)
        u=np.linspace(0.,1.,len(rows))
        # A light wire through the lobe spreads into a rounded, hammered
        # lower face. Keep the closure fixed on its original pendant joint.
        flare=np.sin(np.pi*u)**1.19
        growth=1.+flare*(.456 if role=='rama' else .293)
        delta=rows-row[:,None,:]
        wider=row+(row-row[0])*(.042*flare[:,None])
        wider[:,0]+=sign*flare*.00083
        metal=wider[:,None,:]+growth[:,None,None]*delta
        final[indices]=metal.reshape(-1,3)
        print(side,'pendant width mm:',np.round(np.ptp(final[indices],axis=0)*1000.,2))
    dict(parts(reader(b)))['KnotBinding']['attributes']['POSITION']=b.array(final)


def temples(b,source,role):
    from hairline import sweep
    hair=Skinned(source,'SweptHair')
    part=dict(parts(reader(b)))['SweptHair']
    groups=connected(hair.mesh)
    a=part['attributes']
    arrays={key:[source.array(value)] for key,value in a.items()}
    pieces=[hair.mesh.tri]
    offset=len(hair.mesh.p)
    for j,n in enumerate(np.bincount(groups)):
        if n!=279:continue
        ids=np.flatnonzero(groups==j)
        p=hair.mesh.p[ids]
        if p[:,2].min()<.006 or p[:,1].min()>1.708 or abs(p[:,0]).min()<.058:continue
        # Unwind three wisps off the outside edge of each curl. They use
        # the existing head joints and both of the painted hair charts.
        row=p.reshape(31,9,3)
        line=row[:,:8].mean(1)
        side=np.sign(line[0,0])
        tri=hair.mesh.tri[np.isin(hair.mesh.tri[:,0],ids)]
        assert np.isin(tri,ids).all()
        local=np.searchsorted(ids,tri)
        t=np.linspace(0.,1.,31)
        short=line[0,1]<1.75
        for q in range(3 if not short else 2):
            portion=np.sin(np.pi*t)**.79
            k=q+side*.27
            fan=np.c_[1.62*side+1.24*side*np.sin(4.17*t+2.1*k),
                      1.18*np.sin(6.*t+3.42*k)-2.29*k*t,
                      3.36*np.cos(6.15*t+.59+1.83*k)]
            wave=portion[:,None]*fan+.84*t[:,None]*np.array([side,-.84*k,4.3-2.*k])
            radius=np.linalg.norm(row-line[:,None,:],axis=2)
            ratio=np.minimum(.67,(.00069 if q==0 else .00039)/np.maximum(radius.mean(1),.00024))
            strand=line[:,None,:]+.001*wave[:,None,:]+ratio[:,None,None]*(row-line[:,None,:])
            for key,values in arrays.items():
                add=values[0][ids].copy()
                if key=='POSITION':add=strand.reshape(-1,3)
                if key=='TEXCOORD_1':add[:,0]+=k*.713
                if key=='COLOR_0':
                    add[:,:3]=np.minimum(.982,add[:,:3]+.072)
                    add[:,3]=1.-np.repeat(smooth(t,.1,1.)*.39,9)
                values.append(add)
            pieces.append(local+offset)
            offset+=len(p)
    tri,count=sweep(arrays,role)
    pieces.append(offset+tri)
    offset+=count
    for key,values in arrays.items():
        a[key]=b.array(np.vstack(values),component=5123 if key=='JOINTS_0' else 5126)
    assert offset<65536
    part['indices']=b.array(np.vstack(pieces).ravel(),component=5123)
    print('Temple wisps',len(pieces)-2,'vertices',offset-count-len(hair.mesh.p))


def apply(source,role,path):
    b=copy_scene(source)
    throat(b,source)
    if 'BraidedBindings' in dict(parts(source)):
        bindings(b,source)
    if role in ['rama','lakshmana']:
        forged(b,source,role)
        temples(b,source,role)
    save(b,path)


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('role')
    p.add_argument('source',type=Path)
    p.add_argument('--costume')
    p.add_argument('--output',type=Path)
    args=p.parse_args()
    apply(Source(args.source),args.role,args.output or ART/body_name(args.costume or args.role))
