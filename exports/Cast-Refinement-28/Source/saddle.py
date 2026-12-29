"""Seated keeper. The knots at either end of each rein follow different joints."""
from math import pi, cos, sin
import numpy as np
from action import euler, inverse, mul, rotate, L_GRIP, R_GRIP
from atelier import Metalwork, tint, add

SCALE = np.array([.962,.967,.967])
SEAT = np.array([0.,1.895,.701])
PIVOT = np.array([0.,2.148,1.217])


def grip_at(d,t):
    # Socket axis points up and back. The loose end leads forward from the heel.
    w=sin(pi*t/2.6)
    return np.array([d*(.168+.013*w),1.229+.012*d+.014*w,.438-.009*d-.016*d*w]),euler(-13.+3.*w,.0,9.*d)


def sit(rig,t):
    from haft import present
    rig.rot['root']=rig.orig['root']
    rig.rot['pelvis']=rig.orig['pelvis']
    rig.lengths['pelvis']=rig.original_lengths['pelvis']
    for side,d in (('l',1.),('r',-1.)):
        leg,shin,foot,ball=[key+'_'+side for key in ('thigh','calf','foot','ball')]
        for name in (leg,shin,foot,ball):
            rig.rot[name]=rig.orig[name]
            rig.lengths[name]=rig.original_lengths[name]
        hip=rig.global_pose(leg)[0]
        rig.align(leg,shin,hip+[.356*d,-.151,.169])
        knee=rig.global_pose(shin)[0]
        rig.align(shin,foot,knee+[.299*d,-.33,-.122])
        rig.orient(foot,mul(euler(-11.53,d*14.,-2.*d),rig.rest[foot][1]))
        centre,tilt=grip_at(d,t)
        present(rig,side,centre,tilt,[.427*d,1.091,.137],.963)


def grips(m):
    from trade import fit
    fit(m,'Carrier')
    hide=m.material('Bound leather',tint('622818'),.012,.499)
    light=m.material('Swivel',tint('ebb64c'),.64,.276)
    thread=m.material('Saddle stitch',tint('e8c66f'),.032,.438)
    for side,d,base in (('l',1,L_GRIP),('r',-1,R_GRIP)):
        arm=m.attach('hand_'+side)
        pin=m.shield_offset if side=='l' else m.shaft_offset
        handle=m.node('Bridle grip '+side,None,arm,translation=pin.tolist(),
                      rotation=inverse(base).tolist())
        g=Metalwork(m)
        g.wire(hide,[[0.,-.078,0.],[0.,.078,0.]],.0187,27)
        for y in (-.076,-.063,.063,.076):
            g.wire(light,[[0.,y-.0026,0.],[0.,y+.0026,0.]],.0208,17)
        g.oval(hide,[.0,.076,.0],[.019,.014,.019],19,9)
        g.oval(light,[.0,.086,.0],[.014,.012,.014],19,9)
        g.oval(hide,[.0,-.073,.0],[.0188,.014,.0188],19,9)
        g.wire(thread,[[.0186*sin(a),-.067+.135*a/(pi*20),.0186*cos(a)]
                       for a in np.linspace(0.,20*pi,261)],.00071,6)
        g.wire(light,[[.0,-.092+.017*sin(a),.017*cos(a)] for a in np.linspace(0.,2.*pi,31)],.0039,8)
        g.finish(handle,'Cased handgrip')


def keeper(r):
    from build import human,catalogue
    rider=next(x for x in catalogue() if x['name']=='Mahout')
    rider.update(mounted=True)
    if r['name']=='WarElephant':
        rider.update(sash='373467',skirt='502138',gem='d44c38')
    m=human(rider)
    root=m.j['nodes'][m.nameid('KnightRig')]
    root.update(scale=SCALE.tolist(),translation=SEAT.tolist())
    m.base=m.node('Body',None)
    riding_cloth(m,r['name']=='WarElephant')
    m.rec=r
    return m


