"""Corneas and blink geometry for the birds of Mithila and the river."""
import numpy as np
from math import pi
from atelier import Metalwork, tint, norm


def eye_pair(m, parent, key, centre, radius, dye, separate=False):
    # All measurements here are in iris radii within a local orbital frame.
    eye = Metalwork(m)
    lid = m.material('Lid edge',tint({'River':'92512f','Slate':'c8815d','Egret':'b98335',
                                    'Ivory':'a16f64'}.get(key,'3b2826')),.0,.654)
    dark = m.material('Limbus',tint('1a1111' if key!='Raven' else '12111c'),.0,.56)
    # 'Iris' is reserved for the human face shader in the studio.
    colour = m.material('Avian iris',[1.,1.,1.],.013,.334)
    black = m.material('Pupil',tint('07070c'),.021,.205)
    glint = m.material('Window reflection',tint('eaf4fe'),.113,.131)
    pupil = {'River':.746,'Egret':.477,'Raven':.68,'Slate':.517,
             'Ivory':.738,'Marsh':.692}[key]
    dy = np.array([0.,1.,0.])
    blend = []
    painted = []
    def colour_eye(label):
        node = eye.finish(parent,label)
        pr = next(p for p in m.j['meshes'][m.j['nodes'][node]['mesh']]['primitives'] if p['material']==colour)
        pr['attributes']['COLOR_0'] = m.put(np.vstack(painted))
        painted.clear()
    for d in (-1,1):
        point = centre*[d,1.,1.]
        out = norm(np.array([d*.935,.109,.341]))
        along = norm(np.cross(out,dy))*d
        up = norm(np.cross(along,out))*d
        def pos(x,y,h):
            return point+radius*(np.asarray(x)[...,None]*along+np.asarray(y)[...,None]*up+
                                 np.asarray(h)[...,None]*out)
        def dome(r):
            return 1.18-.477*r**2-.209*r**6
        # The dark backing meets the skull. Iris and pupil share a cap so
        # they do not slide over each other when the head turns.
        eye.oval(dark,point-.071*radius*out,[radius*1.109]*3,32,19)
        angles = np.linspace(0.,2.*pi,62,endpoint=False)[None,:]
        for mat,a,b in [(black,.0001,pupil+.003),(colour,pupil,1.),(dark,1.,1.16)]:
            rho = np.linspace(a,b,10)[:,None]
            x = rho*np.cos(angles)
            y = rho*np.sin(angles)
            height = dome(rho)+.15
            v = pos(x,y,height)
            normal = norm(np.cross(np.gradient(v,axis=0),np.roll(v,-1,1)-np.roll(v,1,1)))
            if normal.mean((0,1))@out<0:normal = -normal
            eye.grid(mat,v,normal)
            if mat==colour:
                iris = (rho-pupil)/(1.-pupil)
                fiber = 1.+.108*np.cos(27.*angles+3.5*iris)+.177*np.sin(93.*angles)
                light = (.22+.89*np.sin(pi*iris**.873)**.67)*fiber*(1.-.196*y)
                colour_grade = dye*np.array([.621,.93,1.]) if key in ('Egret','Slate') else dye
                painted.append((colour_grade*light[...,None]).reshape(-1,3).clip(0.,1.))
        for x,y,size in ((.284,.373,.12),(.446,.207,.04),(-.14,-.586,.028)):
            eye.oval(glint,pos(x,y,dome(np.hypot(x,y))+.119),radius*size,13,9)
        # A fine ring frames the lids. The upper lid drops further.
        ring = np.linspace(0.,2.*pi,59)
        eye.wire(lid,pos(1.19*np.cos(ring),1.15*np.sin(ring),.40),.086*radius,8)
        for side in (-1,1):
            for edge,mat in ((True,dark),(False,lid)):
                a,t = np.meshgrid(np.linspace(-1.55,1.55,37),np.linspace(.0,.095 if edge else 1.,4 if edge else 11))
                x = 1.143*np.sin(a)
                def state(shut):
                    reach = -.109-side*.016 if shut else side*(.858 if side>0 else .934)
                    y = np.cos(a)*((1.-t)*reach+t*side*1.198)
                    y -= .071*x
                    r = np.hypot(x,y)
                    height = 1.447-.57*r**2-.068*r**6+.119*shut
                    if edge:height+=.027
                    v = pos(x,y,height)
                    n = norm(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
                    if n.mean((0,1))@out<0:n*=-1.
                    return v.reshape(-1,3),n.reshape(-1,3)
                v,n = state(False)
                shut,ns = state(True)
                l = np.arange(x.size).reshape(x.shape)[:-1,:-1].ravel()
                h = l+x.shape[1]
                f = np.column_stack([l,l+1,h,l+1,h+1,h]).reshape(-1,3)
                if np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]).mean(0)@out<0:f=f[:,::-1]
                pr = m.primitive(v,n,f,mat)
                pr['targets'] = [dict(POSITION=m.put(shut-v),NORMAL=m.put(ns-n))]
                blend.append(pr)
        if separate and d<0:
            colour_eye('Right eye')
            eye = Metalwork(m)
            right = m.node('Right eyelid',blend,parent)
            mesh = m.j['meshes'][m.j['nodes'][right]['mesh']]
            mesh.update(weights=[.0],extras={'targetNames':['Blink']})
            blend = []
    colour_eye('Reflecting eyes')
    node = m.node('Eye closure',blend,parent)
    mesh = m.j['meshes'][m.j['nodes'][node]['mesh']]
    mesh.update(weights=[.0],extras={'targetNames':['Blink']})
    delay = {'River':.21,'Slate':.02,'Ivory':.349,'Raven':.138,'Marsh':.283,'Egret':.407}[key]
    times,amount = [0.],[0.]
    for moment in (.648+delay,2.161-delay,3.766+delay):
        times.extend(moment+np.array([-.084,-.043,-.008,.014,.051,.109,.166]))
        amount.extend([.0,.31,.94,1.,.66,.19,.0])
    m.track(node,'weights',times+[5.2],amount+[0.])


