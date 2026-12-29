"""Carrying equipment for the market, workshop and ghats."""
from math import sin,cos,pi
import numpy as np
from atelier import Metalwork,tint
from action import R_GRIP,euler,mul,inverse,rotate,norm,ease
from ashrama import free_hand

TOOLS={'Carrier':'Box','Pilot':'Hawser','Venu':'Fishing line','Coppersmith':'Ladle'}
CRATE=.259
CROWN=.158


def fit(m,name):
    from ashrama import grasp
    grasp(m)
    if name=='Carrier':
        m.shield_offset=np.array([.072,-.0427,-.0051])
        m.shield_radius=m.handle_radius
        m.knuckle_fit['l']=m.knuckle_fit['r']
        m.thumb_fit['l']=m.thumb_fit['r']


def equipment(m,r,key):
    from riverside import coil,crate
    from wares import box
    g=Metalwork(m)
    wood=m.material('Turned rosewood',tint('59311e'),.046,.513)
    cord=m.material('Plaited coir',tint('b68042'),.012,.683)
    wire=m.material('Tinned wire',tint('f3b162'),.774,.272)
    metal=m.material('Polished copper',tint('c56331'),.753,.29)
    edge=m.material('Aged bronze',tint('834321'),.663,.445)
    bind=m.material('Dyed cord',tint(r['sash']),.01,.728)
    def grip(x,y):
        g.wire(wood,[[x,y-.073,0.],[x,y+.073,0.]],.0187,24)
        for sign in (1.,-1.):
            for i,k in enumerate([.058,.066,.071]):
                t=y+sign*k
                g.wire(wire if i==1 else edge,[[x,t-.0019,0.],[x,t+.0019,0.]],.0202,20)
        w=np.linspace(0.,pi*42,378)
        g.wire(bind,[[x+.0183*cos(a),y-.055+.11*a/(42*pi),.0183*sin(a)]for a in w],.00074,5)
    if key=='Box':
        crate(m,g,r)
        for d in (-1.,1.):
            x=d*CRATE
            grip(x,0.)
            for s in (-1.,1.):
                h=s*.081
                box(g,edge,[.176*d,h,0.],[.012,.034,.073],.005)
                for z in (-.021,.021):
                    g.oval(wire,[.182*d,h,z],[.003,.006,.006])
                path=[[x,.07*s,0.],[x,h,.0],[.251*d,.09*s,0.],[.228*d,.09*s,0.],[.176*d,h,0.]]
                g.wire(edge,path,.0114,14)
                g.oval(metal,[x,h,.0],.0145)
                g.oval(wire,[x,h,.013],.0045)
    elif key in ('Hawser','Fishing line'):
        coil(m,g,r,key)
        grip(0.,CROWN)
        # A bound loop passes through the centre of the coil. The old
        # knot and the free ends remain clear of the working hand.
        for d in (-1.,1.):
            for dx in (-.008,.0,.008):
                path=[[dx,.10,0.],[dx,.077,d*.017],[dx,.052,d*.049],
                      [dx,.033,d*.064],[dx,.007,d*.065],[dx,-.009,d*.053],[dx,-.015,0.]]
                g.wire(cord if dx else bind,path,.0063,8)
        for i in range(5):
            a=np.linspace(0.,2*pi,41)
            g.wire(wire if i==2 else cord,[[.0181*cos(t),.227+.0039*i,.0181*sin(t)]for t in a],.00235,6)
        g.oval(wood,[0.,.24,0.],[.018,.017,.018])
    else:
        grip(0.,0.)
        g.wire(wood,[[0.,-.155,.0],[0.,.156,.0]],[.011,.014],20)
        g.wire(metal,[[0.,.119,0.],[0.,.268,0.],[0.,.295,.023],[0.,.307,.074]],
               [.016,.009,.011,.014],20)
        for h in [-.148,-.139,.126,.139,.155,.25]:
            radius=.017 if h<.18 else .0115
            g.wire(wire,[[.0,h-.0023,.0],[.0,h+.0023,.0]],radius,18)
        g.oval(metal,[0.,-.157,.0],.015)
        # Open bowl with a rolled lip and a darkened inner wall.
        a=np.arange(52)*2.*pi/52
        rows=[(.001,.292),(.028,.294),(.052,.306),(.068,.326),(.069,.33),
              (.066,.331),(.063,.328),(.05,.31),(.026,.298),(.001,.296)]
        p=np.array([np.column_stack((v*np.sin(a),0.*a+y,.126+v*np.cos(a)))for v,y in rows])
        normal=norm(np.cross(np.roll(p,-1,axis=1)-np.roll(p,1,axis=1),np.gradient(p,axis=0)))
        g.grid(metal,p,normal)
        g.wire(wire,[[.069*sin(t),.33,.126+.069*cos(t)]for t in np.r_[a,2*pi]],.0031,9)
        g.oval(edge,[0.,.295,.126],[.015,.0026,.015])
    node=m.node('Held '+key,None,m.attach('hand_r'),extras={'reviewProp':True})
    g.finish(node,key)
    return node


