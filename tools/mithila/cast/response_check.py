"""Measure real joint movement at multiple display rates and under skips."""
from scan import *
from argparse import ArgumentParser


def trace(motion):
    rest=Source(ART/('promise-'+motion.name+'.glb'))
    skin=rest.doc['skins'][0]
    names=[rest.doc['nodes'][i]['name'] for i in skin['joints']]
    transforms=np.linalg.inv(rest.array(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1))
    joints=['hand_r','hand_l','upperarm_r','upperarm_l','lowerarm_r','lowerarm_l','Head']
    pos=np.stack([transforms[names.index(k),:,3] for k in joints])
    mats=motion.matrices(np.arange(len(motion.samples)),joints)
    xyz=np.einsum('bnij,nj->bni',mats,pos)
    dist=np.linalg.norm(np.diff(xyz,axis=0),axis=2)
    angles=np.sum(mats[:-1,:,:,:3]*mats[1:,:,:,:3],axis=(2,3))
    spins=np.degrees(np.arccos(np.clip(.5*(angles-1.),-1.,1.)))
    t=motion.times
    cuts=np.diff(t)<.0
    for hz in sorted(set(motion.rates)):
        mask=(motion.rates[1:]==hz)&(~cuts)
        if not np.any(mask):continue
        print(hz,'Hz peak wrist speed m/s, hand,upper,lower,head deg/s',
              np.round(np.max(dist[mask,:2])*hz,2),
              np.rint(spins[mask].max(axis=0)*hz).astype(int))
        for values in [dist[:,:2],spins[:,2:4]]:
            peak=np.argmax(np.where(mask,values.max(axis=1),-1.))
            print(' ',motion.samples[peak][:2],round(t[peak],3),round(values[peak].max()*hz,2))
    return dist,spins,cuts


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('take',nargs='+')
    for label in cli.parse_args().take:
        print(label)
        trace(Motion(label))