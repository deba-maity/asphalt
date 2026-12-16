"""Orthographic contact sheets for painting local palm and finger detail."""
from surface import *
import cv2


def plan(source,sign):
    skin=Surface.read(source,dict(parts(source))['Skin'])
    xyz=skin.cloud()
    xyz=xyz[(xyz[:,:,0]*sign).max(1)>.691]
    xyz[:,:,0]*=sign
    tracer=Tracer(xyz)
    x,z=np.meshgrid(np.arange(694.,882.,.125),np.arange(54.,-58.,-.125))
    origins=np.column_stack([x.ravel(),np.zeros(x.size),z.ravel()])*.001
    pages=[]
    fields=[]
    for side in [1.,-1.]:
        rays=np.array([0.,-side,0.],np.float32)+np.zeros_like(origins)
        depth=tracer.first(origins+[0.,1.434+side*.11,0.],rays,.22).reshape(x.shape)
        mask=depth<.219
        h=(.11-depth)*1000.
        fields.append(h)
        v,u=np.gradient(h)
        n=unit(np.stack([-u*8.,-v*8.,np.ones_like(x)],axis=2))
        page=np.clip(n@np.array([.43,-.49,.72])*.84+.16,0.,1.)
        page=page*.65+.35*smooth(h,-7.,24.)
        page[~mask]=.09
        page=np.uint8(255*np.stack([page,page,page],axis=-1))
        for w in range(700,882,10):
            sx=(w-694)*8
            cv2.line(page,(sx,0),(sx,len(page)),(47,124,98),1)
            cv2.putText(page,str(w),(sx-20,20),cv2.FONT_HERSHEY_SIMPLEX,.49,(255,255,255),1)
        for w in range(50,-56,-10):
            sy=(54-w)*8
            cv2.line(page,(0,sy),(len(page[0]),sy),(47,124,98),1)
            cv2.putText(page,str(w),(4,sy-4),cv2.FONT_HERSHEY_SIMPLEX,.49,(255,255,255),1)
        pages.append(page)
    return pages,fields


if __name__=='__main__':
    s=Source(ART/'promise-rama.glb')
    for sign in [-1,1]:
        pages,fields=plan(s,sign)
        for i,page in enumerate(pages):
            Image.fromarray(page).resize((1050,626),Image.Resampling.LANCZOS).save(CACHE/('hand-'+str(sign)+'-'+str(i)+'.png'))
        np.savez(CACHE/('hand-'+str(sign)+'.npz'),fields=fields)
