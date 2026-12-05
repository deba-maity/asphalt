"""Drape the king's stole and Sita's wedding veil onto the same rig used for the acted shots."""
from copy import deepcopy
import math
import numpy as np
from PIL import Image

from dress_rama import ART, ROOT, Source, Builder, Part, add_part, compact_body, envelope, ornament

TAU=math.tau


def textile(name,ground):
    paint=np.asarray(Image.open(ART/'jade-brocade.webp').convert('RGB'),dtype=float)/255.
    gold=np.clip((paint[:,:,0]-paint[:,:,1]*.83-.026)*5.5,0.,1.)[:,:,None]
    warp=np.clip(.64+paint[:,:,1:2]*1.52,.73,1.36)
    dyed=np.asarray(ground)[None,None,:]*warp
    rgb=dyed*(1.-gold)+paint*gold
    Image.fromarray(np.uint8(np.clip(rgb,0.,1.)*255)).save(ART/(name+'.webp'),quality=91,method=5)


def fabric(b,name,image):
    index=len(b.doc['materials']);texture=len(b.doc['textures']);source=len(b.doc['images'])
    b.doc['images'].append({'uri':image});b.doc['textures'].append({'source':source})
    b.doc['materials'].append(dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(baseColorTexture={'index':texture},metallicFactor=0,roughnessFactor=.86)))
    return index


def flesh_bridge(bones,stations):
    def weights(p):
        y=p[1]
        for (lo,a),(hi,b) in zip(stations,stations[1:]):
            if y<=hi:
                t=float(envelope(y,lo,hi))
                return [(bones[a],1.-t),(bones[b],t)]
        return [(bones[stations[-1][1]],1.)]
    return weights


def court_body(name,output):
    s=Source(ROOT/'ramayana/actors'/(name+'.glb'))
    b=Builder();b.doc=deepcopy(s.doc);b.binary=bytearray(s.buffers[0]);mesh=b.doc['meshes'][0]
    for im in b.doc['images']:
        if 'uri' in im:im['uri']='../../../actors/'+im['uri']
    bones={b.doc['nodes'][n]['name']:i for i,n in enumerate(b.doc['skins'][0]['joints'])}
    def save():
        b.doc['asset']['generator']='Mithila costume workshop';compact_body(b);b.write(ART/(output+'.glb'))
    return b,mesh,bones,save


def robe():
    b,mesh,bones,save=court_body('janaka','janaka-royal')
    silk=fabric(b,'RoyalStole','pomegranate.webp')
    # Silk continues uninterrupted over the right shoulder. Fold spacing narrows at the collar.
    rail=np.array([[.096,.833,.194,.112],[.080,1.006,.199,.134],[-.040,1.205,.181,.127],[-.131,1.402,.174,.113],
                   [-.166,1.498,.104,.103],[-.174,1.564,.004,.100],[-.176,1.514,-.085,.103],
                   [-.179,1.412,-.123,.122],[-.196,1.234,-.157,.136],[-.222,1.081,-.196,.145],
                   [-.245,.856,-.236,.151],[-.266,.656,-.213,.143]])
    cloth=Part();rows=[]
    for j in range(len(rail)*3-2):
        t=j/3;k=min(len(rail)-2,int(t));w=t-k
        c=(1.-w)*rail[k]+w*rail[k+1]
        n=np.array([0.,math.exp(-((t-5.)/.95)**2),-math.tanh((t-5.)*1.8)])
        rows.append([c[:3]+np.array([u*c[3],.018*u*math.sin(t*.42),0.])+n*(.013+.010*math.cos(4.*math.pi*u+.28*t)) for u in np.linspace(-1.,1.,19)])
    cloth.grid(rows,0,outward=np.array([0.,0.,1.]))
    weights=flesh_bridge(bones,[(.61,'pelvis'),(1.04,'spine_01'),(1.27,'spine_02'),(1.48,'spine_03'),(1.56,'clavicle_r')])
    add_part(b,mesh,cloth,silk,weights)
    save()


def bride():
    b,mesh,bones,save=court_body('sita-wedding','sita-bridal')
    silk=fabric(b,'WeddingVeil','kumkum.webp')
    # Keep both hands and the front of the face visible as Sita inclines her head for the vows.
    profile=np.array([[1.857,.030,.027,-.022],[1.833,.087,.074,-.023],[1.785,.111,.115,-.017],
                      [1.677,.119,.134,-.017],[1.553,.161,.139,-.026],[1.499,.223,.152,-.028],
                      [1.397,.247,.160,-.046],[1.262,.241,.186,-.060],[1.102,.222,.195,-.073],[.947,.211,.198,-.080]])
    cloth=Part();rows=[]
    for j,(y,rx,rz,z0) in enumerate(profile):
        row=[]
        for a in np.linspace(-1.78,1.78,39):
            ripple=.0075*math.cos(a*12+j*.30)*min(1.,j/3)
            point=np.array([(rx+ripple)*math.sin(a),y,-(rz+ripple)*math.cos(a)+z0])
            point[1]+=abs(a/1.78)**3*.114*(j/(len(profile)-1))**2
            row.append(point)
        rows.append(row)
    cloth.grid(rows,0,outward=np.array([0.,0.,-1.]))
    weights=flesh_bridge(bones,[(.94,'pelvis'),(1.11,'spine_01'),(1.32,'spine_02'),(1.49,'spine_03'),(1.58,'neck_01'),(1.69,'Head')])
    add_part(b,mesh,cloth,silk,weights)
    hem=Part()
    for edge in [0,-1]:hem.tube([r[edge] for r in rows],.0028,0,sides=6)
    hem.tube(rows[-1],.0037,0,sides=6)
    add_part(b,mesh,hem,ornament(b,b.doc['materials'],'VeilGold',[.75,.47,.17],.5),weights)
    save()


if __name__=='__main__':
    textile('pomegranate',(.39,.074,.139))
    textile('kumkum',(.65,.115,.116))
    robe();bride()
