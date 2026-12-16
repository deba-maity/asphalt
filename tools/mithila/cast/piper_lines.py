"""Malini's seventeen speaking turns. Her right hand holds the bamboo,
so decisions, invitations and the memory of the call travel through her left.
"""
from king_lines import Court
from regents import *
import sys

# Hand marks in actor space. Position, direction toward the middle finger,
# palm normal and amount of extension. Eyelines and palms lead the chest.
REST=(.178,1.045,.198, -.82,-.42,.21, -.331,.234,-.936,.08)
LIFT=(.229,1.192,.225, -.544,.172,.75, -.612,.66,-.416,.39)
CHEST=(.136,1.312,.243, -.817,.159,.33, -.412,.138,-.956,.463)
HEAR=(.149,1.537,.121, -.313,.945,.152, -.667,.079,.713,.643)
ANSWER=(.186,1.287,.326, -.277,.166,.853, -.186,.949,-.184,.718)
ASK=(.251,1.312,.289, -.047,.143,.931, -.346,.935,-.125,.788)
QUIET=(.272,1.259,.341, .116,.018,.966, -.244,-.948,.093,.573)
HERE=(.202,1.176,.324, -.118,-.427,.871, -.381,-.752,-.383,.414)
MEASURE=(.236,1.397,.317, -.155,.919,.176, -.727,.067,.675,.635)
ROUTE=(.359,1.348,.369, .182,.059,.972, -.86,.386,.121,.648)
OPEN=(.473,1.327,.231, .741,.125,.668, -.123,.824,.23,.862)
ACROSS=(.132,1.353,.351, -.715,.146,.646, -.273,.925,-.377,.63)
ALOFT=(.322,1.523,.313, .166,.681,.663, -.748,.445,-.122,.701)
FLOWER=(.211,1.324,.288, -.374,.453,.727, -.458,.377,-.563,.113)
THREAD=(.288,1.251,.332, .067,.143,.974, -.197,.968,-.187,.386)
PALM=(.113,1.248,.271, -.579,-.28,.788, -.273,.903,.35,.652)


class Musician(Court):
    def signal(self,*marks):
        frame=Sovereign(self.pose_source,'RestMalini','malini')
        frame.time=self.t
        frame.phase=self.t*.961
        frame.clip='gesture'
        frame.p=np.repeat(frame.p[61:62],self.n,0)
        frame.basis=np.repeat(frame.basis[61:62],self.n,0)
        rows=np.array([[.0,*REST],*[[time,*pose] for time,pose in marks],[self.length,*REST]])
        assert (np.diff(rows[:,0])>.0).all()
        def trace(section,delay):
            t=np.maximum(.0,self.t-delay)
            p=PchipInterpolator(rows[:,0],rows[:,section])
            c=CubicSpline(rows[:,0],rows[:,section],bc_type='clamped')
            return .746*p(t)+.254*c(t)
        def pose_path(wrist,pointer,palm,spread,pole):
            target=trace(slice(1,4),.0)
            finger=unit(trace(slice(4,7),.038))
            outward=unit(trace(slice(7,10),.073))
            spread=trace(10,.088)
            reach=smooth(target[:,2],.195,.318)
            lift=smooth(target[:,1],1.371,1.543)
            pole=mix(pole,np.array([.657,-.83,-.355]),reach)
            pole=mix(pole,np.array([.386,-1.07,.376]),lift)
            return target,finger,outward,spread,pole
        frame.pose_path=pose_path
        frame.arms('l')
        self.arms=frame.sequences
        # Keep the turn of the palm continuous when the gesture moves
        # through the near-vertical hand pose midway through a sentence.
        for name,data in self.arms.items():
            rate=3.23 if name.startswith(('hand_','lowerarm_')) else 2.18
            m=np.array(data)
            q=m[:,1:].copy()
            for i in range(1,len(q)):
                if q[i]@q[i-1]<.0:q[i]*=-1
            m[:,1:]=unit(gaussian_filter1d(q,rate,axis=0,mode='nearest'))
            self.arms[name]=m.tolist()
        self.gesture=[.0,.301,self.length-.51,self.length-.036]


