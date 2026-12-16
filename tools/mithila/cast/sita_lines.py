"""Six exchanges with Janaka. Sita's left hand rests across her right.
Release the near hand at the wrist, opening the fingers after the elbow leads.
"""
from lines import *
from argparse import ArgumentParser

class Sita(Acting):
    arm_rest=[.211,-.074,-33.,-26.,-13.,.12,.0]

    def open(self,*keys,begin=.0,end=None):
        self.arm('l',*keys)
        # Blend back into her own folded hands at either end of the sentence.
        end=self.length if end is None else end
        self.gesture=[begin+.02,begin+.39,end-.47,end-.05]
        for name,values in self.arms.items():
            part=name.removesuffix('_l')
            parent={'upperarm':'clavicle','lowerarm':'upperarm','hand':'lowerarm'}.get(part)
            delay={'upperarm':0.,'lowerarm':.029,'hand':.118}.get(part,.157)
            if not parent:
                finger,j=part.split('_')
                parent='hand' if j=='01' else finger+'_%02d'%(int(j)-1)
            a=self.idle.names.index(parent+'_l')
            b=self.idle.names.index(name)
            frame=self.idle.basis[61]@self.idle.rest
            rest=frame[a].T@frame[b]
            weight=self.pulse(begin+delay,begin+.49+delay,end-.6+delay,end-.17+delay)
            data=np.array(values)
            rot=Rotation.from_quat(data[:,1:]).as_matrix()
            diff=Rotation.from_matrix(rest.T@rot).as_rotvec()
            pose=Rotation.from_matrix(rest@Rotation.from_rotvec(diff*weight[:,None]).as_matrix()).as_quat()
            for i in range(1,len(pose)):
                if pose[i-1]@pose[i]<0.:pose[i]*=-1
            self.arms[name]=np.column_stack([self.t,pose]).round(7).tolist()

    def packed(self):
        data=super().packed()
        if self.arms:data['gesture']=self.gesture
        return data

def childhood(a):
    # "When I was small" — find the height in the air, then remember.
    a.look(.19,1.06,8.,-9.5)
    a.bend(.04,.72,1.56,3.,1.7,-2.9,.34)
    a.expression(.0,.51,1.53,.12,.015,.235,.21)
    a.open((.44,.279,.094,-13.,-23.,-19.,.27,.0),
           (.92,.36,.36,-5.,-8.,-72.,.78,.0),
           (1.32,.365,.391,-17.,-11.,-72.,.77,.0),
           (1.97,.264,.154,-23.,-9.,-38.,.42,.0),
           (2.39,.243,.012,-29.,-21.,-22.,.16,.0),end=2.95)
    a.look(1.53,2.52,-13.5,6.8)
    a.bend(1.38,2.23,3.16,-4.,-2.7,2.9,.29)
    a.expression(1.11,1.83,2.91,.24,.061,.11,.16)
    a.bend(2.65,3.38,4.08,.0,1.3,-2.7,.10)
    a.expression(2.04,3.16,4.17,.0,.04,.272,.37)

def banners(a):
    # The gaze follows the moving banners before the hand indicates their old place.
    a.look(.13,1.85,17.,12.)
    a.bend(.08,.84,2.37,5.4,-3.2,-2.1,.81)
    a.expression(.06,.59,1.8,.16,.076,.03,.54)
    a.open((.56,.33,.096,-19.,-11.,4.,.22,.15),
           (1.28,.451,.47,12.,24.,21.,.547,.37),
           (1.63,.378,.53,17.,33.,28.,.73,.26),
           (1.99,.356,.424,14.,28.,34.,.66,.09),
           (2.56,.312,.314,-8.,4.,57.,.84,.0),
           (3.15,.243,.161,-22.,-12.,32.,.49,.0),begin=.115)
    a.bend(2.03,2.71,3.81,-1.,1.1,3.9,.31)
    a.expression(2.04,2.41,3.89,.32,.021,.22,.28)
    a.expression(2.43,3.19,3.89,.0,.0,.18,.05)

def question(a):
    # Leave the question with him. The hand recedes before "Father".
    a.expression(.09,.35,1.51,.34,.11,-.19,.25)
    a.bend(.05,.56,1.54,-1.1,-2.4,-2.9,.17)
    a.open((.37,.261,.099,-19.,-16.,18.,.38,.0),
           (.79,.269,.358,-17.,7.,62.,.63,.09),
           (1.43,.277,.481,-13.,8.,69.,.77,.0),
           (1.88,.263,.401,-14.,12.,65.,.61,.0),
           (2.33,.252,.198,-21.,-7.,37.,.39,.0))
    a.bend(1.12,1.98,3.11,.92,3.8,2.56,.39)
    a.expression(1.02,1.69,3.24,.067,.27,-.156,.61)

def ask_me(a):
    # Indicate herself once and soften on the quiet second clause.
    a.bend(.03,.45,1.44,-1.4,2.3,.45,.16)
    a.expression(.03,.48,1.39,.135,.002,-.133,.43)
    a.open((.36,.299,.14,-27.,-1.,12.,.32,.04),
           (.71,.27,.346,-43.,28.,22.,.57,.096),
           (1.11,.254,.351,-47.,32.,16.,.59,.087),
           (1.72,.26,.372,-35.,19.,.0,.47,.028),
           (2.19,.24,.178,-32.,-4.,-21.,.39,.0),
           (2.68,.226,.051,-29.,-17.,-26.,.3,.0))
    a.look(1.29,1.79,-2.6,-8.)
    a.bend(1.33,1.79,3.13,.0,.94,-3.4,.57)
    a.expression(1.25,2.06,3.35,.061,.086,.205,.37)

def dust(a):
    # A deliberately still response. Reconsider the rush to send word.
    a.look(.54,1.25,-9.,4.)
    a.bend(.13,.85,1.91,-2.6,-1.85,3.4,.35)
    a.expression(.03,.49,1.55,.31,.095,-.22,.45)
    a.expression(1.02,1.59,2.92,.075,.236,-.15,.62)
    a.look(1.87,2.37,3.4,-6.3)
    a.bend(1.55,2.39,3.61,1.58,2.63,-1.63,.15)

def beside(a):
    # She remembers where Rama stood, then makes the decision facing Janaka.
    a.look(.23,1.49,-13.,3.)
    a.bend(.11,.74,2.09,-4.9,-.77,-2.8,.51)
    a.expression(.06,.71,2.32,.15,.125,.13,.55)
    a.open((1.69,.249,.037,-23.,-22.,-16.,.24,.0),
           (2.27,.252,.178,-25.,-8.,14.,.42,.0),
           (2.62,.274,.313,-36.,20.,14.,.49,.0),
           (2.99,.28,.432,-31.,18.,38.,.68,.0),
           (3.42,.285,.519,-19.,6.,56.,.79,.0),
           (3.83,.262,.214,-22.,-9.,43.,.48,.0),begin=1.45)
    a.bend(1.66,2.37,3.04,.61,2.83,.35,.08)
    a.bend(2.64,3.31,4.36,1.52,-1.42,2.27,.13)
    a.expression(1.88,2.53,3.68,.118,.16,-.102,.28)
    a.expression(2.71,3.37,4.36,.061,.015,.283,.33)

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('name')
    cli.add_argument('--source',default='court-sita-lines')
    args=cli.parse_args()
    source=json.loads((CACHE/(args.source+'.json')).read_text())
    render('sita',source,{'blue-0':childhood,'blue-2':banners,
        'assembly-0':question,'assembly-2':ask_me,'return-0':dust,'return-2':beside},args.name,Sita)
