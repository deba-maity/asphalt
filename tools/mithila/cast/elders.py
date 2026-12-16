"""Vishvamitra and the Mithila supporting cast, preserving the original face scans.
All surfaces and morphs are built in the actor's own head-local coordinate system.
"""
from surface import *
from prince import read_face
from portrait import expression_delta
from scipy.spatial import cKDTree
from sculpt import refine,extend_expression
from princess import normals,eye_motion
import eyes,neck,lids,speech_surface
from argparse import ArgumentParser
from tongue import articulate

def boundary(face):
    return neck.border(face.p,face.tri,lambda e:e[:,:,1].max(1)<-.009)

def cut(g,height):
    p=g.p
    tri=g.tri[p[g.tri,1].min(1)>height]
    for level in (-.007,-.003,-.012,-.017,-.001):
        for back in (False,True):
            try:
                ring=neck.border(p,tri,lambda e:(e[:,:,1].min(1)<level)|(back&(e[:,:,2].min(1)<-.011)))
                return ring,tri
            except ValueError:pass
    raise ValueError('The base of the face has several boundaries')

def nape(p):
    # Final rows of the neck share a surface tangent with the nape.
    q=p.copy()
    x,y,z=p.T
    turn=smooth(-z,.033,.055)*(1.-smooth(abs(x),.009,.046))
    depth=(.00587*smooth(y,-.019,-.011)*(1.-smooth(y,-.011,-.0008)))
    depth-=.0101*np.exp(-((y-.016)/.017)**2)*smooth(y,-.0006,.012)
    q[:,2]+=turn*depth
    return q

def join(p,n,tex,faces,deltas,upper,template):
    # Couple a new cut under the chin to the fully weighted top row
    # of the existing skinned neck. Both follow the same head matrix.
    ring=boundary(template)
    low=nape(template.p[ring])
    ln=template.n[ring]
    luv=template.uv[ring].copy()
    # Start at the nape. Split the UV seam there, well behind the ear.
    a=np.argmin(p[upper,2])
    b=np.argmin(low[:,2])
    def from_back(s,k):
        s=np.roll(s,-k,axis=0)
        return np.concatenate([s,s[:1]])
    upper=from_back(upper,a)
    up,un,uv=p[upper],n[upper],tex[upper].copy()
    low,ln,luv=(from_back(m,b) for m in (low,ln,luv))
    for row in (uv,luv):
        row[0,0]=.006
        row[-1,0]=.994
    luv[:,1]=.613+.048*np.cos(np.pi*(luv[:,0]-.5))
    # Arc-length positions vary between scans, so use the actual 3D
    # face angles to select the strip triangulation.
    v=np.arange(len(low))+len(p)
    w=np.arange(len(up))+v[-1]+1
    strip=neck.stitch(v,w,{'POSITION':[low,up],'NORMAL':[ln,un]})
    p,n,tex=np.vstack((p,low,up)),np.vstack((n,ln,un)),np.vstack((tex,luv,uv))
    faces=np.vstack((faces,strip))
    delta=np.pad(deltas,((0,0),(0,len(low)+len(up)),(0,0)))
    a,b,c=p[strip].transpose(1,0,2)
    ratio=dot(unit(np.cross(b-a,c-a)),unit(n[strip].sum(1)))
    print('seam',len(strip),'inverted',sum(ratio<0.),'edge dot',np.round(ratio.min(),3))
    return p,n,tex,faces,delta

def fix_boundary(g,ring,base):
    p=g.p.copy()
    target=base.p[boundary(base)]
    theta=np.arctan2(p[ring,0],p[ring,2]+.003)
    ref=np.arctan2(target[:,0],target[:,2]+.003)
    low=np.stack([np.interp(theta,ref,x,period=2*np.pi) for x in target.T],1)
    original=p[ring]
    height=original[:,1]
    y=np.maximum(height,low[:,1]+.0097)
    p[ring,1]=y
    # Ease the abrupt steps left by the original, irregular scan crop.
    p[ring,1]=.702*y+.149*(np.roll(y,1)+np.roll(y,-1))
    p[ring,1]=np.maximum(p[ring,1],low[:,1]+.0069)
    p[ring,0]=.36*original[:,0]+.64*low[:,0]
    p[ring,2]=.51*original[:,2]+.49*low[:,2]
    # Transfer to the coincident UV copy behind the head.
    near,index=cKDTree(original).query(g.p)
    copies=near<.000018
    p[copies]=p[ring[index[copies]]]
    return p,copies

