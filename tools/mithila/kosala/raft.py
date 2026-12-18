"""Felled timber, rollers and bindings for the Yamuna raft."""
from kiln import *


def fittings():
    # Split out individual trunks for assembly. Their dimensions, colour
    # order and binding positions match the finished craft.
    shades=['91653b','b3793d','795036','895a36','936339']
    m=Mesh('raft')
    beams=Mesh('crossbars')
    for i in range(5):
        unit=Mesh('trunk_'+str(i))
        colour=shades[i]
        for shape in [unit]:
            shape.beam((0.,0.,-2.478),(0.,0.,2.478),.108,colour,.102,12)
            for side in [-1.,1.]:
                shape.beam((0.,0.,2.478*side),(0.,0.,2.485*side),.085,'d3a168',.087,10)
            for a in [.31,1.38,2.829,5.112]:
                shape.cable([(.105*cos(a+t*.09),.106*sin(a+t*.09),t) for t in [-2.32,-1.81,-.21,.231,1.38,2.301]],.005,'664425',4,1)
    for i in range(13):
        x=(i-6)*.204
        length=2.5+.127*sin(i*14.81+.27)
        for part in Mesh.all['trunk_'+str(i%5)].points:
            p=part.copy()
            p[:,0]+=x
            p[:,2]*=length/2.478
            m.points.append(p)
        unit=Mesh.all['trunk_'+str(i%5)]
        m.faces.extend([tuple(j+m.index for j in face) for face in unit.faces])
        m.index+=unit.index
    loose=Mesh('cross_poles')
    knot=Mesh('binding')
    for z in [-.105,.105]:
        for offset in [-.011,.022]:
            knot.cable([(offset+.085*cos(a),.038+.184*cos(a),z+.136*sin(a)) for a in np.linspace(0,tau,13)],.016,cream,5)
    for side in [-1.,1.]:
        for z in [1.79*side,2.*side]:
            loose.beam((-1.44,.15,z),(1.44,.15,z),.061,umber)
            beams.beam((-1.44,.15,z),(1.44,.15,z),.061,umber)
            for i in range(-3,4):
                for offset in [-.011,.022]:
                    beams.cable([(i*.401+offset+.085*cos(a),.038+.184*cos(a),z+.136*sin(a)) for a in np.linspace(0,tau,13)],.016,cream,5)
    m=Mesh('runner_pole')
    m.beam((-1.542,.0,.0),(1.542,.0,.0),.087,'724025',.087,12)
    for side in [-1.,1.]:
        m.beam((1.542*side,0,0),(1.552*side,0,0),.072,'e3bc8b',.073,9)
    m=Mesh('drawbar')
    m.beam((-1.277,.0,.0),(1.277,.0,.0),.052,oak,.046,12)
    for side in [-1.,1.]:
        for i in range(5):
            x=side*(1.115+.024*i)
            m.cable([(x,.054*cos(a),.054*sin(a)) for a in np.linspace(0,tau,11)],.014,'d5b97a',5)
    m=Mesh('fibre')
    m.beam((.0,.0,.0),(.0,.0,1.),.027,'d1a569',.027,7)
    m=Mesh('rush_mat')
    for j in range(9):
        z=j*.072
        m.beam((-.473,.0,z),(.451,.0,z),.037,'a98045',.037,6)
    for x in [-.31,.31]:m.beam((x,.036,-.026),(x,.036,.609),.018,cream,.016,5)
