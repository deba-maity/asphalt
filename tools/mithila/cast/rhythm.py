"""Hands on a double-sided drum. Mark the impact and give the outer
fingers and the wrist independent recovery curves. Root and feet follow
the Chapter I locomotion system.
"""
from regents import *
from drum_check import origin,top,axis
import sys

class Drummer(Sovereign):
    def percussion(self,side,shoulder):
        t=self.time
        sign=1. if side=='l' else -1.
        left=sign>0.
        def V(x,y,z):return np.stack(np.broadcast_arrays(x+t*.0,y,z),1)
        height=.146 if left else .108
        depth=-.087 if left else -.093
        float_height=.0*t
        recoil=.0*t
        pull=.0*t
        extension=.771+.016*np.cos(self.phase+1.27)
        if self.clip=='promise/Pulse':
            # Two calls in the cycle. Seven quiet frames between the
            # impact and the following lift keep the palm readable.
            u=(t-(.335 if left else 0.))%1.22
            knots=[.0,.062,.169,.312,.477,.563,.692,.754,.79,.857,1.,1.108,1.22]
            values=[.0,.0,.64,1.,.84,.72,.467,.092,.0,.0,.61,.597,.0]
            if left:
                knots=[.0,.061,.165,.303,.557,.65,.738,.804,.87,.935,1.052,1.22]
                values=[.0,.0,.55,.86,.63,.59,.35,.217,.23,.42,.66,.0]
            f=PchipInterpolator(knots,values)
            recoil=f(u)
            # A short, flat impact at the drumhead survives a dropped frame.
            delay=.006+.031*smooth(u,.052,.154)
            if not left:delay*=1.-.89*smooth(u,.693,.76)*(1.-smooth(u,.853,.944))
            pull=f((u+delay)%1.22)
            extension=.958-.431*recoil
            height=height+.048*pull
            depth=depth-.024*pull
            float_height=.009*np.sin(2.*self.phase-.79)
        elif self.clip=='promise/PaceDrummer':
            float_height=.0115*np.cos(2.*self.phase)
            height=height+.005+.009*np.sin(self.phase+sign*1.7)
            depth=depth-.008*np.sin(self.phase)
            recoil=.289+.064*np.sin(self.phase*2.+sign)
        else:
            height=height+.005*np.cos(self.phase+sign*.39)
            depth=depth+.002*np.sin(self.phase)
            recoil=(.494 if left else .413)+.024*np.cos(self.phase)
        if self.clip.startswith('Pivot'):
            height+=.038
            depth-=.024
            recoil=.492+.184*np.sin(self.phase*.5)**2
        arrive=.31392+.094*recoil
        if self.clip=='promise/Pulse' and not left:
            arrive-=.000718*np.exp(-((u-.807)/.051)**2)
        outward=-axis*sign
        front=V(0.,0.,1.)
        normal=V(*outward)
        down=V(*-top)
        wrist=origin+normal*arrive[:,None]+front*np.broadcast_to(depth,t.shape)[:,None]-down*np.broadcast_to(height,t.shape)[:,None]
        wrist[:,1]+=float_height
        # Keep the hand plane parallel on impact. Let the wrist open
        # slightly at the top of the stroke.
        lean=(.54 if left else .722)+.192*pull
        pointer=down*np.cos(lean)[:,None]+front*np.sin(lean)[:,None]
        x=sign*unit(pointer)
        z=unit(np.cross(x,normal))
        m=np.stack([x,normal,z],2)
        self.wrist_frame=m@exp(V(.0,.0,sign*(-.199+.272*pull)))
        pole=V(sign*.66,-.261,-.793)
        return wrist,pointer,-normal,extension,pole

if __name__=='__main__':
    sheet=json.loads((CACHE/'beat-seam.json').read_text())
    turns=json.loads((CACHE/'beat-pivots.json').read_text())
    assert turns['names']==sheet['names']
    sheet['clips'].update(turns['clips'])
    tracks={}
    for key in ['promise/RestDrummer','promise/PaceDrummer','promise/Pulse',*turns['clips']]:
        beat=Drummer(sheet,key,'ketu')
        for side in 'lr':beat.arms(side)
        tracks[key]=beat.sequences
    (CACHE/(sys.argv[1]+'.json')).write_text(json.dumps(tracks,separators=(',',':')))
