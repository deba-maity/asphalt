"""Rebuild the sari panel on its three moving rings and fit hair and garlands."""
from study import (np, ART, PIVOT, WORK, body_name, Surface, Source, parts, reader,
                   copy_scene, save, gauss, warp, smooth, gradient, unit, dot, shape_quality)
from drape_balance import retain_seams
from lotus_portrait import comb
from videha import Setting


def lower(p, malini):
    # These coordinates are measured in mm. The octagonal supports in
    # sari.gd supply the large changes in cut. This field shapes the bias
    # gathers over the calves, biased towards the actual front tuck.
    x,y,z=p.T
    h=np.clip((y-104.)/950.,0.,1.)
    free=1.-smooth(y,784.,1002.)
    phi=np.arctan2(x,z+12.)
    centre=.04+(.082 if malini else -.093)*h
    s=phi-centre
    front=gauss(s/.39)
    path=s*(32.-3.6*h)+.41*np.sin(h*7.2+2.83*s)
    crease=np.sin(path)+.36*np.sin(path*2.+.93)
    extra=front*(7.4+4.91*crease)
    # Small diagonal tension bands fold into one edge of the waist.
    side=1. if malini else -1.
    fan=gauss((phi*side-1.)/.71)*gauss((y-733.)/211.)
    line=(y-660.)*.078+6.*side*phi+.91*np.sin(y*.019)
    extra+=fan*(4.*np.sin(line)+1.43*np.cos(line*2.))
    extra+=2.19*np.sin(10.*phi-2.37*h+.77)*np.sin(h*3.14)
    # Suppress the trumpet profile between the ankle and knee controls.
    calf=gauss((y-262.)/140.)
    q=p.copy()
    q[:,0]+=free*np.sin(phi)*(extra-6.8*calf)
    q[:,2]+=free*np.cos(phi)*(extra-6.2*calf)
    q[:,1]+=free*(2.26*np.sin(5.*phi+1.1)+2.63*np.cos(7.*phi-h))
    return q


def hair(p):
    mm=p-PIVOT*1000.
    return comb(mm)+PIVOT*1000.


def veil_shape(p):
    # Shape the top fold of the head covering independently of the hair.
    q=hair(p)
    x,y,z=(q-PIVOT*1000.).T
    edge=smooth(y,83.,158.)*smooth(z,-17.,37.)
    q[:,1]+=6.14*edge*gauss(x/13.)
    q[:,2]+=edge*7.7
    return q


def pearl_border(b,role):
    # Follow the narrow gold piping from the left temple to the right.
    # At these rows the veil is pinned to the head. Stop before the lower
    # edge releases onto the shoulder and the animated shoulder veil bones.
    base=Source(WORK/'cast19'/'fitted'/body_name(role))
    wire=Surface.read(base,dict(parts(base))['VeilGold'])
    points=veil_shape(wire.p*1000.).reshape(-1,9,3)[48:69,:8].mean(1)-PIVOT*1000.
    lengths=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    chain=[]
    for i,t in enumerate(np.linspace(.0,lengths[-1],63)):
        pt=np.array([np.interp(t,lengths,c) for c in points.T])
        side=unit([pt[0],pt[1]-94.,.0])
        pt+=np.array([.0,.0,2.4])-side*2.8
        chain.append(pt)
        gem=2 if i%8==7 else (0 if i%2 else 3)
        size=3.43 if gem==2 else (2.31 if gem==3 else 1.48)
        b.bead(pt,[size,size,size*.94],gem,.0,7)
    b.thread(chain,.769)


def tailored(role, src, out, pr, label):
    if label not in ('Hair','WeddingVeil','VeilGold','Jewellery'):
        return
    if role=='malini' and label!='Hair':
        return
    src=reader(out)
    g=Surface.read(src,pr)
    if role=='malini':
        temple_curls(role,out,pr,g.p,g.n)
        return
    cut=veil_shape if label in ('WeddingVeil','VeilGold') else hair
    p,n=warp(cut,g.p,g.n)
    retain_seams(g,g.p,g.n,p,n)
    attrs=pr['attributes']
    if 'TANGENT' in attrs:
        old=src.array(attrs['TANGENT'])
        tangent=np.einsum('nij,nj->ni',gradient(cut,g.p.astype(float)*1000.),old[:,:3])
        tangent=unit(tangent-n*dot(tangent,n)[:,None])
        attrs['TANGENT']=out.array(np.column_stack((tangent,old[:,3])))
    if label=='Hair':
        temple_curls(role,out,pr,p,n)
        return
    if label=='Jewellery':
        floral(role,out,pr,p,n)
        return
    attrs['POSITION']=out.array(p)
    attrs['NORMAL']=out.array(n)


