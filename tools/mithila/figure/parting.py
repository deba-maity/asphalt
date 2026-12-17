"""Keep the centre part and soften the edge of Sita's combed hair."""
from study import (ART, PIVOT, Source, Surface, np, mix, unit, smooth,
                   head_name, reader, parts)
from drape_scan import connected
from surface import Tracer
from hairline import filaments
from scan import Skinned


def comb(arrays,head,crown,offset,sign,count=129):
    rng=np.random.default_rng(2317+sign)
    col=np.linspace(.44,35.7,count)+rng.uniform(-.118,.118,count)
    col+=.076*np.sin(col*2.719)
    def grid(name,i,t):
        a=arrays[name][0]
        start=offset+i*51
        point=np.clip(t,.0,49.999)
        k=np.floor(point).astype(int)
        return mix(a[start+k],a[start+k+1],point-k)
    coord='POSITION'
    start=grid(coord,0,col)
    edge=grid(coord,0,col+.69)-grid(coord,0,col-.69)
    outer=smooth(col,19.,32.)
    axis=unit((start-PIVOT+[.0,.0,.014])*[1.,.0,1.])
    crossing=sign*unit(np.cross(axis,edge))
    tangent=unit(np.cross(crossing,axis))
    steps=np.linspace(-.007,.019,93)
    p=start[:,None]+.081*axis[:,None]+steps[None,:,None]*crossing[:,None]
    ray=np.broadcast_to(-axis[:,None],p.shape).reshape(-1,3)
    skin=head.first(p.reshape(-1,3),ray,.126)
    hair=crown.first(p.reshape(-1,3),ray,.126)
    cover=(hair<skin).reshape(count,-1)
    valid=cover.any(1)&~cover[:,0]
    gap=steps[cover.argmax(1)]
    scatter=rng.uniform(.86,1.41,count)
    span=(1.66+.66*outer+.39*np.sin(col*1.74)+.21*np.cos(col*4.32))*scatter
    fine=rng.random(count)<.21
    span[fine]*=1.64
    width=rng.uniform(.133,.328,count)*np.where(fine,.712,1.)
    curl=.46*np.sin(col*.92)+rng.uniform(-.39,.47,count)
    crown_flow=grid(coord,4,col+.3)-start
    pitch=np.clip(np.sum(tangent*crown_flow,axis=1)*305.,-3.5,3.5)+curl
    # Intersect both the brow and the hair independently. The centre
    # part has a sharp cusp while the temple travels back over the ear.
    ts=np.array([.0,.174,.282,.386,.53,.713,1.])
    distance=gap[:,None]*1000.-span[:,None]+(span[:,None]+5.97)*ts[None]
    glide=(ts[None,:]-.16)*pitch[:,None]
    pos=(start+.081*axis)[:,None]+.001*(crossing[:,None]*distance[:,:,None]+tangent[:,None]*glide[:,:,None])
    ray=np.broadcast_to(-axis[:,None],pos.shape).reshape(-1,3)
    skin=head.first(pos.reshape(-1,3),ray,.126).reshape(count,-1)
    hair=crown.first(pos.reshape(-1,3),ray,.126).reshape(count,-1)
    valid &= (skin[:,0]<.112)&(hair[:,-1]<.109)&(skin[:,0]<hair[:,0])
    depth=np.minimum(skin,hair)
    lift=np.array([-.076,.39,.63,.79,.68,.37,-.83])
    along=depth-.001*lift[None,:]*scatter[:,None]
    route=pos-axis[:,None]*along[:,:,None]
    norm=grid('NORMAL',3,col)
    variation=(.12*np.cos(col*3.75))[:,None,None]
    t=np.linspace(.0,1.,len(ts))[None,:,None]
    def chart(name):
        return (1.-t)*grid(name,1,col)[:,None]+t*grid(name,4,col+.21*sign*pitch)[:,None]
    result=filaments(arrays,'sita',route,axis,norm,variation,width,chart('TEXCOORD_0'),
                     chart('TEXCOORD_1'),valid)
    # The centre part exposes dark, already pigmented roots.
    arrays['COLOR_0'][-1][:,0]*=.118
    return result