def far_bank(a):
    # Her hand almost cups the ear, then travels out on "even when I stop".
    a.look(.046,.776,-12.7,-10.8)
    a.bend(.0,.576,1.417,-5.5,3.8,-2.24,.19)
    a.expression(.0,.305,1.721,.163,.304,.03,.744)
    a.look(1.54,2.117,9.66,2.67)
    a.bend(1.346,2.196,3.208,4.5,-2.117,3.94,.333)
    a.expression(1.296,2.126,3.012,.31,.122,.143,.282)
    a.expression(2.677,3.411,4.212,.077,.12,.382,.332)
    a.bend(2.952,3.566,4.229,-2.96,2.18,1.11,.109)
    a.signal((.534,LIFT),(1.135,CHEST),(1.646,MEASURE),(2.261,HEAR),
             (2.671,HEAR),(3.149,MEASURE),(3.783,ANSWER))

def brother(a):
    a.look(.0,.34,-8.8,1.62)
    a.bend(.0,.448,1.982,3.486,4.11,-4.37,.51)
    a.expression(.0,.263,1.408,.572,.146,.126,.437)
    a.expression(.979,1.416,2.217,.123,.07,.46,.29)
    a.signal((.451,CHEST),(.894,ANSWER),(1.56,ASK))

def footsteps(a):
    a.bend(.0,.684,1.807,2.25,-2.74,2.79,.21)
    a.expression(.0,.319,1.873,.123,.064,.436,.845)
    a.look(1.287,2.401,-2.1,-15.16)
    a.bend(1.297,2.236,3.286,-2.91,5.27,-2.01,.271)
    a.expression(1.364,2.294,3.08,.119,.16,.22,.154)
    a.look(3.723,4.352,14.64,1.37)
    a.bend(2.986,3.782,5.326,6.74,-1.39,-2.46,.45)
    a.expression(3.012,3.721,5.403,.345,.0,.361,.616)
    a.signal((.624,PALM),(1.371,ANSWER),(2.23,HERE),(2.711,HERE),
             (3.273,THREAD),(3.991,ROUTE),(4.631,ASK))

def fish(a):
    a.look(.04,.65,12.39,-8.72)
    a.bend(.0,.628,1.362,4.82,2.86,-1.69,.192)
    a.bend(.919,1.418,2.254,-4.32,-2.283,4.29,.23)
    a.expression(.0,.36,1.098,.343,.041,.164,.216)
    a.expression(.692,1.381,2.397,.095,.017,.571,.436)
    a.signal((.517,LIFT),(1.08,ASK),(1.521,OPEN))

def lanes(a):
    a.bend(.0,.607,1.748,-5.824,1.93,1.45,.277)
    a.expression(.0,.515,2.322,.276,.196,.056,.976)
    a.look(.526,1.817,-15.62,1.31)
    a.bend(1.32,2.189,3.075,2.186,-2.387,-2.012,.258)
    a.expression(1.898,2.525,3.823,.182,.098,.207,.43)
    a.look(2.508,3.37,-12.61,.63)
    a.look(3.705,4.84,17.38,2.61)
    a.bend(2.474,3.003,3.719,-5.109,1.443,2.33,.152)
    a.bend(3.546,4.489,5.468,7.93,-1.36,-1.73,.246)
    a.expression(3.467,4.39,5.356,.345,.081,.235,.398)
    a.signal((.536,LIFT),(1.153,MEASURE),(1.808,QUIET),(2.391,THREAD),
             (3.16,ACROSS),(3.473,ACROSS),(4.007,ASK),(4.635,OPEN),(5.012,ROUTE))

def mend(a):
    a.expression(.034,.515,1.622,.334,.084,.215,.337)
    a.bend(.0,.691,1.843,-4.38,2.297,3.84,.232)
    a.look(.812,1.856,14.52,1.87)
    a.bend(1.224,1.972,2.919,5.27,-2.63,-1.967,.268)
    a.expression(1.015,1.864,3.071,.174,.015,.546,.476)
    a.signal((.479,PALM),(1.158,ASK),(1.961,ROUTE),(2.497,ANSWER))