def reins(m,root,head,mats):
    from refine import joint_data
    from locks import sample
    from clipcheck import table
    ts=np.linspace(0.,5.2,105)
    hands=[m.nameid('Bridle grip '+k) for k in 'lr']
    positions=table(m,ts,world_space=True,targets=hands)
    deep,gold,sun,ruby,leather,lining=mats
    g2=Metalwork(m)
    for d in (-1,1):
        local=np.array([d*.514,.158,.557])
        g2.wire(gold,[local+[0,.049*sin(a),.049*cos(a)] for a in np.linspace(.0,2*pi,41)],.0091,10)
        g2.oval(deep,local+[0.,0.,-.041],[.036,.039,.051],20,13)
        g2.oval(sun,local+[.026*d,0.,-.041],.02,17,11)
        anchor=local+PIVOT+[0.,.034,.036]
        # The grip rotates around its own axis as the elbow settles. Use
        # the ring on the finished grip to anchor the uppermost braid.
        arm=m.nameid('Bridle grip '+('l' if d==1 else 'r'))
        knots=(positions[arm]@[0.,-.109,0.,1.])[:,:3]
        hand=knots[0]
        hook=m.node('Rein swivel '+str(d),None,root,translation=hand.tolist())
        m.track(hook,'translation',ts,knots)
        joints=[hook,head]
        # First joint rides with the hand and the bit ring turns with the head.
        B=np.tile(np.eye(4),(2,1,1))
        B[:,3,:3]=-np.asarray([hand,PIVOT])
        buf=m.block(B.astype('<f4').tobytes())
        inv=add(m.j['accessors'],dict(bufferView=buf,componentType=5126,count=2,type='MAT4'))
        sk=add(m.j['skins'],dict(joints=joints,inverseBindMatrices=inv,skeleton=root,name='Rein '+str(d)))
        u=np.linspace(0.,1.,79)
        line=sample(np.array([hand,hand+[d*.048,-.065,.043],[d*.323,2.865,1.315],
                               [d*.504,2.715,1.509],[d*.569,2.521,1.728],anchor]),u)
        g=Metalwork(m)
        for i in range(3):
            a=u*pi*27+2*pi*i/3
            g.wire(leather if i else deep,line+.0054*np.column_stack([np.sin(a),np.cos(a),np.cos(a)]),.0062,8)
        node=g.finish(None,'Braided rein '+str(d))
        nd=m.j['nodes'][node]
        nd['skin']=sk
        for p in m.j['meshes'][nd['mesh']]['primitives']:
            v=m.arr(p['attributes']['POSITION'])
            along=np.clip((hand[1]-.064-v[:,1])/(hand[1]-anchor[1]-.178),.0,1.)
            j=np.zeros((len(v),4),dtype='<u2')
            j[:,1]=1
            w=np.zeros((len(v),4))
            w[:,1]=along*along*(3.-2.*along)
            w[:,0]=1.-w[:,1]
            p['attributes'].update(JOINTS_0=joint_data(m,j),WEIGHTS_0=m.put(w))
    g2.finish(head,'Temple rings')


def riding_cloth(m,war):
    """Cut for the spread, locked knees. Leave the standing dhoti untouched."""
    from natural import section,surface,norm
    # A separate wrap follows the fixed seat of this review performance.
    parts=m.j['meshes'][0]['primitives']
    parts[:]=[pr for pr in parts if m.j['materials'][pr['material']]['name']!='RoadSaffron']
    # Preserve the calf contour above the sandal. The spread knees and
    # rotated foot compress the ankle through the middle of the blend.
    skin=next(p for p in parts if m.j['materials'][p['material']]['name']=='Skin')
    at=skin['attributes']
    p=m.arr(at['POSITION'])
    joints=m.arr(at['JOINTS_0'])
    weights=m.arr(at['WEIGHTS_0'])
    names=[m.j['nodes'][i]['name'] for i in m.j['skins'][0]['joints']]
    for side,d in (('l',1.),('r',-1.)):
        y=p[:,1]
        affected=(weights*(joints==names.index('calf_'+side))).sum(1)
        gain=np.interp(y,[.122,.16,.21,.263,.332,.399],[.0,.094,.223,.273,.077,.0])
        gain*=np.clip(affected/.53,.0,1.)
        ax=np.interp(y,[.14,.23,.33,.4],[.183,.176,.154,.151])
        p[:,0]+=(p[:,0]-ax*d)*gain
        p[:,2]+=(p[:,2]+.051)*gain*.76
    m.set(at['POSITION'],p)
    g=Metalwork(m)
    thread=m.material('Woven cuff',tint('e6a450'),.421,.389)
    deep=m.material('Wrap selvedge',tint('35182b' if war else '771328'),.096,.594)
    cloth=m.material('Seat folds',tint('682636' if war else 'ad3826'),.063,.651)
    field=m.material('Wrap border',tint('202244' if war else 'a75f26'),.127,.491)
    g.oval(cloth,[.0,2.822,.697],[.227,.104,.156],51,29)
    for d in (-1.,1.):
        line=np.array([[.051,2.836,.684,.122,.082],[.123,2.832,.704,.162,.096],
               [.219,2.794,.747,.139,.097],[.334,2.763,.792,.126,.096],
               [.414,2.733,.819,.116,.089],[.486,2.701,.829,.103,.086],
               [.542,2.649,.829,.096,.081],[.586,2.597,.803,.089,.076],
               [.613,2.557,.789,.081,.066],[.628,2.534,.779,.072,.058]])*[d,1.,1.,1.,1.]
        p,radial=section(line,85,81,(.0,.0,1.))
        u=np.linspace(0.,1.,85)[:,None]
        a=np.arange(81)[None,:]*(2*pi/81)
        waves=17.*a+.493*np.sin(9*u+2*a)+d*3.6*u
        crease=.052*np.sin(waves)+.027*np.sin(4.*a+11.*u)+.051*np.sin(9.*a-6.*u)
        fold=.052*np.sin(21.*u-3.*a)+.034*np.sin(57.*u+1.42*np.sin(6.*a))
        p+=radial*(.695*crease+.57*fold)[...,None]
        g.grid(cloth,p,surface(p,radial))
        for row,size,mat in [(70,.0041,deep),(71,.002,thread),(73,.006,field),
                             (75,.0027,thread),(77,.0041,deep),(78,.00154,thread)]:
            hem=p[row]+(.0007*row/80)*norm(radial[row])
            g.wire(mat,np.vstack([hem,hem[0]]),size,7)
    g.finish(m.base,'Seated dhoti')
