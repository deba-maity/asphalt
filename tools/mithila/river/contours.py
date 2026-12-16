"""Small-scale modelling for the road and wedding Rama.

All features use the same space as the neutral scan. Expression deltas
inherit each change without breaking the seam at the cervical collar.
"""
import numpy as np


def ramp(x,a,b):
    t = np.clip((x-a)/(b-a),0.,1.)
    return t*t*(3.-2.*t)


def features(pos):
    # Millimetres. Keep the vertex ring below the mandible untouched.
    p = pos.copy()*1000.
    x,y,z = p.T.copy()
    u = abs(x)

    def oval(centre, radius, power=2):
        return np.exp(-abs((u-centre[0])/radius[0])**power
                      -abs((y-centre[1])/radius[1])**power)

    front = ramp(z,52.,95.)
    muzzle = ramp(z,88.,116.)
    # A slimmer bridge with a softer break above the tip. The alae step
    # out from the central cartilage instead of forming one flat wedge.
    p[:,0] -= x*(.049*oval((0,76),(16,23))+.051*oval((0,48),(19,12)))*muzzle
    p[:,2] -= 1.57*oval((0,51),(13,14))*muzzle
    p[:,1] += 1.46*oval((0,47),(16,13))*ramp(z,106.,136.)
    p[:,2] += .95*oval((13.8,51.),(4.,7.5))*muzzle
    p[:,2] -= 1.39*oval((16.7,49.),(3.,8.))*muzzle
    # Philtrum and a pair of rounded lip volumes. Lift the lip margin
    # beneath the vertical ridges and preserve its contact at the centre.
    p[:,2] += (.86*oval((4.4,37.),(2.2,5.))-.58*oval((0.,37.),(2.8,5.)))*muzzle
    p[:,2] += (.92*oval((8.,31.),(9.4,2.7)) + 1.73*oval((3.,20.6),(12.,4.2)))*muzzle
    p[:,1] += (.62*oval((6.9,33.),(6.,3.))-.55*oval((4.,20.),(10.,2.9)))*muzzle
    p[:,2] -= .85*oval((0.,12.),(16.,4.))*muzzle
    # Slightly soften the consistently smiling outer corners.
    p[:,1] -= 2.71*oval((23.,28.),(11.,10.))*front
    p[:,1] += 1.13*oval((6.8,25.),(4.6,6.1))*muzzle
    # Preserve the angle in the illustration without a pointed chin.
    jaw = ramp(y,-10.,0.)*front
    p[:,0] += np.sign(x)*.93*oval((23.,3.),(10.,11.))*jaw
    p[:,2] += 1.15*oval((7.,3.),(14.,8.))*jaw
    p[:,2] -= .87*oval((32.,31.),(13.,10.))*front
    # Narrow shadow between the plane of the cheek and the lower lid.
    p[:,2] += 1.25*oval((43.,68.),(14.,11.))*front
    p[:,2] -= .63*oval((29.,78.),(15.,4.5))*front
    return p*.001


def expression(name, points, motion):
    x,y,z = (points*1000.).T
    side = abs(x)
    gain = ramp(z,90.,108.)*(1.-ramp(side,22.,36.))
    rim = gain * ramp(y,26.,29.) * (1.-ramp(y,34.,43.))
    philtrum = rim * (1.-ramp(side,11.,21.))
    moved = motion.copy()
    if name.startswith('Mouth'):
        angle = ramp(side,8.,19.)*(1.-ramp(side,25.,39.))*ramp(z,91.,104.)
        angle *= np.exp(-((y-25.)/9.)**2)
        moved[:,1] -= angle*(.00112+.00157*ramp(-motion[:,1],.001,.009))
    if name in ('Mouth10','Mouth13','Mouth04','Mouth06','Mouth07','Mouth08'):
        # The teeth become visible after the upper lip rolls up, well
        # before the lower jaw reaches its greatest displacement.
        opening = {'Mouth10':1.,'Mouth13':.72,'Mouth04':.62}.get(name,.40)
        moved[:,1] += .00155*rim*opening
        moved[:,2] += .00082*philtrum*opening
    if name in ('Mouth11','Mouth12','Mouth14'):
        moved[:,2] += .0019*gain*np.exp(-((y-26.)/8.)**2)
    if name in ('Welcome','Smile','Notice'):
        cheek = np.exp(-((side-38.)/19.)**2-((y-61.)/19.)**2)*ramp(z,60.,98.)
        moved[:,1] += .00138*cheek
        moved[:,2] += .00065*cheek
    return moved


