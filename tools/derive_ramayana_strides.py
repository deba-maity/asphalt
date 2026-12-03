"""Bake distance-to-phase maps from the heel and toe trajectories of the fitted feet."""
import json
import numpy as np
from compile_performance_assets import ROOT

def cyclic_mean(x,n):
    return sum(np.roll(x,i) for i in range(-n,n+1))/(2*n+1)

def main():
    folder=ROOT/"tools/cache/ramayana-human"
    takes=json.loads((folder/"gaits.json").read_text())
    output={}
    report={}
    for name in ("Walk","Run","RoofRun"):
        frames=takes[name]
        p=np.asarray([row[8:12] for row in frames])
        n=len(p)-1
        dy=p[:-1,:,1]-p[:-1,:,1].min(0,keepdims=True)
        vz=np.diff(p[:,:,2],axis=0)*n
        # The heel takes weight before the toe. An airborne limb cannot drive the phase.
        confidence=np.exp(-np.maximum(dy,0)**2/.039**2)
        contact=confidence*(vz<-.06)
        weights=contact.sum(1)
        best=np.divide((-vz*contact).sum(1),weights,out=np.zeros(n),where=weights>.01)
        trusted=weights>.32
        indices=np.arange(n)
        fitted=np.interp(indices,indices[trusted],best[trusted],period=n)
        fitted=cyclic_mean(fitted,2)
        # The normalised integral is the travelled distance at each sampled animation time.
        distance=np.r_[0.,np.cumsum(np.maximum(.045,fitted))/n]
        total=distance[-1]
        phase=np.interp(np.linspace(0,total,65),distance,np.arange(n+1)/n)
        strikes=[]
        for side in (0,2):
            near=np.max(confidence[:,side:side+2]*(vz[:,side:side+2]<-.10),axis=1)>.36
            begins=np.where(near&~np.roll(near,1))[0]
            if len(begins):
                # Prefer the longest stance interval when the toe rolls off a second time.
                def span(i):
                    return next((j for j in range(1,n) if not near[(i+j)%n]),n)
                ix=max(begins,key=span)
            else:
                ix=int(np.argmin(dy[:,side]))
            strikes.append(round(float(distance[ix]/total),5))
        out={"metres":round(float(total),5),"phase":phase.round(5).tolist(),"strikes":strikes}
        output[name]=out
        valid=(contact>.46)
        error0=(vz+total)[valid]
        error1=(vz+fitted[:,None])[valid]
        report[name]={"cycle_m":out["metres"],"strike_distance_fractions":strikes,
                      "sole_rms_m_per_cycle_uniform":round(float(np.sqrt(np.mean(error0**2))),3),
                      "sole_rms_m_per_cycle_calibrated":round(float(np.sqrt(np.mean(error1**2))),3)}
    (ROOT/"ramayana/sets/footfalls.json").write_text(json.dumps(output,separators=(",",":")))
    reference=folder/"uncompressed.json"
    if reference.is_file():
        master=json.loads(reference.read_text())
        comparison={}
        for clip,rows in takes.items():
            original=np.asarray([r[1:] for r in master[clip]])
            shipped=np.asarray([r[1:] for r in rows])
            error=np.linalg.norm(shipped-original,axis=2)*1000
            comparison[clip]={"max_palm_mm":round(float(error[:,4:6].max()),3),
                              "max_sole_mm":round(float(error[:,7:11].max()),3),
                              "max_landmark_mm":round(float(error.max()),3)}
        proof={"samples_per_clip":len(next(iter(takes.values()))),"unit":"millimetres",
               "compression_deviation":comparison,"stride_calibration":report}
        (ROOT/"source_assets/ramayana-contact-audit.json").write_text(json.dumps(proof,indent=2)+"\n")
    print(json.dumps(report,indent=2))

if __name__=="__main__":
    main()