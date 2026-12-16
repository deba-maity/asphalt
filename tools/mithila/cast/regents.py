"""Personal carriage for the two elders. The arm paths are solved in the
skeleton frame and packed once. Retain the exact foot, torso and head beats.
"""
from lines import *
from argparse import ArgumentParser

def dot3(a,b):return np.sum(a*b,axis=-1)
def angle(x,y):
    return np.arccos(np.clip(dot3(unit(x),unit(y)),-1.,1.))

def aim(x,y,limit):
    # Shortest arc, with an anatomical cap on flexion at the wrist.
    amount=np.minimum(angle(x,y),limit)
    return exp(unit(np.cross(x,y))*amount[:,None])

def blend(a,b,weight):
    return exp(Rotation.from_matrix(b@transpose(a)).as_rotvec()*weight)@a

class Sovereign(Beat):
    def arms(self,side):
        sign=1 if side=='l' else -1
        left=side=='l'
        t=self.time
        n=len(t)
        ph=self.phase+(.0 if left else 2.87)
        clip=self.clip
        def V(x,y,z):
            return np.stack(np.broadcast_arrays(x+0.*t,y,z),1)
        def bone(k):return self.names.index(k+'_'+side)
        def mat(k):return self.basis[:,bone(k)]
        def pos(k):return self.p[:,bone(k)]
        def pulse(begin,peak,hold,end):return smooth(t,begin,peak)*(1.-smooth(t,hold,end))
        rest=V(float(sign),.0,.0)
        inward=V(-float(sign),.0,.0)
        down=V(.0,-1.,.0)
        top=pos('upperarm')
        len1=np.linalg.norm(pos('lowerarm')-top,axis=1)
        len2=np.linalg.norm(pos('hand')-pos('lowerarm'),axis=1)
        later=self.p[:,self.names.index('pelvis')]
        shift=self.p[:,self.names.index('spine_03')]-np.array([.0,1.35,.0])
        lift=.0*t
        spread=.0*t
        if left:
            # Left hand beside the waist. Thumb rests above the upper braid.
            wrist=V(.224+.003*np.sin(ph),1.084+.004*np.sin(ph+.72),.178+.005*np.cos(ph))+.67*later*V(1.,.0,1.)+.19*shift
            pole=V(.69,-.64,-.577)
            pointer=V(-.519,-.719,.413)
            palm=V(-.821,.258,-.61)
        else:
            wrist=V(-.306+.006*np.sin(ph),.949+.006*np.cos(ph),.070+.006*np.cos(2.*ph))+.43*shift
            pole=V(-.43,-.29,-.851)
            pointer=V(-.012,-.91,.274)
            palm=V(.81,.037,-.297)
        if left and clip in ['promise/RestElder','RestJanaka']:
            wrist+=V(.007,.007,.015)
        if clip=='promise/PaceElder':
            # Follow the original shoulder roll but release the large outward
            # elbow lift between steps. Keep the fingertips outside the sash.
            gait=(pos('hand')-later)[:,2]
            gait=(gait-np.mean(gait))
            gait=periodic(gait,2.)
            amp=np.clip(gait*1.16,-.155,.156)
            wrist=V(sign*((.318 if left else .343)+.013*np.sin(ph+.37)),.951+.18*abs(amp),.067+amp)+.61*shift
            pole=V(sign*.32,-.29,-.922)
            pointer=V(sign*.065,-1.,.29+amp)
            palm=V(-sign,.061,-.24)
        if clip=='promise/WitnessElder':
            if left:
                wrist=V(.194+.002*np.sin(ph),1.157+.003*np.sin(ph-.7),.236+.002*np.sin(ph))+.45*shift
                pole=V(.68,-.68,-.53)
                pointer=V(-.74,-.33,.39)
                palm=V(-.41,.2,-.75)
            else:
                wrist=V(-.284+.003*np.sin(ph),1.014+.003*np.cos(ph),.153+.003*np.cos(ph-.61))+.49*shift
                pointer=V(.041,-.818,.57)
        if clip=='WitnessJanaka':
            # A sharp intake, then hold the hand in the air. On the cut
            # the hand is already up and the surprise is giving way to awe.
            lift=pulse(3.65,4.77,5.12,6.91)
            spare=pulse(4.53,4.92,4.99,5.42)
            if left:
                wrist+=V(.031*lift,.054*lift+.013*spare,.025*lift)
                pointer+=V(.083*lift,.23*lift,.21*lift)
            else:
                wrist=mix(wrist,V(-.301,1.366+.036*spare,.304)+.51*shift,lift)
                turn_angle=-1.22+2.32*lift
                pointer=V(-.078,np.sin(turn_angle),np.cos(turn_angle))
                palm=mix(palm,V(.175,-.286,1.),lift)
                pole=mix(pole,V(-.681,-.784,-.461),lift)
                spread=lift*.91
        if clip=='promise/Blessing':
            lift=pulse(.16,1.78,4.21,5.965)
            if not left:
                wrist=mix(wrist,V(-.226+.027*np.sin(t*1.17),1.514+.013*np.sin(t*2.29),.367)+.51*shift,lift)
                turn_angle=(-1.231+2.476*lift)
                pointer=V(.05,np.sin(turn_angle),np.cos(turn_angle))
                palm=unit(V(.87-.712*lift,.03-.30*lift,-.19+1.19*lift))
                pole=mix(pole,V(-.547,-.917,-.267),lift)
                spread=.968*lift
            else:
                wrist+=V(-.034*lift,.148*lift,.108*lift)
                pointer=mix(pointer,V(-.71,.01,.584),lift)
                palm=mix(palm,V(-.43,-.11,-.882),lift)
        if clip=='Welcome' and not left:
            lift=pulse(.08,1.163,2.72,4.74)
            wrist=mix(wrist,V(-.264+.043*np.cos(t*1.91),1.218+.017*np.sin(t*2.33),.308),lift)
            pointer=mix(pointer,V(.134,.123,.99),lift)
            palm=mix(palm,V(.353,.968,-.143),lift)
            pole=mix(pole,V(-.557,-.678,-.51),lift)
            spread=.711*lift
        if clip=='KeepTheBow' and left:
            wrist+=V(.013,.001,.018)
        if clip=='KeepTheBow' and not left:
            lift=pulse(.31,1.453,2.51,4.26)
            wrist=mix(wrist,V(-.208,1.268,.359)+.53*shift,lift)
            pointer=mix(pointer,V(.33,.331,.71),lift)
            palm=mix(palm,V(.72,.15,-.352),lift)
            pole=mix(pole,V(-.542,-.753,-.36),lift)
            spread=.49*lift
        salute=None
        if self.role=='dasharatha' and clip not in ('gesture','promise/PaceElder'):
            # His younger son keeps his left hand low. Dasharatha holds
            # the right hand under the lower pearl strand while listening.
            if left:
                wrist=V(.296+.003*np.cos(ph),.952+.004*np.sin(ph),.105+.006*np.sin(ph-.46))+.51*shift
                pole=V(.33,-.44,-.83)
                pointer=V(.018,-.92,.412)
                palm=V(-.862,.04,-.362)
            else:
                wrist=V(-.199+.004*np.sin(ph),1.116+.006*np.cos(ph),.218+.007*np.cos(ph-.38))+.52*shift
                pole=V(-.62,-.53,-.81)
                pointer=V(.59,-.37,.592)
                palm=V(.417,.13,-.82)
            if clip=='promise/Father':
                ask=pulse(.31+(0.483 if left else .0),1.94 if left else 1.57,3.58 if left else 4.22,5.83)
                weight=pulse(2.17,2.51,2.77,3.54) if left else pulse(1.51,2.18,2.41,3.07)+.71*pulse(3.47,3.97,4.27,5.11)
                wrist=mix(wrist,V(sign*(.248+.028*weight),1.16+.065*weight,.345+.012*weight)+.56*shift,ask)
                pole=mix(pole,V(sign*.412,-.63,-.743),ask)
                pointer=mix(pointer,V(-.197*sign,.057+.18*weight,.916),ask)
                palm=mix(palm,V(-.535*sign,.85,-.40),ask)
                spread=.67*ask
            if clip in ('promise/WitnessElder','promise/GatherHands'):
                wrist=V(sign*(.196+.004*np.sin(ph)),1.103+.006*np.cos(ph),.239+.003*np.sin(ph))+.55*shift
                pointer=V(-.492*sign,-.164,.854)
                pole=V(.71*sign,-.62,-.46)
                palm=V(-.851*sign,.212,-.542)
            if clip=='promise/GatherHands':
                lift=pulse(.011,.922,2.296,3.47)
                hold=pulse(.81,1.39,1.61,2.216)
                height=1.273-.047*hold
                wrist=mix(wrist,V(.04066*sign,height,.306+.037*hold),lift)
                wrist+=V(sign*.016,.025,.088)*(4.*lift*(1.-lift))[:,None]
                pointer=mix(pointer,V(.0,.965,.261),lift)
                palm=mix(palm,inward,lift)
                pole=mix(pole,V(.65*sign,-.80,.10),lift)
                spread=lift
                salute=pulse(.037,.854,2.292,3.39)
        if clip=='gesture':
            wrist,pointer,palm,spread,pole=self.pose_path(wrist,pointer,palm,spread,pole)
        if self.role=='ketu' and clip!='gesture':
            wrist,pointer,palm,spread,pole=self.percussion(side,top)
        if self.role=='malini' and clip!='gesture':
            wrist,pointer,palm,spread,pole=self.fingering(side,top)
        # Two-bone triangle constrained by the shoulder and the wrist.
        ray=wrist-top
        reach=np.clip(np.linalg.norm(ray,axis=1),abs(len1-len2)+.013,len1+len2-.009)
        along=unit(ray)
        length=(len1**2-len2**2+reach**2)/(2.*reach)
        distance=np.sqrt(np.maximum(.0,len1**2-length**2))
        elbow=top+along*length[:,None]+unit(pole-dot3(pole,along)[:,None]*along)*distance[:,None]
        u=unit(elbow-top)
        f=unit(top+along*reach[:,None]-elbow)
        # Align the palm without asking the wrist to supply all pronation.
        # Start from a relaxed upper arm and parallel-transport to the elbow.
        shoulder=turn(rest,u)
        fore=turn(u,f)@shoulder
        base=aim(f,unit(pointer),.758)@fore
        dir=base[:,:,0]*sign
        face=-base[:,:,1]
        wanted=unit(palm-dot3(palm,dir)[:,None]*dir)
        twist=np.arctan2(dot3(dir,np.cross(face,wanted)),dot3(face,wanted))
        twist=np.unwrap(twist)
        twist-=np.round(twist[0]/(np.pi*2.))*np.pi*2.
        twist=np.tanh(twist/2.43)*2.43
        fore=exp(f*(.68*twist)[:,None])@fore
        shoulder=exp(u*(.32*twist)[:,None])@shoulder
        hand=exp(dir*twist[:,None])@base
        if clip!='gesture' and (self.role=='ketu' or (self.role=='malini' and self.wrist_frame is not None)):
            hand=self.wrist_frame
        if salute is not None:
            # Stack the heels first, then close the last few degrees
            # between the middle fingers. Mirror both palms in the midline.
            lean=.219+.085*hold
            match=np.stack((V(.0,sign*np.cos(lean),sign*np.sin(lean)),rest,V(.0,np.sin(lean),-np.cos(lean))),2)
            match=match@exp(V(.0,.0,-sign*.116))
            hand=blend(hand,match,salute[:,None])
        # Respect the small offset of each elbow and wrist in the bind pose.
        master=mat('clavicle')
        for j,label in enumerate(['upperarm','lowerarm','hand']):
            target=[shoulder,fore,hand][j]
            if j<2:
                child=['lowerarm','hand'][j]
                axis=np.einsum('bij,bj->bi',transpose(mat(label)),pos(child)-pos(label))
                target=target@turn(unit(axis),rest)
            self.channel(label+'_'+side,master,['clavicle','upperarm','lowerarm'][j]+'_'+side,target)
            master=target
        # A living hand, with a little more weight in the last two fingers.
        for k,digit in enumerate(['index','middle','ring','pinky']):
            parent='hand'
            coef=1.+.065*np.sin(ph-k*.19)+.038*np.cos(2.*ph-.44)
            relax=np.array([[9.,15.,7.],[12.,19.,11.],[15.,24.,12.],[19.,29.,13.]])[k]
            if left and clip!='promise/PaceElder':relax*=.69
            extended=np.array([2.8,4.,3.])
            for j in range(3):
                key=digit+'_%02d'%(j+1)
                angle=np.radians(relax[j]*coef*(1.-spread)+extended[j]*spread)
                if salute is not None:
                    curve=np.array([[.064,.086,.023],[.052,.079,.018],[.09,.113,.016],[.118,.111,.022]])[k,j]
                    angle=angle*(1.-salute)+curve*salute
                lateral=-sign*np.radians([3.,.5,-1.5,-3.9][k])*(.69+.41*spread) if j==0 else .0
                bend=V(.0,lateral,-sign*angle)
                self.write(key+'_'+side,self.rest[bone(parent)].T@exp(bend)@self.rest[bone(key)])
                parent=key
        # Keep the modelled opposition of the thumb throughout.
        parent='hand'
        for j in range(1,4):
            name='thumb_%02d'%j
            tilt=V(-.03*spread,-sign*.079*spread,sign*.089*spread)/j
            if self.role=='ketu':
                tilt+=V(-.032,.074*sign,sign*.302)/j
            if salute is not None:
                tilt+=V(.0,.0,.372*sign*salute)/j
            base=transpose(mat(parent))@mat(name)
            self.write(name+'_'+side,self.rest[bone(parent)].T@exp(tilt)@base@self.rest[bone(name)])
            parent=name

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('out')
    cli.add_argument('--source',default='father-old')
    cli.add_argument('--role',default='janaka')
    args=cli.parse_args()
    sheet=json.loads((CACHE/(args.source+'.json')).read_text())
    out={}
    for k in sheet['clips']:
        if args.role=='janaka' and k in ['promise/Father','promise/GatherHands']:continue
        beat=Sovereign(sheet,k,args.role)
        beat.arms('l')
        beat.arms('r')
        out[k]=beat.sequences
    (CACHE/(args.out+'.json')).write_text(json.dumps(out,separators=(',',':')))
    print(args.role,len(out),'performances')
