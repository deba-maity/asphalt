"""Build standalone cast studies from the local Ramayana source assets, never the playable project."""
from pathlib import Path as P
from math import cos, sin, pi
from collections import defaultdict
import copy, json, os, sys, struct
import numpy as np
src=P(__file__).resolve().parent
out=src.parent
root=P(os.environ.get('CAST_ROOT',P.cwd()/'ramayana'))
m=root/'mithila/space'
a=m/'art'
p=m/'promise'
actor=root/'actors'
fit=src/'Fittings'
models=P(os.environ.get('RAMAYANA_CAST_OUTPUT',out/'Models'))
models.mkdir(exist_ok=True)
read=lambda f:f.read_text(encoding="utf8")
def gl(f):
 with f.open('rb') as h:
  h.seek(12);n,t=struct.unpack('<2I',h.read(8));j=json.loads(h.read(n));h.read(8);return j,h.read()
def get(j,raw,i):
 acc=j['accessors'][i]
 d=np.dtype({5126:'f4',5125:'u4',5123:'u2',5121:'u1'}[acc['componentType']]);n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[acc['type']]
 if 'sparse' in acc:
  s=acc['sparse']
  def unpack(ref,dtype,size):
   view=j['bufferViews'][ref['bufferView']]
   return np.frombuffer(raw,dtype,s['count']*size,offset=view.get('byteOffset',0)+ref.get('byteOffset',0))
  dst=np.zeros((acc['count'],n),d)
  idx=unpack(s['indices'],{5125:'u4',5123:'u2',5121:'u1'}[s['indices']['componentType']],1)
  dst[idx]=unpack(s['values'],d,n).reshape(-1,n)
  return dst
 view=j['bufferViews'][acc['bufferView']]
 return np.ndarray((acc['count'],n),d,raw,offset=view.get('byteOffset',0)+acc.get('byteOffset',0),strides=(view.get('byteStride',d.itemsize*n),d.itemsize))

def norm(x):
 return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-9)
def quat(axis,ang):
 return np.r_[norm(np.asarray(axis,float))*sin(ang*.5),cos(ang*.5)]
def mul(q,p):
 x,y,z,w=q; a,b,c,d=p
 return np.array([w*a+x*d+y*c-z*b,w*b+y*d+z*a-x*c,w*c+z*d+x*b-y*a,w*d-x*a-y*b-z*c])
def tint(h):
 return np.power([int(h[i:i+2],16)/255 for i in [0,2,4]],2.2)
def add(lst,x):lst.append(x);return len(lst)-1
def limits(acc,values):
 acc['min']=values.min(0).tolist()
 acc['max']=values.max(0).tolist()
