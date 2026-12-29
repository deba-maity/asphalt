"""The brothers of Kishkindha and their heir. Shape, balance and articulation."""
import numpy as np

from action import euler, rotate
from pavana import ease
from vayu import smooth, bell


def train(M,body):
    """Join each pectoral to the deltoid and widen the base of the flank."""
    from pavanputra import bind
    from vanara_pectoral import plane, underarm
    name = M.royal_name
    at = body['attributes']
    p = M.arr(at['POSITION']).astype(float)
    faces = M.arr(body['indices']).reshape(-1,3)
    original = p.copy()
    plane(p)
    x,y,z = p.T.copy()
    u = abs(x)
    fold = bell(u-.237,.059)*bell(y-1.358,.063)
    slope = ease(y,1.434,1.509)*ease(u,.202,.281)
    p[:,1] += .0092*fold-.0084*slope*bell(u-.294,.069)
    p[:,0] -= np.sign(x)*(.0118*fold+.004*bell(u-.281,.047)*slope)
    p[:,2] -= .009*ease(z,.019,.082)*bell(u-.282,.057)*bell(y-1.456,.083)
    underarm(p,faces)
    drive = {'Vali':1.08,'Sugriva':.952,'Angada':.761}[name]
    p = original+drive*(p-original)
    # Vali braces beneath bronze shoulder plates. Sugriva is broader in
    # the waist. Angada has a lighter rib cage and a slimmer upper arm.
    breadth,depth = {'Vali':(.0074,.003), 'Sugriva':(.0081,.005), 'Angada':(.0045,.0019)}[name]
    flank = ease(u,.066,.164)*ease(u,.219,.168)*bell(y-1.158,.169)*ease(y,1.054,1.103)
    p[:,0] += breadth*np.sign(x)*flank
    p[:,2] += depth*np.tanh(z/.072)*flank
    from vanara_surface import soften
    spot = {'Vali':[.134,1.461,.155],'Sugriva':[.130,1.461,.147],'Angada':[.125,1.462,.131]}[name]
    join = ease(np.linalg.norm(p-spot,axis=1),.016,.004)
    soften(p,faces,join,.301,16)
    n = smooth(p,faces,M.arr(at['NORMAL']))
    M.set(at['POSITION'],p)
    M.set(at['NORMAL'],n)
    bind(M,body)
    from vanara_palm import folds
    # The palm of the clenching hand closes farther than the signalling
    # hand, with an additional fold at the last joint of the middle finger.
    folds(M,body,'r' if name=='Sugriva' else 'l',24,True)
    return p


def ready(rig,name,lift,sway):
    """Align biceps with the bent arm. Keep the hand solve at the wrist."""
    from vanara_pectoral import roll
    from vanara_radius import follow
    rotations = {
        'Vali': (-18.7+10.3*lift-1.78*sway, -3.6-15.1*lift),
        'Sugriva': (-39.7+11.4*lift+1.66*sway, 4.7+5.23*lift),
        'Angada': (-39.4+14.8*lift-4.2*sway, 3.6-7.8*lift-2.16*sway)
    }
    for side,angle in zip(('r','l'),rotations[name]):
        roll(rig,side,angle)
    follow(rig)


def clothes(M):
    """Fit the woven brocade under the engraved belt."""
    from ankle_silk import panel
    from vayu import fit
    node = M.nameid('Golden cincture')
    material = next(i for i,m in enumerate(M.j['materials']) if m['name']=='Royal sash')
    pbr = M.j['materials'][material]['pbrMetallicRoughness']
    weave = {'Vali':'sun','Angada':'star','Sugriva':'bloom'}[M.royal_name]
    pbr['baseColorTexture'] = {'index':M.texture(fit/('silk-'+weave+'.webp'))}
    panel(M,node,material)
    girdle(M,M.royal_name)


def finish(M,body,cloth,stone):
    from vanara_feet import settle
    from pavana import nail_beds, fit_joint_normals
    from vanara_flex import bend
    from ankle_silk import hem
    from pavanputra import webs
    from vanara_silk import anklets
    name = M.royal_name
    settle(M,body,ground=True)
    anklets(M,{'Vali':7,'Sugriva':5,'Angada':3}[name],stone)
    if name=='Vali':
        from vanara_grip import pads
        pads(M,body)
    nail_beds(M,feet=True)
    from vanara_palm import nail_margin
    nail_margin(M,body,M.j['meshes'][0]['primitives'][-1])
    hem(M,cloth)
    bend(M,body,amount=.818,times=(.0,.911,1.47,2.3,3.32,4.13))
    fit_joint_normals(M,body)
    webs(M,body)
    if name=='Angada':
        # The open hand shows the full palm. Keep a broad thumb mound in
        # its concave crease as the thumb rotates away from the index.
        from atelier import norm
        at = body['attributes']
        x,y,z = M.arr(at['POSITION']).T
        normals = M.arr(at['NORMAL'])
        t = bell(x+.752,.028)*bell(y-1.410,.017)*bell(z-.001,.009)
        t += .861*bell(x+.785,.015)*bell(y-1.396,.018)*bell(z-.022,.011)
        mask = t*ease(-normals[:,2],.16,.59)
        normals[:,2] *= 1.-.613*mask
        normals[:,1] -= .351*mask
        M.set(at['NORMAL'],norm(normals))
    from vanara_mala import place
    place(M)


