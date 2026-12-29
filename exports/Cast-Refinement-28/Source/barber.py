"""Short arched hair, shaped curls of the moustache and temple hair under metal or cloth."""
from coif import Curl
from action import *
from armour import KIT
# Length of the moustache, upsweep, height, fullness and part.
CUTS={
 'Yajnashatru':(58,-7,39,6,.9),'Hemamali':(46,19,40,6,.1),
 'Prithugriva':(58,23,40,7,.52),'Kalakarmuka':(49,-14,39,5,.39),
 'Pramathi':(51,8,37,6,.59),'Rudhiraksha':(57,2,39,8,.24),
 'Karaviraksha':(62,21,38,6,.58),'Mahakapala':(64,-8,41,8,.89),
 'Shyenagami':(51,16,39,5,.6),'Mahamali':(62,16,39,7,.51),
 'Durjaya':(58,-19,38,8,.79),'Sthulaksha':(48,-9,39,6,.61),
 'SpearGuard':(43,7,38,4,.31),'ChariotGuard':(49,24,39,6,.62),
 'Footman01':(54,8,39,4.3,.94),'HermitageLancer':(47,-8,38,4,.81),
 'Footman03':(51,-9,38,5,.42),'PalaceGuard':(46,4,39,4,.56),
 'ThirdClaimant':(61,16,38,5,.31),'Attendant02':(58,21,40,7,.5),
 'BannerBearer':(53,11,39,4.3,.531),'GateSentry':(49,2,38,4,.31),
 'RakshasaCaptain':(68,24,39,7,.68),'RivalPrince':(51,6,39,6,.5),
 'Prahasta':(63,11,38,8,.19),'Mahodara':(65,-19,39,7,.81),
 'Mahaparshva':(55,-4,39,6,.25),'Khara':(65,11,40,8,.86),
 'MarichaHost':(53,17,39,5,.63),'Dushana':(56,-8,41,6,.1),
 'Devantaka':(62,23,38,7,.8),'Trishira':(55,12,41,6,.48),
 'Narantaka':(42,-11,40,5,.79),'Atikaya':(56,22,38,5,.44),
 'Subahu':(66,3,38,8,.69),'Jambumali':(52,-13,39,5,.88)}
def groom(M,F,r,points):
 name=r['name']
 from whiskers import FIELD,beard
 if name in FIELD:beard(M,F,r,FIELD[name])
 if name not in KIT or r['sex']!='M':return
 strong=name in ('Kumbhakarna','Viradha')
 cut=None if name in FIELD else CUTS.get(name)
 c=Curl(M,dict(r,grey=r['grey']*.71));rnd=c.seed
 for s in [-1,1]:
  if cut:
   w,turn,h,thick,part=cut
   coeff=.817 if r['face']=='lakshmana' else .748
   w=w*coeff+3.
   turn*=.91
   thick*=.74
   for j in range(24):
    u=(j+.5)/24.
    delta=thick*(u-.5)*1.37
    root=.13+1.6*part+u*.63
    top=h+delta+1.04*sin(2.43*j+s)-.94
    bg=rnd.uniform(-1.27,1.14)
    pts=[[s*root,top-1.,109.9],[s*(2.4+u),top+1.71,119.9+bg],[s*10,top+.67,120.3+bg],[s*17,top-1.6,118.7+bg],[s*26,top-5.,114.3+bg],
     [s*(.66*w+7.),top-8.4,110.6+bg],[s*(.927*w+.131*j),top-9.+.26*turn,102.9-u*2.+bg],[s*(w+1.+4.*u),h-12.+delta*.38+.64*turn,98.-4.*u],
     [s*(w-2.+3.*u),h-13.+delta*.1+turn*.91+.79*sin(j*3),94.-u*2.]]
    if j%4 in (2,3):pts=pts[:5+j%3]
    c.lock(pts,[.067,.67,1.08,1.13,1.04,.612,.38,.029],3,34,(0,1,1,2,1,2)[j%6],7)
  if KIT[name][1]!='open':
   for j in range(10):
    u=j/9.
    c.lock([[s*40,139,-42],[s*65,143.-u*7.,-53+79*u],[s*78,127,-62+99*u],[s*76,94,-71+105*u],
     [s*(69+4*u),60+14*u,-77+106*u],[s*61,27+24*u,-67+94*u],[s*54,17+15*u,-74+93*u]], [4,11,9,7,6,3,.1],2,27,(j%4==3)+1,8)
   for j in range(4):
    u=j/3
    c.lock([[s*61,135,44],[s*77,113,36.+u*4],[s*73,91,46],[s*65,65,46+u*6],[s*64,48+u*8,38+u*9]],[2,4,5,3,.06],2,22,1)
 if cut or KIT[name][1]!='open':c.finish(F)
