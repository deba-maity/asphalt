"""Measure chain clearance in moving poses, at every radial section."""
from argparse import ArgumentParser
from study import np, ART, WORK, Source, body_name
from pearls import rays, connected, Skinned, Tracer
from scan import Motion


def scan(m,src,stride,label):
    selection=np.arange(0,len(m.samples),stride)
    garment=Skinned(src,'Jewellery')
    body=Skinned(src,'Skin')
    tri=body.mesh.tri
    mid=body.mesh.p[tri].mean(1)
    keep=(mid[:,1]>1.438)&(np.abs(mid[:,0])<.139)
    ids,faces=np.unique(tri[keep],return_inverse=True)
    faces=faces.reshape(-1,3)
    x=connected(garment.mesh)
    rings=np.flatnonzero(np.bincount(x)==735)
    ix=np.flatnonzero(np.isin(x,rings)).reshape(-1,7)[:,:6]
    direction=rays(1e3*garment.mesh.p[ix].mean(1))
    gaps=[]
    for lo in range(0,len(selection),20):
        seq=selection[lo:lo+20]
        shell=body.pose(m,seq,ids,False)
        chain=garment.pose(m,seq,ix.ravel(),False).reshape(len(seq),-1,6,3).mean(2)
        basis=m.matrices(seq,['spine_03'])[:,0,:,:3]
        for i in range(len(seq)):
            trace=Tracer(shell[i][faces])
            aimed=direction@basis[i].T
            gaps.append(1e3*(trace.first(chain[i]+.12*aimed,-aimed,.203)-.12))
    data=np.array(gaps).reshape(len(selection),len(rings),105)
    np.savez(WORK/(label+'.npz'),gap=data,seq=selection)
    for i in range(len(rings)):
        for a,b in [(0,23),(23,31),(31,53)]:
            part=np.minimum(np.arange(105),np.arange(104,-1,-1))
            mm=data[:,i,(part>=a)&(part<b)]
            print(i,a,b,np.percentile(mm,[0,1,50,99,100]).round(2),'hidden',np.sum(mm<.0),'worst',m.samples[selection[mm.min(1).argmin()]][:3])


if __name__=='__main__':
    parser=ArgumentParser()
    parser.add_argument('motion')
    parser.add_argument('name')
    parser.add_argument('--costume',default='bride')
    parser.add_argument('--stride',type=int,default=23)
    args=parser.parse_args()
    scan(Motion(args.motion),Source(ART/body_name(args.costume)),args.stride,args.name)
