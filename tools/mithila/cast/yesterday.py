"""Two phrase beats in Lakshmana's first question on the road to Mithila.

Lift the hand on 'guarded your fire', relax in the held breath, then
offer the open palm towards the sage on the second thought. Store curves
as ordinary chapter animation channels. Secondary movement is live.
"""
from carriage import *
from surface import mix
from scipy.interpolate import CubicSpline
from argparse import ArgumentParser


def ask(data):
    beat=Beat(data,"RoadGesture0","lakshmana")
    rest=Beat(data,"RestLakshmana","lakshmana")
    t=beat.time
    times=np.array([.0,.38,.78,1.12,1.56,1.97,2.24,2.48,2.82,3.33,3.82,4.21,4.61,4.95,5.40])
    def spline(*a,shift=.0):
        return CubicSpline(times,np.array(a),bc_type='clamped')(np.clip(t-shift,.0,times[-1]))
    def learn(index):
        i=rest.names.index(index+'_r')
        return np.broadcast_to(rest.basis[46,i],(len(t),3,3))
    def arc(k):
        return np.exp(-.5*((t-k)/.106)**2.)
    # The reach changes in the shoulder first. The wrist leads the second
    # thought and rolls back into the trailing arm a fraction later.
    outward=spline(.212,.295,.309,.268,.19,.223,.276,.342,.359,.313,.25,.255,.24,.258,.234)
    advance=spline(-.109,-.051,.101,.151,.31,.235,.101,.222,.442,.377,.343,.436,.32,.048,-.109)
    upper=unit(np.column_stack((-outward,-np.ones(len(t)),advance)))
    drift=spline(-.058,-.16,-.096,.17,.421,.281,.078,-.216,-.159,.172,.348,.229,.139,.011,-.036)
    pitch=np.radians(spline(-64.,-48.,-14.,15.,28.,14.,2.,19.,24.,10.,6.,11.,4.,-24.,-61.))
    lower=unit(np.stack((drift,np.sin(pitch),np.cos(pitch)),axis=1))
    up=learn("upperarm")
    u=turn(-up[:,:,0],upper)@up
    fore=turn(upper,lower)@u
    inside=-fore[:,:,1]
    offered=unit(np.column_stack((np.ones(len(t)),.29*np.ones(len(t)),np.zeros(len(t)))))
    origin=unit(offered-dot(offered,lower)[:,None]*lower)
    fore=turn(inside,origin)@fore
    tilt=spline(-.17,-.13,.07,.28,.01,.04,.01,.416,.89,.907,.775,1.06,.821,.23,-.13,shift=.078)
    fore=exp(lower*tilt[:,None])@fore
    dorsum=spline(-.05,-.075,-.119,.023,.11,.043,-.068,-.144,-.134,.016,.085,.127,.061,-.06,-.05,shift=.043)
    wrist=exp(fore[:,:,2]*dorsum[:,None])@fore
    twist=spline(.03,.06,.102,.09,.095,.080,.042,.097,.16,.11,.096,.138,.104,.077,.03,shift=.097)
    wrist=exp(lower*twist[:,None])@wrist
    beat.channel('upperarm_r',beat.basis[:,beat.names.index("clavicle_r")],"clavicle_r",u)
    beat.channel('lowerarm_r',u,"upperarm_r",fore)
    beat.channel('hand_r',fore,"lowerarm_r",wrist)
    # The index uncurls before the other fingers and stays extended while
    # the little finger settles. Thumb abduction follows the open palm.
    for k,key in enumerate(['index','middle','ring','pinky']):
        openness=spline(.0,.05,.31,.65,.44,.22,.17,.41,.92,.79,.85,1.,.86,.23,.0,shift=.035*k)
        angles_rest=np.array([[13.,23.,11.],[16.,29.,14.],[18.,33.,15.],[22.,37.,17.]])[k]
        angles_open=np.array([[3.,5.,1.],[4.,7.,3.],[7.,9.,6.],[7.,12.,8.]])[k]
        parent="hand_r"
        for j in range(3):
            label=key+'_%02d_r'%(j+1)
            index=beat.names.index(label)
            prev=beat.names.index(parent)
            close=np.radians(mix(angles_rest,angles_open,openness))
            degrees=close[:,j]+(.017+.002*j)*(arc(1.67+.03*k)+arc(3.62+.03*k))
            spread=np.radians([3.6,1.,-1.7,-4.4][k])*(.86+openness) if j==0 else t*.0
            offset=np.stack((t*.0,spread,degrees),axis=1)
            local=beat.rest[prev].T@exp(offset)@beat.rest[index]
            beat.write(label,local)
            parent=label
    prev="hand_r"
    for j in range(1,4):
        name=f'thumb_{j:02}_r'
        i=beat.names.index(name)
        parent=beat.names.index(prev)
        source=transpose(learn(prev[:-2]))@learn(name[:-2])
        v=spline(0.,.12,.4,.684,.632,.45,.22,.52,.906,.87,.91,1.,.76,.24,.0,shift=.056)
        roll=np.stack([v*-.037,v*.094,v*-.064],1)/j
        beat.write(name,beat.rest[parent].T@exp(roll)@source@beat.rest[i])
        prev=name
    print('peak elbow',np.max(angles(transpose(u)@fore)),'peak wrist',np.max(angles(transpose(fore)@wrist)))
    print('peak degrees/s',*[round((angles(transpose(m[:-1])@m[1:])*60.).max(),3) for m in [u,fore,wrist]])
    return beat.sequences


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('label')
    args=parser.parse_args()
    src=json.loads((CACHE/'forest-gesture.json').read_text())
    out={'RoadGesture0':ask(src)}
    (CACHE/(args.label+'.json')).write_text(json.dumps(out,separators=(',',':')))
