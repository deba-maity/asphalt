"""Palm contact on ritual vessels and palm-leaf manuscripts, in rig coordinates."""
from math import cos, sin, pi
import numpy as np
from action import euler, inverse, rotate
from offering import cradle, clearance, jar_gap

GOODS = {'Miller':'Grain', 'WaterBearer':'Kalash',
         'WeddingPriest':'Flame', 'Vasishtha':'Rice','Bharadvaja':'Light',
         'Valmiki':'Manuscripts','Sutikshna':'Gourd','Agastya':'Gourd','WaterPriest':'Copper'}
FORM = {'Copper':'jar','Gourd':'jar','Kalash':'jar','Manuscripts':'book','Rice':'dish',
        'Flame':'dish','Light':'dish','Grain':'basket'}
# Wrist position in mm, rotation, individual MCP bend, adjustment to thumb reach.
CONTACT = {
 ('dish','r'):((212.585,-2.763,-58.393),(-28.683,40.627,202.047),(12.141,7.31,6.104,6.949),(5.271,-5.57,3.7)),
 ('dish','l'):((212.485,-3.289,-57.878),(-29.072,41.269,201.433),(12.162,7.081,5.907,6.684),(4.89,-5.787,4.509)),
 ('jar','r'):((187.667,-77.829,-55.443),(-39.684,36.517,204.004),(11.378,7.783,6.,4.472),(1.604,-1.381,1.247)),
 ('jar','l'):((187.592,-77.638,-55.187),(-39.766,36.552,203.973),(11.285,7.716,5.971,4.295),(1.805,-1.428,1.413)),
 ('book','r'):((236.133,-49.686,-54.869),(-4.879,46.482,197.789),(18.846,8.658,7.285,19.966),(-8.475,11.476,.005)),
 ('book','l'):((237.568,-45.759,-55.108),(-6.953,45.395,199.782),(17.777,5.945,7.6,21.202),(-9.762,11.049,-.701)),
 ('basket','r'):((211.58,-9.645,-58.317),(-29.322,41.533,201.886),(11.352,7.429,6.235,6.326),(5.15,21.,7.)),
 ('basket','l'):((212.468,-10.009,-58.74),(-29.387,41.392,201.686),(11.221,7.312,6.249,6.796),(3.76,21.,7.)),
}


def distance(points, key):
    if FORM[key]=='jar':
        return jar_gap(points)
    if key=='Manuscripts':
        # The boards are thin and the leaves project a little at both ends.
        return (np.abs(points-[0.,2.,0.])-[170.,51.,74.]).max(1)
    return clearance(points,FORM[key]=='basket')


def carry(rig,r,key,frame,t):
    a=pi*t/2.6
    lift=.5-.5*cos(a)
    wave=sin(a)
    name=r['name']
    if name=='Miller':
        origin=np.array([.003-.006*lift,1.174+.031*lift,.322+.025*lift])
        tilt=euler(-4.1-.77*lift,-.9-1.6*lift,.7*wave)
    elif name=='WaterBearer':
        origin=np.array([.004+.019*lift,1.213+.017*lift,.331+.026*lift])
        tilt=euler(-1.4-1.36*lift,1.5+4.5*lift,1.2*wave)
    elif key in ('Light','Flame'):
        # The tray remains level while the five wicks trace a small arc.
        side=1. if name=='Bharadvaja' else -1.
        origin=np.array([side*.043*wave,1.183+.078*lift,.348+.046*lift])
        tilt=euler(.87*wave,side*(6.+8.*wave),.7*cos(a))
    elif key=='Manuscripts':
        origin=np.array([-.011+.022*lift,1.154+.074*lift,.337+.044*lift])
        tilt=euler(-4.1+8.6*lift,-2.4+6.*wave,1.8*cos(a))
    elif FORM[key]=='jar':
        bias={'Agastya':-.042,'Sutikshna':.041,'WaterPriest':.006}.get(name,0.)
        origin=np.array([bias+.018*wave,1.189+.069*lift,.343+.031*lift])
        tilt=euler(1.6+1.4*wave,6.3*wave+bias*157.,1.6*cos(a))
    else:
        origin=np.array([.023*wave,1.164+.069*lift,.32+.061*lift])
        tilt=euler(1.3*wave,-6.1+4.7*wave,2.*cos(a))
    for side,d in [('r',-1.),('l',1.)]:
        wrist,angles,bend,delta=CONTACT[FORM[key],side]
        local=euler(angles[0],d*angles[1],d*angles[2])
        place=np.array(wrist)*[d*.001,.001,.001]
        thumb=(np.array([[-19,20,49],[-36,27,66],[-51,29,91]])+wrist+
               np.array([.24,.65,1.])[:,None]*delta)*.001
        cradle(rig,side,origin,tilt,lift,place,local,bend,thumb,align=name in ('Miller','WaterBearer'))
        if side=='r' and t==0.:
            rot=inverse(local)
            rig.M.j['nodes'][frame].update(translation=rotate(rot,-place).tolist(),rotation=rot.tolist())
