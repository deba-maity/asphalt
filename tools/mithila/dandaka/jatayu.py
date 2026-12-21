"""Jatayu as an aged raptor. Separate bill, head, neck and folding wings."""
from math import sin, cos, pi
from random import Random

import numpy as np

from sculpt import V, O, X, Y, Z, TAU, unit, rgb, Mesh, write

rng = Random(3815)


def blade(p, q, face, width, arc=.32, steps=5):
    d = q - p
    side = unit(np.cross(d, face))
    face = unit(np.cross(side, d))
    u = np.array([[-1.,0.,1.]])[:,:,None]
    t = np.linspace(.0,1.,steps+1)[:,None,None]
    wide = width*(np.sin(pi*(.085+t*.89))**.57)*(.88+.24*t)
    bend = arc*np.sin(t*pi)*width + width*(.21-.35*np.abs(u))*np.sin(t*pi)**.51
    return p + t*d + wide*side*u + face*bend


def plume(mesh, form, color, air=None, steps=5, rim=1., length=.99):
    points = blade(*form, steps=steps)
    opened = blade(*air, steps=steps) if air else None
    uv = np.stack(np.meshgrid(np.linspace(.006,.994,3),np.linspace(0.,length,steps+1)),axis=-1)
    t = uv[...,1:2]
    light = (.71+.29*np.sqrt(t))*(.967+.028*uv[...,:1])
    light[-1] *= rim
    mesh.sheet(points, rgb(color)*light*rng.uniform(.89,1.105), uv, opened)