def gesture(rig,side,curl,fan,palm):
    """Break the parallel finger poses as the hand opens across the chest."""
    name = rig.M.royal_name
    d = 1. if side=='l' else -1.
    soft = 1.-curl
    # Spread the straightening fingers at slightly different rates. The
    # distal joints follow the knuckles with less range, especially at rest.
    open_palm = (name=='Angada') == (side=='r')
    if name=='Vali':
        arc = [(-5.,-4.7,-5.,6.1),(-1.,2.1,.1,1.4),(7.,7.1,4.8,-3.4),(9.4,15.,5.7,-9.1)]
    elif open_palm and name=='Sugriva':
        arc = [(-2.9,1.2,1.91,7.3),(.91,4.6,1.52,1.6),(3.77,8.,2.32,-3.63),(1.6,2.6,2.57,-10.2)]
    elif open_palm:
        arc = [(-2.6,-1.9,.78,5.8),(-1.1,-.83,-.6,1.31),(.62,.37,1.31,-3.8),(4.7,3.4,2.7,-11.3)]
    else:
        arc = [(-9.,-6.,-4.,9.),(-.7,-.62,.81,.33),(7.2,7.9,4.2,-3.6),(8.2,16.,6.7,-8.5)]
    for (base,mid,tip,spread),finger in zip(arc,('index','middle','ring','pinky')):
        rig.turn(finger+'_01_'+side,euler(base*soft,.39*spread*d*fan,d*spread*fan))
        rig.turn(finger+'_02_'+side,euler(mid*soft,0.,.13*spread*d*fan))
        rig.turn(finger+'_03_'+side,euler(tip*soft,.0,.0))
    # A relaxed thumb points towards the space beside the index. At the
    # apex of each gesture the pads gradually open away from the hand.
    open_ends = {
        'Angada': ((48.,-22.,47.),(75.,-27.,68.),(102.,-29.,83.)),
        'Vali': ((48.,-35.,49.),(75.,-48.,69.),(99.,-56.,84.)),
        'Sugriva': ((47.,-33.,48.),(72.,-46.,70.),(98.,-52.,85.))
    }
    closed = ((49.,-39.,40.),(76.,-55.,46.),(104.,-58.,35.))
    free = ((51.,-32.,43.),(82.,-41.,58.),(111.,-46.,61.))
    if name=='Sugriva':
        free = ((45.,-18.,48.),(68.,-25.,74.),(94.,-29.,91.))
    target = open_ends[name] if open_palm else free
    amount = ease(curl,.63,.136)
    wrist = rig.global_pose('hand_'+side)[0]
    for i,(rest,sign) in enumerate(zip(closed,target)):
        key = 'thumb_0'+str(i+1)+'_'+side
        end = 'thumb_0'+str(i+2)+('_leaf' if i==2 else '')+'_'+side
        goal = np.multiply([d,1.,1.],np.array(rest)*(1.-amount)+np.array(sign)*amount)
        rig.align(key,end,wrist+rotate(palm,.001*goal))


