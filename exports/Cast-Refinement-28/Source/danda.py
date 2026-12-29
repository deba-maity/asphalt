"""Carved staffs, with individual crooks and threaded prayer strands."""
import numpy as np
from math import sin,cos,pi
from atelier import tint
from armour import arc

# Wood, length above the grip, carving and length of the hanging mala.
PATTERN={
    'Vishvamitra':('59311f',.557,'sun',.186),
    'Atri':('6e4123',.602,'lotus',.159),
    'Visitor':('4b291b',.552,'crook',.211),
    'Gautama':('97613e',.643,'crook',.169),
    'Sharabhanga':('58321e',.599,'bud',.122),
    'Guest06':('6c4831',.475,'crook',.118),
    'Ascetic':('8a5529',.532,'bud',.136),
    'HanumanAscetic':('7a391c',.509,'lotus',.147)}


def finial(m,g,r,wood,low,mats):
    name=r['name']
    dark,brass,shine,gem,leather,thread=mats
    _,top,kind,drop=PATTERN[name]
    rim=m.material('Carved hardwood',tint('381a11'),.043,.632)
    seed=m.material('Worn rudraksha',tint('71391e'),.037,.548)
    ochre=m.material('Saffron thread',tint('b24e1f'),.016,.737)
    # The grain stops under the centre binding.
    for j in range(15):
        phi=2.*pi*j/15
        for a,b in ((low+.026,-.103),(.109,top-.074)):
            t=np.linspace(a,b,51)
            phase=phi+.048*np.sin(17*t+j)+.02*np.sin(38*t)
            p=np.stack([.0161*np.sin(phase),t,.0161*np.cos(phase)],axis=1)
            g.wire(rim if j%3 else seed,p,.00059,5)
    for y in (-.838,-.553,-.311,.264,top-.154):
        for offset,mat in ((0.,rim),(.006,brass),(.009,wood)):
            g.wire(mat,[[0,y+offset,0],[0,y+offset+.005,0]],.01762,21)
    def ring(y,radius,mat,thick):
        g.wire(mat,[[radius*cos(t),y,radius*sin(t)] for t in np.linspace(0.,2*pi,37)],thick,7)
    for j in range(17):
        ring(top-.106+.0061*j,.0177,ochre if j%6 else brass,.0036)
    if kind=='sun':
        y=top+.146
        for s in [-1,1]:
            arc(g,wood,[[0,top,0],[s*.027,top+.054,0],[s*.062,y-.032,0],
                        [s*.073,y+.016,0],[s*.068,y+.039,0]],[.016,.012,.008,.004,.001])
            g.oval(brass,[s*.071,y,.0],.0083,11,6)
        for radius,metal,thick in [(.071,dark,.005),(.065,brass,.0031),(.041,brass,.0038)]:
            g.wire(metal,[[radius*cos(t),y+radius*sin(t),0]for t in np.linspace(0,pi*2,65)],thick,8)
        for j in range(14):
            t=j*pi/7.
            for side in [-1.,1.]:
                line=[]
                for u in np.linspace(0.,1.,10):
                    a=t+side*.144*sin(pi*u)
                    rad=.041+.024*u
                    line.append([rad*cos(a),y+rad*sin(a),.0])
                g.wire(dark if side==1 else brass,line,.0021,6)
        g.wire(dark,[[0,y-.044,0],[0,y+.044,0]],.0027)
        g.oval(gem,[0,y,0],[.018,.032,.017],19,10)
        for s in (-1.,1.):g.oval(brass,[0,y+s*.029,0],[.01,.0053,.01])
    elif kind=='crook':
        lean=-1 if name=='Visitor' else 1
        p=[[0,top-.02,0],[0,top+.021,0],[lean*.017,top+.061,0],
           [lean*.058,top+.068,-.006],[lean*.082,top+.043,-.013],[lean*.081,top+.014,-.014]]
        arc(g,wood,p,[.016,.02,.019,.016,.013,.01],15,41)
        g.oval(brass,p[-1],.011,13,7)
        for j in range(3):
            g.wire(dark,[np.array(q)+[0.,0.,.01+j*.002]for q in p[:-1]],.00175)
    else:
        n=9 if kind=='lotus' else 5
        height=.119 if kind=='lotus' else .076
        radius=.039 if kind=='lotus' else .025
        g.oval(seed,[0.,top+height*.51,0.],[radius*.74,height*.48,radius*.74],20,15)
        for j in range(n):
            a=j*2.*pi/n
            curve=[]
            for u in np.linspace(0.,1.,17):
                k=radius*max(.0,sin(pi*u))**.78+.009*(1.-u)
                curve.append([cos(a)*k,top+u*height,sin(a)*k])
            arc(g,wood if j%3 else dark,curve,[.005,.012,.009,.0011],9,21)
        g.oval(brass,[0.,top+height,0.],.009)
        ring(top+.017,.027 if kind=='lotus' else .021,brass,.0033)
    # Follow the same closed cord for all the seeds and their spacers.
    def loop(t):
        return [.019+.029*sin(t),top-.043-drop*(1.-cos(t))*.5,.019+.014*sin(t+.37)]
    g.wire(rim,[loop(t) for t in np.linspace(0.,2*pi,67)],.00181,6)
    line=np.array([loop(t) for t in np.linspace(0.,2*pi,171)])
    length=np.r_[0.,np.linalg.norm(np.diff(line,axis=0),axis=1).cumsum()]
    for i,k in enumerate(np.linspace(0.,length[-1],round(length[-1]/.0135),endpoint=False)):
        t=np.interp(k,length,np.linspace(0,2.*pi,len(length)))
        g.oval(brass if i%7==0 else seed,loop(t),.0062,9,6)
