"""Cast the four samples of each guest, independently, in sixteen directions.
A single filtered lookup on the contact plane can reconstruct the changing
outline. No second rendering of an animated crowd is needed for mobile.
"""
from visitors import CACHE, Tracer, np, struct
from scipy.ndimage import gaussian_filter

SIZE=96
YAW=16
KINDS=7


def read(kind):
    source=(CACHE/f'guest-{kind}.bin').read_bytes()
    n,index_count=struct.unpack('<II',source[:8])
    q=np.frombuffer(source,dtype='<f',count=n*3,offset=8).reshape(-1,3)
    at=8+n*48
    offsets=np.frombuffer(source,dtype='<f2',count=n*12,offset=at).reshape(3,n,4)
    tri=np.frombuffer(source,dtype='<i',count=index_count,offset=at+n*32).reshape(-1,3)
    return [q,*(q+d[:,:3].astype('f') for d in offsets)],tri


def chart():
    result=np.zeros((KINDS,SIZE,YAW,SIZE,4),dtype='u1')
    # UV comes from local xz of the horizontal plane. Bake with the same
    # light direction and ground origin used in shadow_study.gd.
    t=(np.arange(SIZE*2)+.5)/(SIZE*2)-.5
    x,z=np.meshgrid(.395+2.44*t,-.619+2.70*t)
    feet=np.stack([x,x*.0+.008,z],-1).reshape(-1,3).astype('f')
    direction=np.array([-.364,.743,.561],dtype='f')
    for kind in range(KINDS):
        poses,tri=read(kind)
        for slot,pose in enumerate(poses):
            rays=Tracer(pose[tri])
            for ix,angle in enumerate(np.arange(YAW)*np.pi*2/YAW):
                c,s=np.cos(angle),np.sin(angle)
                turn=np.array([[c,0,-s],[0,1,0],[s,0,c]],dtype='f')
                base=feet@turn.T
                key=np.broadcast_to(turn@direction,base.shape)
                d=rays.first(base,key,3.4)
                contact=(d.reshape(len(t),len(t))<3.38)
                mask=contact.reshape(SIZE,2,SIZE,2).mean((1,3))
                soft=gaussian_filter(mask,1.11)
                crisper=gaussian_filter(mask,.53)
                alpha=np.clip(.81*soft+.19*crisper,.0,1.)
                result[kind,:,ix,:,slot]=np.rint(alpha*255.).astype('u1')
        print(kind,int(result[kind].mean()))
    return result


if __name__=='__main__':
    image=chart()
    (CACHE/'guest-shadows.bin').write_bytes(struct.pack('<II',SIZE*YAW,SIZE*KINDS)+image.tobytes())
