"""Timed upper-body acting for the conversations on the way to Mithila.

The hands start and end at the performer's own rest pose. The performance
runs on the audio clock whether the speaker is walking to his mark or has
already arrived. Blocking and foot contacts remain live in the player.
"""
from carriage import *
from surface import ROOT,mix
from scipy.interpolate import CubicSpline,PchipInterpolator


class Acting:
    def __init__(self,source,role,sound):
        self.role=role
        self.sound=sound
        self.length=sound['seconds']+.32
        self.t=np.linspace(0.,self.length,round(32.*self.length)+1)
        self.idle=Beat(source,'Rest'+role.capitalize(),role)
        self.n=len(self.t)
        self.arms={}
        self.eyes=np.zeros((self.n,2))
        self.spine=np.zeros((self.n,3))
        self.face=np.zeros((self.n,3))

    def pulse(self,on,mid,wait,off):
        return smooth(self.t,on,mid)*(1.-smooth(self.t,wait,off))

    def look(self,in_time,return_time,degrees_x,degrees_y):
        # Aim the glance within the actor's own cone of vision. The existing
        # head motor follows the eyes and the shoulders lag the head.
        a=self.pulse(in_time,in_time+.129,return_time,return_time+.173)
        self.eyes+=a[:,None]*np.radians([degrees_x,degrees_y])

    def bend(self,in_time,peak,end,turn,lean,roll,hold=.0):
        a=self.pulse(in_time,peak,peak+hold,end)
        self.spine+=a[:,None]*np.radians([turn,lean,roll])

    def expression(self,in_time,peak,end,notice,concern,smile,hold=.0):
        a=self.pulse(in_time,peak,peak+hold,end)
        self.face+=a[:,None]*np.array([notice,concern,smile])

    def arm(self,side,*keys):
        # Each authored pose gives time, abduction and forward reach of
        # the upper arm, lateral aim and elevation of the forearm, axial
        # turn of the palm, finger extension and index isolation.
        sign=-1 if side=='r' else 1
        t=self.t
        assert keys[-1][0]<self.length
        rest=getattr(self,'arm_rest',[.257,-.102,7.,-67.,-7.,.0,.0])
        tracks=np.array([[.0,*rest],*keys,[self.length,*rest]])
        knots=tracks[:,0]
        def control(k,delay=.0):
            x=np.clip(t-delay,.0,self.length)
            v=tracks[:,k]
            return .69*PchipInterpolator(knots,v)(x)+.31*CubicSpline(knots,v,bc_type='clamped')(x)
        def learn(part):
            index=self.idle.names.index(part+'_'+side)
            return np.broadcast_to(self.idle.basis[61,index],(self.n,3,3))
        def write(label,m):
            q=Rotation.from_matrix(m).as_quat()
            for i in range(1,len(q)):
                if q[i]@q[i-1]<0.:q[i]*=-1.
            self.arms[label+'_'+side]=np.column_stack((t,q)).round(7).tolist()
        def rest_of(label):
            return self.idle.rest[self.idle.names.index(label+'_'+side)]
        def bone(label,parent,m,n):
            write(label,rest_of(parent).T@transpose(m)@n@rest_of(label))
        # Rotate about the elbow's moving support axis. Preserve limb
        # lengths rather than interpolating the hand in Cartesian space.
        abduction=control(1)
        forward=control(2)
        upper=unit(np.column_stack([sign*abduction,-np.ones(self.n),forward]))
        tilt=np.radians(control(4,.046))
        yaw=np.radians(control(3,.07))
        lower=unit(np.stack([sign*np.cos(tilt)*np.sin(yaw),np.sin(tilt),np.cos(tilt)*np.cos(yaw)],1))
        basis=learn('upperarm')
        u=turn(sign*basis[:,:,0],upper)@basis
        fore=turn(upper,lower)@u
        supine=np.radians(control(5,.083))
        target=unit(np.column_stack([-sign*np.ones(self.n),np.ones(self.n)*.206,np.zeros(self.n)]))
        folded=unit(target-dot(target,lower)[:,None]*lower)
        fore=turn(-fore[:,:,1],folded)@fore
        fore=exp(lower*(-sign*supine[:,None]))@fore
        effort=control(6,.079)
        use_index=control(7,.072)
        twist=-sign*(.026+.063*effort+.033*use_index)
        # The tips trail the acceleration of the forearm. Wrist and
        # fingers settle at successively later times.
        lag=np.clip(gaussian_filter1d(np.gradient(tilt,t),2.0)*.039,-.14,.128)
        wrist=exp(lower*twist[:,None])@fore
        amount=-sign*(-.064+.068*effort+.037*use_index-lag)
        wrist=exp(wrist[:,:,2]*amount[:,None])@wrist
        bone('upperarm','clavicle',learn('clavicle'),u)
        bone('lowerarm','upperarm',u,fore)
        bone('hand','lowerarm',fore,wrist)
        for i,digit in enumerate(['index','middle','ring','pinky']):
            hold=control(6,.08+i*.032)
            point=control(7,.051+i*.017)
            relax=np.array([[12.,22.,11.],[14.,25.,13.],[19.,32.,15.],[23.,39.,17.]])[i]
            open_hand=np.array([[4.,6.,3.],[5.,9.,5.],[6.,12.,5.],[7.,13.,7.]])[i]
            indicate=np.array([[2.7,3.1,3.0],[22.,36.,18.],[31.,48.,26.],[37.,46.,21.]])[i]
            angle=np.radians(mix(mix(relax,open_hand,hold),indicate,point))
            parent='hand'
            for j in range(3):
                name=digit+'_%02d'%(j+1)
                bend=-sign*angle[:,j]
                spread=-sign*np.radians([3.7,1.0,-2.1,-4.1][i])*(.63+hold-.21*point) if j==0 else t*.0
                offset=np.column_stack([t*.0,spread,bend])
                write(name,rest_of(parent).T@exp(offset)@rest_of(name))
                parent=name
        parent='hand'
        for j in range(1,4):
            label='thumb_%02d'%j
            base=transpose(learn(parent))@learn(label)
            v=effort+.69*use_index
            thumb=np.column_stack([-.032*v,-sign*v*.098,sign*v*.078])/j
            write(label,rest_of(parent).T@exp(thumb)@base@rest_of(label))
            parent=label

    def packed(self):
        return dict(key=self.sound['key'],length=self.length,arms=self.arms,
                    cues=np.column_stack([self.eyes,self.spine,self.face]).round(6).ravel().tolist())


def render(role,source,cues,dest,performer=Acting):
    library=json.loads((ROOT/'ramayana/voices/performances.json').read_text('utf8'))
    out={}
    for clip,fn in cues.items():
        tag='promise'+clip if 'promise'+clip in library else clip
        voice=library[tag]
        assert voice['speaker'].lower()==role
        actor=performer(source,role,voice)
        fn(actor)
        out[tag]=actor.packed()
    (CACHE/(dest+'.json')).write_text(json.dumps(out,separators=(',',':')))
    print(role,len(out),'scenes',round(sum(x['length'] for x in out.values()),1),'s')
