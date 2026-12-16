"""Re-use the same solved skin in Sita's two costumes without touching veil joints."""
from surface import *
from scan import Skinned
from argparse import ArgumentParser


def share(base,source):
    src=Source(CACHE/(source+'-promise-videha.glb'))
    dst=Source(CACHE/(base+'-promise-bride.glb'))
    old=Skinned(dst,'Skin')
    fitted=Skinned(src,'Skin')
    assert np.array_equal(old.mesh.tri,fitted.mesh.tri)
    assert np.allclose(old.mesh.uv,fitted.mesh.uv)
    b=copy_scene(dst)
    output=dict(parts(reader(b)))['Skin']['attributes']
    new=dict(parts(src))['Skin']['attributes']
    for field in ['POSITION','NORMAL','JOINTS_0','WEIGHTS_0']:
        a=src.array(new[field])
        if field=='JOINTS_0':
            a=np.array([old.names.index(n) for n in fitted.names])[a]
        output[field]=b.array(a,component=5123 if field=='JOINTS_0' else 5126)
    save(b,CACHE/(source+'-promise-bride.glb'))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('base')
    cli.add_argument('source')
    a=cli.parse_args()
    share(a.base,a.source)
