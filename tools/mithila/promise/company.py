"""Refit the supporting cast for a moving, close camera in Chapter I.

The elder and the brother have different proportions and garments, fitted
to the same arm anchors as the dialogue animation. Crown and hair meshes
come from each character's own rig. Palace files are separate from the
original three chapter assets.
"""
from pathlib import Path
from copy import deepcopy
import sys
import numpy as np

TOOLS = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(TOOLS),str(TOOLS / "mithila")]
from dress_rama import Source, Builder, ART, ROOT, compact_body, Part, add_part, ornament
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter1d

ACTORS = ROOT / "ramayana/actors"


def smooth(x):
    x = np.clip(x, 0, 1)
    return x*x*(3.-2.*x)


def open_character(name):
    source = Source(ART / name) if (ART / name).exists() else Source(ACTORS / name)
    builder = Builder()
    builder.doc = deepcopy(source.doc)
    builder.binary = bytearray(source.buffers[0])
    if source.path.parent==ACTORS:
        for entry in builder.doc['images']:
            if 'uri' in entry:
                entry['uri']='../../../actors/'+entry['uri']
    return builder, source


def stitch(builder,name):
    builder.doc['asset']['generator'] = 'Mithila company, Chapter I'
    compact_body(builder)
    builder.write(ART/('promise-'+name+'.glb'))


def palette(builder):
    return {builder.doc['nodes'][n]['name']:i for i,n in enumerate(builder.doc['skins'][0]['joints'])}


def names(src):
    return [src.doc['nodes'][n]['name'] for n in src.doc['skins'][0]['joints']]


def cloth(builder, mat, textile, color, name=None):
    settings=mat['pbrMetallicRoughness']
    if textile:
        slot=len(builder.doc['textures'])
        settings['baseColorTexture']={'index':slot}
        builder.doc['textures'].append({'source':len(builder.doc['images'])})
        builder.doc['images'].append({'uri':textile})
    settings['baseColorFactor']=[*color,1.]
    if name: mat['name']=name


def borrow(builder, src, prim, material, fit, keep=None):
    faces=src.array(prim['indices']).reshape(-1,3)
    attr=prim['attributes']
    pos=src.array(attr['POSITION'])
    if keep is not None:
        faces=faces[keep(pos[faces].mean(1))]
    if not len(faces):return
    subset,order=np.unique(faces.ravel(),return_inverse=True)
    joints=palette(builder)
    substitutes={'RoadSilkThigh':'thigh_r','RoadSilkCalf':'calf_r'}
    bone_names=names(src)
    part={'material':len(builder.doc['materials']),'attributes':{},
          'indices':builder.array(order.ravel(),'SCALAR',5123)}
    builder.doc['materials'].append(material)
    for key,idx in attr.items():
        data=src.array(idx)[subset]
        if key=='JOINTS_0':
            required=np.unique(data)
            transform=np.zeros(len(bone_names),int)
            for i in required:
                name=bone_names[i]
                transform[i]=joints[substitutes.get(name,name)]
            data=transform[data]
        if key=='POSITION':data=fit(data)
        part['attributes'][key]=builder.array(data,component=5123 if key=='JOINTS_0' else 5126)
    builder.doc['meshes'][0]['primitives'].append(part)


def fit_body(kind,p):
    q=p.copy()
    x,y,z=p.T
    if kind in ['vishvamitra','lakshmana']:
        lean=.057 if kind=='vishvamitra' else .035
        intensity=smooth((y-.7)/.42)*(1.-smooth((y-1.48)/.095))*(1.-smooth((abs(x)-.15)/.126))
        q[:,0]*=1.-intensity*lean
        q[:,2]*=1.-intensity*lean*1.06
    else:
        girth=.055 if kind=='bharata' else .115
        intensity=np.exp(-((y-1.19)/.163)**2)*(1.-smooth((abs(x)-.135)/.135))
        q[:,0]*=1.+girth*intensity
        q[:,2]*=1.+girth*intensity
    return q


