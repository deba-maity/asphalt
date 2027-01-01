"""Pavilion skyline seen above Mithila's four garden walls."""
from math import pi
from mesh import Part
from palace import (BRONZE, CREAM, DARK, FRIEZE, GOLD, ROOF, ROSE, SAND,
                    arch, canopy, molding, urn)

INDIGO = ('1a6773', 5)
AMBER = ('d5974b', 9)


def high_hall(gable):
    m = Part()
    # Cut through the gallery behind the columns. A second roof course
    # projects beyond the upper storey and remains distinct in silhouette.
    tile = ROOF if gable else INDIGO
    m.box(ROSE, (0,4.67,0), (8.47,11.8,8.47), bevel=.681, lower=.34)
    molding(m,10.538,8.47,8.47,[(FRIEZE,.73,.604),(GOLD,.173,.886)])
    m.box(DARK,(0,13.334,0),(5.216,3.848,5.216))
    for k in range(4):
        with m.place(yaw=k*pi*.5):
            for j in (-1,0,1):
                x=j*2.39
                m.box(DARK,(x,7.04,4.213),(1.716,4.981,.492),bevel=.08)
                m.box(AMBER,(x,6.911,4.488),(1.363,4.367,.118),repeat=1)
                m.box(BRONZE,(x,4.637,4.348),(1.793,.19,.79))
                if j!=1:m.box(AMBER,(x,13.317,2.68),(1.381,3.414,.114))
                with m.place((x,0,3.578)):
                    arch(m,2.397,14.027,1.132,.538,CREAM,3)
                m.profile(SAND,x-1.195,3.58,[(11.397,.31),(11.86,.376),
                          (12.011,.283),(14.109,.207),(14.397,.392)],7)
                for h in (11.963,13.891):
                    m.profile(GOLD,x-1.195,3.58,[(h,.327),(h+.104,.342)],7)
    molding(m,15.243,8.114,8.114,[(BRONZE,.42,.326),(CREAM,.36,.857),(GOLD,.178,1.188)])
    if gable:
        for j in range(4):
            r = 5.002-j*.983
            h = 16.163+j*1.281
            m.profile(tile,0,0,[(h,r,.97),(h+1.176,r-1.173,.731),(h+1.284,r-1.034,.439)],8,
                      phase=pi/8,caps=(j==3))
            m.profile(GOLD,0,0,[(h,r+.03),(h+.147,r-.027)],8,phase=pi/8)
        urn(m,0,20.91,0,3.92)
    else:
        with m.place((0,16.142,0)):
            canopy(m,4.527,5.163,tile,16)
    for i in range(4):
        with m.place(yaw=i*pi*.5):
            with m.place((3.907,16.136,3.907)):
                m.profile(ROSE,0,0,[(0,.603),(.647,.583),(.913,.837)],8)
                with m.place((0,.894,0)):
                    canopy(m,.883,1.121,INDIGO if gable else ROOF,8,True)
    return m


def parts():
    return {"TiledHall":high_hall(True), "PearlDome":high_hall(False)}