def attention(m,look,jaw,key):
    """Hold the eye on the subject between quick turns, with a separate bill hinge."""
    from action import euler
    # A watch on the water, two curious nods, a glide, a pair of calls,
    # a search at the feet, and the long pause before a strike.
    poses = {
        'River': [(6,5,2),(12,9,3),(13,10,4),(2,-12,0),(1,-13,0),
                  (4,7,-2),(7,8,-2),(15,12,2),(15,12,3)],
        'Slate': [(4,-13,1),(11,13,4),(3,15,1),(8,-18,-3),(11,-17,-3),
                  (-2,14,2),(6,23,3),(4,16,3),(1,-11,0)],
        'Ivory': [(1,6,-3),(-2,12,1),(1,13,3),(3,-8,1),(4,-8,2),
                  (0,-2,0),(-1,9,-2),(1,3,-4),(2,3,-2)],
        'Raven': [(1,-4,1),(7,27,6),(5,28,7),(-6,-13,2),(-2,-11,0),
                  (-9,12,1),(-2,14,1),(4,5,-7),(7,-17,-9)],
        'Marsh': [(7,7,3),(16,-9,0),(19,-10,1),(4,-12,-3),(1,-14,-3),
                  (10,24,1),(8,26,3),(5,14,0),(3,9,0)],
        'Egret': [(-2,-8,0),(0,4,0),(1,5,1),(11,9,1),(12,9,1),
                  (5,-8,-2),(6,-9,-2),(8,9,1),(16,12,1)],
    }[key]
    times = [0.,.432,1.06,1.342,1.874,2.209,2.858,3.243,4.268,5.2]
    if key=='Raven':
        times[4:7]=[2.025,2.331,2.86]
    calls={'Raven':[(1.58,13),(2.551,17)],'River':[(2.432,5)],
           'Slate':[(3.21,4)],'Marsh':[(1.802,6),(2.086,4)]}.get(key,[])
    keys=np.array(poses+[poses[0]])
    ts=np.linspace(0.,5.2,131)
    angles=[]
    for t in ts:
        j=min(np.searchsorted(times,t,side='right')-1,len(times)-2)
        u=(t-times[j])/(times[j+1]-times[j])
        angles.append(euler(*(keys[j]+(keys[j+1]-keys[j])*(u*u*(3.-2.*u)))))
    m.j['nodes'][look]['rotation']=angles[0].tolist()
    m.track(look,'rotation',ts,angles)
    if calls:
        m.track(jaw,'rotation',ts,[euler(sum(a*max(0.,1.-((t-b)/.164)**2)**2 for b,a in calls),0.,0.) for t in ts])


def bill_pair(m,look,key,top,lower,inside,start,end,width,centre,curve):
    """A domed culmen and straight cutting edges on a shared hinge."""
    from natural import surface
    jaw=m.node('Bill hinge',None,look,translation=[0.,centre,start])
    u=np.linspace(0.,1.,52)[:,None]
    r=width*np.interp(u,[0.,.148,.361,.635,.819,.971,1.],[.841,1.,.786,.517,.312,.114,.013])
    seam=-.82*curve*u**2-.0075*u**4
    angle=np.arange(40)[None,:]*2.*pi/40
    for d,mat in ((1,top),(-1,lower)):
        part=Metalwork(m)
        x=r*np.cos(angle)
        dy=np.sin(angle)
        y=r*np.where(dy>0,dy*(1.49 if d>0 else 1.09),dy*.084)
        p=np.stack([x,seam+d*(y+.104*r),u*(end-start)+x*0],axis=-1)
        axis=np.stack([x,d*(y-.479*r),x*0],axis=-1)
        part.grid(mat,p,surface(p,axis))
        if d>0:
            # A narrow strip of keratin in shadow between the tomia.
            core=np.stack([x*.959,.149*r*dy,x*0],-1)
            mid=core.copy()
            mid[:,:,1]+=seam
            mid[:,:,2]+=u*(end-start)
            part.grid(inside,mid,surface(mid,core))
            rest=m.node('Upper bill',None,look,translation=[0.,centre,start])
        elif key in ('Raven','River','Slate','Marsh'):
            tongue=m.material('Tongue',tint('8a4946' if key!='Raven' else '57343b'),.0,.51)
            v=np.linspace(0.,.65,19)
            line=np.stack([0.*v,np.sin(3.3*v)*.43*width-.82*curve*v**2-.0075*v**4,(end-start)*v],-1)
            part.wire(tongue,line,width*(.32-.445*v),13)
        part.finish(rest if d>0 else jaw,'Culmen' if d>0 else 'Lower bill')
    attention(m,look,jaw,key)
