"""Angular paths of a moving arm or leg through a timed gesture."""
from argparse import ArgumentParser
from scan import Motion, np

def assess(m,limbs,clips):
    for clip in clips:
        ix=np.array([i for i,r in enumerate(m.samples) if r[1].endswith(clip)])
        if not len(ix):
            continue
        times=m.times[ix]
        mask=(np.diff(times)>0)&(np.diff(times)<.055)
        rot=m.matrices(ix,limbs)[:,:,:,:3]
        cos=.5*(np.sum(rot[1:]*rot[:-1],axis=(2,3))-1.)
        angle=np.arccos(np.clip(cos,-1.,1.))*180/np.pi
        rate=angle/np.where(mask,np.diff(times),1.e8)[:,None]
        i=rate.argmax(axis=0)
        k=np.arange(len(limbs))
        print(clip, 'maximum degrees per second', rate[i,k].round().astype(int),
              'at second', (times[i]-times[0]).round(2))

if __name__=='__main__':
    p=ArgumentParser()
    p.add_argument('name')
    p.add_argument('--bones',default='upperarm_r,lowerarm_r,hand_r,upperarm_l,lowerarm_l,hand_l,thigh_l')
    p.add_argument('--clips',default='CeremonialLift,ReturnTheBow,TakeHand,Word,promisethreshold-1')
    args=p.parse_args()
    assess(Motion(args.name),args.bones.split(','),args.clips.split(','))
