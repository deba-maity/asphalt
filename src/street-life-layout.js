import {Vector3, MathUtils} from "three";
import {inLoadingBay} from "./freight.js";

const sequence=["market","dog","walker","pair","dog","market","walker"];
const regionalSpacing={neon:128,coast:140,dock:146,mesa:183};

export function lotPoint(site,distance,along,target=new Vector3()) {
  return target.set(site.x-distance*site.c+along*site.s,site.y,site.z+distance*site.s+along*site.c);
}

// Select actual shop forecourts. Regional paths stay in the paved access strip,
// while city pedestrians use the kiosk slab between its ends and its benches.
export function streetLifeSites(world,lots) {
  const sites=[],id=world.map.id,city=id==="neon";
  for(const [x,z,degrees,,reach] of lots || []) {
    if(!city && !reach || id==="dock" && inLoadingBay(x,z,9))continue;
    const yaw=degrees*Math.PI/180, site={x,z,y:city?.106:-.319,yaw,c:Math.cos(yaw),s:Math.sin(yaw),city};
    const kind=sequence[sites.length%sequence.length];
    site.kind=kind;
    site.phase=(x*.17+z*.23)%29;
    site.speed=((kind==="pair" || kind==="dog")?.92:.88)+Math.abs(Math.sin(x+z))*(kind==="walker"?.78:.38);
    site.cartAt=city?2.75:Math.max(6.3,reach-3.65);
    site.a=city?[-2.60,2.60]:[5.4,Math.max(8.6,reach-1.3)];
    site.focus=lotPoint(site,city?2.75:(site.a[0]+site.a[1])*.5,0);
    if(sites.some(s=>s.focus.distanceToSquared(site.focus)<regionalSpacing[id]**2))continue;
    const ends=city?[lotPoint(site,3.9,-3.55),lotPoint(site,3.9,3.55)]:
      [lotPoint(site,site.a[1]+.85,-1.8),lotPoint(site,site.a[1]+.85,1.8)];
    if(ends.some(p=>!world.clearForRoadside(p,.60) || world.nearCrossStreet(p,.8)))continue;
    site.index=sites.length;
    site.walker=site.index%2?"commuter":"pedestrian";
    const nearest=world.projectMainRoad(site.focus);
    site.arc=MathUtils.lerp(world.sampleDistances[nearest.index],world.sampleDistances[nearest.index+1],nearest.fraction);
    sites.push(site);
  }
  return sites;
}

// Each walker follows their own two straight runs and short turning arcs.
export function promenade(site,time,role) {
  const dog=role==="dog",withDog=site.kind==="dog",paired=site.kind==="pair";
  const offset=dog?.22:role==="companion"?.40:0;
  const radius=dog?.82:withDog?.27:.23, turnSign=withDog?-1:1;
  const lane=paired?(role==="companion"?.57:-.57):0;
  const length=site.a[1]-site.a[0],speed=site.speed,ramp=.68;
  const moving=length/speed+ramp,turnTime=withDog?2.08:1.49;
  const half=moving+.24+turnTime+.27,cycle=2*half;
  const clock=time+site.phase+offset,positive=MathUtils.euclideanModulo(clock,cycle);
  const returning=positive>=half,local=positive%half;
  let delta=length,velocity=0;
  if(local<ramp){velocity=speed*local/ramp;delta=.5*velocity*local;}
  else if(local<moving-ramp){velocity=speed;delta=speed*(local-.5*ramp);}
  else if(local<moving){const remaining=moving-local;velocity=speed*remaining/ramp;delta=length-.5*velocity*remaining;}
  const t=MathUtils.clamp((local-moving-.24)/turnTime,0,1);
  const arc=Math.PI*MathUtils.smootherstep(t,0,1);
  const turn=(returning?Math.PI:0)+arc;
  const u=site.a[0]+(returning?length-delta:delta)+radius*Math.sin(turn);
  const lateral=lane-turnSign*radius*Math.cos(turn);
  velocity+=radius*Math.PI*30*t*t*(1-t)*(1-t)/turnTime;
  const lap=length+Math.PI*radius;
  const metres=(2*Math.floor(clock/cycle)+Number(returning))*lap+delta+arc*radius;
  return {
    distance:site.city?2.73-lateral:u,along:site.city?u:lateral,
    heading:(site.city?0:-Math.PI/2)+turnSign*turn,
    metres,weight:MathUtils.clamp(velocity/(dog?.84:site.speed),0,1),
  };
}