def folds(g,p,n,role):
    panel=np.arange(161*42)
    assert len(p)==10927
    p[panel],n[panel]=warp(lambda a:lower(a,role=='malini'),p[panel],n[panel])
    # Rebuild the silk normals with one common edge at the rear seam.
    rings=panel.reshape(42,161)
    a,b,c=g.tri[(g.tri<161*42).all(1)].T
    face=np.cross(p[b]-p[a],p[c]-p[a])
    direction=np.zeros_like(n)
    for i in (a,b,c):
        np.add.at(direction,i,face)
    l,r=rings[:,0],rings[:,-1]
    p[r]=p[l]
    direction[l]=direction[r]=direction[l]+direction[r]
    mix=(1.-smooth(p[panel,1],.855,.965))[:,None]
    n[panel]=unit(n[panel]*(1.-mix)+mix*unit(direction[panel]))

def support_shins(src,out,pr,role):
    """Control the calf independently of the ankle when lifting a heel.

    Keep the original skeleton and expression indices. Append eight hip
    children with no animation tracks, posing them in sari.gd after IK.
    Adjacent rings cross-fade with at most four influences per vertex.
    """
    nodes=out.doc['nodes']
    skin=out.doc['skins'][0]
    joints=skin['joints']
    labels=[nodes[i]['name'] for i in joints]
    bind=src.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    frames=list(bind)
    parent=labels.index('pelvis')
    hem=labels.index('SariHem0')
    knee=labels.index('SariKnee0')
    calf=len(labels)
    for i in range(8):
        angle=i*.25*np.pi
        frame=np.eye(4)
        frame[:3,3]=[.241*np.sin(angle),.420,.171*np.cos(angle)-.004]
        position=bind[parent]@frame
        nodes[joints[parent]]['children'].append(len(nodes))
        joints.append(len(nodes))
        nodes.append(dict(name='SariCalf'+str(i),matrix=position.T.ravel().tolist()))
        frames.append(np.linalg.inv(frame))
    skin['inverseBindMatrices']=out.array(np.array(frames).transpose(0,2,1).reshape(-1,16),'MAT4')
    a=pr['attributes']
    old=src.array(a['JOINTS_0']).copy()
    weights=src.array(a['WEIGHTS_0']).copy()
    v,u=np.mgrid[:37,:161].reshape(2,-1)
    # Only replace the two supporting layers below the first hip weights.
    y=src.array(a['POSITION'])[:len(u),1]
    mask=y<.969
    index=np.flatnonzero(mask)
    y=y[index]
    angle=(u[index]-80)/20.
    first=np.floor(angle).astype(int)
    t=angle-first
    layers=np.where(y<.42,hem,calf)
    upper=np.where(y<.42,calf,knee)
    # The long drop between ankle and calf blends almost linearly to
    # avoid a hard horizontal crease across the silk.
    frac=np.where(y<.42,np.clip((y-.127)/.293,0.,1.),np.clip((y-.42)/.239,0.,1.))
    frac=.47*frac+.53*frac*frac*(3.-2.*frac)
    waist=y>.659
    layers[waist]=knee
    frac[waist]=smooth(y[waist],.659,1.008)
    old[index]=np.column_stack([layers+first%8,layers+(first+1)%8,
                                upper+first%8,upper+(first+1)%8])
    weights[index]=np.column_stack([(1.-t)*(1.-frac),t*(1.-frac),(1.-t)*frac,t*frac])
    old[index[waist],2:]=parent
    weights[index[waist],2]=frac[waist]
    weights[index[waist],3]=0.
    if role=='malini':
        # Blend the tucked edge into the torso on a full pivot. The
        # original fourth influence switched to the right thigh here.
        correction=np.array([.026,.017,.009,.003])
        fold=np.arange(7121,7125)
        assert all(labels[j]=='thigh_r' for j in old[fold,3])
        weights[fold,3]-=correction
        weights[fold,1]+=correction
    assert weights.min()>=0. and np.allclose(weights.sum(1),1.,atol=1.e-5)
    a['JOINTS_0']=out.array(old,component=5123)
    a['WEIGHTS_0']=out.array(weights)


