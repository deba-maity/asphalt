"""Fit the musicians' families and the crowds to the new cast proportions.

The figures retain their own features, age, skin tones and silhouettes.
The arm length, head attachment and wrist positions match the group cues.
Apply the same surface map on both sides of every material boundary before
generating either of the two browser meshes.
"""
from study import np, smooth, gauss, warp, PIVOT
from archer import physique
from court_dress import dress
from court_forms import portrait, malini
from planes import sita, lakshmana


# Individual proportions of the seven guest designs. These are templates
# borrowed from the chapter wardrobe, independent of the guest identities.
BODY = ('sita','ketu','janaka','malini','lakshmana','vishvamitra','sita')
FIT = (.939, .984, .941, .91, 1.046, .876, .84)
WIDTH = (1.062,.974,.957,1.018,1.049,1.066,.962)
HEIGHT = (-.023,.03,.015,.018,-.018,-.027,.034)
ANGLE = (-.047,.009,-.02,-.056,-.014,.006,-.021)


def sculpt(kind,mm):
    role=BODY[kind]
    local=mm-PIVOT*1e3
    x,y,z=local.T
    if role in ('sita','malini'):
        muscle=dress(mm,role)-mm
        features=malini(local) if kind==0 else sita(local)
    else:
        muscle=physique(mm,role)-mm
        features=lakshmana(local) if role=='lakshmana' else portrait(local,role)
    blend=smooth(y,-98.,-18.)*(1.-smooth(abs(x),105.,156.))
    jaw=gauss((y-7.)/47.)*smooth(z,-54.,72.)
    b=HEIGHT[kind]
    c=ANGLE[kind]
    head=np.stack((x*(WIDTH[kind]-1.+c*jaw),y*b,(z-15.)*(.31*b-.41*c*jaw)),1)
    q=mm+muscle*FIT[kind]+head*blend[:,None]+features*.814
    if kind in (1,2,4,5):
        # The older head models have a steep brow beside the nose.
        # Lift the root when smiling and settle the outer end of the brow.
        arch=gauss((abs(x)-16.)/14.)*gauss((y-108.)/12.)
        tail=gauss((abs(x)-47.)/13.)*gauss((y-114.)/12.)
        q[:,1]+=(1.73*arch-1.32*tail)*smooth(z,67.,91.)
    if kind in (0,3,6):
        # The distant face is low-poly, so shape the whole eye and cheek
        # together and retain a shared profile at either mesh distance.
        front=smooth(z,48.,85.)*blend
        orbit=gauss((abs(x)-28.)/22.)*gauss((y-81.)/14.)*front
        q[:,0]+=.049*orbit*(x-28.*np.tanh(x/7.))
        q[:,1]+=(.133*(y-81.)+.044*(abs(x)-28.))*orbit
        q[:,2]+=1.67*gauss((y-69.)/13.)*front
        q[:,0]-=np.sign(x)*front*gauss((y-38.)/31.)*smooth(abs(x),24.,53.)*2.92
        q[:,1]+=1.46*gauss((abs(x)-21.)/10.)*gauss((y-25.)/10.)*front
    return q


def fall_of_cloth(p, kind):
    """Fit the guests after posing, including their separate woven belt.

    The coarse and near figures share the same four animation samples.
    Work below the ribs, leaving instruments, eyes and planted feet alone.
    """
    x, y, z = p.T
    short = kind in (4, 5)
    outer = smooth(abs(x), 72., 267.)
    belt = gauss((y - 905.) / 78.)
    seat = smooth(y, 252., 573.) * (1. - smooth(y, 760., 1060.))
    behind = smooth(-z, 9., 194.)
    taper = (.87, .74, .92, .94, .78, .97, .90)[kind]
    rear = (23. * belt + 15. * seat) * behind
    forward = smooth(z, 42., 145.) * seat
    leg = smooth(y, 327. if short else 161., 528.)
    volume = (22. if short else 13.) * leg * (1. - smooth(y, 681., 929.))
    inside = 1. - smooth(abs(x), 352., 500.)
    dx = -np.sign(x) * (outer * volume + 6. * belt * outer)
    dz = rear - 7. * forward + 3. * seat
    q = p + taper * np.stack((dx, .0 * y, dz), 1) * inside[:, None]
    if kind in (0,3,6):
        # Fit the blouse and cloth stack as one. Fade the change in front
        # of the waist to preserve both hand grips and their carried props.
        radius=np.hypot(x,z*.93)
        waist=gauss((y-995.)/135.)*(1.-smooth(radius,215.,286.))
        q[:,0]-=waist*x*(.094 if kind==0 else .109)
        q[:,2]-=waist*z*.053
        # Give the distant heads enough mass to read in procession.
        # The silk over the hair and the swinging earrings follow.
        portrait=smooth(y,1467.,1547.)*(1.-smooth(radius,142.,206.))
        q[:,0]+=portrait*x*(.067 if kind==0 else .094)
        q[:,1]+=portrait*(y-1568.)*.055
        q[:,2]+=portrait*z*.048
    return q


def refit(kind,g):
    g.p,g.n=warp(lambda mm:sculpt(kind,mm),g.p,g.n)
    return g
