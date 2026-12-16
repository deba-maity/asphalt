"""Check flight envelopes using the actual seeds emitted by the canopy."""
from surface import CACHE
import sys
import json,numpy as np
from numpy import sin,cos,exp,abs,maximum as top,minimum as low



def smooth(t):
    x=t.clip(0,1)
    return x*x*(3.-2.*x)


def flight(seeds,fps,old,planning=False):
    X,_,Z,seed,side,roll,prior_z=seeds.T[:,:,None]
    axis=2.*side-1.
    launch=.28+seed*4.9+.36*sin(seed*43)
    stamp=np.arange(0.,10.5,1/fps)[None,:]
    dt=(stamp-launch).clip(0.,8.)
    if old:
        Z=prior_z
        v=2.14*(.93+.39*roll)
        fall=1.53+4.87*(1.-exp(-3.*dt))-v*dt
        touch=(fall*1.9).clip(0.,1.)
        pitch=sin(seed*181.+dt*6.26)
        x=axis*(2.65-(1.36+roll*1.76)*(1.-exp(-1.55*dt)))+.135*pitch*touch
        y=top(fall+.09*abs(pitch)*touch,0.)+.018+roll*.004
        z=Z+sin(roll*15.+dt*3.)*.29*touch
        theta=touch*(dt*6.57+seed*181.)
        spin=roll*192.+touch*dt*3.3
    else:
        v=1.20+.42*roll
        impulse=1.94+.31*seed
        initial=1.526+.114*sin(seed*39.37)
        hang=(initial+impulse)/v
        hang-=impulse*exp(-3.*hang)/v
        t=low(dt,hang)
        height=top(0.,initial+impulse*(1.-exp(-3.*t))-v*t)
        drift=smooth(height/.24)
        pitch=sin(seed*181.+t*6.26)
        flutter=cos(roll*15.+t*4.76)
        rise=1.-exp(-1.67*t)
        end=1.71*(1.-roll)+.23*roll
        hearth=1.-smooth((abs(Z+1.25)-.70)/.25)
        end=end+hearth*(top(.835+seed*.139,end)-end)
        x=axis*(abs(X)*(1.-rise)+end*rise)+.128*pitch*drift*rise
        y=height+.011+.003*roll+.073*abs(pitch)*drift*rise
        z=Z+.172*flutter*drift*rise
        theta=drift*(1.53*pitch+.464*flutter)
        spin=roll*192.+t*(3.07+seed*1.67)
    mask=dt>0
    twist=top(abs(np.diff(theta,axis=1)),abs(np.diff(spin,axis=1)))*180/np.pi
    through=(y>3.427)&mask
    altar=(abs(x)<.60)&(abs(z+1.25)<.60)&(y<.53)&mask
    # Project every frame onto the nearest canopy post.
    clearance=np.hypot(abs(x)-2.52,low(abs(z+2.65),abs(z-2.05)))
    # The couple travel around the hearth during this shot. Check their
    # heads and upper torsos, plus both fathers waiting on the sides.
    when=np.clip(stamp+.97-.98,0.,8.97)
    phase=np.where(when<.48,when*when/(2.*.48*8.49),np.where(when>8.49,
                       1.-(8.97-when)**2/(2.*.48*8.49),(when-.24)/8.49))
    risk=np.zeros_like(x,dtype=bool)
    for left in (True,False):
        x0,z0,lead=(-.292,1.265,.101) if left else (.323,1.415,-.101)
        angle=np.arctan2(x0,z0)-np.pi*2.*phase-lead*np.sin(np.pi*phase)**2
        cx,cz=np.hypot(x0,z0)*sin(angle),np.hypot(x0,z0)*cos(angle)-1.25
        risk|=(np.hypot(x-cx,z-cz)<.333)&(y<2.00)&(y>.435)&mask
    for cx,cz in [(-2.24,-1.38),(2.32,-1.65),(2.95,-2.81)]:
        risk|=(np.hypot(x-cx,z-cz)<.302)&(y<2.04)&(y>.493)&mask
    close=np.any(risk,axis=1)
    if planning:return close|np.any(altar|through|(clearance<.181),axis=1)
    below=(y[:,-1]>.025)
    print(f"{fps} Hz", "previous" if old else "current",
          "peak",round(y.max(),3),"through roof",int(np.any(through,axis=1).sum()),
          "altar",int(np.any(altar,axis=1).sum()),"worst turn",round(twist.max(),2),
          "at body",int(close.sum()),"post spacing",round(clearance[mask].min(),3),"airborne at end",int(below.sum()))
    if not old:
        assert not through.any() and not altar.any() and not below.any() and not close.any()
        assert np.all(clearance[mask]>.175)
        assert twist.max()<55.
        assert np.max(abs(np.diff(y[:,-10:],axis=1)))<1.e-5
    return close


if __name__=='__main__':
    seeds=np.array(json.loads((CACHE/'petal-starts.json').read_text()))
    assert seeds.shape==(240,7)
    if "--plan" in sys.argv:
        z=-2.193+(seeds[:,6]+3.06)*(1.174+2.193)/(3.06+.89)
        k=np.where(seeds[:,4]>.5,-1.65,-1.38)
        seeds[:,2]=np.where(abs(z-k)<.41,k+.41+abs(z-k)*.77,z)
        original=seeds[:,2].copy()
        pending=np.flatnonzero(flight(seeds,120,False,True))
        for j in range(1,41):
            for direction in [-1.,1.]:
                if not len(pending):break
                proposals=seeds[pending].copy()
                proposals[:,2]=np.clip(original[pending]+direction*.081*j,-2.23,1.491).round(4)
                blocked=flight(proposals,120,False,True)
                seeds[pending[~blocked]]=proposals[~blocked]
                pending=pending[blocked]
        assert not len(pending),pending
        edited=np.flatnonzero(abs(original-seeds[:,2])>.0005)
        print(",".join(f"{index}:{seeds[index,2]:.4f}" for index in edited))
    for fps in [24,30,60,120]:
        flight(seeds,fps,True)
        flight(seeds,fps,False)