def rosette(b,centre,normal,radius,phase=0.,colour=4,petals=6):
    outward=unit(np.array(normal,dtype=float))
    hor=unit(np.cross([0.,1.,0.],outward))
    ver=np.cross(outward,hor)
    centre=np.array(centre,dtype=float)
    b.bead(centre-1.7*outward,[radius*.75,radius*.65,3.8],5,phase,6,
           np.column_stack((hor,ver,outward)))
    # The petals curve up at the lip. Nest small petals inside larger
    # ones on the coloured flowers and let the tips overlap.
    for ring in range(2 if colour==6 else 1):
        length=radius*(1.-.31*ring)
        for j in range(petals):
            a=np.pi*2.*j/petals+phase+.43*ring
            tangent=np.cos(a)*hor+np.sin(a)*ver
            long=unit(tangent+(.32+.39*ring+.11*np.cos(3.*a))*outward)
            side=unit(np.cross(outward,long))
            perch=centre+long*length*.54+(1.61*ring+.72)*outward
            b.bead(perch,[.546*length,.308*length,.205*length],colour,0.,6,
                   np.stack([long,side,np.cross(long,side)],1))
    b.bead(centre+outward*(radius*.40+1.12),[radius*.221]*3,0,.0,6)


def nath(b):
    """Light, open-work bridal nath with the catch on the hair beside the ear.

    The first socket surrounds the animated stud. The ring follows the
    head, with clearance over the cheek in every speaking shape.
    """
    from scipy.interpolate import PchipInterpolator
    def loop(angle):
        x=24.+12.7*np.cos(angle)
        y=55.2+12.7*np.sin(angle)
        z=119.08-.153*(x-13.8)+.106*(62.9-y)
        return np.array([x, y, z])
    b.thread([loop(a) for a in np.linspace(0.,2.*np.pi,57)],.71)
    for j in range(9):
        a=(1.25+.0625*j)*np.pi
        size=1.25+.651*np.sin(j*np.pi/8.)
        pt=loop(a)
        b.bead(pt,[size,size,size],3 if j%2 else 0,0.,8)
        if j==4:
            b.bead(pt+[0.,-2.04,.0],[1.74,2.39,1.67],2,.0,9)
            b.bead(pt+[0.,-4.82,.0],[1.17,1.43,1.22],3,.0,8)
    end=loop(.0)
    curve=PchipInterpolator([0.,.14,.34,.51,.71,.88,1.],
            [end,[45.,52.,109.1],[55.4,51.8,97.1],[65.2,54.,84.],
             [75.2,60.,69.1],[81.4,69.,57.3],[82.6,79.,41.9]])
    b.thread([curve(a) for a in np.linspace(0.,1.,49)],.58,axis=(.0,1.,.0))
    for i,t in enumerate(np.linspace(.0,1.,16)):
        r=1.53 if i%5==0 else 1.18
        b.bead(curve(t),[r,r*1.07,r],3 if i%5 else 0,.0,7)
    b.bead(end,[2.29,2.51,1.94],0,.0,9)
    b.bead(end+[0.,0.,1.29],[1.59,1.64,.99],1,.0,9)
    b.bead(curve(1.),[2.74,3.07,2.87],0,.0,8)