def lids_for(template,g):
    tree=cKDTree(g.uv)
    rows=[]
    for anchors in (lids.UPPER,lids.LOWER):
        row=[]
        for ids,side in zip(anchors,[-1.,1.]):
            target=template.uv[ids]
            _,indices=tree.query(target)
            if not np.all(np.diff(side*g.p[indices,0])>.00001):raise ValueError(('Lid rim',indices))
            row.append(indices.tolist())
        rows.append(tuple(row))
    return rows

def sculpt(actor,p):
    # Shallow ridges from the two heads of the brow and an asymmetric
    # nasolabial plane. Hold all of the moving lip and lid attachments.
    x,y,z=p.T*1e3
    def oval(a,b,w,h):return np.exp(-((abs(x)-a)/w)**2-((y-b)/h)**2)
    side=np.tanh(x*.125)
    gate=smooth(z,47.,83.)*smooth(y,-12.,7.)*(1.-smooth(y,130.,161.))
    dz=1.17*oval(18.,109.,22.,7.)-.86*oval(31.,78.,17.,6.)-.92*oval(45.,42.,14.,15.)
    dz+=.38*side*oval(51.,65.,13.,17.)
    dz-=.88*oval(0.,105.,4.,9.)
    dy=.84*side*oval(28.,114.,17.,7.)
    if actor=='vishvamitra':
        dz-=1.25*oval(51.,38.,13.,15.)
        dz+=.91*oval(43.,64.,16.,11.)
        dy+=.96*oval(13.,106.,11.,7.)
    elif actor=='janaka':
        dy+=1.12*oval(39.,113.,17.,9.)
        dz+=1.84*oval(46.,49.,15.,19.)
    dx=.21*side*oval(35.,57.,11.,15.)
    if actor=='ketu':
        # Lean cheeks and a slightly asymmetric brow. Keep the actor's
        # eye sockets and the lower margin of the nose on the scan.
        dx+=side*(1.49*oval(48.,72.,17.,19.)-1.89*oval(51.,18.,16.,19.)+.65*oval(8.,58.,9.,11.))
        dz+=2.02*oval(46.,65.,17.,14.)-1.42*oval(0.,76.,9.,19.)+.81*oval(13.,112.,19.,12.)
        dy+=1.12*oval(27.,109.,22.,12.)-.79*oval(3.,4.,17.,9.)
    return p+np.stack([dx,dy,dz],1)*gate[:,None]*.001

