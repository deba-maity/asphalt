"""Physical drape of the two princes' silks. UVs remain in the woven chart."""
from face import *
def pleats(M,p,role):
 from tailor import soften
 A=p['attributes']
 if len(M.arr(A['POSITION']))<16000:soften(M,p)
 q=M.arr(A['POSITION']);n=M.arr(A['NORMAL']);tri=M.arr(p['indices']).reshape(-1,3)
 x,y,z=q.copy().T
 u=abs(x)
 side=np.sign(x)
 weight=bell(y-.609,.31)*np.clip((.946-y)/.126,0,1)
 mid=.161+.053*(.732-y)-.072*np.maximum(.0,y-.679)
 angle=np.arctan2(u-mid,z+.017-.024*bell(y-.67,.193))
 # The upper corner of the overfold is arrested by the knot. The bottom
 # flutes open under their own weight and break at the hem above the ankle.
 bias=np.clip((1.-y)*1.38,.0,.92)
 hung=8.*angle-2.6*bias+.82*np.cos(4.*angle+bias*7)+bell(y-.557,.11)*1.49
 flute=np.cos(hung)+.373*np.sin(hung*2.+1.3)+.184*np.cos(hung*3-.54)
 gathered=bell(y-.58,.174)*np.sin(y*59.3+u*23.36+1.68*np.sin(angle*2.))
 heel=bell(y-.416,.083)
 radial=(.0081+.0056*flute+.0041*gathered+.0073*heel)
 if role=='Lakshmana':radial*=.73
 radial*=weight*np.clip((u-.003)*21.,0.,1.)
 radial*=np.where((x<0)&(z>0),.63,1.)
 q[:,0]+=side*np.sin(angle)*radial
 q[:,2]+=np.cos(angle)*radial
 q[:,1]-=weight*(.007*np.cos(angle*3.+y*7.)+.0064*bell(y-.57,.218))+.0161*heel
 # Recompute folds with UV seams welded. Blend the shoulder of each ridge
 # to keep the highlight off the edges between triangles.
 a,b,c=q[tri].transpose(1,0,2)
 normal=np.cross(b-a,c-a)
 points,idx=np.unique(np.rint(q*1.e5).astype(int),axis=0,return_inverse=True)
 idx=idx.ravel()
 result=np.zeros((len(points),3))
 for col in tri.T:np.add.at(result,idx[col],normal)
 surface=norm(result)[idx]
 orient=np.sign(np.sum(surface*n,axis=-1,keepdims=True))
 n=norm(n*.24+surface*.76*orient)
 M.set(A['POSITION'],q);M.set(A['NORMAL'],n)
 A['TANGENT']=M.put(tangents(q,n,M.arr(A['TEXCOORD_0']),tri))
def sash_pin(M,frame,mats,blue):
 from jewels import signet
 bronze,gold,shine,col,under,lining=mats
 g=Metalwork(M)
 # Small setting sewn onto the leather. Belly of the strap runs under
 # the sash, and the clasp leaves room for the strand of prayer beads.
 at=np.array([-.161,.112,.133])
 if not blue:at+=np.array([.004,-.001,-.011])
 signet(g,mats,[.0,.0,.0],.0216 if blue else .0184,12 if blue else 8)
 for k in [-1,1]:
  for j in range(2):
   gap=.027+.006*j
   g.wire(gold if j==0 else bronze,[[x,k*gap,.00087*cos(x*58.)-.0036]for x in np.linspace(-.017,.017,11)],.0017)
   for x in [-.014,.014]:
    g.oval(shine,[x,k*gap,-.001],.0019,8,5)
 f=M.node('Harness clasp '+('sun' if blue else 'star'),None,M.attach('spine_03'),translation=at.tolist(),rotation=mul(quat([0,1,0],-.115),mul(quat([1,0,0],-.412),quat([0,0,1],.241))).tolist())
 g.finish(f,'Harness setting')
