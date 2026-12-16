"""Give the approaching fingers a clear path above the open palm.
Retain the original screen direction of the wrist at every key.
"""
from carriage import turn,Beat
from trajectory import *
from scipy.interpolate import CubicSpline


def path(t):
    anchors=np.array([
        [.69,0.,0.,0.],[.92,10.,-12.,1.],
        [1.077,27.,-23.,3.],[1.162,36.,-25.,4.],
        [1.216,39.,-20.,5.],[1.282,41.,-8.,5.],
        [1.350,42.,4.,5.],[1.421,42.,11.5,5.],[1.520,42.,13.8,5.],
        [1.677,40.,12.1,5.],[1.820,36.,10.05,4.],
        [1.98,32.,8.85,3.],[2.14,29.,8.05,2.],
        [2.25,25.,6.09,1.5],[2.39,19.,3.74,.91],
        [2.52,13.,1.75,.68],[2.71,5.,.38,.37],
        [2.94,1.,.0,0.],[3.22,0.,.0,0.]])
    spline=CubicSpline(anchors[:,0],anchors[:,1:],bc_type='clamped',extrapolate=False)
    result=np.nan_to_num(spline(t))
    # Settle the pads onto the palm and preserve breathing room for
    # the thumb during the final turn towards the fire.
    pad=np.array([[1.27,0.],[1.341,1.01],[1.429,2.13],[1.52,2.12],[1.66,1.55],
        [1.78,.88],[1.9,.57],[2.05,.83],[2.166,1.06],[2.28,.68],[2.49,.38],[2.68,.0]])
    result[:,1]+=np.nan_to_num(CubicSpline(pad[:,0],pad[:,1],bc_type='clamped',extrapolate=False)(t))
    gap=np.array([[2.70,.0],[3.,.47],[3.33,.62],[3.86,.4],[4.28,.75],[4.8,1.39],[5.3,.58],[5.58,.1]])
    result[:,0]+=np.nan_to_num(CubicSpline(gap[:,0],gap[:,1],bc_type='clamped',extrapolate=False)(t))
    return result


def adjust(delta,label):
    clip='TakeHand'
    data=json.loads((CACHE/'rama-armsrc.json').read_text())
    beat=Beat(data,clip,'rama')
    p=beat.p[:,:4]
    clav,arm,low,hand=beat.basis[:,:4].transpose(1,0,2,3)
    u,e,w=p[:,1],p[:,2],p[:,3]
    upper=e-u
    lower=w-e
    a=np.linalg.norm(upper,axis=1)
    b=np.linalg.norm(lower,axis=1)
    change=delta(beat.time)@Rotation.from_rotvec([.0,-1.04,.0]).as_matrix()*.001
    upto=unit(w+change-u)
    length=np.linalg.norm(w+change-u,axis=1)
    radius=np.clip(length,np.abs(a-b)+.00001,a+b-.000001)
    along=(a*a-b*b+radius**2)/(2.*radius)
    height=np.sqrt(np.maximum(0.,a*a-along**2))
    pole=unit(upper-upto*dot(upto,upper)[:,None])
    bend=upto*along[:,None]+pole*height[:,None]
    rest=upto*radius[:,None]-bend
    active=(np.linalg.norm(change,axis=1)>1.e-8)
    bend[~active]=upper[~active]
    rest[~active]=lower[~active]
    first=turn(upper,bend)@arm
    second=turn(lower,rest)@low
    beat.channel('upperarm_r',clav,'clavicle_r',first)
    beat.channel('lowerarm_r',first,'upperarm_r',second)
    beat.channel('hand_r',second,'lowerarm_r',hand)
    print('requested mm',np.max(abs(change),axis=0)*1000.,'residual max',np.max(np.abs(bend+rest-(w+change-u)))*1000.)
    print('correction degrees',np.max(angles(transpose(arm)@first)),np.max(angles(transpose(low)@second)))
    (CACHE/(label+'.json')).write_text(json.dumps({clip:beat.sequences}))


if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    options=cli.parse_args()
    adjust(path,options.label)