def build(actor,label):
    base_name='bharata' if actor=='ketu' else actor
    source=Source(ACTORS/(base_name+'-head.glb'))
    base=Source(ART/'road-rama-head.glb')
    template=Surface.read(base,next(parts(base))[1])
    g=Surface.read(source,next(parts(source))[1])
    eyeset=eyes.groups(g.p,g.tri)
    upper,lower=lids_for(template,g)
    ring,tri=cut(g,{'vishvamitra':-.029}.get(actor,-.030))
    p,attached=fix_boundary(g,ring,template)
    ocular=eyeset[0]|eyeset[1]
    p=nape(p)
    neutral=sculpt(actor,p)
    neutral[ocular]=p[ocular]
    n=normals(neutral,tri,g.n,.41)
    n[ocular]=g.n[ocular]
    n=neck.soften_ring(neutral,n,ring,.017)
    points,norm,tex,faces,edges=refine(neutral,n,g.uv,tri,ocular|attached)
    b=copy_scene(source)
    pr=next(parts(reader(b)))[1]
    names=b.doc['meshes'][0]['extras']['targetNames']
    # Close the tiny gap left by the scan at rest. The labial contact
    # channel adds a second, independent compression when speaking.
    sign=np.tanh((g.uv[:,1]-.4035)/.000138)
    mouth=(1.-smooth(abs(g.uv[:,1]-.4035),.00061,.017))*(1.-smooth(abs(g.uv[:,0]-.5),.018,.055))
    seal=np.zeros_like(neutral)
    seal[:,1]=sign*mouth*(.000435 if actor=='vishvamitra' else .000289)
    points+=extend_expression(seal,edges)
    moves=[]
    for name,tar in zip(names,pr['targets']):
        d=expression_delta(source,tar['POSITION']).astype(float)
        d=eyes.gaze(name,p,d,eyeset)
        dp=sculpt(actor,p+d)-neutral
        dp[ocular]=d[ocular]
        if name=='Blink':dp=eye_motion(neutral,dp,upper,lower)
        if name=='Mouth01':dp[:,1]+=.000864*sign*mouth
        elif name.startswith('Mouth'):dp-=smooth(np.linalg.norm(dp,axis=1),.001,.006)[:,None]*seal
        if name=='Breath':
            oral=smooth(p[:,2],.041,.077)*(1.-smooth(p[:,1],.029,.049))
            dp*=1.-.82*oral[:,None]
        if name in ('Notice','Welcome','Concern','Focus'):
            gain=.17*np.tanh(p[:,0]/.014)*smooth(p[:,1],.089,.113)*smooth(p[:,2],.042,.075)
            dp*=1.+gain[:,None]*(1. if name in ('Notice','Welcome') else -.72)
        dp*=smooth(neutral[:,1],-.011,.002)[:,None]
        dp[attached]=0.
        moves.append(extend_expression(dp,edges))
    points,norm,tex,faces,moves=join(points,norm,tex,faces,np.stack(moves),ring,template)
    a=pr['attributes']
    # Store collar blending in the existing colour attribute, with a
    # full transition on the retopologized strip below the nape.
    colors=np.ones((len(points),4))
    dr=cKDTree(points[ring]).query(points)[0]
    colors[:,0]=smooth(dr,.002,.024)
    colors[len(neutral)+len(edges):,0]=0.
    for k,v in [('POSITION',points),('NORMAL',norm),('TEXCOORD_0',tex),('COLOR_0',colors)]:
        a[k]=b.array(v)
    pr['indices']=b.array(faces.ravel(),'SCALAR',5123)
    for d,tar in zip(moves,pr['targets']):tar['POSITION']=b.array(d)
    lids.apply(b,pr,names,upper,lower,.822)
    speech_surface.apply(b,pr,names,width=.955)
    face=Surface.read(reader(b),pr)
    movements=np.array([reader(b).array(t['POSITION']) for t in pr['targets']])
    if actor in ('vishvamitra','dasharatha'):
        incisors=np.isclose(face.uv[:,0],-1.30)
        face.p[incisors,2]-=.00198 if actor=='vishvamitra' else .00228
        a['POSITION']=b.array(face.p)
    movements=articulate(face,names,movements,actor)
    if actor in ('vishvamitra','dasharatha'):
        from tongue import masks
        tongue=masks(face,names,movements)[0]
        front=smooth(face.p[:,2],.064,.091)*tongue
        movements[names.index('Mouth02'),:,2]-=(.0041 if actor=='vishvamitra' else .0029)*front
        if actor=='vishvamitra':movements[names.index('Mouth03'),:,2]-=.0018*front
    for d,tar in zip(movements,pr['targets']):tar['POSITION']=b.array(d)
    b.doc['meshes'][0]['name']=actor.capitalize()+'Portrait'
    save(b,CACHE/(label+'-'+actor+'-portrait.glb'))

if __name__=='__main__':
    cli=ArgumentParser()
    cli.add_argument('label')
    cli.add_argument('actors',nargs='+')
    args=cli.parse_args()
    for name in args.actors:build(name,args.label)
