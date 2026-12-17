"""Carry the same arm and sleeve fit into both costumes worn by Sita."""
from argparse import ArgumentParser
from study import (ART,WORK,CACHE,Source,Surface,parts,body_name,wardrobe,head_name,
                   copy_scene,save,reader,smooth,np)
from scan import Skinned


def hand_atlas(b,role):
    # Painted nails, flexion lines and knuckles use the common hand
    # projection in cast/hands.py. The fingertips here are slightly
    # narrower. Stay away from the adjoining nail in the folded hand.
    src=reader(b)
    prim=dict(parts(src))['Skin']
    geom=Surface.read(src,prim)
    x,y,z=geom.p.T
    hand=smooth(abs(x),.701,.717)*smooth(y,1.3,1.36)
    centres=np.array([-44.45,-25.93,-5.89,13.6])
    nearest=centres[np.argmin(np.abs(z[:,None]*1e3-centres),axis=1)]
    lateral=z*1e3+.093*(z*1e3-nearest)*smooth(abs(x),.812,.848)*(1.-smooth(z,.022,.032))
    uv=np.stack([(abs(x)*1.e3-694.)/192.,(lateral+58.)/230.4],1)
    uv[:,1]=np.clip(uv[:,1],.003,.497)
    uv[hand==0.]=0.
    side=geom.n[:,1]
    exposed=smooth(abs(side),.026,.51)*hand
    neck=smooth(y,1.525,1.594)*(1.-smooth(abs(x),.06,.113))
    # Soft falloff on the palm and sole. Leave the wedding ring,
    # wrist ornament and face markings independent of skin lighting.
    sole=(1.-smooth(y,.078,.156))*(1.-smooth(geom.n[:,1],-.37,.59))
    colour=np.stack([.5+.5*side,exposed,hand,1.-neck],1)
    if role=='sita':
        # Encode the warm tone on the unused half of the chart at
        # the sole. The hand uses the top half for the fingernails.
        uv[:,1]=np.where(sole>.0,.58+.34*sole,uv[:,1])
    prim['attributes']['TEXCOORD_1']=b.array(uv)
    prim['attributes']['COLOR_0']=b.array(colour)


def forefoot(positions,indices,weights,names):
    # Some toe vertices inherited a trace of calf, pelvis or even the
    # other foot. At the pivot after the fire circle this folded the nail.
    # Preserve the artist's pitch between the ball and the mid-foot and
    # leave the real bend around the ankle and the heel alone.
    for side,sign in [('l',1.),('r',-1.)]:
        x,y,z=positions.T
        use=(sign*x>.08)&(y<.17)&(z>.049)
        heel=names.index('foot_'+side)
        toe=names.index('ball_'+side)
        ids=indices[use]
        values=weights[use]
        a=np.sum(values*(ids==heel),axis=1)
        c=np.sum(values*(ids==toe),axis=1)
        if np.min(a+c)<.955:raise ValueError('Unexpected foot bone')
        strength=c/(a+c)
        weights[use]=np.column_stack([1.-strength,strength,np.zeros((len(strength),2))])
        indices[use]=[heel,toe,0,0]


def attach(b,plain,role,skin,cloth,tag):
    src=reader(b)
    for key,file in [('Skin',skin),('Choli',cloth)]:
        original=Skinned(plain,key)
        fit=Skinned(file,key)
        target=Skinned(src,key)
        assert np.array_equal(fit.mesh.tri,target.mesh.tri)
        assert np.allclose(target.mesh.p,original.mesh.p,atol=.000001)
        correction=(abs(fit.mesh.p-original.mesh.p)).max()
        print(key,len(fit.mesh.p),'peak correction mm',round(1000*correction,4))
        pr=dict(parts(src))[key]
        a=pr['attributes']
        other=dict(parts(file))[key]['attributes']
        fields={k:file.array(other[k]).copy() for k in ('POSITION','NORMAL','WEIGHTS_0','JOINTS_0')}
        if key=='Choli' and tag:
            for island in ['fold','shoulderL','shoulderR']:
                path=CACHE/f'{tag}-{role}-Choli-{island}.npz'
                if not path.exists():continue
                sample=np.load(path)
                use=sample['indices']
                assert np.max(abs(fields['POSITION'][use]-sample['before']))<.000031
                for name,source in [('POSITION','points'),('JOINTS_0','joints'),('WEIGHTS_0','weights')]:
                    fields[name][use]=sample[source]
        if key=='Skin':
            forefoot(fields['POSITION'],fields['JOINTS_0'],fields['WEIGHTS_0'],fit.names)
        if fit.names!=target.names:
            ids=np.unique(fields['JOINTS_0']).astype(int)
            lookup=np.zeros(len(fit.names),np.int32)
            for i in ids:
                lookup[i]=target.names.index(fit.names[i])
            fields['JOINTS_0']=lookup[fields['JOINTS_0'].astype(int)]
        for name,values in fields.items():
            a[name]=b.array(values,component=5123 if name=='JOINTS_0' else 5126)


def finish(role,skin,cloth,tag):
    base=Source(WORK/body_name(wardrobe(role)[0]))
    skin=Source(WORK/(skin+'.glb'))
    cloth=Source(WORK/(cloth+'.glb')) if cloth else base
    for costume in wardrobe(role):
        model=Source(WORK/body_name(costume))
        b=copy_scene(model)
        attach(b,base,role,skin,cloth,tag)
        hand_atlas(b,role)
        if role=='sita':
            from pearls import fasten
            fasten(b,costume)
            from parting import combed
            combed(b,role)
        save(b,ART/body_name(costume))


if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('role')
    p.add_argument('skin')
    p.add_argument('--blouse')
    p.add_argument('--tag')
    options=p.parse_args()
    finish(options.role,options.skin,options.blouse,options.tag)