def floral(role,out,pr,p,n):
    b=Setting()
    if role=='bride':
        nath(b)
        pearl_border(b,role)
    # Tuck the flower stems into the swept hair behind the ear. The court
    # flowers are larger on one side, the wedding veil has less room.
    if role=='videha':
        for sign in (-1.,1.):
            for j in range(10):
                t=j/9.
                y=55.-33.*t+4.*np.sin(4.*t)
                d=np.array([sign*np.cos(1.18*t),0.,-np.sin(1.18*t)])
                r=np.interp(t,[0.,.18,.35,.55,.78,.9,1.],[83.,89.,91.,92.,88.,86.,87.])
                point=np.array([0.,y,0.])+r*d
                rosette(b,point,d+[0.,.21,.0],9.8+1.28*np.sin(j*3.),.62*j)
        rosette(b,[86.,67.,9.],[.842,.21,.53],17.1,.48,6,8)
        rosette(b,[84.,46.,11.],[.84,-.21,.52],9.9,1.02,4,7)
        rosette(b,[91.,66.,-9.],[1.,.07,-.2],9.6,1.29)
    else:
        for sign in (-1.,1.):
            for j in range(3):
                rosette(b,[sign*(79.+j*2.2),44.+j*9.,10.-j*9.],
                        [sign*.91,.062,.52],9.1,j*.48,4)
    # A curved second strand of graduated seed pearls beneath the existing
    # forehead chain. Each point follows the curve of the hairline.
    if role=='videha':
        for sign in (-1.,1.):
            path=[]
            for i in range(24):
                u=i/23.
                x=sign*(8.+70.*u)
                y=134.6-10.3*np.sin(np.pi*u)+u*6.6
                z=np.interp(abs(x),[8.,18.,27.,36.,43.,49.,54.,63.,71.,76.,78.],
                            [110.,109.,107.,104.,99.,94.,89.,84.,77.,69.,61.])
                pt=np.array([x,y,z])
                path.append(pt)
                b.bead(pt,[1.47,1.68,1.52],3 if i%6 else 0,0.,6)
            b.thread(path,.67)
    attrs=pr['attributes']
    src=reader(out)
    count=len(b.p)
    joints=src.doc['skins'][0]['joints']
    head=[src.doc['nodes'][j]['name'] for j in joints].index('Head')
    additions={'POSITION':np.array(b.p)*.001+PIVOT,'NORMAL':unit(np.array(b.n)),
               'TEXCOORD_0':b.uv,'COLOR_0':np.ones((count,4)),
               'JOINTS_0':np.tile([head,0,0,0],(count,1)),
               'WEIGHTS_0':np.tile([1.,0.,0.,0.],(count,1))}
    for k in attrs:
        old=p if k=='POSITION' else (n if k=='NORMAL' else src.array(attrs[k]))
        attrs[k]=out.array(np.vstack((old,additions[k])),component=5123 if k=='JOINTS_0' else 5126)
    assert len(p)+count<65536
    indices=np.concatenate((src.array(pr['indices']).ravel(),np.asarray(b.tri).ravel()+len(p)))
    pr['indices']=out.array(indices,component=5123)


