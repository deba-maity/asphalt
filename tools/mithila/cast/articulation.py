"""Fit the Chapter I voice performances to physical lip contact and jaw motion.

The audio holds phoneme intervals in milliseconds and a 24 Hz energy curve.
Solve the overlapping mouth shapes offline at 60 Hz, then quantize the
weights. The player only interpolates two small rows, even on mobile.
"""
import argparse
from base64 import b64encode
import json
from surface import ROOT, ART, CACHE, Source, parts, Surface, smooth, np
from scipy.ndimage import gaussian_filter1d
from portrait import expression_delta

HZ = 60
# p/b/m, f/v, th, t/d, k/g, sh, s, l/n, r, ah, eh, ee, oh, oo
GAPS = np.array([-1.69,.11,3.4,2.95,3.71,3.18,1.25,2.65,2.32,11.65,5.67,3.95,7.96,2.44])
IMPORTANT = np.array([3.1,1.97,1.14,.83,.76,.99,1.39,.87,.96,1.10,.97,.92,1.15,1.49])
ANTICIPATE = np.array([.064,.049,.038,.036,.051,.058,.053,.040,.067,.078,.054,.047,.084,.088])
RELEASE = np.array([.032,.030,.038,.040,.053,.041,.042,.045,.058,.072,.058,.048,.071,.052])


def tracks():
    voices = json.loads((ROOT/'ramayana/voices/performances.json').read_text(encoding='utf8'))
    procession = json.loads((ROOT/'ramayana/voices/procession.json').read_text(encoding='utf8'))
    included = {row[2] for group in procession.values() for row in group}
    for name,voice in voices.items():
        if name.startswith(('road-','janaka-','thunder-','wedding-')) or name in included:
            yield name,voice


def measure(head):
    scene = Source(head)
    pr = next(parts(scene))[1]
    geometry = Surface.read(scene,pr)
    # Match the UV seam at the centre of each lip. These two points have
    # different motion tracks even though their neutral positions nearly touch.
    uv = geometry.uv
    def closest(mark):
        return int(np.argmin(np.sum((uv-mark)**2,axis=1)))
    upper,lower = closest([.499994,.403258]),closest([.499994,.403731])
    if upper==lower:
        # Sita's UV island is offset vertically from the men's portraits.
        upper,lower=closest([.5,.40436]),closest([.5,.405045])
    chin,corner = closest([.499994,.465624]),closest([.548885,.400758])
    if upper==lower:
        raise ValueError('Expected separate upper and lower lip margins')
    def metric(v):
        return np.array([v[upper,1]-v[lower,1],-v[chin,1],v[corner,0],
                         .5*(v[upper,2]+v[lower,2])],np.float64)*1000.
    channels = {}
    for name,tar in zip(scene.doc['meshes'][0]['extras']['targetNames'],pr['targets']):
        channels[name]=metric(expression_delta(scene,tar['POSITION']))
    data = np.array([channels[f'Mouth{k:02d}'] for k in range(1,15)])
    neutral = metric(geometry.p)[0]
    if data[9,0]<8 or abs(neutral)>3:
        raise ValueError('Check lip marker correspondence before baking speech')
    return neutral,data


def sounds(voice):
    length = float(voice['seconds'])
    keys=np.array(voice['shapes'],float).reshape(-1,3)
    start,end,shapes = keys.T
    return length,start*.001,end*.001,shapes.astype(int)-1


def old_curve(voice, frames):
    length,start,end,shapes = sounds(voice)
    weights = np.zeros((len(frames),14))
    for a,b,k in zip(start,end,shapes):
        envelope = smooth(frames,a-.087,a+.010)*(1.-smooth(frames,b-.018,b+.077))
        weights[:,k] = np.maximum(weights[:,k],envelope)
    raw = np.asarray(voice['mouth'])/255.
    power = smooth(np.interp(frames*24.,np.arange(len(raw)),raw,right=0.),.12,.99)
    for i in range(1,len(power)):
        power[i] += (power[i-1]-power[i])*np.exp(-(27 if power[i]>power[i-1] else 15)/HZ)
    return weights*((.31+.51*power)/np.maximum(1.,weights.sum(axis=1)*.92))[:,None]


