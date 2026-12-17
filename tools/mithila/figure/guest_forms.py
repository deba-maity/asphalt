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
    return q


def refit(kind,g):
    g.p,g.n=warp(lambda mm:sculpt(kind,mm),g.p,g.n)
    return g
