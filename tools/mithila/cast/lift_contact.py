"""Check vertical insertion of the bride's fingers against the upward palm."""
from vows_fit import Arm,Motion,CACHE,np,Tracer,unit
from surface import smooth
from scipy.ndimage import gaussian_filter1d
import argparse


def contact(model,p,person,q,step=1.9):
    # Cast under the finger pads and onto the palm in a shared grid.
    low=np.maximum(np.min(p,0),np.min(q,0))
    high=np.minimum(np.max(p,0),np.max(q,0))
    if low[0]>=high[0] or low[2]>=high[2]:return 120.
    x,z=np.meshgrid(np.arange(low[0],high[0],step),np.arange(low[2],high[2],step))
    sky=max(p[:,1].max(),q[:,1].max())+70.
    floor=min(p[:,1].min(),q[:,1].min())-70.
    location=np.column_stack([x.ravel(),np.zeros(x.size),z.ravel()])
    up=np.zeros_like(location)+[0.,1.,0.]
    a=Tracer(p[model.tri]).first(location+[0.,sky,0.],-up,1500.)
    b=Tracer(q[person.tri]).first(location+[0.,floor,0.],up,1500.)
    return min(120.,np.min(a+b-(sky-floor)))


def inspect(label):
    m=Motion(label)
    ia=np.flatnonzero((m.rates==60)&(m.areas=='rama')&(m.times>=.95)&(m.times<3.46))[::4]
    rama,sita=Arm('rama'),Arm('bride')
    p,_=rama.pose(m,ia)
    q,_=sita.pose(m,ia+1)
    for i,frame in enumerate(ia):
        at=m.times[frame]
        dx=np.array([[0,0],[14,0],[29,0],[10,-12],[10,12],[30,-12],[30,12],[40,5]])
        table=[]
        for a,b in dx:
            table.append(contact(rama,p[i]+[a,0,b],sita,q[i]))
        print(round(at,3),np.round(table,1))


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('name')
    args=parser.parse_args()
    inspect(args.name)
