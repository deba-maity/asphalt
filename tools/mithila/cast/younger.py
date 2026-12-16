"""Fit the younger prince's painted silhouette to the shared Chapter I rig.

Read the last neutral settlement of the looped garments. Use the exact
same change of coordinates across the cloth, body, trim and binding holes.
The facial rig is authored separately by prince.py.
"""
from surface import *
from scipy.spatial.transform import Rotation
from drape_scan import connected
from argparse import ArgumentParser
import shutil


def build(p):
    out=p.copy()
    x,y,z=p.T
    r=abs(x)
    # Retain the shoulder measures at the collar and wrist registration
    # while giving the younger brother a lighter, more tapered torso.
    waist=(1.-smooth(r,.15,.232))*smooth(y,.82,.98)*(1.-smooth(y,1.282,1.532))
    chest=(1.-smooth(r,.142,.216))*smooth(y,1.18,1.357)*(1.-smooth(y,1.469,1.544))
    out[:,0]*=1.-.065*waist-.032*chest
    out[:,2]*=1.-.032*waist-.039*chest
    out[:,1]-=.0068*waist+.0032*chest
    # The shorter prayer cord follows the plane of the collarbone.
    arm=smooth(r,.233,.319)*(1.-smooth(r,.61,.707))*smooth(y,1.29,1.397)
    gain=.058*arm*(1.-.46*np.exp(-((r-.472)/.049)**2))
    out[:,1]-=gain*(y-1.445)
    out[:,2]-=gain*(z+.0145)
    return out


def wave(p,is_knot,front_lock):
    x,y,z=p.T
    out=p.copy()
    # More upright and central topknot with a rolled front edge. The
    # whole beaded braid follows the crown on its own connected surface.
    centre=np.array([-.0015,1.85,-.080])
    rot=Rotation.from_euler('x',19.,degrees=True).as_matrix()
    coil=(p-centre)@rot.T*[1.038,1.025,.872]+[.0,1.862,-.053]
    a=smooth(y,1.789,1.903)*.71
    a=np.where(is_knot,1.,a)
    out=mix(out,coil,a)
    # S-shaped nape curls end at the top of the shoulder. The sides flare
    # out below the earrings, leaving the hoops clear in profile.
    skirt=(1.-smooth(y,1.652,1.789))*(1.-smooth(z,-.039,-.009))
    skirt*=1.-smooth(y,1.752,1.81)
    side=np.tanh(58.*x)
    out[:,0]+=skirt*(.0164*side+.0053*np.sin(88.*(y-1.54)+13.*z+1.12*side))
    out[:,1]+=.0195*(1.-smooth(y,1.526,1.711))*skirt
    out[:,2]+=skirt*(.0094+.0049*np.cos(104.*(y-1.54)+side*.82))
    # Parted waves on either temple and a smaller rolled curl at each ear.
    flow=smooth(y,1.762,1.811)*(1.-smooth(y,1.828,1.89))*(1.-is_knot)
    out[:,0]+=flow*(.0035*np.sin(50.*z+x*26.)+.0023*side)
    out[:,2]+=flow*.005*np.sin(33.*x)
    # A temple wave swept up from the centre part.
    rise=smooth(y,1.735,1.778)*(1.-smooth(y,1.831,1.865))*smooth(z,.036,.089)
    out[:,1]+=rise*(.0057*smooth(y,1.796,1.835)-.0029+.0018*np.exp(-((abs(x)-.03)/.021)**2))
    out[:,2]-=rise*(.0028+.002*smooth(y,1.793,1.815))
    out[:,0]+=.0038*rise*side
    if np.any(front_lock):
        t=front_lock*(1.-smooth(y,1.696,1.759))
        out[:,1]+=.0113*t
        out[:,2]-=.0104*t
    return out


def reshape(attrs,fn):
    p,n=attrs['POSITION'].astype(float),attrs['NORMAL'].astype(float)
    step=.00011
    a=np.stack([(fn(p+axis*step)-fn(p-axis*step))/(2.*step)
                for axis in np.eye(3)],axis=2)
    attrs['POSITION']=fn(p)
    attrs['NORMAL']=unit(np.linalg.solve(a.transpose(0,2,1),n[:,:,None])[:,:,0])
    if 'TANGENT' in attrs:
        v=attrs['TANGENT']
        v[:,:3]=unit(np.einsum('nij,nj->ni',a,v[:,:3]))


