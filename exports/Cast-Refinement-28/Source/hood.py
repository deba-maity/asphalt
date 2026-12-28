"""Continuous scute coordinates over the turns, throat and shield of a cobra."""
from natural import *
def shield(M,parent,label,mat,p,ax,scales,rows,uv=None):
 n=surface(p,ax)
 h,w=p.shape[:2]
 if uv is None:
  uv=np.stack(np.meshgrid(np.arange(w+1)*scales/w,np.linspace(0.,rows,h)),axis=-1)
 else:
  uv=np.concatenate([uv,uv[:,:1,:]],1)
 def split(v):return np.concatenate([v,v[:,:1,:]],1).reshape(-1,3)
 i=np.arange((h-1)*(w+1)).reshape(h-1,w+1)[:,:w].reshape(-1,1)
 tri=(i+[0,1,w+1,1,w+2,w+1]).reshape(-1,3)
 a=split(p);b=split(n);q=a[tri]
 if np.sum(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])*b[tri[:,0]])<0:tri=tri[:,::-1]
 prim=M.primitive(a,b,tri,mat)
 prim['attributes']['TEXCOORD_0']=M.put(uv.reshape(-1,2))
 return M.node(label,[prim],parent)

def adder(M,r):
 green,belly,headmat,jawmat=[M.material("Naga | "+k,tint(v),.147,.364) for k,v in [('scales','273e31'),('throat','315136'),('crown','395337'),('jaw','af875c')]]
 ivory=M.material('Amber',tint('e2a359'),.19,.236)
 ink=M.material('Eye',tint('0b080e'),.021,.114)
 ochre=M.material('Sun',tint('ae5c20'),.062,.227)
 core=M.material('Nostril',tint('1f151c'),.078,.413)
 horn=M.material('Brow',tint('46604b'),.14,.437)
 rim=M.material('Ridge',tint('172b20'),.13,.378)
 glint=M.material('Spark',tint('fff6de'),.063,.144)
 red=M.material('Tongue',tint('7e2633'),.073,.34)
 t=np.linspace(0.,1.,413)
 q=5.64*pi*t-.411*pi
 end=1.-.361*t
 h=.349*t+.038+.023*np.sin(q+.71)
 spine=np.column_stack([.463*end*np.sin(q),h,.352*end*np.cos(q)])
 radius=.072*np.minimum(.054+7.3*t,1.)*(1.+.067*np.sin(pi*t))
 # Carry a single cross section continuously to the head. Transport the
 # frame backwards from the expanded hood to avoid twists on the coils.
 from refine import joint_data
 pivot=spine[-1].copy()
 trail=np.column_stack([spine-pivot,radius,radius*.895])
 knots=np.array([trail[-8],trail[-4],trail[-1],[-.039,.034,.024,.071,.067],[-.083,.093,.019,.068,.063],[-.155,.193,-.021,.069,.065],[-.187,.301,-.028,.084,.065],[-.176,.433,.006,.167,.061],[-.146,.534,.036,.204,.063],[-.132,.581,.055,.176,.064],[-.117,.606,.084,.074,.054]])
 extension=sample(knots,np.linspace(.105,1.,104))
 line=np.concatenate([trail[:-4],extension])
 center=line[:,:3]
 tangent=norm(np.gradient(center,axis=0))
 U=np.zeros_like(center)
 prev=np.array([1,0,0.])
 for j in range(len(line)-1,-1,-1):
  vec=prev-np.dot(prev,tangent[j])*tangent[j]
  prev=vec/np.linalg.norm(vec)
  U[j]=prev
 V=norm(np.cross(tangent,U))
 angle=2*pi*np.arange(84)[None,:,None]/84.
 v=U[:,None,:]*np.cos(angle)*line[:,None,3:4]+V[:,None,:]*np.sin(angle)*line[:,None,4:]
 p=center[:,None,:]+v
 offset=np.clip(abs(v[:,:,0])/.163,0.,1.)**2
 p[:,:,2]+=offset*.026
 p[:,:,1]+=offset*.016
 start=shield(M,None,'Serpent mantle',belly,p,v,34,385)
 mesh=M.j['nodes'][start]
 prim=M.j['meshes'][mesh['mesh']]['primitives'][0]
 neck=M.node('Spread hood',None,M.base,translation=pivot.tolist())
 swing(M,neck,[2.9,6.1,4.3],.23,[0,-16.,0])
 joints=[M.base,neck]
 B=np.tile(np.eye(4),(2,1,1))
 B[0,3,:3]=pivot
 buf=M.block(B.astype('<f4').tobytes())
 inv=add(M.j['accessors'],dict(bufferView=buf,componentType=5126,count=len(B),type='MAT4'))
 mesh['skin']=add(M.j.setdefault('skins',[]),dict(joints=joints,inverseBindMatrices=inv,skeleton=M.base,name='Naga'))
 f=np.repeat(np.clip((center[:,1]+.008)/.22,.0,1.),85)
 j=np.zeros((len(f),4),dtype='<u2');j[:,1]=1
 w=np.zeros((len(f),4));w[:,1]=f*f*(3.-2.*f);w[:,0]=1.-w[:,1]
 prim['attributes'].update(JOINTS_0=joint_data(M,j),WEIGHTS_0=M.put(w))
 head=M.node('Gaze',None,neck,translation=[-.117,.61,.096])
 swing(M,head,[3.4,18.5,-2.07],.27,[-2,16.,-3],2)
 p,v=section([[0,0,-.087,.009,.016],[0,-.003,-.057,.061,.053],[0,.002,-.005,.093,.063],[0,.003,.046,.112,.062],[0,.005,.091,.094,.056],[0,.001,.134,.079,.049],[0,-.002,.171,.059,.043],[0,-.011,.205,.047,.032],[0,-.018,.221,.024,.018],[0,-.02,.226,.001,.001]],77,81)
 p[:,:,1]+=np.clip(-v[:,:,1]-.019,0,.095)*.581
 p[:,:,1]+=np.clip(v[:,:,1]-.021,0,.095)*(-.25)
 shield(M,head,'Supraocular scales',headmat,p,v,26,17)
 p,v=section([[0,-.031,-.035,.038,.013],[0,-.036,.004,.081,.034],[0,-.038,.067,.097,.036],[0,-.04,.15,.066,.024],[0,-.04,.197,.047,.016],[0,-.038,.221,.001,.001]],41,60)
 shield(M,head,'Mandible',jawmat,p,v,22,14)
 g=Metalwork(M)
 for s in [-1,1]:
  e=np.array([s*.068,.014,.127])
  for mat,size,front in [(rim,.025,-.005),(ink,.022,.0),(ochre,.018,.005),(ivory,.015,.007)]:
   g.oval(mat,e+[s*front,.0,.61*front],size,28,19)
  g.oval(ink,e+[s*.018,.001,.011],[.0045,.0145,.005],21,16)
  g.oval(glint,e+[s*.016,.008,.014],.0038)
  g.oval(glint,e+[s*.016,.011,.011],.0014)
  for k in range(25):
   a=k*2*pi/25
   ux=np.array([-.538*s*cos(a),sin(a),.842*cos(a)])
   norm1=np.array([s*.842,0,.538])
   line=[e+norm1*(.008+.015*cos(t))+ux*.015*sin(t)for t in np.linspace(.264,1.25,9)]
   g.wire(ochre if k%2 else ivory,line,.00048,5)
  pipe(g,horn,[[.048*s,.009,.16,.003,.002],[.061*s,.029,.144,.01,.008],[.073*s,.034,.127,.013,.009],[.083*s,.03,.092,.011,.009],[.097*s,.022,.068,.005,.003]],31,15)
  g.oval(rim,[s*.042,.002,.193],[.012,.011,.014],17,11)
  g.oval(core,[s*.047,.004,.198],[.009,.008,.01],17,11)
  path=sample(np.array([[.091*s,-.028,.017],[.104*s,-.026,.055],[.087*s,-.024,.095],[.07*s,-.028,.142],[.057*s,-.032,.177],[.042*s,-.034,.203],[.0,-.032,.223]]),np.linspace(0,1,54))
  g.wire(core,path,.0033,7)
  for j in range(6):
   u=j/6.
   g.oval(core,path[16+j*5]+[s*.001,-.005,.001],.0026-.00087*u,9,7)
 g.finish(head,'Lids, pits and labial seam')
 joint=M.node("Probe",None,head,translation=[0,-.032,.217])
 swing(M,joint,[-13.,7.,0.],1.3,[7.,3.,0.],7)
 ts=np.linspace(0.,5.2,91)
 ext=.183+.838*(.5+.5*np.cos(ts*6*pi/5.2-.61))**2
 M.track(joint,'scale',ts,np.stack([np.ones_like(ext),np.ones_like(ext),ext],1))
 g=Metalwork(M)
 pipe(g,red,[[0,0,0,.0052,.004],[0,-.009,.029,.004,.003],[0,-.012,.063,.003,.0026]],17,17)
 for s in [-1,1]:
  pipe(g,red,[[0,-.012,.061,.0028,.0026],[s*.007,-.009,.081,.0021,.0021],[s*.021,.004,.112,.0003,.0003]],22,12)
 g.finish(joint,'Forked tongue')
 return M
