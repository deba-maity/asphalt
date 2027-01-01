"""The march from Kishkindha through the forest to Mahendra.

All travelled distances come from the same three Godot curves as the
controller. Markers and obstacles are local-space kits positioned on
that curve. The cattle ford and its twin gullies stay put for the cut.
"""
from math import cos, sin, tau
from random import Random

import march_ford
import march_heights
from contact import contact, trunk
from mesh import Part, add, sub, tint
from rivers import stone, tuft
from woodland import fern, ledge

WOOD = ('885638',3)
SPLIT = ('b08752',3)
CORE = ('ebc586',0)
FIBRE = ('b78244',0)
FLAG = ('da5a23',6)
STONE = ('87664b',14)
GREY = ('786756',14)
RED = ('8d5337',14)
MOSS = ('616f36',14)


def warning():
    """A boundary stick tied over a low pile of broken rock."""
    m = Part()
    m.branch(WOOD,(.0,-.078,.0),(.0,1.414,.0),.062,.041,7,caps=True)
    m.profile(CORE,.0,.0,[(1.299,.053),(1.417,.054),(1.44,.023)],7,caps=True)
    m.profile(FLAG,.0,.0,[(.571,.066),(.861,.061)],7)
    for h in (.577,.861,1.113):
        m.profile(CORE,.0,.0,[(h,.073),(h+.047,.071)],7)
    for flip in (False,True):
        points = [(.028,1.431,.0),(.274,1.364,.109),(.632,1.291,.061),
                  (.472,1.202,.137),(.612,1.094,.091),(.277,1.078,.048),(.027,1.124,.0)]
        m.face(FLAG,[points[i] for i in (0,1,5,6)],reverse=flip)
        m.face(CORE,[points[i] for i in (1,2,3,5)],reverse=flip)
        m.face(FLAG,[points[i] for i in (5,3,4)],reverse=flip)
    rng = Random(51423)
    for j in range(5):
        p = (.164*sin(2.512*j),.013,.164*cos(2.512*j))
        stone(m,rng,p,(.142,.112+.031*cos(j),.144),5)
    binding_at = (0.,.836,0.)
    m.branch(FIBRE,binding_at,(.112,.486,.077),.019,.023,4)
    m.branch(FIBRE,(.112,.486,.077),(.093,.347,.12),.031,.009,5)
    return m


def leaves():
    """A short patch of grass between the route sticks, low enough for
    the outer foot on the inside bend as the companies change order.
    """
    m = Part()
    rng = Random(6312)
    for i in range(4):
        x,z = .143*cos(2.41*i),.217*sin(3.141*i+.424)
        size = rng.uniform(.063,.127)
        stone(m,rng,(x,-.024,z),(size,size*.563,size*.724),4)
    tuft(m,rng,(-.174,.0,.053),.162,5)
    for j in range(6):
        angle = 2.417*j
        base = (.318*sin(angle),.003,.331*cos(angle))
        tip = add(base,(.137*sin(1.11+angle),.004,.161*cos(angle)))
        edge = (.038*cos(angle),.015,-.044*sin(angle))
        m.face(FIBRE if j%2==1 else MOSS,
               [base,add(base,edge),tip,sub(tip,edge)],shade=(.79,.746,1.,.881))
    return m


def debris():
    """Tipped fissures cut across a boulder where the track bends."""
    m,shade = Part(),Part()
    rng = Random(4196)
    for i,(x,z,w,d,h) in enumerate([
            (.023,.073,.513,.632,1.09),(.477,.053,.421,.474,.695),
            (-.424,.03,.362,.562,.553),(-.247,-.401,.356,.336,.647),
            (-.121,.533,.413,.341,.514),(.287,.581,.261,.279,.317)]):
        ledge(m,rng,(x,-.083,z),(w,h,d),[GREY,RED,STONE][i%3],9,lean=-.086)
    for j in range(16):
        a = tau*j/16
        p = (.747*sin(a),-.036,.688*cos(a))
        ledge(m,rng,p,(.153,.211,.171),STONE,6,True)
        if j%5==3:
            tuft(m,rng,p,.293,7)
    fern(m,(.238,.437,.41),.528,.629,True)
    contact(shade,(.0,.0,.0),(1.32,1.17),.813,solid=.529,count=16)
    contact(shade,(.0,.647,.0),(.823,.698),.387)
    return {"MarchFall":m,"MarchFallShade":shade}


