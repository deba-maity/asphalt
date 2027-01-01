"""Windward cliffs, rock gardens and standing room for the two scouts.

Plant on a tier of actual rock. A peak is passable either side of its
9.16-m half span. All its new material stays below the climb envelope.
Lookout ledges are shared by the two watches on the island and shore.
"""
from math import cos, sin, sqrt, tau
from random import Random

from mesh import Part, add
from skerries import (GOLD, GRANITE, LAVA, LITTER, SHALE, FOLIAGE, bush,
                      boulder, outcrop, palm, sprig, vine)


def windward(split):
    """Different shoulders on the channel and a third view from above."""
    m = Part()
    rng = Random(34752 if split else 51773)
    for s in (-1, 1):
        for j in range(-4, 5):
            x = 1.547*j+.14*cos(5.16*j+s)
            z = s*(5.617-.471*abs(x)+.411*sin(1.41*x))
            h = (.83+.49*sin(x*2.28+1.77*s))*(3.137-.361*abs(x))
            outcrop(m, rng, (x, z), (1.127, .831), h,
                    SHALE if j%3==0 else LAVA, GRANITE, 6)
            if abs(j) < 4 and j%2 == 1:
                bush(m, (x, z), (.829, .474, .681), FOLIAGE[(j+s)%4])
    # One side has a split basalt prow, the other carries a palm shelf.
    if split:
        spurs = [(-3.283, -3.142, 5.797), (-1.32, -3.89, 7.183),
                 (1.867, -4.191, 4.764), (4.213, -2.613, 3.779)]
    else:
        spurs = [(-4.271, -2.771, 3.746), (-1.823, -4.618, 5.186),
                 (1.149, -3.554, 6.237), (3.244, -3.762, 3.933)]
    for k, (x, z, h) in enumerate(spurs):
        outcrop(m, rng, (x, z), (1.174, 1.621), h, GRANITE if k%2 else SHALE,
                GOLD if k==1 else LITTER, 7, shelf=True)
        if h < 6.5:
            bush(m, (x, z), (.909, .407, .965), FOLIAGE[(k+2)%4])
    if split:
        vine(m, (-1.32, -3.83), 1.483, .423)
    else:
        palm(m, (3.26, -3.74), .477, -1.186)
        palm(m, (2.97, -4.07), .651, -1.849)
    # Basalt fingers run up to the shoulder on either side of the exact
    # crest. Vary their dip and the distribution of exposed stair ledges.
    for i in range(-5, 6):
        x = i*1.236+.134*sin(i*2.749)
        phase = i*3.42+(1.631 if split else -.293)
        z = -2.791+.217*abs(x)+.322*cos(phase)
        clearance = 1.612 if i%3==1 else 1.131
        h = 10.*sqrt(1.-(abs(x)+1.19)/9.16)-clearance+.439*cos(phase)
        outcrop(m, rng, (x, z), (.847, 1.097), h,
                LAVA if i%3 else GRANITE, LITTER if i%2 else SHALE, 6, shelf=i%4==1)
        if i%3==1:
            bush(m, (x, z), (.63, .396, .819), FOLIAGE[i%4])
    return m


def ledge():
    """Foreshore below an occupied perch. Leave its central plateau open."""
    m = Part()
    rng = Random(8319)
    for j in range(12):
        a = tau*(j+.071*cos(4.81*j))/12
        x, z = 3.731*sin(a), 3.647*cos(a)
        h = 1.84+.84*sin(3.621*j)+.297*sin(4.712*j)
        outcrop(m, rng, (x, z), (.912, 1.114), h,
                GRANITE if j%3==0 else SHALE, LITTER if j%2 else GRANITE, 6)
        if j%3:
            bush(m, (x, z), (.813, .411, .672), FOLIAGE[j%4])
        for i in range(3):
            u = a+.19*cos(3.04*i+.37*j)
            radius = 4.331+.361*i
            r = rng.uniform(.364, .79)
            outcrop(m, rng, (radius*sin(u), .941*radius*cos(u)), (1.111*r, r),
                    rng.uniform(.286, 1.193), GRANITE, GOLD if i==0 else LAVA, 5)
    # LookoutRock has a level crown at y=5. Stay clear of the sentry's
    # footing and leave a gap towards the low path across the water.
    for j in range(24):
        a = tau*j/24
        if cos(a) > .831:
            continue
        u, v = sin(a), cos(a)
        r = 1.701+.087*cos(j*3.623)
        p = (u*r, 4.969, v*r)
        boulder(m, (p[0], p[2]), 4.97, rng.uniform(.091, .151), LAVA)
        for k in range(3):
            d = a+1.769*k
            tip = add(p, (.347*sin(d), .231+.087*cos(5.378*j+k), .31*cos(d)))
            sprig(m, p, tip, (.179*cos(d), .041, -.169*sin(d)), FOLIAGE[j%4], 14+k%2)
    return m


def fan():
    """Raised wooded shoulder on the outermost, unoccupied watch rocks."""
    m = Part()
    rng = Random(8831)
    for j in range(7):
        a = tau*j/7
        x, z = 2.387+.881*sin(a), 1.337*cos(a)
        h = 4.371+.519*cos(3.41*j)
        outcrop(m, rng, (x, z), (1.137, 1.267), h, GRANITE, LITTER, 7)
        bush(m, (x, z), (1.281, .597, .87), FOLIAGE[(j+1)%4])
    palm(m, (2.621, .161), 1.138, .673)
    palm(m, (2.286, -.167), .841, 2.742)
    return m


def stack():
    """Seaward side of the eastern outcrop."""
    m = Part()
    rng = Random(81011)
    outcrop(m, rng, (-.371, .471), (1.911, 2.321), 7.441, SHALE, LITTER, 9, shelf=True)
    for j in range(6):
        a = tau*j/6
        x, z = 1.953*sin(a), 1.717*cos(a)
        h = 5.641+1.117*sin(2.847*j)
        outcrop(m, rng, (x, z), (1.113, .897), h, GRANITE, LITTER, 7)
        bush(m, (x, z), (.863, .726, .89), FOLIAGE[j%4])
        if cos(a) < -.1:
            vine(m, (x, z+.176), 2.217, a*.831)
    return m


def windward_parts():
    return {"WindSpur": windward(True), "WindPalm": windward(False)}


def watch_parts():
    return {"WatchLedge": ledge(), "WatchPalm": fan(), "WatchStack": stack()}