def loom(a):
    a.look(.047,.91,-11.86,.83)
    a.bend(.0,.588,1.542,-4.33,-2.27,2.81,.219)
    a.expression(.0,.413,2.117,.217,.065,.344,.597)
    a.look(1.57,2.362,14.57,2.2)
    a.bend(1.057,1.833,2.866,6.187,2.37,-2.11,.369)
    a.expression(1.38,2.11,3.036,.292,.112,.188,.153)
    a.look(2.532,3.902,4.1,-8.21)
    a.bend(2.137,3.462,4.684,2.463,4.186,-2.49,.442)
    a.expression(2.683,3.547,4.761,.197,.042,.347,.596)
    a.signal((.563,ASK),(1.192,ROUTE),(1.924,OPEN),(2.602,THREAD),
             (3.127,FLOWER),(3.559,ACROSS),(4.131,THREAD))


def square(a):
    # Shade her eyes, then point to the empty basin.
    a.look(.054,1.334,13.92,7.84)
    a.bend(.021,.691,1.694,5.631,-3.81,-2.118,.33)
    a.expression(.0,.36,2.614,.163,.348,.036,1.07)
    a.bend(1.357,2.211,3.632,-3.814,2.92,2.37,.28)
    a.look(2.503,3.782,8.11,-13.31)
    a.bend(2.884,3.718,4.722,4.417,4.3,.93,.251)
    a.expression(2.336,3.38,4.663,.278,.233,.044,.473)
    shade=(.206,1.591,.234, -.68,.43,.55, -.393,-.871,-.193,.846)
    a.signal((.599,MEASURE),(1.167,shade),(1.667,shade),(2.332,ASK),
             (2.917,THREAD),(3.617,HERE),(3.964,QUIET))

def invitation(a):
    a.bend(.0,.445,1.323,3.627,1.85,3.251,.27)
    a.expression(.0,.353,1.519,.112,.062,.398,.273)
    a.look(.579,.991,-1.,-7.243)
    a.bend(1.192,1.684,2.48,-1.657,3.841,-1.631,.213)
    a.expression(.891,1.633,2.657,.241,.023,.397,.409)
    a.signal((.663,CHEST),(1.301,ANSWER),(1.814,ASK))

def garden(a):
    a.bend(.0,.624,1.835,-3.772,2.124,.969,.243)
    a.look(.31,1.361,-12.55,2.1)
    a.expression(.0,.356,1.812,.236,.074,.211,.863)
    a.bend(1.225,2.149,3.031,2.758,-2.106,-1.41,.147)
    a.expression(1.301,2.064,3.034,.195,.021,.344,.313)
    a.look(2.572,3.651,10.28,10.646)
    a.bend(2.48,3.376,4.396,5.862,-3.992,3.195,.242)
    a.expression(2.363,3.364,4.547,.329,.043,.253,.511)
    a.signal((.547,LIFT),(.981,ACROSS),(1.649,ASK),(2.413,ROUTE),
             (3.126,ALOFT),(3.688,ALOFT))

def refrain(a):
    a.look(.02,.624,-9.34,-10.23)
    a.bend(.0,.47,1.318,-4.3,3.23,-1.69,.15)
    a.expression(.0,.385,1.423,.197,.143,.123,.44)
    a.bend(.827,1.519,2.427,1.848,-2.149,2.397,.261)
    a.expression(.84,1.596,2.636,.124,.081,.432,.403)
    a.signal((.548,PALM),(1.349,CHEST),(1.818,CHEST))

def different(a):
    a.bend(.0,.556,1.636,3.387,2.623,-2.618,.276)
    a.expression(.0,.461,2.319,.188,.057,.316,.764)
    a.look(.862,2.262,3.117,-11.512)
    a.bend(1.443,2.197,3.469,-1.746,4.633,1.418,.36)
    a.expression(1.716,2.375,3.394,.236,.149,.189,.233)
    a.look(2.928,3.906,-11.3,-2.48)
    a.bend(2.69,3.514,4.403,-6.224,-1.661,-2.193,.27)
    a.bend(3.991,4.461,5.124,1.935,2.317,.884,.082)
    a.expression(2.912,3.791,5.145,.211,.061,.374,.623)
    a.signal((.568,ASK),(1.26,THREAD),(2.037,FLOWER),(2.483,PALM),
             (3.127,CHEST),(3.714,ACROSS),(4.506,ASK))

