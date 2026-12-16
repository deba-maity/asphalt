"""Verify where the reed sits against the performed hands and lower lip.
Also scan the full length of the flute through starts, pivots and releases.
"""
from reed import *
from scan import Motion, Skinned
from surface import PIVOT

class Pipe:
    def __init__(self,take):
        self.take=take
        self.seq=np.arange(len(take.samples))
        data=json.loads((CACHE/'piper-base.json').read_text())
        table=dict(zip(data['names'],np.asarray(data['rest'])[:,:3]))
        self.r,self.l,self.h=take.matrices(self.seq,['hand_r','hand_l','Head']).transpose(1,0,2,3)
        self.start=applied(self.r[:,:,:3],table['hand_r']+[-.083,-.0651,LOW])+self.r[:,:,3]
        self.left=applied(self.l[:,:,:3],table['hand_l']+[.083,-.0651,HIGH])+self.l[:,:,3]
        self.mouth=applied(self.h[:,:,:3],PIVOT+LIP)+self.h[:,:,3]
        self.axis=-self.r[:,:,2]
        self.flute=np.array([s[1]=='promise/Reed' for s in take.samples])
        self.playing=self.flute&np.array([s[-1]>.52 if isinstance(s[-1],(float,int)) else False for s in take.samples])
        self.q=take
    def clear(self,seq,pt):
        rel=(pt-self.start[seq,None,:])*1000.
        along=np.einsum('bni,bi->bn',rel,self.axis[seq])
        side=np.sqrt(np.maximum(.0,np.einsum('bni,bni->bn',rel,rel)-along**2))-RADIUS
        outside=np.maximum(-74.-along,along-400.)
        return np.maximum(side,outside)
    def samples(self,body,select,seq):
        idx=np.flatnonzero(select)
        gap=np.zeros(len(seq))
        for a in range(0,len(seq),32):
            k=seq[a:a+32]
            pts=body.pose(self.q,k,idx,False)
            gap[a:a+len(k)]=np.min(self.clear(k,pts),1)
        return gap
    def check(self,src,step=1):
        def info(label,arr,seq):
            if len(arr):
                worst=int(seq[np.argmin(arr)])
                print(label,len(arr),np.percentile(arr,[0,10,50,90,100]).round(2),
                      'worst',worst,self.q.samples[worst][1],round(self.q.samples[worst][2],3),'in',np.sum(arr<-.75))
        if self.playing.any():
            for test,lbl in [(self.left,'upper grip'),(self.mouth,'lip mark')]:
                miss=np.linalg.norm(self.start-test,axis=1)[self.playing]
                print(lbl,np.percentile(1000.*miss,[0,50,95,100]).round(3))
        seq=self.seq[::step]
        skin=Skinned(src,'Skin')
        names=np.array(skin.names)[skin.joints[np.arange(len(skin.joints)),skin.weights.argmax(1)]]
        for side in 'lr':
            use=seq if side=='r' else seq[self.playing[seq]]
            if len(use)==0:continue
            for k in FINGERS:
                mask=(names==k+'_03_'+side)
                info(side+k,self.samples(skin,mask,use),use)
        for part in ['Skin','Choli','WovenBorder','Drape']:
            obj=Skinned(src,part)
            x,y,z=obj.mesh.p.T
            mask=(y>.73)&(abs(x)<.786)
            info(part,self.samples(obj,mask,seq),seq)
        if self.playing.any():
            rest=seq[~self.playing[seq]]
            x=skin.mesh.p[:,0]
            info('left entry',self.samples(skin,x>.787,rest),rest)
        print('done')

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('clip')
    cli.add_argument('--source')
    cli.add_argument('--step',default=1,type=int)
    args=cli.parse_args()
    body=Source((CACHE/(args.source+'-promise-malini.glb')) if args.source else ART/'promise-malini.glb')
    Pipe(Motion(args.clip)).check(body,args.step)
