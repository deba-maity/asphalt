"""Fit Chapter I costumes to the travellers using the shared anatomical bind pose."""
from surface import *
from argparse import ArgumentParser
from dresswork import write
from scipy.spatial import cKDTree

def compact(b):
    d=b.doc
    materials=set()
    for mesh in d['meshes']:
        for pr in mesh['primitives']:materials.add(pr['material'])
    ids=sorted(materials)
    d['materials']=[d['materials'][k] for k in ids]
    for mesh in d['meshes']:
        for pr in mesh['primitives']:pr['material']=ids.index(pr['material'])
    users=[]
    for mat in d['materials']:
        for obj in [mat,mat.get('pbrMetallicRoughness',{})]:
            for field,value in obj.items():
                if field.endswith('Texture') and isinstance(value,dict):users.append(value)
    tex=sorted(set(u['index'] for u in users))
    for u in users:u['index']=tex.index(u['index'])
    d['textures']=[d['textures'][k] for k in tex]
    im=sorted(set(v['source'] for v in d['textures']))
    for v in d['textures']:v['source']=im.index(v['source'])
    d['images']=[d['images'][k] for k in im]

def new_surface(b,label,layer,texture=None,both=False):
    d=b.doc
    material={'name':label,'doubleSided':bool(both),'pbrMetallicRoughness':{'baseColorFactor':[1.]*4,'metallicFactor':0.,'roughnessFactor':.87}}
    if texture:
        slot={'source':len(d['images'])}
        d['images'].append({'uri':texture})
        d['textures'].append(slot)
        material['pbrMetallicRoughness']['baseColorTexture']={'index':len(d['textures'])-1}
    d['materials'].append(material)
    d['meshes'][0]['primitives'].append({'material':len(d['materials'])-1,'attributes':{},'mode':4})
    write(b,label,layer)

def alter(points,role):
    p=points.astype(float)
    x,y,z=p.T
    u=abs(x)
    body=(1.-smooth(u,.185,.242))*smooth(y,.818,1.0)*(1.-smooth(y,1.47,1.571))
    broad={'vishvamitra':-.79,'janaka':1.,'dasharatha':.67,'bharata':-.41,'ketu':-.52}[role]
    centre=(1.-smooth(abs(y-1.173),.064,.301))
    chest=smooth(y,1.18,1.34)*(1.-smooth(y,1.44,1.535))
    ox=x*body*broad*(.081*centre+.034*chest)
    oz=(z+.009)*body*broad*(.141*centre+.104*chest)
    oy=-.0076*chest*smooth(z,.018,.124)*body
    if role=='ketu':
        shoulders=smooth(u,.16,.232)*(1.-smooth(u,.316,.421))*smooth(y,1.246,1.37)
        forearm=smooth(u,.479,.538)*(1.-smooth(u,.595,.673))*smooth(y,1.246,1.37)
        # Weight high on the chest and a little more definition at the
        # pronator and thumb side of both forearms.
        oz+=.063*(z+.009)*forearm-.063*(z+.014)*shoulders
        oy+=(.043*forearm-.064*shoulders)*(y-1.43)
        oz+=.0039*smooth(z,.013,.067)*np.exp(-((y-1.487+.063*u)/.009)**2-((u-.084)/.086)**4)
    if role=='vishvamitra':
        # A lighter ribcage, lean arms, pronounced sternum and clavicle.
        arms=smooth(u,.20,.314)*(1.-smooth(u,.54,.68))*smooth(y,1.19,1.299)
        shoulder=smooth(u,.151,.32)*(1.-smooth(u,.351,.487))*smooth(y,1.22,1.32)
        oz-=.123*(z+.010)*arms
        oy-=.12*(y-1.436)*arms+.011*shoulder
        ridge=np.exp(-((y-1.482-.109*u)/.008)**2)
        hollow=np.exp(-((y-1.452-.109*u)/.021)**2)
        oz+=(.005*ridge-.0037*hollow)*smooth(z,.036,.086)*(1.-smooth(u,.117,.199))
        oz+=.0025*np.cos((y-1.302+.36*u)*163.)*np.exp(-((y-1.262)/.074)**2-((u-.122)/.053)**2)*smooth(z,.001,.057)
    return p+np.stack([ox,oy,oz],1)

def reshape(b,s,role):
    for name,pr in parts(reader(b)):
        a=pr['attributes']
        points=s.array(a['POSITION']).astype(float)
        n=s.array(a['NORMAL']).astype(float)
        eps=.00014
        deriv=np.stack([(alter(points+eps*v,role)-alter(points-eps*v,role))/(2*eps) for v in np.eye(3)],axis=2)
        n=unit(np.linalg.solve(deriv.transpose(0,2,1),n[:,:,None])[:,:,0])
        warped=alter(points,role)
        if name=='Skin':
            from elders import nape
            warped=nape(warped-PIVOT)+PIVOT
        a['POSITION']=b.array(warped)
        a['NORMAL']=b.array(n)

def start(role):
    source=Source(ART/'promise-rama.glb')
    b=copy_scene(source)
    d=b.doc
    d['meshes']=d['meshes'][:1]
    d['meshes'][0]['name']=role.capitalize()+'Wardrobe'
    d['meshes'][0]['primitives']=[pr for pr in d['meshes'][0]['primitives'] if d['materials'][pr['material']]['name'] in
         ('Skin','RoadSaffron','RoadIndigo','RoadJourneyBrocade','Rudraksha','BraidedBindings','MalaThread')]
    assert d['nodes'][65]['mesh']==0 and d['nodes'][93]['mesh']==1
    d['nodes'][65]['name']=role.capitalize()+'Costume'
    d['nodes'][66]['children']=[n for n in d['nodes'][66]['children'] if n<93]
    d['nodes']=d['nodes'][:93]
    reshape(b,source,role)
    return b

def build(role,label):
    b=start(role)
    if role in ('janaka','dasharatha','ketu'):
        from diadem import fittings
        fittings(b,role)
        if role=='janaka':
            from mantle import royal
            royal(b,role)
    compact(b)
    save(b,CACHE/(label+'-promise-'+role+'.glb'))

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('actors',nargs='+')
    args=cli.parse_args()
    for role in args.actors:build(role,args.label)