def obstacle():
    """A windfall alongside the narrow crossings. Local +X runs along
    the cut from the old root to the specified clearance at the tip.
    """
    m = Part()
    rng = Random(957813)
    a,b = (.0,.77,.0),(1.986,.18,.0)
    m.branch(WOOD,a,b,.209,.106,11,caps=True)
    m.branch(CORE,b,add(b,(.012,-.004,.0)),.087,.083,11,caps=True)
    # A wind-torn root plate, with earth caught underneath and smaller
    # roots threading over the clod towards the low side of the bank.
    ledge(m,rng,(.033,-.087,.0),(.317,.838,.326),GREY,7,True,lean=.0)
    for i in range(7):
        yaw = 2.411*i
        p = (.118,.734,.0)
        q = (.09+.186*sin(yaw),.274,.294*cos(yaw))
        m.branch(WOOD,p,q,.144,.068,6)
        toe = add(q,(-.121,-.32,.132))
        m.branch(SPLIT,q,toe,.078,.046,6)
        stone(m,rng,(toe[0],.045,toe[2]),(.174,.179,.131),5)
        if i%2:
            tuft(m,rng,toe,.373,7)
            m.branch(WOOD,q,add(toe,(.384,.11,.109)),.049,.019,5)
    for i in range(3):
        p = (.642+i*.362,.539-.107*i,.0)
        q = (p[0]+.067,p[1]+.281,-.276+.233*i)
        m.branch(WOOD,p,q,.074,.036,6,caps=True)
        m.branch(CORE,q,add(q,(.0,.016,.0)),.026,.022,5,caps=True)
        m.branch(SPLIT,q,add(q,(.11,.149,-.064)),.027,.004,5)
    return m


def fallen():
    """A sal trunk trapped under a fork. Both hand placements follow
    the main axis x, .346+.063*x, 0 during the whole lever movement.
    """
    m = Part()
    left,right = (-1.304,.264,.0),(1.521,.442,.0)
    m.branch(WOOD,left,right,.183,.179,15,caps=True)
    for point,sign in [(left,-1.),(right,1.)]:
        m.branch(CORE,point,add(point,(sign*.013,sign*.001,.0)),.144,.156,14,caps=True)
        for j in range(7):
            a = j*2.41
            y,z = .142*sin(a),.142*cos(a)
            root = add(point,(.0,y,z))
            m.branch(SPLIT,root,add(root,(sign*(.113+.051*cos(j)),y*.11,z*.143)),
                     .032,.009,4,caps=True)
    m.branch(WOOD,(-.926,.184,-.39),(.526,.474,-.722),.231,.159,11,caps=True)
    m.branch(WOOD,(.526,.474,-.722),(1.314,.123,-.96),.164,.117,11,caps=True)
    m.branch(WOOD,(-1.006,.29,.0),(-.851,.241,-.381),.143,.161,9)
    m.branch(SPLIT,(-.536,.247,-.56),(.713,.963,-.193),.123,.074,8,caps=True)
    m.branch(SPLIT,(.691,.957,-.207),(1.187,1.229,.273),.076,.052,8,caps=True)
    m.branch(WOOD,(.361,.392,-.111),(.519,.069,.796),.098,.076,9,caps=True)
    m.branch(SPLIT,(.411,.236,.27),(.779,.036,.512),.056,.032,6)
    for j in range(7):
        x = -.716+.203*j
        low = (x,.234+.213*(x+.716),-.454-.216*(x+.716))
        high = add(low,(.093,.316+.106*cos(j*2.31),-.067-.071*sin(j*2.16)))
        m.branch(WOOD,low,high,.049,.014,5,caps=True)
        m.branch(SPLIT,high,add(high,(.077,.116,-.077)),.017,.004,4)
    # Thin, torn lengths of bark stand away from the main trunk. Leave
    # smooth unbroken sections at the two grip positions.
    for j in range(11):
        a = 2.41*j
        x = -.583+.071*sin(a)
        y,z = .183*sin(a),.183*cos(a)
        p = (x,.346+.063*x+y,z)
        q = add(p,(.242+.174*cos(a),.021+.146*y,.166*z))
        r = add(q,(.511+.164*cos(a),.019-.081*y,-.212*z))
        paint = tint(WOOD,.814+.31*sin(a))
        m.branch(paint,p,q,.028,.024,5)
        m.branch(paint,q,r,.024,.013,5)
    for i in range(3):
        x = -.281+.063*i
        m.branch(FIBRE,(x,.346+.063*x,.0),(x+.031,.348+.063*x,.0),.192,.192,13)
    return m


def shadows():
    flags,roots,split = Part(),Part(),Part()
    contact(flags,(.0,.0,.0),(.403,.37),.74,solid=.397)
    trunk(flags,(.0,.0,.0),(.0,1.397,.0),.099,.34)
    contact(roots,(.0,.0,.0),(.771,.613),.69)
    trunk(roots,(.0,.717,.0),(2.01,.17,.0),.349,.58)
    contact(split,(.16,.083,-.29),(2.053,1.164),.553,count=16,solid=.219)
    trunk(split,(-1.304,.264,.0),(1.521,.442,.0),.344,.618)
    trunk(split,(-.926,.184,-.39),(1.314,.123,-.96),.313,.563)
    trunk(split,(.361,.392,-.111),(.519,.069,.796),.177,.431)
    return {"MarchStickShade":flags,"BentTreeShade":roots,"SplitTreeShade":split}


def parts():
    return {**march_ford.parts(),**march_heights.parts(),
            **debris(),**shadows(),"MarchStick":warning(),"MarchVerge":leaves(),
            "BentTree":obstacle(),"SplitTree":fallen()}