class Model:
 def __init__(self,f):
  self.f=f
  self.j,data=gl(f)
  self.r=bytearray(data[:self.j['buffers'][0]['byteLength']])
  self.j.setdefault("textures",[])
  self.j.setdefault("images",[])
  self.j.setdefault("animations",[])
  self.j["asset"]={"version":"2.0","generator":"Ramayana | Four portraits","copyright":"Project character work. Microsoft Rocketbox under MIT where applicable. See Credits."}
 def arr(self,i):return get(self.j,self.r,i).copy()
 def set(self,i,new):
  acc=self.j['accessors'][i];target=get(self.j,self.r,i)
  target[:]=new
  if 'min' in acc:limits(acc,target)
 def block(self,d):
  self.r+=b'\0'*(-len(self.r)%4)
  index=add(self.j['bufferViews'],dict(buffer=0,byteOffset=len(self.r),byteLength=len(d)))
  self.r.extend(d)
  return index
 def put(self,A,idx=False):
  d=np.asarray(A,dtype='<u4' if idx else '<f4')
  if d.ndim==1:d=d[:,None]
  assert np.isfinite(d).all()
  s=dict(bufferView=self.block(d.tobytes()),componentType=5125 if idx else 5126,count=len(d),type=['','SCALAR','VEC2','VEC3','VEC4'][d.shape[1]])
  limits(s,d)
  return add(self.j['accessors'],s)
 def texture(self,f):
  if not hasattr(self,'sources'):self.sources={}
  if f in self.sources:return self.sources[f]
  img=add(self.j['images'],{'uri':(f.resolve()).as_posix()})
  self.sources[f]=add(self.j['textures'],dict(source=img))
  return self.sources[f]
 def material(self,name,color,metal=0,rough=.5,tex=None):
  pbr=dict(baseColorFactor=[*np.clip(color,0,1).tolist(),1.0],metallicFactor=metal,roughnessFactor=rough)
  if tex:pbr['baseColorTexture']={'index':self.texture(tex)}
  return add(self.j['materials'],dict(name=name,doubleSided=True,pbrMetallicRoughness=pbr))
 def node(self,name,prims,parent=None,**kwargs):
  nd={'name':name,**kwargs}
  if prims:nd['mesh']=add(self.j['meshes'],dict(name=name,primitives=prims))
  idx=add(self.j['nodes'],nd)
  self.j['scenes'][0]['nodes'].append(idx) if parent is None else self.j['nodes'][parent].setdefault('children',[]).append(idx)
  return idx
 def primitive(self,pts,normal,tri,material,cols=None):
  d={'POSITION':self.put(pts),'NORMAL':self.put(norm(normal))}
  if cols is not None:d['COLOR_0']=self.put(np.clip(cols,0,1))
  return dict(attributes=d,indices=self.put(np.asarray(tri).ravel(),True),material=material)
 def nameid(self,name):return next(i for i,n in enumerate(self.j['nodes']) if n.get('name')==name)
 def attach(self,name='Head'):
  bone=self.nameid(name)
  sk=self.j['skins'][0]
  rest=np.linalg.inv(self.arr(sk['inverseBindMatrices'])[sk['joints'].index(bone)].reshape(4,4).T)
  # Preserve the game joint axis, with an unrotated accessory frame in bind space.
  return self.node(name+'Fitting',None,bone,matrix=np.vstack([np.column_stack([rest[:3,:3].T,[0,0,0]]),[0,0,0,1]]).T.flatten().tolist())
 def idle(self,label='Portrait'):
  self.motion=dict(name=label,samplers=[],channels=[])
  self.j['animations'].append(self.motion)
 def track(self,node,kind,steps,values):
  sampler=add(self.motion['samplers'],dict(input=self.put(steps),output=self.put(values)))
  self.motion['channels'].append(dict(sampler=sampler,target=dict(node=node,path=kind)))
 def pose(self,role,degree=0):
  source=json.loads(read(fit/(role+'.json')))
  times=np.linspace(0,5.2,17)
  for node in self.j['nodes']:
   name=node.get('name','')
   if name.startswith("Bend_") and name[5:] in source:
    a0=self.j['nodes'][self.nameid(name[5:])].get('rotation',[0,0,0,1])
    turns=np.asarray(source[name[5:]])
    source[name]=norm(turns+np.where((turns@a0)[:,None]<0,-1,1)*a0)
  for idx,node in enumerate(self.j['nodes']):
   name=node.get('name','')
   if name not in source:continue
   values=np.asarray(source[name])
   if name=='Head':
    for i,t in enumerate(times):
     values[i]=mul(mul(values[i],quat([1,0,0],-.247 if role in ('RestRama','RestLakshmana') else -.176+.261*np.exp(-((t-1.25)/.8)**2) if getattr(self,'bow',False) else -.176)),quat([0,1,0],degree*.01745-.06+.088*sin(t*2*pi/5.2)))
   if name.startswith('clavicle'):values=norm(values)
   values[-1]=values[0]
   node.setdefault('extras',{})['standing']=node.get('rotation',[0,0,0,1])
   node['rotation']=values[0].tolist()
   self.track(idx,'rotation',times,values)
 def embed(self):
  if not self.j['images']:return
  for img in self.j['images']:
   if 'uri' not in img:continue
   f=self.f.parent/img.pop('uri')
   data=f.read_bytes()
   # The three sRGB eye maps contain optional ICC chunks. Embed the
   # original VP8 bitstream in a standard WebP container for glTF.
   if data[12:16]==b'VP8X' and data[20]==32:
    ofs=12
    while ofs+8<len(data):
     size=struct.unpack_from('<I',data,ofs+4)[0]
     step=8+size+size%2
     if data[ofs:ofs+4] in (b'VP8 ',b'VP8L'):
      data=b'RIFF'+struct.pack('<I',4+step)+b'WEBP'+data[ofs:ofs+step]
      break
     ofs+=step
   img.update(name=f.stem,mimeType='image/webp' if data[:4]==b'RIFF' else 'image/png' if data[:4]==b'\x89PNG' else 'image/jpeg',bufferView=self.block(data))
  for tex in self.j['textures']:
   if 'source' in tex and self.j['images'][tex['source']]['mimeType']=='image/webp':
    ext='EXT_texture_webp'
    tex['extensions']={ext:dict(source=tex.pop('source'))}
    for k in ['extensionsUsed','extensionsRequired']:
     if ext not in self.j.setdefault(k,[]):self.j[k].append(ext)
 def clean(self):
  # glTF applies the transform to the joints. Put the skinned mesh
  # siblings at scene level and keep the hierarchy on the joints.
  for parent in self.j['nodes']:
   if 'children' not in parent or any(k in parent for k in ('rotation','translation','scale','matrix')):continue
   for idx in parent['children'][:]:
    if 'skin' in self.j['nodes'][idx]:
     parent['children'].remove(idx)
     self.j['scenes'][0]['nodes'].append(idx)
  for nd in self.j["nodes"]:
   if nd.get("children")==[]:del nd["children"]
  # Several source skin exports contain near-zero negative weights and repeated bone IDs.
  # Collapse these slots and preserve the sum on the influencing joint.
  for ms in self.j['meshes']:
   for pr in ms['primitives']:
    a=pr['attributes']
    if 'JOINTS_0' in a:
     j=self.arr(a['JOINTS_0'])
     w=np.maximum(self.arr(a['WEIGHTS_0']).astype(np.float64),0.)
     for col in range(1,j.shape[1]):
      for previous in range(col):
       same=j[:,col]==j[:,previous]
       w[same,previous]+=w[same,col];w[same,col]=.0
     w[w<1.e-7]=0.
     w[w.sum(axis=1)==0.,0]=1.
     w/=w.sum(axis=1)[:,None]
     j[w==0.]=0
     self.set(a['JOINTS_0'],j)
     self.set(a['WEIGHTS_0'],w)
    if 'NORMAL' in a:
     v=self.arr(a['NORMAL'])
     v[np.linalg.norm(v,axis=1)<1.e-8]=[0,1,0]
     self.set(a['NORMAL'],norm(v))
 def save(self,target):
  self.clean()
  from face import tangents
  for mesh in self.j['meshes']:
   for pr in mesh['primitives']:
    attr=pr['attributes']
    if 'TANGENT' in attr or not 'TEXCOORD_0' in attr or 'normalTexture' not in self.j['materials'][pr['material']]:continue
    attr['TANGENT']=self.put(tangents(*(self.arr(attr[a]) for a in ['POSITION','NORMAL','TEXCOORD_0']),self.arr(pr['indices']).reshape(-1,3)))
  self.embed()
  for k in ['animations','images','textures','samplers']:
   if not self.j.get(k):self.j.pop(k,None)
  self.r.extend(b'\0'*(-len(self.r)%4))
  self.j['buffers']=[dict(byteLength=len(self.r))]
  header=json.dumps(self.j,separators=(',',':'),ensure_ascii=True,allow_nan=False).encode()
  header+=b' '*(-len(header)%4)
  with target.open('wb') as f:
   f.write(struct.pack('<4s4I',b'glTF',2,len(header)+len(self.r)+28,len(header),0x4e4f534a))
   f.write(header)
   f.write(struct.pack('<II',len(self.r),0x004e4942))
   f.write(self.r)
  return len(header)+len(self.r)+28
