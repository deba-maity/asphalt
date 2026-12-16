"""A short processional gait in Sita's fitted costume.

The planted foot pivots about the heel and then the toe. Hip height
is fitted to the reach of both legs before solving joint orientations.
The fire scene handles the difference between inner and outer radii.
"""
from carriage import *
from surface import ROOT
from scipy.interpolate import CubicSpline


def gait(data,stride=.985):
    beat=Beat(data,'promise/PacePiper','sita')
    n=lambda name:beat.names.index(name)
    base=np.array(data['rest'])[:,:3]
    ref=lambda name:base[n(name)]
    count=97
    t=np.linspace(0.,1.,count)
    beat.time=t*1.286
    def column(x):return np.atleast_1d(x)[:,None]
    def rot(v):return exp(np.asarray(v))
    def ry(a):return rot(column(a)*[0.,1.,0.])
    def rx(a):return rot(column(a)*[1.,0.,0.])
    phase=(t+.37)%1.
    wave=phase*tau
    root=beat.rest[n('root')]
    roll=.025*np.sin(wave-.234)
    yaw=-.049*np.cos(wave-.282)
    hips=ry(yaw)@rot(column(roll)*[.0,.0,1.])
    origin=np.stack([.0247*np.sin(wave+.036),
                     .897-.0115*np.cos(2.*wave-.33),-.025+.0045*np.sin(2.*wave-.67)],1)
    beat.write('pelvis',root.T@hips@beat.rest[n('pelvis')])
    sol=[]
    for s,label in [(1.,'l'),(-1.,'r')]:
        thigh,calf,foot,ball=[k+'_'+label for k in ['thigh','calf','foot','ball']]
        p=(phase-(.49267 if s<0. else .0))%1.
        # A slower transfer from the heel to the ball, then the arch clears
        # the floor before its return. Continuous velocity across the loop.
        q=np.clip((p-.586)/.414,.0,1.)
        swing=q**3*(10.-15.*q+6.*q*q)
        load=smooth(p,.362,.477)
        heel=beat.rest[n(foot)]@np.array([s*.01033,.095269,.040624])
        toe=ref(ball)-ref(foot)+beat.rest[n(ball)]@np.array([s*.011429,.067844,-.020277])
        neutral=np.arctan2(toe[1]-heel[1],toe[2]-heel[2])
        angles=CubicSpline([0.,.056,.122,.291,.372,.462,.594,.683,.834,.918,1.],
            [-.132,-.061,.0,.0,.018,.139,.319,.297,.037,-.094,-.132],bc_type='periodic')
        pitch=angles(p)
        aim=s*.043+.018*np.sin(tau*p)
        planted=ry(aim)@rx(np.full(count,neutral))
        ankle=planted@rx(pitch)
        marker=heel+column(load)*(toe-heel)
        motion=vapply(planted-ankle,marker)
        pivot_z=motion[:,2]
        height=.0048-np.minimum((ankle@heel)[:,1],(ankle@toe)[:,1])
        lift=.056*np.sin(q*np.pi)**1.67
        height+=lift
        # The speed of the stance foot exactly cancels root progression.
        stride_x=s*(.099+.017*np.sin(q*np.pi)**2)
        ankle_pos=np.stack([stride_x,height,-.037+stride*(.265-p+swing)+pivot_z],axis=1)
        # Return the pivot forward to the heel before the next contact.
        ankle_pos[:,2]+=vapply(planted-ankle,column(swing)*(heel-toe))[:,2]
        offset=ref(thigh)-ref('pelvis')
        start=origin+hips@offset
        a,b=ref(calf)-ref(thigh),ref(foot)-ref(calf)
        upper,lower=np.linalg.norm(a),np.linalg.norm(b)
        side=start[:,[0,2]]-ankle_pos[:,[0,2]]
        limit=np.sqrt((upper+lower-.0059)**2-dot(side,side))+ankle_pos[:,1]-(hips@offset)[:,1]
        diff=limit-origin[:,1]
        origin[:,1]+=.5*(diff-np.sqrt(diff*diff+.000024))
        sol.append((s,thigh,calf,foot,ankle_pos,ankle,a,b,upper,lower,offset))
    origin[:,1]=periodic(origin[:,1],1.39)
    for s,thigh,calf,foot,foot_at,ankle,a,b,upper,lower,offset in sol:
        hip=origin+hips@offset
        axis=unit(foot_at-hip)
        reach=np.linalg.norm(foot_at-hip,axis=1)
        along=(upper*upper-lower*lower+reach**2)/(2.*reach)
        pole=np.array([s*.124,.0,1.])
        forward=unit(pole-column(axis@pole)*axis)
        forward*=column(np.sqrt(np.maximum(.000001,upper*upper-along**2)))
        knee=hip+column(along)*axis+forward
        top=turn(np.broadcast_to(a,knee.shape),knee-hip)
        low=turn(np.broadcast_to(b,knee.shape),foot_at-knee)
        beat.channel(thigh,hips,'pelvis',top)
        beat.channel(calf,top,thigh,low)
        beat.channel(foot,low,calf,ankle)
        print(thigh,'extension mm',np.round(np.percentile((upper+lower-reach)*1.e3,[0.,50.,100.]),1),
              'ankle height',np.round(foot_at[:,1].min(),3),np.round(foot_at[:,1].max(),3))
    # Keep the clasp on the same side as the hand-off during the orbit.
    # Turn the shoulders slightly against the pelvis over the centre of mass.
    counter=ry(-.66*yaw)
    spine=beat.rest[n('pelvis')].T@counter@beat.rest[n('spine_01')]
    beat.write('spine_01',spine)
    beat.sequences['translation']=np.column_stack([beat.time,origin@root]).tolist()
    print('hip y',np.round(origin[:,1].min(),3),np.round(origin[:,1].max(),3))
    return beat.sequences


if __name__=='__main__':
    src=json.loads((CACHE/'sita-steps.json').read_text())
    result=gait(src)
    (CACHE/'procession.json').write_text(json.dumps(result))