def combed(b,role):
    source=reader(b)
    scalp=Skinned(source,'Hair')
    g=scalp.mesh
    part=dict(parts(source))['Hair']
    islands=connected(g)
    crown=np.flatnonzero(np.bincount(islands)==1632)
    assert len(crown)==2
    surface=Tracer(g.p[g.tri[np.isin(islands[g.tri[:,0]],crown)]])
    head=Source(ART/head_name(role))
    face=Surface.read(head,next(parts(head))[1])
    labels=connected(face)
    shell=labels==np.bincount(labels).argmax()
    portrait=Tracer((face.p+PIVOT)[face.tri[shell[face.tri].all(1)]])
    attributes=part['attributes']
    arrays={key:[source.array(idx).copy()] for key,idx in attributes.items()}
    offset=len(g.p)
    triangles=[g.tri]
    for k,sign in zip(crown,[1,-1]):
        start=np.flatnonzero(islands==k)[0]
        tri,count=comb(arrays,portrait,surface,start,sign)
        triangles.append(tri+offset)
        offset+=count
        # Draw the loose loops behind the ear back into the combed
        # wave. The earrings pivot freely, clear of the shorter tips.
        for m in (12,13):
            where=np.flatnonzero(islands==k+m).reshape(-1,6)
            t=np.linspace(.0,1.,len(where))
            factor=smooth(t,.17,.83)
            shift=np.array([-6.7*sign,9.41 if m==12 else 7.68,-4.36])*.001
            arrays['POSITION'][0][where]+=factor[:,None,None]*shift
        # Keep a few narrower, unevenly curled wisps beside the eye.
        ids=np.flatnonzero(islands==k+10)
        tri=g.tri[np.isin(g.tri[:,0],ids)]
        local=np.searchsorted(ids,tri)
        r=(g.p[ids]-PIVOT).reshape(-1,6,3)*1e3
        t=np.linspace(.0,1.,len(r))
        centre=r[:,:5].mean(1)
        # Carry the lock round the cheek just ahead of the earring.
        hook=smooth(t,.14,.99)
        wave=hook*np.sin(8.17*t+sign*.37)
        centre+=np.stack([sign*(2.87*hook+1.71*wave),1.72*hook,-7.04*hook-2.12*wave],1)
        r+=((centre-r[:,:5].mean(1))[:,None])
        arrays['POSITION'][0][ids]=PIVOT+r.reshape(-1,3)*.001
        arrays['COLOR_0'][0][ids,3]=1.-np.repeat(t*.254,6)
        for i in range(4):
            phase=i*1.64+sign*.79
            s=smooth(t,.07,.57)
            x=sign*(1.13*i-1.55+1.41*np.sin(t*8.72+phase))
            y=-(7.78-2.03*i+sign*1.91)*s
            z=.68+1.17*np.cos(t*8.2+phase)-1.47*i
            base=centre+np.stack([x,y,z],1)*t[:,None]
            tube=base[:,None]+[.74,.48,.282,.214][i]*(r-centre[:,None])
            for name,values in arrays.items():
                data=values[0][ids].copy()
                if name=='POSITION':data=PIVOT+tube.reshape(-1,3)*.001
                if name=='TEXCOORD_1':data[:,0]+=phase
                if name=='COLOR_0':
                    data[:,:3]=np.minimum(1.,data[:,:3]*1.16)
                    data[:,3]=1.-np.repeat(t*(.167+i*.053),6)
                values.append(data)
            triangles.append(local+offset)
            offset+=len(ids)
    for key,values in arrays.items():
        attributes[key]=b.array(np.vstack(values),component=5123 if key=='JOINTS_0' else 5126)
    assert offset<65536
    part['indices']=b.array(np.vstack(triangles).ravel(),component=5123)