def intention(voice, neutral, frames):
    length,start,end,shapes = sounds(voice)
    strength = np.asarray(voice['mouth'])/255.
    amp = np.interp(frames*24.,np.arange(len(strength)),strength,right=0.)
    amp = gaussian_filter1d(amp,.98)
    dominance = np.zeros((len(frames),14))
    emphasis = np.zeros(len(frames))
    seal = np.zeros(len(frames))
    height = np.zeros(len(frames))
    for a,b,k in zip(start,end,shapes):
        voiced = (b-a)
        # Give the consonant at least a frame at full contact at 24 FPS.
        centre = .53*a+.47*b - (.016 if k==0 else .009)
        radius = max(.018 if k==0 else .006, voiced*.5-.022)
        enter,exit = centre-radius,centre+radius
        dt = np.maximum(0.,np.maximum(enter-frames,frames-exit))
        fraction = dt/np.where(frames<centre,ANTICIPATE[k],RELEASE[k])
        force = np.maximum(0.,1.-smooth(fraction,0.,1.85))
        force *= IMPORTANT[k]
        duration = .75+.25*smooth(voiced,.021,.118)
        if k>=9:
            force *= .93+.07*duration
        aperture = GAPS[k]*(duration if k>=9 else 1.)
        height += force*aperture
        emphasis += force
        dominance[:,k] += force
        if k==0:
            seal = np.maximum(seal,1.-smooth(dt,0.,.044))
    flow = smooth(emphasis,.018,.82)
    goal = height/np.maximum(.001,emphasis)
    goal *= np.where(goal>0.,.74+.34*amp,1.)
    goal = neutral*(1.-flow)+goal*flow
    goal = gaussian_filter1d(goal,.79)
    goal = (1.-seal)*goal + seal*(-1.64)
    # Interpolate neighbouring syllables, allowing the upcoming lip rounding
    # to precede jaw opening. Long silent gaps remain fully neutral.
    presence = (.64+.31*amp)*flow
    prior = dominance*(presence/np.maximum(.0001,emphasis))[:,None]
    prior[:,0] = np.maximum(prior[:,0],seal*.86)
    prior[:,9] *= .79
    prior[:,12] *= .86
    return prior,goal,seal,flow


def bound(x):
    np.clip(x,0.,.978,out=x)
    # Project only rows above one. This keeps the rig inside its blend envelope.
    ids = np.flatnonzero(x.sum(1)>1.)
    if len(ids):
        top = np.sort(x[ids],axis=1)[:,::-1]
        margin = (np.cumsum(top,axis=1)-1.)/np.arange(1,15)
        rho = np.maximum(0,np.sum(top>margin,axis=1)-1)
        x[ids]=np.maximum(0.,x[ids]-margin[np.arange(len(ids)),rho,None])
    return x


def fit(voice, neutral, response, iterations=135):
    t = np.arange(int(np.ceil(voice['seconds']*HZ))+6)/HZ
    prior,goal,seal,flow = intention(voice,neutral,t)
    opening = response[:,0].copy()
    jaw = response[:,1].copy()
    # Regularize the change in jaw speed more than the soft lip tissue.
    L = 1.+.039*np.dot(opening,opening)*1.72 + .47*4.+.0029*np.dot(jaw,jaw)*16.+.81*16.
    x = prior.copy()
    y = x.copy()
    for i in range(iterations):
        gap_error = y@opening+neutral-goal
        grad = (y-prior) + (.039*gap_error*(1.+.72*seal))[:,None]*opening
        velocity = .47*np.diff(y,axis=0)
        grad[:-1] -= velocity
        grad[1:] += velocity
        curvature = y[2:]+y[:-2]-2.*y[1:-1]
        curvature = .81*curvature + .0029*(curvature@jaw)[:,None]*jaw
        grad[2:] += curvature
        grad[1:-1] -= 2*curvature
        grad[:-2] += curvature
        next_x = bound(y-grad/L)
        # Nesterov acceleration with periodic restart.
        step = i % 45
        y = next_x+(step/(step+3.))*(next_x-x)
        x = next_x
    x *= (1.-smooth(t,voice['seconds']-.022,voice['seconds']+.063))[:,None]
    return t,np.uint8(np.rint(x*255.)),goal,seal


def evaluate(voice,neutral,response,t,weights,goal,seal):
    gap = weights@response[:,0]+neutral
    speed = np.diff(weights@response[:,1])*HZ
    return dict(closed=gap[seal>.90], error=np.abs(gap-goal), gap=gap,
                speed=np.abs(speed), amplitude=weights.sum(1))


def compile_roles(roles):
    record = {}
    for role in roles:
        head = ART/'road-rama-head.glb' if role=='rama' else ART/(role+'-portrait.glb')
        neutral,metrics = measure(head)
        before,after = [],[]
        for key,voice in tracks():
            if voice['speaker'].lower()!=role or not voice.get('shapes'):continue
            t,compressed,goal,seal = fit(voice,neutral,metrics)
            before.append(evaluate(voice,neutral,metrics,t,old_curve(voice,t),goal,seal))
            after.append(evaluate(voice,neutral,metrics,t,compressed/255.,goal,seal))
            payload = b64encode(compressed.tobytes()).decode('ascii')
            record[voice['key']] = [key,role,payload]
        print(role,len(after),'lines')
        for name,values in (('baseline',before),('fitted',after)):
            combined = {k:np.concatenate([row[k] for row in values]) for k in values[0]}
            print(name,'p50/95/100 (mm, mm/s or weight)')
            for label,v in combined.items():
                if v.size:
                    print(label,len(v),np.round(np.percentile(v,[50,95,100]),3))
    (CACHE/'spoken.json').write_text(json.dumps(record),encoding='utf8')


if __name__=='__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('actors',nargs='*',default=['rama'])
    args = parser.parse_args()
    compile_roles(args.actors)