class Metalwork:
 def __init__(self,model):
  self.model=model
  self.geometry=defaultdict(list)
 def grid(self,mat,p,n):
  h,w=p.shape[:2]
  v=np.arange((h-1)*w).reshape(h-1,w)
  i=v.ravel();j=np.roll(v,-1,axis=1).ravel()
  tri=np.stack([i,j,i+w,j,j+w,i+w],axis=1).reshape(-1,3)
  P=p.reshape(-1,3);N=n.reshape(-1,3)
  q=P[tri]
  if np.sum(np.cross(q[:,1]-q[:,0],q[:,2]-q[:,0])*N[tri[:,0]])<0:tri=tri[:,::-1]
  self.geometry[mat].append((P,N,tri))
 def oval(self,mat,centre,size,w=12,h=8):
  a=np.arange(w)*2*pi/w
  b=np.linspace(-pi/2+.001,pi/2-.001,h+1)[:,None]
  ns=np.stack([np.cos(a)*np.cos(b),np.sin(b)+0*a,np.sin(a)*np.cos(b)],-1)
  self.grid(mat,np.asarray(centre)+ns*size,norm(ns/size))
 def wire(self,mat,pts,radius,sides=8):
  pts=np.asarray(pts)
  tangent=norm(np.gradient(pts,axis=0))
  k=np.eye(3)[np.abs(tangent).max(0).argmin()]
  normal=norm(np.cross(tangent,k))
  side=np.cross(tangent,normal)
  a=(np.arange(sides)*2*pi/sides)[None,:,None]
  ns=normal[:,None,:]*np.cos(a)+side[:,None,:]*np.sin(a)
  self.grid(mat,pts[:,None,:]+ns*np.asarray(radius).reshape(-1,1,1),ns)
 def finish(self,parent,name):
  prim=[]
  for mat,parts in self.geometry.items():
   v,n,tri=zip(*parts);offset=np.cumsum([0]+[len(x) for x in v[:-1]])
   prim.append(self.model.primitive(np.vstack(v),np.vstack(n),np.vstack([i+o for i,o in zip(tri,offset)]),mat))
  if prim:return self.model.node(name,prim,parent)