def temple_curls(role,out,pr,p,n):
    """Tapered swept locks. Keep the root in the combed wave, allowing only
    the tips to flex in the existing strand shader. Reuse one hair surface.
    """
    from scipy.interpolate import CubicSpline
    src=reader(out)
    attrs=pr['attributes']
    current={k:src.array(v) for k,v in attrs.items()}
    current['POSITION']=p
    current['NORMAL']=n
    data={key:[values] for key,values in current.items()}
    skin=src.doc['skins'][0]
    head=[src.doc['nodes'][j]['name'] for j in skin['joints']].index('Head')
    indices=[src.array(pr['indices']).ravel().astype(int)]
    count=len(p)
    left=[(77.,127.,68.),(76.,106.,76.),(68.,83.,79.),
          (70.,61.,69.),(77.,43.,66.),(69.,23.,69.),(67.,14.,68.)]
    right=[(73.,130.,72.),(72.,109.,77.),(70.,84.,74.),
           (75.,66.,68.),(72.,52.,61.),(65.,42.,65.),(67.,28.,62.)]
    for side in (-1.,1.):
        seed=np.array(left if side<0 else right)
        seed[:,0]*=side
        if role=='malini':
            seed*=np.array([.927,.855,.885])
            seed[:,2]-=6.
            seed[:,1]+=9.
        for j,radius in enumerate((1.58,1.14,.86,.63,.42,.34)):
            t=np.linspace(0.,min(1.,1.04-.054*j+.044*np.sin(j*5.)),27)
            path=CubicSpline(np.linspace(0.,1.,len(seed)),seed,bc_type='natural')(t)
            weight=smooth(t,-.095,.39)
            path[:,0]+=side*weight*(1.78*j-3.12+2.*np.sin(7*t+j*.87))
            path[:,1]+=(j*2.51-3.)*weight
            path[:,2]+=weight*(2.6*np.cos(j+5.*t)+3.61*np.sin(4.*t+side*1.77))
            path[0,2]-=16.
            path[1,2]-=6.
            line=unit(np.gradient(path,axis=0))
            across=unit(np.cross(line,[.0,.0,1.]))
            up=np.cross(line,across)
            sides=6
            i,k=np.mgrid[:len(t),:sides+1].reshape(2,-1)
            a=k/sides*2.*np.pi
            normal=np.cos(a)[:,None]*across[i]+np.sin(a)[:,None]*up[i]
            tangent=np.cross(line[i],normal)
            scale=radius*(1.-.908*smooth(t/t[-1],.23,1.))
            pos=PIVOT+.001*(path[i]+scale[i,None]*normal)
            v=len(i)
            uv=np.stack((k*.06,.13+1.61*t[i]),1)
            fresh={'POSITION':pos, 'NORMAL':normal, 'TANGENT':np.column_stack([tangent,-np.ones(v)]),
                   'COLOR_0':np.column_stack((.79+.18*t[i],np.zeros(v),np.zeros(v),1.-.42*weight[i]*t[i])),
                   'TEXCOORD_0':uv,'TEXCOORD_1':uv*[.91,2.4]+.23*j-[0.,8.],
                   'JOINTS_0':np.tile([head,0,0,0],(v,1)),
                   'WEIGHTS_0':np.tile([1.,0.,0.,0.],(v,1))}
            for key in attrs:
                data[key].append(fresh[key])
            lo=np.arange(v).reshape(len(t),sides+1)[:-1,:-1].ravel()
            hi=lo+sides+1
            faces=np.stack((lo,lo+1,hi,hi,lo+1,hi+1),1).reshape(-1,3)
            assert (shape_quality(pos,normal,faces)>0).all()
            indices.append(count+faces.ravel())
            count+=v
    assert count<65536
    for k,v in data.items():
        attrs[k]=out.array(np.vstack(v),component=5123 if k=='JOINTS_0' else 5126)
    pr['indices']=out.array(np.concatenate(indices),component=5123)


def blouse(mm, attendant=False):
    x,y,z=mm.T
    u=abs(x)
    # A smooth line from shoulder to ribcage, shared by choli, diagonal
    # panel, the wedding garlands and their jewel settings.
    soft=gauss((y-1434.)/52.)*smooth(z,63.,147.)
    rise=gauss((y-1374.)/41.)*smooth(z,73.,144.)
    front=(1.-smooth(u,128.,187.))*smooth(y,1240.,1330.)*(1.-smooth(y,1486.,1548.))
    q=mm.copy()
    # Shape every layer around the ribs and the same waist, then let the
    # woven strip settle over the hip. No independent rigid belt or gap.
    seam=gauss((y-1079.)/123.)
    q[:,0]-=x*seam*(.126 if attendant else .088)
    q[:,2]-=z*seam*(.057 if attendant else .046)
    q[:,2]+=front*(3.4*rise-17.5*soft)
    q[:,1]+=front*2.3*soft
    # Drop the outside seam of the short sleeve onto the arm.
    shoulder=smooth(u,147.,237.)*(1.-smooth(u,257.,313.))*smooth(y,1405.,1503.)
    shoulder*=1.-smooth(y,1523.,1559.)
    q[:,1]-=8.4*shoulder
    q[:,0]-=6.1*np.sign(x)*shoulder
    q[:,2]-=3.5*np.tanh(z/48.)*shoulder
    return q