def hem(part,attrs):
    p=attrs['POSITION']
    u,v=attrs['TEXCOORD_0'].T
    if part=='RoadIndigo':
        # The short fan below the hip falls away from the pale pleats.
        tail=smooth(.993-p[:,1],.017,.32)*smooth(-p[:,0],.09,.181)
        p[:,0]-=.018*tail
        p[:,2]+=.011*tail
        # Four complete weft repeats close the loop on the shoulder.
    if part=='RoadJourneyBrocade':
        # Tilt the waistband slightly down towards the outer tie.
        p[:,1]+=.062*p[:,0]


def variant(src,output):
    b=copy_scene(src)
    # The younger brother attends the vows without the couple's garland.
    assert b.doc['nodes'][-1]['name']=='WeddingFlowers'
    index=len(b.doc['nodes'])-1
    for n in b.doc['nodes']:
        if index in n.get('children',[]):n['children'].remove(index)
    b.doc['nodes'].pop()
    b.doc['meshes'].pop()
    b.doc['meshes'][0]['name']='LakshmanaTravel'
    for label,pr in list(parts(reader(b))):
        attrs={k:src.array(i) for k,i in pr['attributes'].items()}
        geom=Surface.read(src,pr)
        p=geom.p
        ids=np.arange(len(p))
        keep=np.ones(len(p),bool)
        if label=='SweptHair':
            group=connected(geom)
            # The large coiled shell and the locks that lie over its crest
            # must rotate as one so their ends cannot pierce the gold wire.
            knot=np.zeros(len(p),bool)
            lock=np.zeros(len(p),bool)
            for k in np.unique(group):
                take=group==k
                vertices=p[take]
                if len(vertices)==882 or 15030<=np.flatnonzero(take)[0]<16050:
                    knot[take]=True
                if vertices[:,1].min()<1.71 and vertices[:,2].mean()>.009:
                    lock[take]=True
            reshape(attrs,lambda v:wave(v,knot,lock))
        elif label=='KnotBinding':
            r=(ids<8654)
            # Keep the inner spacers. The second string belongs to Ram.
            keep=(ids<11956)|(ids>=12572)
            def fit(v):
                q=build(v)
                q[r]=wave(v[r],np.ones(r.sum(),bool),np.zeros(r.sum(),bool))
                selected=(ids>=8654)&(ids<10560)
                q[selected,1]=1.688+(q[selected,1]-1.688)*1.008
                q[selected,2]=.001+(q[selected,2]-.001)*.889
                clasp=(ids>=10560)&(ids<11340)
                q[clasp,1]+=.062*q[clasp,0]
                return q
            reshape(attrs,fit)
        else:
            if label=='MalaThread':keep=(ids<819)|(ids>=1638)
            if label=='Rudraksha':keep=(ids<4356)|(ids>=9108)
            reshape(attrs,build)
            if label.startswith('Road'):hem(label,attrs)
        # Compact the affected geometry, retaining the exact joint slots
        # and dominant tangent frames used by the fine hair field.
        visible=keep[geom.tri].all(1)
        mapping=np.cumsum(keep)-1
        tri=mapping[geom.tri[visible]]
        assert tri.min()>=0 and tri.max()<keep.sum()
        pr['indices']=b.array(tri.ravel(),component=5123)
        pr['attributes']={key:b.array(v[keep],component=5123 if key=='JOINTS_0' else 5126)
                          for key,v in attrs.items()}
    for item in b.doc['images']:
        name=item['uri']
        for surface in ['complexion','dhoti','wrap','girdle']:
            if name=='road-rama-'+surface+'.webp':item['uri']='lakshmana-'+surface+'.webp'
    save(b,output)


def skin():
    img=np.asarray(Image.open(ART/'road-rama-complexion.webp').convert('RGB'),float)
    page=np.clip(img+[7.4,7.2,6.6],0.,255.)
    Image.fromarray(np.uint8(page+.0)).save(ART/'lakshmana-complexion.webp',quality=97,method=6)


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('--source',default='dawn-promise-rama.glb')
    cli.add_argument('--name',default='prince-a')
    args=cli.parse_args()
    if not (CACHE/'prior-promise-lakshmana.glb').exists():
        shutil.copyfile(ART/'promise-lakshmana.glb',CACHE/'prior-promise-lakshmana.glb')
    variant(Source(CACHE/args.source),CACHE/(args.name+'-promise-lakshmana.glb'))
    skin()