def face(source,name):
    """Model the bridge and nose wings, cheek pads and exposed ear lobes."""
    from dynasty import face_form
    p = face_form(source,name)*1000.
    x,y,z = p.T.copy()
    u = abs(x)
    front = ease(z,56.,106.)
    side = np.tanh(x/9.)
    def mound(a,b,h,k):
        return bell(u-a,h)*bell(y-b,k)*front
    if name=='Vali':
        pad = mound(22.,52.,11.,8.6)
        nostril = mound(17.,48.1,7.,5.7)
        tip = mound(.0,53.4,15.2,11.3)
        bridge = mound(.0,69.,13.3,16.)
        brow = mound(22.,99.,17.,8.4)
        lip = mound(18.,11.,29.,15.)
        cheek = mound(48.,58.,21.,18.)
        mouth = mound(42.,14.,11.,11.)
        chin = mound(22.,-13.,28.,14.)
        p[:,0] += side*(-1.5*pad+1.11*cheek-3.92*lip+2.1*chin)
        p[:,1] += 2.74*tip-1.87*pad-1.01*nostril-.26*(y-11.)*lip+1.1*cheek-.87*mouth
        p[:,2] += 3.94*tip+4.22*bridge+3.67*pad-1.89*nostril+1.93*brow+2.5*mound(3.,44.,10.,8.)
        p[:,2] += 4.1*chin-4.28*lip+1.18*mouth+1.39*cheek
        # Keep a short nasal bridge and a rounded septum over the muzzle.
        p[:,2] += 6.7*mound(.0,56.,12.1,13.)+3.8*mound(18.,52.,10.,8.)
        p[:,2] -= 4.9*mound(.0,-11.,32.,16.)+2.4*mound(9.,17.,31.,19.)
        p[:,1] -= 1.57*mound(5.,51.5,11.,7.6)
    elif name=='Angada':
        tip = mound(.0,55.4,12.7,11.6)
        pad = mound(17.,55.,8.3,8.4)
        nostril = mound(13.,51.9,6.1,4.8)
        bridge = mound(.0,69.,13.,16.)
        lip = mound(11.,16.,29.,16.)
        arch = mound(39.,109.,18.,7.4)
        cheek = mound(48.,65.,19.,16.)
        chin = mound(15.,-8.,23.,16.)
        p[:,0] += side*(1.1*chin+1.33*cheek+1.23*pad-.97*lip)
        p[:,1] += 1.87*tip-1.33*pad-1.12*nostril-.157*(y-16.)*lip+.63*cheek+.91*arch
        p[:,2] += 2.61*tip+3.48*pad-1.61*nostril+3.1*bridge+1.57*cheek+2.33*chin-1.56*lip
        p[:,2] += 2.13*mound(4.,46.,11.,8.)
        p[:,2] += 5.6*mound(1.,56.,13.,13.)+1.7*mound(16.,55.,9.,7.3)
        p[:,1] -= 1.1*mound(8.,54.,13.,6.8)
    else:
        muzzle = mound(16.,29.,38.,28.)
        chin = mound(18.,-6.,26.,14.)
        cheek = mound(46.,63.,16.,21.)
        tip = mound(.0,51.,16.,14.)
        pad = mound(19.,52.,7.,10.)
        brow = mound(37.,111.,18.,7.)
        p[:,0] += side*(1.2*chin+1.83*cheek-1.13*tip-1.1*pad)
        p[:,1] += .63*tip-.5*pad+.47*cheek+.447*brow
        p[:,2] += 3.76*muzzle+2.85*chin+2.22*cheek-.96*tip+.65*pad-.53*brow
    if name!='Sugriva':
        # Preserve some thickness under the nostril. The broad nose
        # flattens in profile where the muzzle comes forward.
        h = p[:,1]-51.
        fold = bell(h,11.1)*bell(u,27.4)*front
        p[:,1] += .361*h*fold
        p[:,2] -= 2.71*mound(.0,53.5,14.,8.6)
        p[:,2] += 2.14*mound(.0,64.,13.,11.7)
        # Ease the nasal bridge and fill the sunken line below the septum.
        p[:,2] += 4.41*mound(.0,78.,13.8,13.6)+1.86*mound(.0,42.,13.3,5.7)
    else:
        # Bring the ear slightly forward at the turn of the swept hair.
        helix = ease(u,77.,96.)*ease(y,57.,83.)*ease(z,38.,16.)
        p[:,0] += side*3.7*helix
        p[:,2] += 4.63*helix
        # Keep the two duplicate UV edges under the muzzle on the same
        # gentle throat arc when the beard lifts.
        throat = bell(y+32.,7.)*bell(x,6.1)*bell(z-73.9,8.3)
        p[:,2] -= 12.64*throat
    from kirita import lobe
    return lobe(p,name)*.001


def girdle(M,name):
    """Make room for each oblique as the pelvis turns under the rib cage."""
    from atelier import norm
    pad = {'Vali':.0127,'Sugriva':.0123,'Angada':.0045,'Hanuman':.0093}[name]
    frame = M.j['nodes'][M.nameid('Golden cincture')]
    mesh = M.j['meshes'][frame['mesh']]
    def push(q):
        x,y,z = q.T
        phi = np.arctan2(abs(x),z)
        roll = bell(phi-.907,.366)*ease(y,.021,.087)
        return norm(np.stack([x,np.zeros_like(y),z],1))*roll[:,None]*pad
    for pr in mesh['primitives']:
        at = pr['attributes']
        p,n = [M.arr(at[key]).astype(float) for key in ('POSITION','NORMAL')]
        step = .00023
        gradient = np.stack([(push(p+step*e)-push(p-step*e))/(2.*step) for e in np.eye(3)],1)
        normal = np.linalg.solve(np.eye(3)+gradient,n[:,:,None])[:,:,0]
        M.set(at['POSITION'],p+push(p))
        M.set(at['NORMAL'],norm(normal))