def centre(a):
    a.look(.0,.996,.813,-12.633)
    a.bend(.0,.63,1.938,1.281,4.827,-1.94,.441)
    a.expression(.0,.321,1.871,.18,.085,.27,.731)
    a.bend(1.273,2.037,2.891,-3.312,-2.36,1.526,.213)
    a.expression(1.293,2.217,3.776,.354,.081,.293,.553)
    a.bend(2.402,2.969,3.827,2.631,1.261,-1.433,.174)
    a.signal((.506,THREAD),(.994,FLOWER),(1.483,FLOWER),(2.112,QUIET),
             (2.926,ANSWER))

def flames(a):
    a.look(.13,1.211,-13.31,1.53)
    a.bend(.0,.687,1.86,-5.611,-1.386,-1.249,.394)
    a.expression(.0,.482,2.263,.334,.106,.17,.918)
    a.look(1.839,2.781,4.561,-5.734)
    a.bend(1.524,2.37,3.426,3.115,2.654,2.137,.187)
    a.expression(1.67,2.478,3.777,.204,.194,.112,.493)
    a.look(3.018,4.01,15.79,3.321)
    a.bend(2.726,3.588,4.782,6.152,-1.716,-2.562,.261)
    a.expression(3.176,3.994,4.864,.284,.072,.251,.251)
    a.signal((.728,ACROSS),(1.283,ANSWER),(2.076,FLOWER),
             (2.617,THREAD),(3.156,ASK),(3.813,OPEN),(4.263,ROUTE))

def persuade(a):
    a.expression(.0,.351,1.328,.188,.06,.338,.329)
    a.bend(.0,.518,1.246,2.176,3.319,-2.661,.126)
    a.bend(.939,1.589,2.658,-3.617,-2.348,2.285,.343)
    a.look(1.173,2.553,13.386,-4.718)
    a.expression(.953,1.879,2.717,.328,.073,.147,.258)
    a.bend(2.157,2.849,3.644,2.944,2.661,-1.217,.269)
    a.expression(2.134,2.934,3.801,.146,.013,.504,.289)
    a.signal((.449,PALM),(1.071,ASK),(1.819,ROUTE),
             (2.347,FLOWER),(2.872,FLOWER),(3.17,ANSWER))

def last_gate(a):
    # Return to the same hand on the heart as at the palace. This time
    # she lingers over the words, and lets her gaze find Ketu.
    a.look(.325,1.433,13.624,4.03)
    a.bend(.0,.703,2.047,6.13,-2.69,-1.632,.373)
    a.expression(.0,.484,2.239,.226,.067,.363,.592)
    a.bend(1.52,2.173,3.226,-1.793,2.462,1.71,.312)
    a.look(2.163,2.829,-9.14,-8.16)
    a.expression(1.677,2.517,3.583,.124,.206,.071,.268)
    a.bend(2.726,3.763,4.892,-4.826,-1.332,2.731,.376)
    a.expression(2.946,3.773,4.986,.125,.078,.481,.573)
    a.signal((.616,LIFT),(1.281,ROUTE),(1.921,ANSWER),
             (2.659,PALM),(3.424,CHEST),(4.238,CHEST))

def so_did_i(a):
    a.expression(.0,.255,1.716,.074,.169,.333,.435)
    a.bend(.0,.372,.992,-1.624,4.451,1.236,.108)
    a.bend(.677,1.118,1.649,1.53,-1.813,-1.49,.128)
    a.look(.0,.331,-1.331,-7.48)
    a.expression(.464,.953,1.694,.116,.024,.239,.122)

if __name__=='__main__':
    sheet=json.loads((CACHE/'piper-base.json').read_text())
    sheet['clips']['RestMalini']=sheet['clips']['promise/RestPiper']
    render('malini',sheet,{'sister-0':far_bank,'sister-2':brother,'reunion-0':footsteps,'reunion-2':fish,
        'city-0':lanes,'city-2':mend,'weaver-0':loom,'shade-0':square,'welcome-2':invitation,
        'palace-0':garden,'palace-2':refrain,'flowers-0':different,'flowers-2':centre,
        'lamps-0':flames,'lamps-2':persuade,'home-0':last_gate,'home-2':so_did_i},sys.argv[1],Musician)