def nape(body,mesh):
    # Bind the lower swept locks to the same joint as the drummer's knot.
    # His portrait stops short of the cap along the back of the head.
    p=Part()
    rows=[]
    angles=np.linspace(-np.pi,np.pi,65)
    for h,wide,back,front in [
            (1.634,.034,.070,.0),(1.662,.063,.093,.021),
            (1.708,.081,.103,.029),(1.744,.089,.107,.042),
            (1.777,.091,.101,.061),(1.803,.079,.088,.064),
            (1.822,.050,.069,.044),(1.834,.006,.036,.008)]:
        ridge=.0026*np.sin(angles*17.+33.*h)+.00136*np.cos(angles*29.+27.*h)
        c=np.cos(angles)
        s=np.sin(angles)
        x=(wide+ridge)*s
        z=-((back+front)/2.+ridge)*c-(back-front)/2.
        y=h+.010*np.sin(angles*2.4)*np.maximum(.0,c)*(1.-smooth((h-1.683)/.11))
        rows.append(np.stack([x,y,z],axis=1))
    p.grid(rows,0,along=4.,across=1.9,closed=True)
    palette_id=palette(body)["Head"]
    hair=next(i for i,m in enumerate(body.doc['materials']) if m['name']=='Hair')
    add_part(body,mesh,p,hair,lambda _: [(palette_id,1.)])


def refit(kind):
    royal=kind in ['janaka','dasharatha']
    robe=royal or kind=='bharata'
    body,old=open_character('janaka-royal.glb' if kind=='janaka' else kind+'.glb')
    standard=Source(ART / "road-rama-body.glb")
    mesh=body.doc['meshes'][0]
    original=mesh['primitives'][:]
    mesh['primitives'].clear()
    # Use the same fitted shoulder spline while retaining the existing costume design.
    clothes={
        'lakshmana':('chapter-forest-uttariya','chapter-forest-uttariya','threaded-waist-mithila'),
        'vishvamitra':('chapter-ascetic-cotton','chapter-ochre-weave','threaded-waist-river'),
        'bharata':('chapter-regent-cotton','chapter-regent-cotton','threaded-waist-river'),
        'janaka':('chapter-ivory-silk','chapter-regent-cotton','threaded-waist-silk'),
        'dasharatha':('chapter-court-indigo','chapter-court-indigo','threaded-waist-mithila')
    }[kind]
    dye={
        'lakshmana':(.922,.858,.804),'vishvamitra':(.69,.621,.572),'bharata':(.69,.568,.486),
        'janaka':(.81,.698,.61),'dasharatha':(.76,.684,.606)
    }[kind]
    def fit(points):
        return fit_body(kind,points)
    for prim in standard.doc['meshes'][0]['primitives']:
        mat=deepcopy(standard.doc['materials'][prim['material']])
        label=mat['name']
        keep=None
        adjust=fit
        if label=='Skin':
            mat['doubleSided']=False
            # The portraits have different jaw lengths. End the collar inside the cheek.
            def skin_fit(points):
                q=fit(points)
                f=smooth((points[:,1]-1.574)/.049)
                q[:,1]+=f*.031
                q[:,0]*=1.-.14*f
                q[:,2]=q[:,2]*(1.-.13*f)-f*.001
                return q
            adjust=skin_fit
            mat.pop('normalTexture',None)
            cloth(body,mat,'road-rama-skin.webp',dye,'CompanySkin')
            if robe:
                keep=lambda p: (p[:,1]>.941)|(p[:,1]<(.135 if royal else .313))
        elif label in ['RoadSaffron','RoadIndigo','RoadJourneyBrocade']:
            index=['RoadSaffron','RoadIndigo','RoadJourneyBrocade'].index(label)
            if robe and index==0:continue
            if robe and index==1:keep=lambda p:p[:,1]>=1.016
            shade=(.92,.91,.87) if kind not in ['bharata','janaka'] else (1.,1.,1.)
            cloth(body,mat,'../../../actors/'+clothes[index]+'.webp',shade,'Brocade' if index==2 else 'Drape')
            if kind=='vishvamitra':
                def hermit(p):
                    q=fit(p)
                    q[:,1]-=smooth((.71-p[:,1])/.35)*.093
                    return q
                adjust=hermit
        elif label in ['MalaThread','Rudraksha']:
            keep=lambda p: (abs(p[:,0])>.32)|(p[:,1]>(1.414 if kind in ['bharata','lakshmana'] else 0.))
            if label=='Rudraksha' and (royal or kind=='lakshmana'):
                mat['pbrMetallicRoughness']['baseColorFactor']=[.79,.46,.142,1.]
                mat['pbrMetallicRoughness']['metallicFactor']=.53
        elif label!='BraidedBindings':
            continue
        borrow(body,standard,prim,mat,adjust,keep)
    for p in original:
        mat=body.doc['materials'][p['material']]
        label=mat['name']
        if label in ['Skin','Beads','Jewellery','JourneyBrocade']:continue
        a=p['attributes']
        pts=old.array(a['POSITION'])
        if label in ['Drape','WovenBorder']:
            faces=old.array(p['indices']).reshape(-1,3)
            centre=pts[faces].mean(1)
            keep=(centre[:,1]>1.74)
            if robe:
                keep|=centre[:,1]<1.048
                # Extend pleated folds into the underside of the sash.
                y=pts[:,1]
                waist=smooth((y-.74)/.24)
                pts[:,0]*=1.-.085*waist
                pts[:,2]*=1.-.06*waist
                pts[:,1]+=waist*.032
                a['POSITION']=body.array(pts)
            if not keep.any():continue
            p['indices']=body.array(faces[keep].ravel(),'SCALAR',5123)
        elif label=='RoyalStole':
            a['POSITION']=body.array(fit(pts))
        mesh['primitives'].append(p)
    if kind=='bharata':nape(body,mesh)
    stitch(body,kind)


