"""Fold the deep red outer stole over Janaka's right shoulder and tuck the
front through the waist. The unbound end follows the four existing sash
joints at the king's back. Millimetres except at input/output.
"""
from surface import *
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter
from math import pi,tau

def royal(b,role):
    from household import new_surface
    guide=np.array([
        [ 134, 974, 114, 56],
        [ 123,1017, 134, 62],
        [ 104,1057, 165, 68],
        [  83,1095, 190, 75],
        [  43,1157, 203, 85],
        [   8,1212, 217, 83],
        [ -43,1285, 236, 84],
        [ -77,1348, 216, 78],
        [-104,1416, 198, 72],
        [-123,1461, 157, 67],
        [-137,1502,  99, 61],
        [-146,1536,  52, 57],
        [-153,1555,  -2, 62],
        [-157,1541, -62, 68],
        [-158,1491,-103, 69],
        [-161,1389,-120, 74],
        [-165,1278,-113, 82],
        [-162,1166,-112, 86],
        [-154,1071,-132, 88],
        [-144, 987,-176, 89],
        [-141, 884,-210, 93],
        [-145, 765,-228, 99],
        [-162, 652,-239,104],
        [-166, 579,-242,108]
    ],float)
    s=reader(b)
    names=[b.doc['nodes'][i]['name'] for i in b.doc['skins'][0]['joints']]
    sites=np.r_[.0,np.cumsum(np.linalg.norm(np.diff(guide[:,:3],axis=0),axis=1))]
    width=61
    height=134
    a=np.linspace(.0,1.,width)
    t=np.linspace(.0,sites[-1],height)
    axis=CubicSpline(sites,guide)
    knots=axis(t)
    forward=unit(axis(t,1)[:,:3])
    east=np.array([1.,0.,0.])
    right=unit(east-forward*forward[:,0,None])
    away=unit(np.cross(right,forward))
    centre=knots[:,None,:3]
    right=right[:,None]
    side=(2.*a-1.)[None,:]
    p=centre+right*side[:,:,None]*knots[:,None,3,None]
    u,v=np.meshgrid(a,t)
    back=smooth(v,sites[13],sites[15])
    release=smooth(v,sites[16],sites[-1])
    p[:,:,1]+=(19.*side+4.3*np.sin(17.*u))*release
    p[:,:,0]+=6.*np.sin(v*.013+u*2.8)*release
    normal=np.broadcast_to(away[:,None],p.shape).copy()
    # Seat the silk over the beads and inner wrap. Use the outer surface
    # envelope to avoid reproducing each bead as a bump in the folds.
    clouds=[]
    for name,pr in parts(s):
        if name in ('Diadem','BraidedBindings','MalaThread'):continue
        shape=Surface.read(s,pr)
        tris=shape.cloud()
        if name=='Skin':
            tris=tris[(tris[:,:,1].mean(1)>.901)&(np.abs(tris[:,:,0].mean(1))<.243)]
        clouds.append(tris)
    shell=Tracer(np.concatenate(clouds))
    for _ in range(2):
        rays=-normal.reshape(-1,3)
        origin=p.reshape(-1,3)*.001-rays*.116
        dist=shell.first(origin,rays,.226).reshape(u.shape)*1e3
        correction=np.clip(119.-dist,.0,67.)
        correction*=smooth(v,8.,79.)*(1.-smooth(v,sites[18],sites[20]))
        high=gaussian_filter(correction,(1.29,2.6))
        p+=normal*(.52*correction+.56*high)[:,:,None]
    # Three heavy folds, with fine creases splitting toward the rear hem.
    phase=u+.021*np.sin(v*.0092+u*3.1)+.0115*np.sin(v*.0181+u*5.1)
    wave=np.sin(phase*tau*3.21+v*.0013)+.32*np.sin(phase*tau*6.42-.68)
    crease=(.5+.5*np.cos(phase*tau*5.4+v*.0026))**3.3
    fold=(.82+wave*.49)*(10.+3.5*np.sin(v*.0077)+release*9.1)
    fold+=2.1*crease+2.65*np.sin(v*.037+11.*u)*smooth(v,sites[9],sites[13])
    selvage=np.minimum(u,1.-u)
    fold+=2.3*np.exp(-((selvage-.028)/.013)**2)
    fold*=smooth(v,24.,109.)
    p+=normal*fold[:,:,None]
    p[:,:,2]-=(1.-smooth(v,22.,91.))*16.
    # Weight map along the spine. Smooth transitions preserve the broad
    # diagonal pleats as they pass from one shoulder to the opposite hip.
    x,y,z=p.transpose(2,0,1)
    weights=np.zeros((height,width,len(names)))
    def take(name,amount):
        weights[:]*=1.-amount[:,:,None]
        weights[:,:,names.index(name)]+=amount
    take('pelvis',np.ones_like(u))
    take('spine_01',smooth(y,1004.,1164.))
    take('spine_02',smooth(y,1110.,1275.))
    take('spine_03',smooth(y,1249.,1418.))
    shoulder=smooth(v,sites[8],sites[11])*(1.-smooth(v,sites[13],sites[15]))
    take('clavicle_r',(.27+.51*smooth(-x,92.,210.))*shoulder)
    take('upperarm_r',.22*smooth(-x,156.,223.)*shoulder)
    take('SashRoot',back*(1.-smooth(y,1015.,1197.)))
    take('SashMiddle',back*(1.-smooth(y,867.,1068.)))
    take('SashFold',back*(1.-smooth(y,728.,921.)))
    take('SashHem',back*(1.-smooth(y,605.,789.)))
    w=weights.reshape(-1,len(names))
    j=np.argsort(-w,1)[:,:4]
    w=np.take_along_axis(w,j,axis=1)
    w/=w.sum(1,keepdims=True)
    n=unit(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))
    grid=np.arange(width*height).reshape(height,width)
    k=grid[:-1,:-1].ravel()
    tri=np.vstack([np.stack([k,k+1,k+width],1),np.stack([k+1,k+width+1,k+width],1)])
    # Filtered ridge occlusion keeps the weave readable in the shaded court.
    shade=np.clip(.84+.125*wave+.026*crease,.5,1.)
    shade*=.73+.27*smooth(v,19.,119.)
    shade*=1.-.077*shoulder
    shade*=.87+.13*smooth(selvage,.0,.016)
    rgba=np.stack([shade,release,back,1.+.0*back],2)
    fields={'POSITION':p.reshape(-1,3)*.001,'NORMAL':n.reshape(-1,3),
            'TEXCOORD_0':np.stack([u,v/sites[-1]],2).reshape(-1,2),
            'JOINTS_0':j,'WEIGHTS_0':w,'COLOR_0':rgba.reshape(-1,4)}
    new_surface(b,'CourtSilk',(fields,tri),both=True)
