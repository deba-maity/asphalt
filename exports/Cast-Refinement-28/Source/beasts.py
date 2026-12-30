from joints import *
from jewels import colours,signet
def domesticated(M,r):
 kind=r['kind']
 root=M.base
 mats=colours(M,r['gem'],r['skirt'])
 antique,gold,shine,ruby,hide,lining=mats
 M.clay=M.material('Groomed coat',[1.,1.,1.],.04,.652)
 if kind=='horse':
  body=part(M,'mare',root)
  # Turn the head around the poll, leaving the base of the neck with the chest.
  pivot=M.node('Gaze',None,root,translation=[0,2.037,1.343])
  head=part(M,'crest',pivot,[0,-.727,-.693])
  from ashva import pose,stance
  pose(M,r,pivot)
  tail=part(M,'switch',root,[0,1.48,-.916])
  swing(M,tail,[6,2,17],2.,[4.8,0,0],2)
  for s in [-1,1]:
   ear=part(M,'pinna',head,[s*.083,.798,.666],s)
   swing(M,ear,[8,s*7,4.21*s],s*2.,[4,9*s,4*s],4)
   for rear in (False,True):
    upper=part(M,'hind' if rear else 'fore',root,[s*.215,1.075,-.69 if rear else .57])
    lower=part(M,'hoof',upper,[0,-.59,-.083 if rear else -.012])
    shoe=part(M,'shoe',lower,[0,-.485,.046])
    stance(M,r,s,rear,upper,lower,shoe)
  from stud import tack
  tack(M,r,mats,head,tail)
 elif kind=='bovine':
  body=part(M,'cow_body',root)
  head=part(M,'cow_head',body,[0,1.293,1.064],label='Gaze')
  swing(M,head,[12.3,-7.1,1.94],.841,[9.,-5,0])
  tail=part(M,'cow_tail',body,[0,1.199,-.841])
  swing(M,tail,[5,6,19.3],.88,[2.,0,2.11],3)
  for s in [-1,1]:
   for rear in [False,True]:
    limb=part(M,'cow_rear' if rear else 'cow_front',root,[s*.19,.921,-.583 if rear else .447])
    part(M,'cow_foot',limb,[0,-.487,-.052 if rear else .0])
  g=Metalwork(M)
  g.wire(hide,[[.26*sin(t),1.18+.307*cos(t),.73-.061*cos(t)]for t in np.linspace(0,2*pi,81)],.017)
  g.wire(gold,[[0,.936,.79],[0,.79,.822]],[.018,.046],16)
  g.oval(antique,[0,.782,.822],[.062,.028,.059],21,12)
  g.oval(gold,[0,.754,.822],.022)
  g.finish(body,'Pasture bell')
 else:
  body=part(M,'gaja',root)
  from caparison import saddlecloth,platform,anklets
  saddlecloth(M,body,r['name']=='WarElephant',mats)
  platform(M,body,r['name']=='WarElephant',mats)
  feet={}
  head=part(M,'gaja_head',body,[0,2.148,1.217],label='Gaze')
  swing(M,head,[3.5,5.31,-.75],1.61)
  tail=part(M,'gaja_tail',body,[0,2.001,-1.468])
  swing(M,tail,[8.57,1.4,15.],0,[9,0,0],2)
  flag=part(M,'dhvaja',body,[.11,4.53,-.699])
  swing(M,flag,[3.94,15.34,.68],.12,[-2.57,18,0],2)
  from howdah import trunk,dress
  trunk(M,head,r['name']=='WarElephant')
  for s in [-1,1]:
   from howdah import fan
   fan(M,head,s,r)
   for rear in [False,True]:
    limb=part(M,'gaja_haunch' if rear else 'gaja_shoulder',root,[.437*s,1.84,-.86 if rear else .782])
    feet[s,rear]=part(M,'gaja_calf' if rear else 'gaja_arm',limb,[0,-.928,0])
  anklets(M,feet,r['name']=='WarElephant',mats)
  from howdah import plates
  plates(M,head,mats,r["name"]=="WarElephant")
  dress(M,root,head,r,mats)
 return M
