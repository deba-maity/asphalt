"""Measure the chest seam and estimate hand clearance on the full Hanuman loop.
These two landmarks supplement the three art checks, they do not assign a score.
"""
from deformation import *
def report(name='Hanuman',count=53):
 M=Model(models/(name+'.glb'))
 pr=M.j['meshes'][0]['primitives'][0]
 p=M.arr(pr['attributes']['POSITION'])
 faces=M.arr(pr['indices']).reshape(-1,3)
 x,y,z=p.T
 arm=(x>.717)&(y>1.296)
 chest=(abs(x)<.229)&(y>1.16)&(y<1.528)&(z>.081)
 area=(y>1.11)&(y<1.357)&(z>.05)&(abs(x)<.285)
 ids=faces[area[faces].all(1)]
 ab=np.concatenate([ids[:,(0,1)],ids[:,(1,2)],ids[:,(2,0)]])
 reference=np.linalg.norm(p[ab[:,0]]-p[ab[:,1]],axis=1)
 edges=ab[(reference<.009)&(reference>.001)]
 rows=[]
 for t in np.linspace(.0,5.2,count):
  q=skin(M,pr,pose(M,t,'spine_03'))
  # Project the nearest surface plus a conservative slope in torso coordinates.
  samples=q[arm][::6]
  origin=q[chest]
  grid=np.full((180,180),-.68)
  u,v=(90+origin[:,0]*266).astype(int),(12+(origin[:,1]-1.131)*266).astype(int)
  np.maximum.at(grid,(u,v),origin[:,2])
  for j in range(4):
   for direction in (-1,1):
    grid=np.maximum(grid,np.roll(grid,direction,0)-.0023)
    grid=np.maximum(grid,np.roll(grid,direction,1)-.0023)
  u,v=(90+samples[:,0]*266).astype(int),(12+(samples[:,1]-1.131)*266).astype(int)
  valid=(u>=0)&(v>=0)&(v<180)&(u<180)
  dz=samples[valid,2]-grid[u[valid],v[valid]]
  largest=np.max(np.linalg.norm(q[edges[:,0]]-q[edges[:,1]],axis=1))
  rows.append([t,dz.min(initial=1.)*1000,largest*1000])
 arr=np.array(rows)
 print(name,'samples',len(rows),'max short edge (mm)',round(arr[:,2].max(),2),'smallest estimated palm depth (mm)',round(arr[:,1].min(),2),'at',round(arr[arr[:,1].argmin(),0],3))
 if np.min(arr[:,1])<-.6:print(arr[arr[:,1]<-.6].round(1).tolist())
 return arr
if __name__=='__main__':report()
