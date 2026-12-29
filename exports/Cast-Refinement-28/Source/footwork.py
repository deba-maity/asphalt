"""Keep both soles planted as the hips shift toward the supporting leg."""
import numpy as np
from action import norm,rotate,euler


# Half stance, lead (positive for left), lateral transfer, vertical compression.
# Distances are in the unscaled rig, with the foot bone just above the sandal.
STEPS={
    'Shyenagami':(.247,.114,.038,.033),
    'Prithugriva':(.254,.153,.052,.057),
    'Yajnashatru':(.177,.077,.018,.016),
    'Vihangama':(.241,-.086,-.048,.042),
    'Karaviraksha':(.218,-.127,-.051,.054),
    'Parusha':(.203,.117,.033,.029),
    'Kalakarmuka':(.222,.151,.039,.041),
    'Hemamali':(.194,.081,.023,.017),
    'Mahamali':(.238,.089,-.018,.031),
    'Rudhiraksha':(.271,-.142,-.059,.052),
    'Mahakapala':(.244,.104,.029,.026),
    'Sthulaksha':(.235,.146,.051,.038),
    'Pramathi':(.237,.139,.032,.023),
    'RakshasaSpearman':(.206,.117,.027,.02),
    'RakshasaCaptain':(.277,.141,.065,.079),
    'Warden':(.237,.129,.049,.044),
    'HermitageShield':(.233,-.123,-.042,.046),
}


def step(rig,width,lead,transfer,drop,amount,turn,spread):
    # The sandal solve has already measured the required ankle height.
    ankles={}
    for side,d in (('l',1.),('r',-1.)):
        pose=rig.global_pose('foot_'+side)
        ankles[side]=(np.array([d*width,pose[0][1],-.053+lead*d]),pose[1])
        rig.lengths['calf_'+side]=rig.original_lengths['calf_'+side]
    offset=np.array([transfer*(1.17*amount-.17),
                     -.003-amount*drop,amount*(.012+.42*abs(transfer))])
    rig.shift('pelvis',offset)
    for side,d in (('l',1.),('r',-1.)):
        top,knee,foot=[joint+'_'+side for joint in ('thigh','calf','foot')]
        hip=rig.global_pose(top)[0]
        ankle,orientation=ankles[side]
        reach=ankle-hip
        dist=np.linalg.norm(reach)
        upper,lower=[np.linalg.norm(rig.lengths[k]) for k in (knee,foot)]
        if dist>upper+lower-.0002:
            raise ValueError('Stance exceeds leg length at '+side)
        axis=reach/dist
        along=(dist*dist+upper*upper-lower*lower)*.5/dist
        forward=rotate(euler(0.,turn+d*spread,0.),[0.,0.,1.])
        bend=norm(forward-axis*np.dot(forward,axis))
        rig.align(top,knee,hip+along*axis+bend*np.sqrt(upper*upper-along*along))
        rig.align(knee,foot,ankle)
        rig.orient(foot,orientation)
    return offset
