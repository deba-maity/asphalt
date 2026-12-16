"""Author a neutral elbow and a loose, articulated hand for long listening beats.

Aim curves in the actor frame, preserving the two shoulder rhythms and
original segment lengths. Bake local tracks to minimise skeleton work
during dialogue and use the normal run/turn blending in the player.
"""
from trajectory import *
from surface import smooth
from math import tau


def turn(a,b):
    a=unit(a)
    b=unit(b)
    axis=np.cross(a,b)
    theta=np.arctan2(np.linalg.norm(axis,axis=1),dot(a,b))
    return exp(unit(axis)*theta[:,None])


def unit_y(x,z,length):
    return np.stack([x,-np.sqrt(np.maximum(.000001,length*length-x*x-z*z)),z],axis=1)


def periodic(v,sigma):
    samples=v[:-1]
    return gaussian_filter1d(samples,sigma,axis=0,mode='wrap')[np.arange(len(v))%len(samples)]


def projected(v):
    return unit(v)*np.linalg.norm(v,axis=-1,keepdims=True)


class Beat:
    def __init__(self,source,clip,role):
        self.role=role
        self.names=source['names']
        self.rest=matrices(np.asarray(source['rest'])[:,3:])
        self.time=np.array([row[0] for row in source['clips'][clip]])
        self.phase=self.time*tau/self.time[-1]
        rows=np.asarray([row[1:] for row in source['clips'][clip]])
        self.p=rows[:,:,:3]
        self.basis=matrices(rows[:,:,3:])@transpose(self.rest)
        self.sequences={}
        self.walk=clip.startswith('Pace')
        self.clip=clip

    def channel(self,key,parent,child,rotation):
        full=transpose(parent@self.rest[self.names.index(child)])@rotation@self.rest[self.names.index(key)]
        self.write(key,full)

    def write(self,key,m):
        q=Rotation.from_matrix(m).as_quat()
        for i in range(1,len(q)):
            if q[i]@q[i-1]<0:q[i]*=-1
        # Preserve the exact length and phase of the original looping take.
        self.sequences[key]=np.column_stack([self.time,q]).tolist()

    def arm(self,side,spread=0.):
        sign=-1. if side=='r' else 1.
        labels=[part+'_'+side for part in ['clavicle','upperarm','lowerarm','hand']]
        p0,e0,w0=[self.p[:,self.names.index(n)] for n in labels[1:]]
        clav,upper,lower,hand=[self.basis[:,self.names.index(n)] for n in labels]
        hip=self.p[:,self.names.index('pelvis')]
        a,b=e0-p0,w0-e0
        l1,l2=np.linalg.norm(a,axis=1),np.linalg.norm(b,axis=1)
        wave=self.phase+(.67 if sign<0 else 2.11)
        # The right hand has a slightly higher carriage. The left drapes into
        # stillness under the wrap. Small offsets follow the held breath.
        adjust=.006 if self.role=='lakshmana' else 0.
        ex=sign*((.249 if sign<0 else .238)+.0037*np.sin(wave)+.0017*np.sin(wave*2.)+adjust)
        wx=sign*((.258 if sign<0 else .252)+.0046*np.sin(wave-.44)+.0026*np.sin(wave*2.-.63)+adjust+spread)
        ez=.55*a[:,2]-.018+.015*sign+.0041*np.sin(wave)
        wz=(.089 if sign<0 else .071)+.0065*np.sin(wave-.4)+.005*np.sin(2.*wave)
        if self.walk:
            # Carry through the original contralateral swing and ease the
            # elbows in on the forward stroke instead of locking the arms.
            ex=ex*.60+.40*(e0[:,0]-hip[:,0])-.003*sign
            wx=wx*.49+.51*(w0[:,0]-hip[:,0])
            ez=.88*a[:,2]+.12*ez+.008
            wz=.62*b[:,2]+.38*wz
        ex=periodic(ex,2.)
        ez=periodic(ez,1.78)
        wx=periodic(wx,2.7)
        wz=periodic(wz,2.7)
        up=unit_y(ex+hip[:,0]-p0[:,0],ez,l1)
        elbow=p0+up
        low=unit_y(wx+hip[:,0]-elbow[:,0],wz,l2)
        wrist=elbow+low
        u=turn(a,up)@upper
        d=turn(b,low)@lower
        # Follow the forearm past the reversal and allow a measured outward
        # turn. The index stays softer than the little finger.
        direction=hand[:,:,0]*sign
        target=unit(.28*unit(direction)+.57*unit(low)+.15*np.array([sign*.18,-1.,.04]))
        if self.walk:
            target=unit(.55*target+.45*unit(direction))
        hand_rot=turn(direction,target)@hand
        parent=clav
        for j,m in enumerate([u,d,hand_rot]):
            self.channel(labels[j+1],parent,labels[j],m)
            parent=m
        def angle(u,v):
            return np.rad2deg(np.arccos(np.clip(dot(unit(u),unit(v)),-1.,1.)))
        print(self.clip,side,'elbow degrees',np.round([np.mean(angle(a,b)),np.mean(angle(up,low))],1),
              'bend at wrist',np.round([np.mean(angle(b,direction)),np.mean(angle(low,target))],1),
              'palm x',np.round([np.mean(abs(w0[:,0]-hip[:,0])),np.mean(abs(wx))],3))
        self.fingers(side,sign)

    def fingers(self,side,sign):
        phase=self.phase+(1.04 if sign<0 else .19)
        keys=['index','middle','ring','pinky']
        relaxed=[[10.,18.,8.],[13.,23.,11.],[17.,27.,13.],[20.,31.,14.]]
        for k,finger in enumerate(keys):
            parent='hand_'+side
            curl=1.+(.087 if sign<0 else -.14)+(.027 if self.walk else 0.)
            curl+=.085*np.sin(phase-.155*k)+.044*np.sin(phase*2.-.25*k)
            for j in range(3):
                key=finger+'_%02d_'%(j+1)+side
                i=self.names.index(key)
                prev=self.names.index(parent)
                old=transpose(self.basis[:,prev])@self.basis[:,i]
                old_vec=Rotation.from_matrix(old).as_rotvec()
                offset=old_vec.copy()
                offset[:,2]=.081*old_vec[:,2]-.919*sign*np.radians(relaxed[k][j])*curl
                # Splay from the metacarpal knuckle, converging as he curls.
                if j==0:
                    offset[:,1]+=sign*np.radians([-2.3,-.53,.51,2.5][k])*(1.08-.43*curl)
                local=self.rest[prev].T@exp(offset)@self.rest[i]
                self.write(key,local)
                parent=key


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('role')
    cli.add_argument('out')
    cli.add_argument('--spread',type=float,default=.0)
    options=cli.parse_args()
    data=json.loads((CACHE/(options.role+'-armsrc.json')).read_text())
    takes={}
    for action in ['Rest','Pace']:
        name=action+options.role.capitalize()
        t=Beat(data,name,options.role)
        for side in ['r','l']:t.arm(side,options.spread)
        takes[name]=t.sequences
    (CACHE/(options.out+'.json')).write_text(json.dumps(takes,separators=(',',':')))
