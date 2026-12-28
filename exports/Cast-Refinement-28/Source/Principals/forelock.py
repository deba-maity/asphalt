"""Free strands at the temples, attached to the same socket as the portrait."""
from locks import *
def wisp(M,frame,loose):
 ink=M.material('Hair | tendrils',tint('1b0e12'),.06,.43)
 light=M.material('Hair | tendril tips',tint('442724'),.07,.431)
 g=Comb(M)
 rng=np.random.default_rng(227)
 keys=[[70,125,49],[74,112,50],[73,94,53],[71,81,54],[73,67,56],[78,56,54],[79,43,49],[72,26,46]]
 t=np.linspace(0.,1.,32)
 for s in [-1,1]:
  arr=np.array(keys,float)
  if s==-1:
   arr[3:,0]-=[2.,2.,5.,5.,6.]
   arr[2:,2]+=[3.,2.,3.,6.,9.,8.]
  if loose:arr[-3:,1]-=[10.,19.,27.];arr[-3:,2]+=7.
  for i in range(8):
   bias=rng.normal(0.,1.36,3)*[1.,.5,1.]
   P=sample((arr+bias+rng.normal(0.,.622,arr.shape))*[s,1,1],t)*.001
   w=(.001556 if not i else rng.uniform(.000167,.000414))*(1.-.965*t)**.881
   g.wire(ink if i%3!=1 else light,P,w,8 if not i else 5)
  # Small arcs following the centre part.
  for i in range(26):
   o=rng.normal(0.,1.,3)
   u=(i+1)*.55
   curve=np.array([[3,191,53-u],[24,193,54-u],[51,180,47-u],[75,159,35-u],[87,131,24-u],[84,101,22-u]])
   P=sample((curve+o*.618+rng.normal(0.,1.853,curve.shape))*[s,1,1],t)*.001
   g.wire(ink if i%3 else light,P,.000146*(.24+.827*np.sin(t*pi)),5)
 g.finish(frame,'Temple wisps')
