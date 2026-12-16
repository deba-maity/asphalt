"""The reed call. One grip on the lower joint during travel and conversation,
two hands at the lips for the three-note rising and falling answer.
"""
from piper_grip import *
import sys

LIP=np.array([.0,.01855,.12012])
AXIS=unit(np.array([-.974,-.174,.135]))
LOW=.268
HIGH=.135


def applied(r,v):
    return np.einsum('bij,j->bi',r,v)


def facing(x,y,z):
    return Rotation.from_euler('YXZ',np.stack(np.broadcast_arrays(y,x,z),1)).as_matrix()


def course(head,rotation,side):
    sign=1. if side=='l' else -1.
    mouth=head+applied(rotation,LIP)
    axis=applied(rotation,AXIS)
    back=-axis
    front=unit(np.cross(back,np.array([.0,1.,.0])))
    up=unit(np.cross(front,back))
    lean=.275 if sign>0 else .297
    x=sign*np.cos(lean)*up-np.sin(lean)*front
    y=unit(np.cross(back,x))
    contact=mouth+axis*(HIGH if sign>0 else LOW)
    wrist=contact-(x*(sign*OFFSET[0])+y*OFFSET[1])*.001
    hand=np.stack([x,y,back],2)
    return wrist,hand


class Musician(Sovereign):
    def prepare(self):
        phase=self.phase
        head=self.names.index('Head')
        parent=self.names.index('neck_01')
        # Let her look down the pipe with a small answering nod at
        # each note. The breath moves the tube with her, as one piece.
        pitch=.174+.027*np.sin(phase*3.-.31)+.014*np.cos(phase)
        yaw=.269+.064*np.sin(phase+.153)
        roll=.037+.035*np.cos(phase)
        rotation=facing(pitch,yaw,roll)
        chest=self.names.index('spine_03')
        # Spread the turn across both joints. Recompute the head centre
        # after moving the base of the neck, before solving the hands.
        neck=blend(self.basis[:,chest],rotation,.53)
        self.channel('neck_01',self.basis[:,chest],'spine_03',neck)
        self.channel('Head',neck,'neck_01',rotation)
        offset=self.p[:,head]-self.p[:,parent]
        self.head=self.p[:,parent]+np.einsum('bij,bj->bi',neck@transpose(self.basis[:,parent]),offset)
        self.rotate=rotation

    def fingering(self,side,top):
        sign=1. if side=='l' else -1.
        left=side=='l'
        self.wrist_frame=None
        t=self.time
        ph=self.phase
        step=self.clip=='promise/PacePiper'
        pivot=self.clip.startswith('Pivot')
        def V(x,y,z):return np.stack(np.broadcast_arrays(x+t*.0,y,z),1)
        spine=self.p[:,self.names.index('spine_03')]
        drift=spine-np.array([.0,1.351,.0])
        if self.clip=='promise/Reed':
            wrist,self.wrist_frame=course(self.head,self.rotate,side)
            pole=V(.44,-.806,.438) if left else V(-.75,-.93,.051)
            grip=self.wrist_frame
            return wrist,grip[:,:,0]*sign,-grip[:,:,1],t*.0,pole
        if not left:
            # The mouthpiece points up at rest. Its foot follows her
            # forearm around the outside of the hip on the long walk.
            angle=.106+.028*np.cos(ph+.31)
            tilt=.145+.036*np.sin(ph)
            stride=.0*t
            if step:
                stride=.033*np.sin(ph+.74)
                angle+=.086*np.sin(ph+.67)
                tilt+=.056*np.cos(ph)
            if pivot:
                tilt+=.131*np.sin(ph*.5)**2
            up=unit(V(-angle,1.,tilt))
            back=unit(np.cross(up,V(-1.,.0,.31)))
            outside=unit(np.cross(back,up))
            roll=.187+.064*np.sin(ph+.28)
            x=-np.cos(roll)[:,None]*back+np.sin(roll)[:,None]*outside
            y=unit(np.cross(up,x))
            self.wrist_frame=np.stack([x,y,up],2)
            wrist=V(-.274-.008*np.sin(ph),1.118+.006*np.cos(ph+.26),.209+.007*np.sin(ph-.2)+stride)+.71*drift
            pole=V(-.517,-.52,-.918)
            return wrist,-x,-y,t*.0,pole
        # Her free arm has a lower and softer arc in motion than the
        # one carrying the instrument. Keep space beside the silk.
        swing=.0*t
        if step:
            gait=(self.p[:,self.names.index('hand_l')]-self.p[:,self.names.index('pelvis')])[:,2]
            swing=periodic(gait-np.mean(gait),2.)*.83
        if step or pivot:
            wrist=V(.323+.012*np.cos(ph),.923+.29*abs(swing),.072+swing)+.63*drift
            pole=V(.33,-.54,-.871)
            return wrist,V(.0,-.99,.28+swing),V(-.918,.034,-.28),t*.0+.09,pole
        wrist=V(.179+.004*np.sin(ph),1.047+.005*np.cos(ph-.13),.198+.004*np.sin(ph-.37))+.657*drift
        return wrist,V(-.82,-.42,.21),V(-.331,.234,-.936),t*.0+.08,V(.697,-.651,-.521)

    def pressed(self,f,a):
        # Opening the last three holes raises the call a fifth. Close
        # the first of those holes for the third attack in each phrase.
        t=self.time
        s=f.sign
        v=np.zeros((len(t),3,3,3))
        p=np.tile(a,(len(t),1))
        if self.clip=='promise/Reed' and f.digit!='thumb':
            u=t%1.22
            k=FINGERS.index(f.digit)
            reach=.0*t
            if f.side=='r':
                lead=[.006,.019,.031,.029][k]
                reach=smooth(u,.221-lead,.327-lead)
                reach*=1.-smooth(u,.678 if k==0 else 1.072-lead,.783 if k==0 else 1.209-lead)
                if k==3:reach=.32+.2*reach
            elif k==3:reach=.17+.1*np.sin(self.phase*3.)
            elif k==2:reach=.178*smooth(u,.274,.336)*(1.-smooth(u,.669,.769))
            p[:,:3]-=reach[:,None]*np.array([.195,.192,.11])
        mirror=np.diag(f.mirror)
        for i in range(len(t)):
            v[i]=mirror@f.rotations(p[i])@mirror
        parent='hand_'+f.side
        for j,key in enumerate(f.keys):
            self.write(key,self.rest[self.names.index(parent)].T@v[:,j]@self.rest[self.names.index(key)])
            parent=key


def record(label):
    sheet=json.loads((CACHE/'piper-seam.json').read_text())
    turns=json.loads((CACHE/'piper-pivot.json').read_text())
    sheet['clips'].update(turns['clips'])
    tracks={}
    grip=fit(False)
    for key in ['promise/RestPiper','promise/PacePiper','promise/Reed',*turns['clips']]:
        beat=Musician(sheet,key,'malini')
        if key=='promise/Reed':beat.prepare()
        for side in 'lr':
            beat.arms(side)
            if side=='r' or key=='promise/Reed':
                for digit in FINGERS:
                    beat.pressed(*grip[side,digit])
        tracks[key]=beat.sequences
    (CACHE/(label+'.json')).write_text(json.dumps(tracks,separators=(',',':')))
    print(label,len(tracks),'instrument takes')


if __name__=='__main__':record(sys.argv[1])
