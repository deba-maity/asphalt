"""A straight, double-edged sword with paired wing quillons for Shatrughna."""
from math import pi, cos, sin

import numpy as np

from atelier import Metalwork, norm, tint
from couture import open_sheet
from jewels import signet
from Principals.proportions import ramp


def make(m, parent, mats):
    dark,gold,light,stone,_,_ = mats
    g = Metalwork(m)
    metal = m.material('Watered steel',tint('94a4b4'),.78,.245)
    ridge = m.material('Court fuller',tint('4e5d73'),.74,.29)
    edge = m.material('Court bevel',tint('dae9fa'),.71,.174)
    grip = m.material('Forge | strap',tint('153c34'),.035,.48)

    # The leather, wire wrap and fingers all use the same grip radius.
    def turned(mat, profile):
        a = np.arange(42)*2*pi/42
        row = np.array([np.column_stack([r*np.cos(a),a*0+h,r*np.sin(a)]) for h,r in profile])
        normal = norm(np.cross(np.gradient(row,axis=0),np.roll(row,-1,1)-np.roll(row,1,1)))
        g.grid(mat,row,normal)
    turned(grip,[(-.094,.017),(-.067,.0173),(.065,.0173),(.093,.017)])
    for q in (1,-1):
        for i in range(2):
            line = [[.0173*cos(a),-.075+.15*a/(14*pi)+.0019*i,.0173*sin(a)*q]
                    for a in np.linspace(0.,14*pi,231)]
            g.wire(gold if i else dark,line,.00059,6)
        for height,r,w,mat in ((.068,.017,.002,dark),(.073,.019,.0023,gold),
                               (.079,.018,.004,dark),(.083,.021,.0016,light)):
            turned(mat,[(height*q-w,.0166),(height*q-.42*w,r),(height*q+.42*w,r),(height*q+w,.0166)])
    turned(dark,[(-.143,.001),(-.128,.015),(-.122,.028),(-.115,.029),
                 (-.109,.022),(-.105,.012),(-.096,.012),(-.084,.022),(-.081,.016)])
    turned(gold,[(-.125,.019),(-.122,.0298),(-.119,.031),(-.115,.030),(-.111,.024)])
    for theta in np.arange(16)*pi/8.:
        g.oval(light,[.030*cos(theta),-.119,.030*sin(theta)],.00163,8,5)
    g.oval(stone,[0.,-.136,0.],[.011,.013,.011],18,10)

    # A small fan of three chased wings echoes the branches of his crown.
    for side in (-1,1):
        for k in range(3):
            u = np.linspace(0.,1.,43)
            center = np.column_stack([side*(.011+(.097-.018*k)*u),
                                      .096+.014*np.sin(u*pi)+(.012*k-.037)*u*u+.007*k,
                                      0.*u])
            r = .011-.0016*k-(.0105-.0016*k)*u**1.6
            g.wire(dark,center,r,14)
            for face in (-1,1):
                line = center.copy()
                line[:,2] += r*face
                g.wire(gold,line,r*.29,8)
                g.wire(light,line+[0.,.001,.00054*face],r*.094,6)
            g.oval(gold,center[-1],.0045,12,8)
            g.oval(stone,center[27]+[0.,0.,r[27]],[.0047,.0034,.0018],12,6)
        g.wire(dark,[[0.,.094,side*.011],[0.,.144,side*.008],[0.,.209,side*.005]],
               [.018,.009,.00051],14)
        g.wire(gold,[[0.,.124,.015*side],[0.,.152,.012*side],[0.,.201,.0067*side]],
               [.0036,.0022,.00053],8)
    signet(g,mats,np.array([0.,.104,.017]),.029,12)
    g.oval(dark,[0.,.104,-.013],[.024,.024,.008])

    # Give both sides thickness and a defined bevel. The narrow central
    # groove and the secondary bevels reflect different parts of the sky.
    t = np.linspace(0,1,77)
    width = (.0285+.003*np.sin(1.6*pi*t)-.006*t)*(1.-.999*ramp(t,.812,1.)**1.38)
    height = .099+.755*t
    depth = (1.-.6*t)*(1.-.995*ramp(t,.887,1.))
    bands = [(-1.,0.),(-.76,.0033),(-.22,.007),(-.111,.0065),
             (0.,.0049),(.111,.0065),(.22,.007),(.76,.0033),(1.,0.)]
    for face in (1,-1):
        for i,mat in enumerate((edge,metal,metal,ridge,ridge,metal,metal,edge)):
            points = np.stack([np.column_stack([width*k,height,depth*z*face])
                               for k,z in bands[i:i+2]],axis=1)
            open_sheet(g,mat,points if face>0 else points[:,::-1])
        for side in (-1,1):
            u = np.linspace(.042,.40,36)
            line = np.column_stack((side*np.interp(u,t,width)*.24,
                                    .099+.755*u,.00696*face*np.interp(u,t,depth)))
            g.wire(gold,line,.00059*np.sin(np.linspace(.08,pi-.08,len(u))),6)
    g.finish(parent,'Paired wings')
