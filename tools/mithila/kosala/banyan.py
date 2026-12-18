"""The raised root system of Shyama, rooted in the Yamuna bank."""
from kiln import *


def make():
    r=random.Random(32970)
    m=Mesh('shyama')
    bark=['695337','584434','896346','63402c']
    # Join the multiple aerial stems into the buttress at the foot.
    rows=[(-.08,1.42),(.13,1.24),(.46,1.064),(.83,.966),(1.31,.92),
          (1.84,.899),(2.41,.871),(2.96,.802),(3.72,.671),(4.48,.489),
          (5.09,.408),(6.53,.146)]
    def point(y,radius,a):
        d=radius*(1.+.042*sin(9*a+.541*y)+.011*sin(23*a-.446*y)+.047*cos(7*a-y*.278))
        return (cos(a)*d,y,sin(a)*d)
    m.grid([[point(y,d,a) for a in np.linspace(0,tau,65)] for y,d in rows],bark[1],1,True,True)
    for i in range(37):
        a=tau*i/37
        thread=[point(y,d*.984,a+.083*sin(.913*y)) for y,d in rows]
        m.cable(thread,r.uniform(.032,.092),r.choice(bark),7,1)
    for i in range(19):
        a=i*tau/19
        if cos(a)>.56:continue
        dest=r.uniform(1.99,4.67)
        limb=[point(2.84*(1-t)**3-.063,.882+t*t*(dest-.892),a+.149*sin(6.*t+i)) for t in np.linspace(0,1,13)]
        m.cable(limb,r.uniform(.107,.165),r.choice(bark),9,1)
    for i in range(14):
        a=r.uniform(.89,tau-.953)
        d=r.uniform(1.43,4.94)
        thick=r.uniform(.047,.231)
        top=r.uniform(5.33,7.78)
        station=point(top,d*.94,a)
        m.beam(point(top+.411,.11,a),station,thick*1.15,r.choice(bark),thick*.82,9,1)
        for j in range(r.randint(3,6)):
            size=thick if j==0 else r.uniform(.017,.041)
            length=top+.18 if j==0 else r.uniform(1.24,top+.16)
            offset=r.uniform(-.084,.084) if j else 0.
            stem=[point(top-length*t,d*.94+.121*sin(3.18*t+i)+j*.043,
                 a+t*offset+.026*sin(7.*t+j)) for t in np.linspace(0,1,13)]
            m.cable(stem,size,r.choice(bark),9 if j==0 else 5,1)
        # A few hanging figs break up the plane of vertical roots.
        for j in range(6):
            fruit=point(r.uniform(2.,4.31),d*.94+.127,a+r.uniform(-.034,.034))
            m.bulb(fruit,(.053,.059,.053),r.choice(['cf733e','a54635','b8a241']),0,6,5)
