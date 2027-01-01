"""A tributary that frames the five figs from above.

Travel is north from the upper woodland through two hairpins, split at
the shingle bar, then down a short gravel lip to the Godavari. The small
mouth meets the river below its moving surface, just off the stone stair.
"""
from math import cos, dist, sin
from random import Random

from forestpass import joint
from mesh import Part, add, tint
from palace_garden import smooth
from rivers import stone, tuft, rush
from woodland import ginger, fern

RUST = ('825c40',14)
BROWN = ('715642',14)
SILT = ('8e714f',14)
CLAY = ('a5825b',14)
MOSS = ('626434',14)
GREEN = ('555d35',14)
LIP = ('725449',14)
BASALT = ('605751',14)
COURSE = [
    (-15.661,31.21,.34),(-14.826,29.841,1.413),(-13.066,26.317,1.823),
    (-11.637,21.341,1.471),(-12.841,16.796,1.144),(-16.317,13.573,1.711),
    (-20.887,9.694,1.329),(-21.641,5.983,1.017),(-21.013,1.476,1.419),
    (-22.976,-2.971,1.681),(-23.841,-6.368,1.487),(-22.711,-10.812,1.316),
    (-19.476,-14.734,1.103),(-20.836,-18.941,1.31),(-21.311,-23.386,1.446),
    (-19.066,-27.627,2.361),(-18.211,-31.028,2.846),(-18.612,-34.574,2.104),
    (-17.647,-37.11,1.677),(-13.538,-40.626,1.493),(-11.717,-43.541,1.274),
    (-12.176,-46.681,1.177),(-14.944,-50.11,1.313),(-16.841,-53.641,1.514),
    (-16.266,-56.338,1.761),(-15.91,-57.971,1.884),(-15.847,-59.431,2.27)]


def surface(z):
    t = max(.0,min(1.,(-57.989-z)/1.146))
    return .046+.103*(z+58.)/90.-.332*t*t


def stonebar(m,rng):
    # Lower armour courses merge into the riverbed. A few worn stones
    # show through as a second, narrow thread beside the main course.
    for i in range(12):
        t = i/11
        x,z = -18.242+.392*sin(3.141*t),-26.814-7.986*t
        width = .124+.881*sin(3.1415*t)**.67
        height = .173+.267*sin(3.137*t)
        joint(m,rng,(x,-.094,z),width,height,.776,2.719*i,
              RUST if i%3 else MOSS,small=True)
        for k in range(3):
            w = rng.uniform(.069,.271)
            stone(m,rng,(x+width*cos(2.193*k),.061,z+.239*sin(2.913*k)),
                  (1.137*w,w*.763,w),6)
        if i%2:rush(m,(x,.192,z),.941,i*2.47,False)
        else:tuft(m,rng,(x,.129,z),.627,9)


def stream():
    bed,water = Part(),Part()
    rng = Random(7286)
    nodes = smooth(COURSE,8)
    length = .0
    old = [[],[]]
    prev = []
    for i,(x,z,w) in enumerate(nodes):
        if i:length += dist(nodes[i-1][:2],nodes[i][:2])
        y = surface(z)
        banks = []
        for j,side in enumerate((-1,1)):
            radius = w*(1.+.081*sin(z*1.473+j)+.033*sin(3.914*z+side*1.784))
            rim = x+radius*side
            banks.append(rim+side*.091)
            lip = .106+.038*cos(2.117*z+j)
            spread = .981+.23*sin(1.813*z+j*.481)
            y0 = min(-.088,y-.16)
            cx = rim
            edge = [(cx-.347*side,y-.061,z),(cx-.113*side,y-.033,z),
                    (cx+.017*side,y+lip*.386,z),
                    (cx+.171*spread*side,y+lip,z),(cx+.513*spread*side,y+.086,z),
                    (cx+.963*spread*side,y*.411,z),(cx+1.428*spread*side,y0,z)]
            if i:
                for k,dye in enumerate((BROWN,SILT,CLAY,LIP,GREEN,MOSS)):
                    colour_scale = [.359,.531,.751,.827,.961,.777,.423]
                    colour = tint(dye,.967+.103*sin(z*3.141+side*2.041+k))
                    bed.face(colour,[old[j][k],old[j][k+1],edge[k+1],edge[k]],
                             shade=(*colour_scale[k:k+2],*colour_scale[k:k+2][::-1]),
                             reverse=side<0)
            old[j] = edge
            if i%6==j and -58.41<z<30.311:
                sx = rim+side*rng.uniform(-.327,.336)
                size = rng.uniform(.139,.439)
                stone(bed,rng,(sx,y-.057,z),(.85*size,.731*size,size*1.293),6)
                if i%12==j:
                    tuft(bed,rng,(rim+.331*side,y+.063,z),rng.uniform(.176,.471),7)
                if i%24==j:rush(bed,(rim+.151*side,y+.039,z),.661+.237*sin(i),i*2.39,False)
            if i%32==j and -57.81<z<30.:
                if i%3:fern(bed,(rim+.283*side,y+.061,z),.871,.713*i,False)
                else:ginger(bed,(rim+.551*side,y+.036,z),.861,.619*i,False)
        row = []
        for k in range(7):
            t = k/6
            q = banks[0]*(1.-t)+banks[1]*t
            row.append(((q,y+.006*sin(z*4.31+k*2.17),z),(length,t)))
        if prev:
            for k in range(6):
                xyz,uv = zip(prev[k],prev[k+1],row[k+1],row[k])
                water.face(('5e968c',0),xyz,uv=uv,normals=[(0,1,0)]*4)
        prev = row
    stonebar(bed,rng)
    # A short broken sill closes the headwater. The last downstream
    # cross-section stays under the Godavari even at minimum swell.
    for j in range(7):
        p = (-15.661+.541*(j-3),.0,30.984+.347*sin(2.4*j))
        stone(bed,rng,p,(.711,.651,.974),7)
        tuft(bed,rng,add(p,(.0,.314,-.146)),.71,7)
    return bed,water