def brow_colour(x, y, arc, flow, runs):
    """Break the solid arc into tapering hairs growing towards the temple."""
    s = abs(x)*1000.
    t = (y-arc)*1000.
    angle = .22+1.7*ramp(s,13.,41.)-.22*np.cos(.4*s)
    stroke = s-t*angle-.055*t*t+.19*np.sin(1.01*t+21.*s)
    # Vary the root spacing and direction through the arch.
    strand = .37*np.sin(7.67*stroke+.38*t)+.42*np.cos(stroke*3.04+.15*s)
    strand += .21*np.sin(4.93*stroke+1.4*np.sin(2.14*stroke))
    rim = np.abs(flow-.045*np.sin(s*.72))
    foundation = .72*(1.-ramp(rim,.39,1.26))
    fibre = (1.-ramp(rim+.20*strand,.72,1.23)) * ramp(strand,-.48,.23)
    ink = np.minimum(.985,foundation+.82*fibre)*runs
    colour = [34.,22.,18.]+(8.*strand+3.4*np.sin(s*2.03+t*.91))[:,None]*[1.,.73,.62]
    return ink,colour


def detail(points,colour,grain):
    """Light variations in the vermilion, alar margin and orbital folds."""
    x,y,z = (points*1000.).T
    s = abs(x)
    front = ramp(z,68.,95.)
    def oval(centre,radius):
        return np.exp(-((s-centre[0])/radius[0])**2-((y-centre[1])/radius[1])**2)
    # Gentle warm and cool zones, registered in 3D on both sides of the seam.
    cheek = oval((44.,66.),(16.,15.))*front
    tip = oval((8.,53.),(14.,11.))*front
    eye = oval((28.,80.),(14.,6.))*front
    edge = oval((37.,76.),(14.,3.6))*front
    colour += (cheek+.77*tip)[:,None]*[6.,-2.,1.]
    colour += eye[:,None]*[-6.,-6.,-1.]
    colour += edge[:,None]*[3.,1.,-1.5]
    lip = ramp(z,95.,109.)*(1.-ramp(s,18.,27.))
    middle = 26.35+.9*np.cos(s*.33)-.068*s
    lower = np.exp(-((y-middle+3.4)/3.65)**2)*lip
    upper = np.exp(-((y-middle-3.48)/3.08)**2)*lip
    crest = np.exp(-((y-middle+4.4)/1.45)**2)*lip
    ridges = .58*np.sin(x*5.4+1.1*np.sin(x*1.5+y*.37))+.42*np.sin(x*3.77+.17*y)
    colour += upper[:,None]*[-11.,-16.,-6.]+lower[:,None]*[6.,-7.,1.]
    colour += (crest*(9.+4.*ridges)+lower*4.*ridges)[:,None]*[1.,.79,.69]
    # A few natural variations at the nose and philtrum survive distant mips.
    colour += (oval((11.,51.),(5.,2.75))*front)[:,None]*[-20.,-13.,-9.]
    colour += (oval((3.,36.),(2.,4.))*front)[:,None]*[4.,2.,1.]
    diffuse = ramp(y,2.,38.)*ramp(z,10.,73.)*(1.-ramp(y,115.,136.))
    colour += diffuse[:,None]*np.clip(.18*grain,-3.,3.)
    return colour
