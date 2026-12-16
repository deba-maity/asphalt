"""Living lid margins. The new vertices inherit all 28 expression shapes.

The attachment rows refer to the visible front rim on the refined neutral
Rama mesh, sorted from the tear duct towards the outer canthus. A parameter
strip outside the colour atlas lets the skin draw the fine margin and tear
film without any alpha-sorted layers or extra draw calls.
"""
import numpy as np
from scipy.interpolate import CubicSpline

UPPER = (
    [771,762,761,763,840,764,765],
    [1358,1335,1336,1338,1339,1342,1343]
)
LOWER = (
    [772,770,769,767,768,766,759],
    [1360,1356,1352,1351,1350,1349,1345,1332]
)


def lid_path(p,ids,sign):
    anchors = p[ids]
    if not np.all(np.diff(sign*anchors[:,0])>0) or np.min(anchors[:,2])<.084:
        raise ValueError("The lid margin no longer fits this portrait")
    u = np.r_[0.,np.cumsum(np.linalg.norm(np.diff(anchors,axis=0),axis=1))]
    u /= u[-1]
    return CubicSpline(u,anchors,bc_type='natural')


def contour(p,blink=False,upper=UPPER,lower=LOWER,lash_scale=1.):
    """Form a curved upper lash line, individual tapered tips and a wet lower edge."""
    points, tags, triangles = [],[],[]
    rng = np.random.default_rng(2019)
    def ribbon(rows, code, fade):
        offset = len(points)
        points.extend(rows.reshape(-1,3))
        tags.extend(np.column_stack((np.full(len(rows)*2,code),np.repeat(fade,2))))
        for j in range(len(rows)-1):
            k = offset+2*j
            triangles.extend(((k,k+1,k+2),(k+1,k+3,k+2)))

    for index,sign in enumerate((-1.,1.)):
        # Compute tangents by arclength to keep the stroke even on the steep
        # outer fold. The two eyes have slightly different widths.
        path = lid_path(p,upper[index],sign)
        t = np.linspace(.033,.995,31)
        base = path(t)
        normal = np.power(np.sin(np.pi*t),.62)
        inner = base+np.column_stack([np.zeros(len(t)),.00051*normal,.00033*normal])
        outer = base+np.column_stack([sign*.00037*t*normal,-.00039*normal,.00109*normal])
        ribbon(np.stack((inner,outer),axis=1),-.24,normal)
        # Individual fibres turn with the upper lid, folding down when it closes.
        for u in np.linspace(.124,.95,31):
            u += rng.uniform(-.009,.009)
            at = path(u)
            spread = np.sin(np.pi*u)**.48
            length = (.0012+.0020*u)*rng.uniform(.73,1.33)*spread*lash_scale
            lean = sign*(.19+.97*u+rng.uniform(-.23,.23))
            direction = np.array([lean, -.61 if blink else rng.uniform(.18,.49),.87 if blink else 1.])
            mid = at+length*np.array([lean*.38, -.32 if blink else -.068, .58])
            tip = at+length*direction
            side = np.array([.00014,sign*.000075*(u-.38),-.000026])*spread*lash_scale
            start = len(points)
            points.extend((at-side,at+side,mid-.56*side,mid+.56*side,tip))
            tags.extend([(-.24,spread),(-.24,spread),(-.24,.86*spread),
                         (-.24,.86*spread),(-.24,.34*spread)])
            triangles.extend(((start,start+1,start+2),(start+2,start+1,start+3),(start+2,start+3,start+4)))
        line = lid_path(p,lower[index],sign)
        t = np.linspace(.07,.96,31)
        s = np.sin(t*np.pi)
        at = line(t)
        lower_edge = at + np.column_stack((np.zeros(len(t)),-s*.00014,s*.000105))
        upper_edge = at + np.column_stack((np.zeros(len(t)),s*.00027,s*.000075))
        ribbon(np.stack((lower_edge,upper_edge),axis=1),-.53,s)
    return np.asarray(points),np.array(tags),np.array(triangles)


def apply(builder, primitive, names, upper=UPPER, lower=LOWER, scale=1.):
    from compile_performance_assets import Source
    src = object.__new__(Source)
    src.doc,src.buffers=builder.doc,[builder.binary]
    attrs = primitive['attributes']
    p = src.array(attrs['POSITION'])
    n = src.array(attrs['NORMAL'])
    uv = src.array(attrs['TEXCOORD_0'])
    colors = src.array(attrs['COLOR_0']) if 'COLOR_0' in attrs else np.ones((len(p),4))
    faces = src.array(primitive['indices']).reshape(-1,3)
    edge,tags,tris = contour(p,False,upper,lower,scale)
    # The index pair, rather than a transparent material, keeps both sides visible.
    indices = np.concatenate((faces,tris+len(p),tris[:,::-1]+len(p)))
    primitive['indices'] = builder.array(indices.ravel(),'SCALAR',5123)
    attrs['POSITION'] = builder.array(np.vstack((p,edge)))
    attrs['NORMAL'] = builder.array(np.vstack((n,np.tile([0.,0.,1.],(len(edge),1)))))
    attrs['TEXCOORD_0'] = builder.array(np.vstack((uv,tags)))
    attrs['COLOR_0'] = builder.array(np.vstack((colors,np.ones((len(edge),4)))))
    for key,target in zip(names,primitive['targets']):
        delta=src.array(target['POSITION'])
        if np.max(abs(delta))<1.e-8: extra=np.zeros_like(edge)
        else: extra=contour(p+delta,key=='Blink',upper,lower,scale)[0]-edge
        target['POSITION']=builder.array(np.vstack((delta,extra)))
