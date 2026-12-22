"""Subtle daylight definition on Vaidehi's rigged lower face.

Sample once from the unposed Blender grid. Add this rest displacement
to the fitted skin before normals are built, carrying the existing
expression displacements intact. Axes returned are x, up, forward in mm.
"""
import numpy as np


def _ease(x, a, b):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def _pad(x, width):
    return np.exp(-(x/width)**2)


def lower_face(p, q, theta):
    x, depth, h = np.asarray(p, dtype=float).T
    a = np.abs(x)
    cheek = (_ease(depth, 15., 56.)*_ease(h, -9., -26.)
             *_ease(a, 17., 31.))
    # The costume fit sets the outer cheek behind the front mask. Roll
    # the side planes gently forward and taper the lower jaw into the chin.
    malar = _pad(a-35., 17.)*_pad(h+27., 16.)
    flank = _pad(a-46., 14.)*_pad(h+51., 25.)
    jaw = _pad(h+60., 20.)*_ease(a, 22., 46.)
    side = _ease(depth, -15., 20.)*_ease(h, -24., -45.)
    lateral = -1.44*np.sign(x)*jaw*side
    lift = .48*malar*cheek + .68*jaw*side
    forward = (1.66*malar + 1.00*flank)*cheek

    # Along the doubled oral loop use the grid parameters, so the two
    # surfaces meet exactly even at the welded ends of the smile.
    span = 53.24762718*np.abs(np.sin(theta))
    v = q+61.
    oral = (_ease(np.cos(theta), .46, .75)*_ease(span, 25., 14.)
            *_ease(np.abs(v), 18., 12.))
    bow = _pad(span-5.4, 4.3)
    dome = _pad(span, 12.)
    lift += oral*(.71*bow*_pad(v-6., 4.2) - .60*dome*_pad(v+6., 4.9))
    forward += oral*((.45*dome+.67*bow)*_pad(v-3.4, 4.8)
                     + .87*dome*_pad(v+4.6, 4.1))

    # Under the lower lip form a shallow fold and a rounded chin pad.
    fold = _pad(h+70., 4.7)
    tip = _pad(h+83., 6.8)
    forward += .48*(tip-fold)*_pad(a, 16.)*_ease(depth, 60., 78.)*_ease(h, -53., -64.)
    return np.column_stack([lateral, lift, forward])
