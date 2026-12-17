"""Fit Sita's four right fingers to Rama's cupped palm at the vows.

Sample the actual two-actor performance. The curve for each digit turns the
three joints in a natural sequence, then backs off slightly at contact.
Write bone angles for the offline animation bake. No live collision solver.
"""
import json
from argparse import ArgumentParser

from scipy.spatial.transform import Rotation
from scipy.ndimage import gaussian_filter1d
from study import WORK, ART, Source, np, smooth, unit, body_name
from scan import Motion
from vows_fit import Arm,witness


DIGITS=['index','middle','ring','pinky']
FOLD=np.array([.47,.64,.239])


class Gesture:
    def __init__(self,motion,seq):
        groom,bride=Arm('rama'),Arm('bride')
        self.tri=groom.tri
        self.q,self.n=groom.pose(motion,seq)
        self.times=motion.times[seq]
        model=Source(ART/body_name('bride'))
        bind=model.doc['skins'][0]['inverseBindMatrices']
        rest=np.linalg.inv(model.array(bind).reshape(-1,4,4).transpose(0,2,1))
        arm=bride.arm
        self.names=[f'{digit}_0{i}_r' for digit in DIGITS for i in [1,2,3]]
        index=[arm.names.index(tag) for tag in self.names]
        groups=arm.joints[bride.rows[bride.sample],0]
        self.rows=rows=bride.rows[bride.sample][np.isin(groups,index)]
        self.digit=np.array([DIGITS.index(arm.names[k].split('_')[0]) for k in arm.joints[rows,0]])
        self.segment=np.array([int(arm.names[k].split('_')[1]) for k in arm.joints[rows,0]])
        m=motion.matrices(seq+1,arm.names)
        self.axis=unit(m[:,arm.names.index('hand_r'),:3,2])
        self.pivot=(m[:,index]@rest[None,index])[:,:,:,3].reshape(len(seq),4,3,3)*1.e3
        self.p=np.concatenate([arm.mesh.p[rows],np.ones((len(rows),1))],axis=1)
        self.weights=arm.weights[rows]
        keys=np.zeros(len(arm.names),int)
        keys[index]=np.arange(1,13)
        self.group=keys[arm.joints[rows]]
        self.chart=(m[:,arm.joints[rows]]@self.p[None,:,None,:,None])[...,0]*1000.

    def pose(self,j,amount):
        theta=np.asarray(amount)[:,None]*np.cumsum(FOLD)[None]
        spin=Rotation.from_rotvec(theta.ravel()[:,None]*self.axis[j][None]).as_matrix().reshape(4,3,3,3)
        delta=np.concatenate((np.tile(np.eye(3),(4,1,1,1)),spin[:,:2]),axis=1)-spin
        offset=np.cumsum((delta@self.pivot[j,...,None])[...,0],axis=1)
        mats=np.concatenate([np.eye(3)[None],spin.reshape(-1,3,3)])
        shift=np.concatenate([np.zeros((1,3)),offset.reshape(-1,3)])
        positions=(mats[self.group]@self.chart[j,...,None])[...,0]+shift[self.group]
        return np.sum(self.weights[...,None]*positions,axis=1)

    def gap(self,j,amount):
        p=self.pose(j,amount)
        near=witness(p,self.q[j,self.tri],unit(self.n[j,self.tri].mean(1)))
        return np.array([[near[(self.digit==i)&(self.segment==k)].min() for k in [1,2,3]] for i in range(4)])

    def fit(self,j):
        t=self.times[j]
        lo=np.array([-.068,-.046,-.026,-.027])
        hi=np.full(4,.465)
        settle=smooth(t,1.28,1.74)
        target=np.array([.37,1.01,1.38,2.33])-settle*np.array([.12,.33,.45,.65])
        # The index meets first. While the palms rotate the proximal
        # phalanges take some of the weight. Let the tips relax in turn.
        initial=self.gap(j,np.zeros(4))
        limit=np.clip(initial[:,:2]-.176,-.19,.51)
        for _ in range(7):
            k=(lo+hi)*.5
            gap=self.gap(j,k)
            valid=(gap[:,2]>target)&(gap[:,:2]>=limit).all(1)
            lo=np.where(valid,k,lo)
            hi=np.where(valid,hi,k)
        return lo


def fit(motion,label):
    frames=np.flatnonzero((motion.areas=='rama')&(motion.rates==30)&
                          (motion.times>=1.167)&(motion.times<=5.65))
    clips=Gesture(motion,frames)
    raw=np.stack([clips.fit(i) for i in range(len(frames))])
    t=clips.times
    curves=gaussian_filter1d(raw,1.63,axis=0,mode='nearest')
    curves=np.minimum(curves,raw+.008)
    curves=gaussian_filter1d(curves,.83,axis=0)
    begin=np.array([1.12,1.26,1.32,1.40])
    duration=np.array([.214,.352,.36,.34])
    curves*=smooth(t[:,None],begin,begin+duration)
    # Ease off as the weight passes between fingers. At the base of
    # the ring finger a crease passes under Rama's thumb, where a
    # sharper response would look like an unintended twitch.
    curves[:,0]-=.013*np.exp(-((t-1.32)/.102)**2)
    curves[:,0]-=.009*np.exp(-((t-2.28)/.366)**2)
    curves[:,2]=gaussian_filter1d(curves[:,2],1.18)
    curves[:,2]-=.031*np.exp(-((t-2.354)/.15)**2)
    curves[:,2]-=.031*np.exp(-((t-2.524)/.117)**2)
    result=dict(weights=FOLD.tolist(),tracks=DIGITS,frames=np.column_stack((t,curves)).round(7).tolist())
    (WORK/(label+'.json')).write_text(json.dumps(result))
    for j in range(0,len(t),8):
        print(round(t[j],2),curves[j].round(3),clips.gap(j,curves[j]).min(1).round(2))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('motion')
    cli.add_argument('label')
    args=cli.parse_args()
    fit(Motion(args.motion),args.label)
