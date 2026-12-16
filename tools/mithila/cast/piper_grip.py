"""Fit the two hands around the same cylinder in the hand's rest frame.
Distance is measured at the posed vertices on the pads of each finger.
"""
from regents import *
from surface import ART, Source
from scan import Skinned
from scipy.optimize import least_squares
from scipy.special import softmax

RADIUS=12.26
OFFSET=np.array([83.,-65.1])
FINGERS=['index','middle','ring','pinky','thumb']
SPREAD=[23.,4.,-16.,-34.,24.]


class Finger:
    def __init__(self,body,table,side,digit):
        self.sign=s=1. if side=='l' else -1.
        self.digit=digit
        self.thumb=digit=='thumb'
        self.side=side
        self.target=SPREAD[FINGERS.index(digit)]
        self.mirror=np.array([s,1.,1.])
        self.origin=OFFSET.copy()
        self.keys=[digit+'_%02d_'%i+side for i in (1,2,3)]
        start=table['hand_'+side]
        lengths=np.array([(table[key]-start)*1000.*self.mirror for key in self.keys])
        self.bones=lengths
        ids=[body.names.index(key) for key in self.keys]
        field=body.weights[:,:,None]*(body.joints[:,:,None]==np.array(ids))
        weights=field.sum(1)
        used=weights.sum(1)>.4
        self.point=(body.mesh.p[used]-start)*1000.*self.mirror
        self.relative=self.point[:,None,:]-lengths
        self.weights=weights[used]
        self.other=self.point*(1.-self.weights.sum(1,keepdims=True))
        self.section=self.weights.argmax(1)

    def rotations(self,angles):
        if self.thumb:
            v=np.array([[angles[0],angles[1],angles[2]],[angles[3],angles[4],-angles[5]],[.0,angles[6],-angles[7]]])
        else:
            v=np.array([[0.,angles[3],-angles[0]],[0.,.0,-angles[1]],[.0,.0,-angles[2]]])
        return Rotation.from_rotvec(v).as_matrix()

    def pose(self,angles):
        R=self.rotations(angles)
        first=R[0]
        mid=first@R[1]
        last=mid@R[2]
        bases=np.array([self.bones[0],first@(self.bones[1]-self.bones[0]),mid@(self.bones[2]-self.bones[1])]).cumsum(0)
        pos=np.einsum('bij,nbj->nbi',[first,mid,last],self.relative)+bases
        return np.einsum('nbj,nb->nj',pos,self.weights)+self.other

    def metrics(self,a):
        q=self.pose(a)
        dis=np.linalg.norm(q[:,:2]-self.origin,axis=1)-RADIUS
        section=self.section==2
        weights=softmax(-dis[section]*3.43)
        near=weights@q[section]
        return dis,near,np.array([dis[self.section==k].min() for k in (0,1,2)])

    def fit(self,printout=False):
        start=np.array([.383,.04,-.066,-.026,.025,.304,.024,.13]) if self.thumb else np.array([.50,.69,.41,.0])
        if self.digit=='pinky':start=np.array([.72,.71,.32,-.031])
        def residual(a):
            gap,p,contact=self.metrics(a)
            desired=self.origin+([-RADIUS,-2.26] if self.thumb else [RADIUS,1.16 if self.digit!='pinky' else 9.16])
            target=np.r_[desired,self.target]
            error=(p-target)*[.386,.38,.279 if self.thumb else .515]
            regular=np.array([3.,3.,3.,4.,4.,4.,5.,5.]) if self.thumb else np.array([4.,2.8,5.,7.])
            return np.r_[error,contact[2]*9.,np.minimum(gap-.091,.0)*2.,(a-start)*regular]
        bounds=([-.17,-.55,-.55,-.4,-.32,-.17,-.28,-.1],[.76,.55,.32,.45,.44,.56,.44,.58]) if self.thumb else ([.03,.15,.03,-.21],[1.42,1.39,.93,.21])
        best=least_squares(residual,start,bounds=bounds,max_nfev=55,diff_step=1.e-4)
        a=best.x
        if printout:
            dis,p,c=self.metrics(a)
            print(self.side,self.digit,np.round(a,3),p.round(2),c.round(2))
        return a


def fit(show=True):
    data=json.loads((CACHE/'piper-old.json').read_text())
    table={k:np.array(v[:3]) for k,v in zip(data['names'],data['rest'])}
    skin=Skinned(Source(ART/'promise-malini.glb'),'Skin')
    result={}
    for side in 'lr':
        for k in FINGERS:
            f=Finger(skin,table,side,k)
            result[side,k]=(f,f.fit(show))
    return result

if __name__=='__main__':fit()