def close_collar(out):
    """Match the two edges of the neckline after the torso trim.

    The lower patch has seven extra vertices. Splitting the adjacent
    triangles at those same skinned points closes the thin gaps even when
    a shoulder lifts. The vertex on the right of the nape uses the second
    copy of the UV seam.
    """
    source=reader(out)
    skin=dict(parts(source))['Skin']
    mesh=Surface.read(source,skin)
    tri=mesh.tri.copy()
    splits=[(49,27,6404),(3155,3152,6787),(35,39,6232),(3144,3145,6612),
            (36,3140,6268),(3141,34,6647),(3140,3141,6238)]
    for a,b,mid in splits:
        rows=np.flatnonzero((tri==a).any(1)&(tri==b).any(1))
        assert len(rows)==1
        index=rows[0]
        side=np.roll(tri[index],-np.flatnonzero(tri[index]==a)[0])
        if side[1]!=b:side=np.roll(side,1)
        i,j,k=side
        assert abs(mesh.uv[mid,0]-.5*(mesh.uv[i,0]+mesh.uv[j,0]))<.005
        pieces=np.array([[i,mid,k],[mid,j,k]])
        assert shape_quality(mesh.p,mesh.n,pieces).min()>.04
        tri[index]=pieces[0]
        tri=np.vstack([tri,pieces[1]])
    skin['indices']=out.array(tri.ravel(),component=5123)
    # Blend the normals across the clavicle. The upper and lower UV
    # islands otherwise form an illuminated line below the turning neck.
    x,y,z=mesh.p.T
    fade=smooth(z,.021,.037)*smooth(y,1.527,1.558)*(1.-smooth(y,1.565,1.577))
    fade*=1.-smooth(abs(x),.021,.049)
    normals=mesh.n.copy()
    target=unit(np.stack((x*8.,.70-(y-1.56)*14.,np.ones_like(z)),axis=-1))
    normals=unit(normals+fade[:,None]*.839*(target-normals))
    for i in range(14):
        invalid=tri[(shape_quality(mesh.p,normals,tri)<.015)&(shape_quality(mesh.p,mesh.n,tri)>=.015)]
        if not len(invalid):break
        idx=np.unique(invalid)
        normals[idx]=unit((normals[idx]+mesh.n[idx])*.5)
    else:raise ValueError('Collar normals')
    skin['attributes']['NORMAL']=out.array(normals)


def upper(out,role):
    close_collar(out)
    # Warp only garment pieces. Preserve all rigid hand and neck anchors.
    src=reader(out)
    for label,pr in parts(src):
        if label not in ('Drape','Choli','WeddingGold','Pearl','Glass','TiedFlowers'):
            continue
        g=Surface.read(src,pr)
        pos,normal=warp(lambda p:blouse(p,role=="malini"),g.p,g.n)
        if label=='Choli':
            # Sleeve and bodice pins in millimetres. Minimise the shift at
            # each corner subject to positive oriented area at every sampled
            # pose, including the deep pivot in the wedding procession.
            pins={232:(-.017862,.117979,.035737),2335:(.360159,-.064716,.398842),
                  3482:(.723964,-.287987,-.250751),3682:(.013913,-.011082,-.001401)} if role=='malini' else {
                  232:(-.027571,.156333,.049029),3519:(.043007,.113671,.041494),
                  3585:(.047970,-.366493,.157627),3647:(.041008,.131643,.007333)}
            assert len(pos)==4133
            for corner,delta in pins.items():
                pos[corner]+=np.asarray(delta)*.001
        retain_seams(g,g.p,g.n,pos,normal)
        pr['attributes']['POSITION']=out.array(pos)
        pr['attributes']['NORMAL']=out.array(normal)