def mantle(torso):
    torso.pipe([(0.,-.365,-.85,.027,.034),(0.,-.19,-.536,.215,.234),(0.,-.042,-.18,.291,.344),
                (0.,.006,.13,.33,.406),(0.,.153,.315,.247,.263),(0.,.246,.478,.097,.075)],
               "583e31",segments=24)
    # Contour feathers wrap toward the tail. Pale-stemmed chest darkens
    # toward the flanks, with the last row nearly black.
    for row in range(8):
        n = 10 + (row % 2)
        t = row/7
        for j in range(-n//2,n//2+1):
            phi = j*2.76/n + rng.uniform(-.036,.036)
            normal = V(sin(phi),.24,cos(phi))
            p = V(.31*sin(phi)*(1-.6*t**3),.29-.623*t,.047+.371*cos(phi)-.173*t)
            q = p+V(.053*sin(phi),-.15-.087*rng.random(),.121*cos(phi)-.214*t)
            ink = (1.-t)*rgb("af774e")+t*rgb("53362d")
            plume(torso,(p,q,normal,.074+.024*t,.62),ink,rim=1.17)
    # Tail fan, upper and lower coverts.
    for i in range(-6,7):
        plume(torso,(V(.024*i,-.198,-.29),V(.062*i,-.47,-1.307+.0043*i*i),Y,.083),
              "463937",steps=9,rim=1.39)
        plume(torso,(V(.029*i,.06,-.27),V(.043*i,-.239,-.88+.004*i*i),Y,.081),
              "6f4a35",rim=1.19)
    for row in range(4):
        for i in range(-4,5):
            plume(torso,(V(.042*i,.402-.116*row,.17-.216*row),V(.061*i,.205-.117*row,-.23-.214*row),
                          Y,.076,.44),"73513a",rim=1.11)


def neck_beard(neck):
    neck.pipe([(0.,-.143,-.08,.216,.22),(0.,.024,.031,.217,.23),
               (0.,.224,.102,.176,.16),(0.,.337,.152,.141,.16)],"ead9b7",hint=Z,segments=19)
    for row in range(5):
        for i in range(23):
            a = (i+.5*(row%2))*TAU/23
            n = V(sin(a),0.,cos(a))
            p = V(0.,.295-.087*row,.115-.032*row)+n*(.148+.013*row)
            q = p + n*(.051+.018*row)-Y*rng.uniform(.181,.246)-Z*.066
            plume(neck,(p,q,n,.054+.003*row,.57),["faeed9","efe4c9","f6e8cf","dfc7aa","975d39"][row],rim=1.035)


def head_and_bill(head, jaw):
    head.pipe([(0.,.04,-.26,.005,.025),(0.,.058,-.198,.115,.119),
               (0.,.066,-.071,.172,.169),(0.,.055,.104,.154,.132),
               (0.,.031,.174,.116,.107),(0.,.027,.218,.079,.071)],
              "ebdcc7",segments=22)
    for row in range(5):
        for j in range(-9,10):
            a = j*.158 + .07*(row%2)
            n = V(sin(a),cos(a),.0)
            p = V(0.,.076,.157-.07*row)+n*(.126+.03*sin(.75*row))
            q = p-Z*(.105+.04*rng.random())-Y*(.044+.005*row)+n*(.042 if row<3 else .003)
            plume(head,(p,q,n,.036,.5),"f2e6ce" if row<3 else "e1cbaa",steps=4)
    head.pipe([(0.,.006,.059,.116,.056),(0.,.021,.161,.113,.071),
               (0.,.046,.231,.085,.067),(0.,.049,.302,.062,.064),
               (0.,.013,.365,.044,.054),(0.,-.051,.382,.024,.026),
               (0.,-.098,.364,.002,.001)],
              lambda f:rgb("e4a13c")*(1-f**2)+rgb("201915")*f**2,hint=X,segments=18)
    # A waxy yellow cere and sickle tip set against the dark gape.
    head.pipe([(0.,.015,.158,.108,.062),(0.,.031,.188,.102,.078),
               (0.,.058,.223,.087,.065),(0.,.075,.262,.067,.041)],
              "d9a841",steps=3)
    jaw.pipe([(0.,.002,-.028,.095,.006),(0.,-.032,.041,.097,.036),
              (0.,-.035,.157,.056,.02),(0.,-.019,.243,.002,.002)],"c9873c")
    jaw.oval(V(0.,-.003,.076),V(.077,.009,.143),"4b2920",9)
    for s in (-1,1):
        # Socket, iris and catchlight sit along an oblique sightline.
        eye = V(s*.136,.084,.104)
        n = unit(V(s*.83,.015,.61))
        for push, width, height, depth, color, gloss in [
             (.001,.077,.05,.017,"745039",False),(.012,.055,.044,.019,"34211b",False),
             (.022,.048,.034,.016,"171210",True),(.029,.032,.031,.013,"c28a36",True),
             (.037,.021,.021,.008,"160f0b",True)]:
            head.oval(eye+n*push,V(width,height,depth),color,9,n,uv=(3. if gloss else 2.,0.))
        head.oval(eye+n*.044+Y*.011+Z*.007,V(.005,.004,.005),"fffdf1",6,n,uv=(4.,0.))
        head.pipe([(s*.075,.128,.198,.009),(s*.108,.121,.174,.027),
                   (s*.159,.138,.115,.031),(s*.173,.131,.006,.007)],"dfc296",steps=4)
        head.oval(V(s*.083,.065,.239),V(.019,.009,.007),"4e3122",8,V(s*.88,.06,.33))
        head.pipe([(s*.14,.027,.095,.007),(s*.101,-.015,.169,.006),
                   (s*.074,-.012,.277,.005),(s*.03,-.023,.357,.002)],"351b16")
        for row in range(4):
            for i in range(7):
                a = (i-3)*.017
                p = V(s*(.127+.024*row/4),.026+a,.13-.063*row)
                q = p+V(s*.037,-.136,-.099+.016*rng.random())
                plume(head,(p,q,s*X,.024,.36),"cfb797" if row<2 else "f1dfc1",steps=4)

def feet(legs):
    for sign in (-1,1):
        p = X*.159*sign
        legs.oval(p+V(0.,-.328,-.02),V(.152,.127,.213),"603f2c",11,Y,hint=Z)
        for i in range(12):
            n = V(sin(TAU*i/12),0.,cos(TAU*i/12))
            plume(legs,(p+n*.12-Y*.28,p+n*.126-Y*rng.uniform(.476,.544),n,.06),"765136")
        legs.pipe([(*p[:1],-.391,-.05,.066),(*p[:1],-.548,.004,.049),
                   (*p[:1],-.685,.125,.04),(*p[:1],-.734,.164,.065)],"aa7939",hint=X,steps=4)
        for i in range(8):
            legs.oval(p+V(.0,-.527-.024*i,.028+.019*i),V(.036,.023,.017),"cea24e",6)
        for toe, axis in enumerate([V(.104,0.,.169),V(.019,0.,.219),V(-.096,0.,.172),V(0.,0.,-.16)]):
            base = p+V(.0,-.731,.15)
            h = unit(axis)
            tip = base+axis
            legs.pipe([(*base,.039),(*(base+axis*.59-Y*.009),.028),(*tip,.023)],"ba8537",hint=Y,segments=7)
            for i in range(4):
                legs.oval(base+axis*(.21+.179*i)+Y*.007,V(.028,.023,.025),"ddb061",5,h)
            legs.pipe([(*tip,.029),(*(tip+h*.048-Y*.021),.018),(*(tip+h*.072-Y*.079),.001)],
                      "2e2420",hint=X,segments=7,steps=3)


def wing(m, s):
    def from_joint(x,y,z):
        return V(s*x,y,z)-m.relative

    # The endpoints of the same 11 primaries fan across the horizon.
    for row in range(5):
        feathers = [24,24,24,21,20][row]
        for i in range(feathers):
            t = i/(feathers-1)
            fan = t**2
            base = from_joint(.238+.118*sin(pi*t),.238-.249*t+.02*row,-.17+.229*t+.073*row)
            tip = from_joint(.231+.133*t+.029*sin(row*.7),-.226-.381*t+.049*row,
                             -1.198+.76*t+.187*row)
            base += V(s*.017*row,.016*row,.0)
            tip += V(s*.024*row,.013*row,.019*rng.random())
            if row==4:
                base = from_joint(.174+.117*t,.297-.062*t,.072+.176*t)
                tip = from_joint(.426-.063*t,.114-.445*t,-.36+.627*t)
            a = from_joint(.186+1.154*t,.217+.133*sin(t*2.49)+row*.019,
                           .006+.073*row-.084*sin(t*TAU))
            b = a+V(s*(.151+1.122*fan),-.078-.071*t,-1.067+.807*t**5)*(1.-row*.183)
            ink = rgb(["362d30","513d34","765138","825537","936040"][row])
            if t>.69 and row<2:
                ink*=.817
            plume(m, (base,tip,unit(V(s,.27+.42*(1.-t),-.14)),.092-.008*row,.44),
                  ink,(a,b,Y,.159-.013*row,.62),steps=8 if not row else 5,rim=1.21 if row else 1.07)



def perch():
    bark = Mesh("Perch")
    wood = "6e4e39"
    bark.pipe([(1.86,-3.7,-1.43,.337),(1.58,-2.45,-1.06,.37),
               (1.27,-1.35,-.49,.293),(1.12,-.831,-.178,.28),
               (1.16,-.451,.061,.159),(1.006,-.319,.104,.097),
               (.981,-.293,.12,.001)],wood,hint=X,uv=(5.,0.))
    bark.pipe([(1.216,-1.061,-.33,.279),(.814,-.921,.077,.21),
               (.459,-.936,.188,.184),(.014,-.921,.185,.156),
               (-.673,-.864,.19,.115),(-1.13,-.725,-.018,.091),(-1.317,-.792,.073,.004)],wood,hint=Y,uv=(5.,0.))
    for j in range(4):
        t = j/3
        bark.pipe([(-.57-t*.447,-.859+.048*t,.136,.057),(-.71-t*.428,-.7+.118*t,.081-.231*t,.037),
                   (-.761-t*.65,-.621+.29*t,-.092-.371*t,.012)],wood,segments=6,hint=Z,uv=(5.,0.))
    return bark


if __name__ == "__main__":
    body = Mesh("Mantle")
    mantle(body)
    neck = Mesh("Ruff",V(0.,.308,.206),body)
    neck_beard(neck)
    head = Mesh("Gaze",V(0.,.264,.16),neck)
    jaw = Mesh("Mandible",V(0.,-.017,.113),head)
    head_and_bill(head,jaw)
    legs = Mesh("Talons",O,body)
    feet(legs)
    parts = [body,neck,head,jaw,legs,perch()]
    for s in (-1,1):
        wing_mesh = Mesh("West" if s<0 else "East",V(s*.192,.201,.117),body,"Spread")
        parts.append(wing_mesh)
        wing(wing_mesh,s)
    write("dandaka-jatayu",parts)