def apron(m):
    from couture import open_sheet
    from vesture import skin
    leather=m.material('Suede',tint('512721'),.053,.838)
    edge=m.material('Saddle stitch',tint('b57539'),.082,.664)
    copper=m.material('Apron studs',tint('dc8144'),.799,.345)
    g=Metalwork(m)
    def bib(u,v):
        top=m.sash.point(.808*v,.283)
        width=.177+.025*u
        hem=np.array([v*width,.641+.036*v*v+.005*sin(6*v),
                      .262-.042*v*v+.009*sin(13*v+1.2*u)])
        point=(1.-u)*top+u*hem
        return point+[.0,.0,.006+.029*sin(pi*u)+.0036*cos(13*v+3*u)]
    grid=[[bib(u,v) for v in np.linspace(-1.,1.,39)]for u in np.linspace(0.,1.,33)]
    open_sheet(g,leather,grid)
    for d in [-1.,1.]:
        g.wire(edge,[bib(t,d) for t in np.linspace(0.,1.,26)],.0026,6)
        for i in range(29):
            g.wire(edge,[bib(u,.942*d)+[.0,.0,.001] for u in (i/30.,(i+.61)/30.)],.0013,6)
        for y in (.045,.16,.942):
            g.oval(copper,bib(y,.844*d)+[0.,0.,.002],[.0078,.0078,.0045],14,8)
    g.wire(edge,[bib(1.,v) for v in np.linspace(-1.,1.,55)],.0035,8)
    skin(m,g,'Forge apron')


def carry(rig,r,key,frame,t):
    from village import timing
    from haft import present
    start,rise,wait,*_=timing(r)
    u=ease((t-start)/rise)*ease((5.12-t)/(5.12-start-rise-wait))
    w=sin(pi*t/2.6)
    if key=='Box':
        origin=np.array([-.009*u+.008*w,1.169+.052*u,.36+.018*u])
        turn=euler(-2.8+1.8*u,-2.-3.8*u,1.12*w)
        screen=np.array([-CRATE,0.,0.])
        angle=12.
        present(rig,'l',origin+rotate(turn,-screen),turn,[.461,1.13,-.019])
    elif key=='Ladle':
        wrist=np.array([-.376+.092*u,1.097+.106*u,.247+.053*u])
        pole=[-.482,1.094,.014]
        screen=np.zeros(3)
        angle=48.
        free_hand(rig,[.279-.151*u,1.03+.13*u,.156+.202*u],[.429,1.075,.021],
                  [-.21,.93,-.32],.304-.172*u,.013)
    else:
        pilot=key=='Hawser'
        wrist=np.array([-.396+.046*u if pilot else -.367-.053*u,
                        1.132+.072*u,.229+.084*u+.009*w])
        pole=[-.454,1.069,.021]
        screen=np.array([0.,CROWN,0.])
        angle=17. if pilot else -6.
        if pilot:
            free_hand(rig,[.256+.084*u,1.077+.244*u,.183+.212*u],[.433,1.064,.055],
                      [-.85,.26,.36],.28-.206*u,.014)
        else:
            free_hand(rig,[.321+.027*w,.932+.071*u,.143+.064*u],[.393,1.097,-.047],
                      [-.88,-.29,.24],.31-.128*u)
    local=mul(euler(0.,angle,0.),R_GRIP)
    if key=='Box':
        turn_arm=mul(turn,local)
        wrist=origin+rotate(turn,screen)-rotate(turn_arm,rig.M.shaft_offset)
        hand=rig.rest['hand_r'][0]
        axis=norm(rig.rest['middle_01_r'][0]-hand)
        target=wrist-.235*rotate(turn_arm,axis)
        rig.arm('r',wrist,target)
    else:
        rig.arm('r',wrist,pole)
        v=norm(rig.global_pose('hand_r')[0]-rig.global_pose('lowerarm_r')[0])
        yaw=np.degrees(np.arctan2(v[0],v[2]))
        pitch=-np.degrees(np.arcsin(v[1]))
        aim=euler(pitch*.68+(9.4 if key=='Ladle' else 1.16*w),yaw,-3.5*w)
        turn_arm=mul(aim,R_GRIP)
    rig.orient('hand_r',mul(turn_arm,rig.rest['hand_r'][1]))
    if t==0.:
        rot=inverse(local)
        hold=rig.M.shaft_offset-rotate(rot,screen)
        rig.M.j['nodes'][frame].update(translation=hold.tolist(),rotation=rot.tolist())
