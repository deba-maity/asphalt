"""Blackbuck in the Chitrakuta grassland.

The chest, neck, eyes and horns are specific to this animal. It uses
the same four weight-bearing leg chains as the chital in Vatsa.
"""
from kiln import *
from wildwood import limb, legs, crest

flank='443027'
breast='2b2120'
white='f7ead3'


def horn(m,s):
    # Mirrored spirals with keratin ridges perpendicular to each shaft.
    axes=[]
    for t in np.linspace(0.,1.,82):
        angle=2.64*tau*t
        radius=.031+.008*math.sin(math.pi*t)
        x=.065+.188*t+radius*math.sin(angle)
        z=.006-.364*t+.044*(math.cos(angle)-1.)
        y=.086+.583*t+.019*math.cos(angle)
        axes.append(array((s*x,y,z)))
    sweep=[]
    bright=[]
    normal=east
    for j,(at,v) in enumerate(zip(axes,np.gradient(axes,axis=0))):
        u=unit(v)
        normal=unit(normal-u*np.dot(normal,u))
        lateral=np.cross(u,normal)
        t=j/(len(axes)-1)
        rib=math.cos(31.*tau*t)
        radius=.006+.027*(1-t)**.66+.0041*rib*(1.-t)
        sweep.append([at+radius*(cos(a)*normal+sin(a)*lateral) for a in np.linspace(.0,tau,9)])
        bright.append(1.+.29*rib)
    m.grid(sweep,'393031',1,True,True,tint=array(bright)[:,None])
    m.bulb((s*.063,.09,.0),(.043,.051,.043),'493732',1,10,6)


def make():
    m=Mesh('buck')
    outline=[(-.537,.794,.022,.059),(-.49,.812,.097,.133),(-.428,.793,.16,.17),
        (-.329,.772,.162,.177),(-.224,.79,.134,.153),(-.072,.767,.139,.153),
        (.026,.758,.146,.173),(.123,.765,.165,.192),(.214,.771,.157,.214),
        (.306,.77,.135,.198),(.379,.79,.119,.164),(.442,.83,.076,.108),(.463,.85,.011,.014)]
    for side in [-1.,1.]:
        for index,c in enumerate([breast,flank,'51372a',white]):
            rows=[]
            tints=[]
            for z,y,width,height in outline:
                waist=.88+.728*smooth_rump(z)
                bands=[.0,.876,1.891*waist,2.216*waist,pi]
                angles=np.linspace(bands[index],bands[index+1],6)
                rows.append([(side*width*sin(t),y+height*cos(t),z) for t in angles])
                tints.append([.91+.161*cos(t-.61) for t in angles])
            m.grid(rows,c,3,side>0,tint=array(tints))
    legs('buck',flank,'dab990')
    m=Mesh('buck_neck')
    limb(m,[(.421,.226,.053,.056),(.374,.193,.064,.074),(.293,.147,.071,.082),
        (.156,.096,.093,.117),(.074,.056,.11,.143),(.006,.0,.124,.139),(-.078,.002,.069,.064)],breast,14)
    m.bulb((0.,.347,.228),(.044,.078,.043),white,3,8,6,[east,up*.897+along*.442,along*.897-up*.442])
    m=Mesh('buck_head')
    crest(m,breast,1.46)
    for s in [-1,1]:
        m.cable([(.066*s,.016,.117),(.05*s,-.012,.156),(.043*s,-.03,.208)],.0087,white)
    m=Mesh('buck_horns')
    for s in [-1.,1.]:horn(m,s)
    m=Mesh('buck_ear')
    limb(m,[(.137,-.015,.006,.005),(.131,-.01,.018,.009),(.084,.0,.037,.016),
        (.038,.0,.033,.017),(.0,.0,.016,.012)],flank,10)
    m.bulb((.0,.074,.013),(.027,.054,.009),white,3,8,5)
    m=Mesh('buck_tail')
    limb(m,[(.012,.0,.011,.016),(-.065,-.023,.031,.026),(-.148,-.052,.017,.019),(-.18,-.062,.004,.006)],white,9)
    m.bulb((.0,-.073,-.057),(.024,.071,.021),flank,3,8,5)


def smooth_rump(z):
    # The white patch sweeps up the rump towards the base of the tail.
    t=min(1.,max(0.,(z+.51)*8.))
    return .141*t*t*(3.-2.*t)-.41*(1.-t)