def bind_ribbons(role,out):
    """Centre each clasp on the plait that is actually under it. The tie
    and the free strands share the BraidEnd joint on both costumes.
    """
    src=reader(out)
    for label,pr in parts(src):
        if label!='WovenBorder' and (label!='Jewellery' or role!='malini'):
            continue
        g=Surface.read(src,pr)
        p=g.p.copy()
        attr=pr['attributes']
        names=[src.doc['nodes'][i]['name'] for i in src.doc['skins'][0]['joints']]
        bone=names.index('BraidEnd')
        attached=src.array(attr['JOINTS_0'])[:,0]==bone
        if label=='WovenBorder':
            x,y,z=p.T
            clasp=(abs(x)<.094)&(z<-.093)&(y<1.35)
            assert attached[clasp].all() and clasp.sum()==69
            destination=(.029,1.297,-.127) if role=='malini' else (.033,1.292,-.123)
            p[clasp]+=np.asarray(destination)-p[clasp].mean(0)
        else:
            p[attached]+=[-.005,.0,.0163]
            # Reserve blue on Malini's metal surface for the pendant flag.
            # The studs, wrist bangles, braid and chain remain independent.
            bell=[names.index('BellL'),names.index('BellR')]
            loose=np.isin(src.array(attr['JOINTS_0'])[:,0],bell)
            assert np.all(np.ptp(loose[g.tri].astype(int),axis=1)==0)
            colour=src.array(attr['COLOR_0']).copy()
            colour[loose,2]=.0
            attr['COLOR_0']=out.array(colour)
        attr['POSITION']=out.array(p)
    if role=='bride':
        bridal_bands(out)


def bridal_bands(out):
    """Roll two red lac bands with gold piping over the actual woven cuff.

    Each ring and the cuff share a single upper arm bone. Follow the same
    slightly tilted, tapered surface as the cloth all the way round the arm.
    """
    from finish_cast import wrist
    src=reader(out)
    group=dict(parts(src))
    sleeve=Surface.read(src,group['WovenBorder']).p
    skin=Surface.read(src,group['Skin'])
    rings=np.array([626.,635.,644.,654.,664.,675.,685.,693.])*.001
    for label in ('Lac','WeddingGold','Pearl'):
        pr=group[label]
        g=Surface.read(src,pr)
        p,n=g.p.copy(),g.n.copy()
        for sign in (-1,1):
            # Both pearls and their wire move together, even where the wrist
            # narrows sharply. Leave space for flexion under the lowest ring.
            hand=np.flatnonzero(sign*p[:,0]>.59)
            ring=np.argmin(abs(p[hand,0,None]*sign-rings),1)
            for i in np.unique(ring):
                idx=hand[ring==i]
                centre,radius=wrist(skin,sign*rings[i])
                t=i/7.
                offset=np.array([1.4447-.0011*t,-.0128-.002*t])
                scale=(radius+.0065+.0008*t)/np.array([.044-.0064*t,.0441-.0063*t])
                p[idx,1:]=(p[idx,1:]-offset)*scale+centre
                n[idx,1:]/=scale
                n[idx]=unit(n[idx])
            if label=='Pearl':continue
            sleeve_id=np.flatnonzero((sign*p[:,0]>.31)&(sign*p[:,0]<.37))
            panel=sleeve[sign*sleeve[:,0]>.3].reshape(14,41,3)
            # Convert the 40 cloth meridians into 32 for the applied trim.
            step=np.linspace(10.,-30.,33)%40.
            i=step.astype(int)
            section=panel[:,i]+(panel[:,i+1]-panel[:,i])*(step-i)[None,:,None]
            v=np.linspace(0.,2.*np.pi,7)[None,:,None]
            settings=((5,.0,.0018),(9,.27,.0018)) if label=='WeddingGold' else (
                      (6,.46,.00365),(8,.04,.00365))
            for band,(j,t,radius) in zip(sleeve_id.reshape(2,33,7),settings):
                base=section[j]*(1.-t)+section[j+1]*t
                along=unit(section[j+1]-section[j])
                tangent=np.roll(base[:-1],-1,axis=0)-np.roll(base[:-1],1,axis=0)
                normal=unit(np.cross(np.vstack([tangent,tangent[:1]]),along))*sign
                normal=normal[:,None,:]
                axis=along[:,None,:]*sign
                wire=normal*np.cos(v)-axis*np.sin(v)
                p[band]=base[:,None,:]+normal*radius*.27+radius*wire
                n[band]=wire
        assert np.all(shape_quality(p,n,g.tri)>.0)
        pr['attributes']['POSITION']=out.array(p)
        pr['attributes']['NORMAL']=out.array(n)