def soft_fold(b,s,prim,colour):
    a=prim['attributes']
    v=s.array(a['POSITION'])
    n=s.array(a['NORMAL'])
    tri=s.array(prim['indices']).reshape(-1,3)
    idx=s.array(a['JOINTS_0']).astype(np.int32)
    weight=s.array(a['WEIGHTS_0'])
    # Transfer the same lighting to seam copies and reduce the deep black contact bake.
    if 'COLOR_0' in a:
        c=s.array(a['COLOR_0'])
        c[:,:3]=1.-colour*(1.-c[:,:3])
        a['COLOR_0']=b.array(c)
    if len(v)>1200:
        _,group=np.unique(np.round(v,5),axis=0,return_inverse=True)
        mass=np.zeros((group.max()+1,len(palette(b))))
        np.add.at(mass,(group[:,None],idx),weight)
        rank=np.argsort(-mass,axis=1)[:,:4]
        gain=np.take_along_axis(mass,rank,1)
        gain/=np.maximum(.00001,gain.sum(1,keepdims=True))
        a['JOINTS_0']=b.array(rank[group],'VEC4',5123)
        a['WEIGHTS_0']=b.array(gain[group])
        dist,nearest=cKDTree(v).query(v,9)
        valid=np.maximum(np.sum(n[:,None]*n[nearest],axis=2),0.)**1.5
        kernel=np.exp(-(dist/.023)**2)*valid
        smooth=(kernel[:,:,None]*n[nearest]).sum(1)
        smooth/=np.maximum(np.linalg.norm(smooth,axis=1,keepdims=True),1.e-8)
        a['NORMAL']=b.array(smooth)


def women(wedding):
    import bridal
    b,s=open_character('sita-bridal.glb' if wedding else 'sita.glb')
    if wedding: bridal.hinges(b,s,palette(b))
    for prim in b.doc['meshes'][0]['primitives']:
        mat=b.doc['materials'][prim['material']]
        label=mat['name']
        if label in ['Skin','Choli','Drape','WovenBorder','Jewellery']:
            soft_fold(b,s,prim,{'Choli':.48,'Skin':.31,'WovenBorder':.575}.get(label,.78))
        a=prim['attributes']
        if label=='Jewellery' and wedding:bridal.replace_earrings(b,s,prim)
        if label in ('WeddingVeil','VeilGold') and wedding:bridal.hang(b,s,prim,palette(b))
        if label=='Drape' and wedding:
            bridal.pleats(b,s,prim)
        if label=='Skin' and wedding:
            v=s.array(a['POSITION'])
            band=smooth((abs(v[:,0])-.282)/.037)*(1.-smooth((abs(v[:,0])-.336)/.026))*smooth((v[:,1]-1.302)/.073)
            v[:,1]+=(1.445-v[:,1])*band*.152
            v[:,2]+=(-.012-v[:,2])*band*.152
            a['POSITION']=b.array(v)
        if label=='Choli':
            v=s.array(a['POSITION'])
            shoulder=smooth((abs(v[:,0])-.245)/.054)*(1.-smooth((abs(v[:,0])-.328)/.039))
            v[:,1]+=(v[:,1]-1.453)*shoulder*.071
            v[:,2]*=1.+shoulder*.057
            a['POSITION']=b.array(v)
        if label=='WovenBorder':
            mat['pbrMetallicRoughness']['metallicFactor']=.56
        if label=='TiedFlowers':
            v=s.array(a['POSITION'])
            f=smooth((v[:,2]-.031)/.09)
            v[:,2]+=.009*f
            a['POSITION']=b.array(v)
    if wedding:bridal.jewellery(b,palette(b))
    stitch(b,'bride' if wedding else 'sita')


if __name__=='__main__':
    for role in ['lakshmana','vishvamitra','janaka','dasharatha','bharata']:
        refit(role)
    women(False)
    women(True)
